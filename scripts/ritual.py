#!/usr/bin/env python3
"""ritual.py — mechanical part of the session close (session-ritual plugin).

    python ritual.py close --repo <path> --mode day|full|partial|checkpoint -m "<commit message>"

The skill edits SESSION_STATE.md and SESSION_LOG.md; this script does what needs no judgment:
- migrates 2.x section names (In progress → WIP, Deferred → Backlog, Debt folded into Backlog);
- day/full: frontmatter dates, Backlog items past their `back DD/MM` moved to the end of Now
  (while Now has room), hard limits checked, Blocked/Backlog lines that left the STATE appended
  to docs/sessions/archive.md, previous months of the LOG rotated to docs/sessions/YYYY-MM.md;
- commits. day/full: the staged work plus the session files, then pull --rebase --autostash and
  push. partial/checkpoint: only the session files, no push.
On a feature branch (files in the repo) only the commit and push run: the STATE belongs to main.
Over a hard limit nothing is written and the exit code is 2. Output: one line per fact.
"""
import argparse
import datetime as dt
import os
import re
import subprocess
import sys
from pathlib import Path

CAPS = {"Now": 7, "Blocked": 6, "Backlog": 10}
MAX_LINES = 120
RENAMES = {"In progress": "WIP", "Deferred": "Backlog"}
ARCHIVED = ("Blocked", "Backlog")
BACK_RE = re.compile(r"\bback (?:(\d{1,2})/(\d{1,2})\b|when \S)")
ITEM_RE = re.compile(r"^(?:- |\d+\. )")
ENTRY_RE = re.compile(r"^## (\d{4})-(\d{2})-\d{2}\b")
MONTH_RE = re.compile(r"^\d{4}-\d{2}\.md$")
SESSION_FILES_RE = re.compile(r"^\*\*Session files:\*\*\s*`([^`]+)`")


def git(cwd, *args):
    # A cloned repo can ship a folder laid out as a bare repo, with a config that runs commands.
    # shortcut: git older than 2.38 ignores this setting.
    return subprocess.run(["git", "-c", "safe.bareRepository=explicit", "-C", str(cwd), *args],
                          capture_output=True, text=True, encoding="utf-8")


def read(path):
    return path.read_text(encoding="utf-8-sig")  # Windows PowerShell 5.1 writes a BOM


def session_dir(repo):
    """The folder declared on a **Session files:** line (CLAUDE.local.md first), or the repo."""
    for name in ("CLAUDE.local.md", "CLAUDE.md"):
        p = repo / name
        if not p.exists():
            continue
        for line in read(p).splitlines():
            m = SESSION_FILES_RE.match(line)
            if m:
                return Path(m.group(1).strip())
    return repo


def split_sections(lines):
    """Preamble lines, then [header, body lines] per `## ` section, in order."""
    pre, secs = [], []
    for line in lines:
        if line.startswith("## "):
            secs.append([line[3:].strip(), []])
        elif secs:
            secs[-1][1].append(line)
        else:
            pre.append(line)
    return pre, secs


def join_sections(pre, secs):
    out = list(pre)
    for name, body in secs:
        out.append(f"## {name}")
        out.extend(body)
    return out


def spans(body):
    """(start, end) of each item: its marker line plus the indented lines wrapped under it."""
    out = []
    for i, line in enumerate(body):
        if ITEM_RE.match(line):
            out.append([i, i + 1])
        elif out and out[-1][1] == i and line[:1].isspace() and line.strip():
            out[-1][1] = i + 1
    return out


def items(body):
    return ["\n".join(body[a:b]) for a, b in spans(body)]


def norm(item):
    """The item without its marker; wrapped lines are kept."""
    return ITEM_RE.sub("", item).strip()


def oneline(item):
    return " ".join(norm(item).split())


def migrate(secs):
    """2.x names → 3.0; Debt items join the end of Backlog."""
    secs = [[RENAMES.get(n, n), list(b)] for n, b in secs]
    debt = [s for s in secs if s[0] == "Debt"]
    if debt:
        secs = [s for s in secs if s[0] != "Debt"]
        moved = []
        for line in debt[0][1]:
            if ITEM_RE.match(line):
                moved.append(f"- {norm(line)}")
            elif line[:1].isspace() and line.strip() and moved:
                moved.append(line.rstrip())
            elif line.strip():  # `* ` bullets and loose prose become items too: nothing is dropped
                moved.append("- " + re.sub(r"^[*+] ", "", line.strip()))
        backlog = next((s for s in secs if s[0] == "Backlog"), None)
        if backlog is None:
            backlog = ["Backlog", []]
            secs.append(backlog)
        insert_items(backlog[1], moved)
    return secs


def insert_items(body, new):
    """Append item lines after the last item of a section body (before trailing blanks)."""
    lines = [line for item in new for line in item.split("\n")]
    found = spans(body)
    if not found:
        while body and not body[-1].strip():
            body.pop()
        body.extend(lines)
        body.append("")
    else:
        body[found[-1][1]:found[-1][1]] = lines


def back_date(line, today):
    """The `back DD/MM` date of a line, the year chosen nearest to today; None if absent."""
    m = BACK_RE.search(oneline(line))
    if not m or not m.group(1):
        return None
    day, month = int(m.group(1)), int(m.group(2))
    for year in (today.year, today.year - 1, today.year + 1):
        try:
            d = dt.date(year, month, day)
        except ValueError:
            continue  # 29/02 outside a leap year
        if abs((d - today).days) <= 183:
            return d
    return None


def section(secs, name):
    return next((s for s in secs if s[0] == name), None)


def expire(secs, today):
    """Backlog items whose back date passed move to the end of Now while it has room."""
    backlog, now = section(secs, "Backlog"), section(secs, "Now")
    if not backlog:
        return [], []
    room = CAPS["Now"] - (len(items(now[1])) if now else 0)
    moved, kept_due, gone = [], [], set()
    for (a, b), item in zip(spans(backlog[1]), items(backlog[1])):
        d = back_date(item, today)
        if d and d <= today:
            if len(moved) < room:
                moved.append(item)
                gone.update(range(a, b))
            else:
                kept_due.append(oneline(item))
    if moved:
        backlog[1] = [l for i, l in enumerate(backlog[1]) if i not in gone]
        if not now:  # an emptied Now was left out of the file: bring it back in template order
            now = ["Now", []]
            at = next(i for i, s in enumerate(secs) if s[0] in ("Blocked", "Backlog"))
            secs.insert(at, now)
        start = len(items(now[1]))
        insert_items(now[1], [f"{start + i + 1}. {norm(l)}" for i, l in enumerate(moved)])
    return [oneline(l) for l in moved], kept_due


def check(secs, total):
    errors = []
    for name, cap in CAPS.items():
        s = section(secs, name)
        n = len(items(s[1])) if s else 0
        if n > cap:
            errors.append(f"{name} has {n} items, limit {cap}")
    s = section(secs, "Backlog")
    for item in items(s[1]) if s else []:
        m = BACK_RE.search(oneline(item))
        if not m:
            errors.append(f"Backlog line without `back DD/MM` or `back when <condition>`: {oneline(item)}")
        elif m.group(1):
            try:
                dt.date(2028, int(m.group(2)), int(m.group(1)))  # a leap year: any real day fits
            except ValueError:
                errors.append(f"Backlog line with a date that does not exist: {oneline(item)}")
    if total > MAX_LINES:
        errors.append(f"SESSION_STATE.md has {total} lines, limit {MAX_LINES}")
    return errors


def set_frontmatter(lines, key, value):
    if not lines or lines[0].strip() != "---":
        return ["---", f"{key}: {value}", "---", *lines]
    end = next((i for i in range(1, len(lines)) if lines[i].strip() == "---"), None)
    if end is None:
        return lines
    for i in range(1, end):
        if lines[i].startswith(f"{key}:"):
            lines[i] = f"{key}: {value}"
            return lines
    lines.insert(end, f"{key}: {value}")
    return lines


def key(line):
    """The item without its trailing `(…)` notes, so a line that only gained a `back` still matches."""
    # shortcut: two lines with the same text before " (" share a key; make it fuzzier if that bites.
    return oneline(line).split(" (", 1)[0].strip()


def committed_versions(top, rel):
    """The STATE as committed since the last day close (the last commit that touched
    `last-session`), so a line removed before a checkpoint is still seen."""
    base = git(top, "log", "-1", "--format=%H", "-G^last-session:", "--", rel).stdout.strip()
    after = git(top, "log", "--reverse", "--format=%H", f"{base}..HEAD", "--", rel).stdout.split()  # newest wins
    revs = [base, *after] if base else ["HEAD"]
    shown = [git(top, "show", f"{rev}:{rel}") for rev in revs]
    return [r.stdout.lstrip("\ufeff") for r in shown if r.returncode == 0]


def archived_lines(versions, secs):
    """Blocked/Backlog lines of the committed versions that appear nowhere in the new STATE."""
    present = {key(l) for _, body in secs for l in items(body)}
    gone = {}
    for text in versions:
        _, old = split_sections(text.splitlines())
        for name, body in migrate(old):
            if name in ARCHIVED:
                gone.update({key(l): f"- {name}: {oneline(l)}" for l in items(body) if key(l) not in present})
    return list(gone.values())


def append_archive(path, today, gone):
    """Append the lines not already there, so a rerun doubles nothing. Returns how many."""
    have = set(read(path).splitlines()) if path.exists() else set()
    new = [l for l in gone if l not in have]
    if new:
        path.parent.mkdir(parents=True, exist_ok=True)
        head = "" if path.exists() else "# Archive — lines that left SESSION_STATE.md\n"
        with path.open("a", encoding="utf-8", newline="\n") as f:
            f.write(f"{head}\n## {today.isoformat()}\n" + "\n".join(new) + "\n")
    return len(new)


def rotate(log, folder, today):
    """Entries from months before today's move to docs/sessions/YYYY-MM.md, in order."""
    if not log.exists():
        return []
    lines = read(log).splitlines()
    keep, moved, current = [], {}, None
    for line in lines:
        m = ENTRY_RE.match(line)
        if m:
            current = f"{m.group(1)}-{m.group(2)}"
            if current == today.strftime("%Y-%m"):
                current = None
        elif line.startswith("## "):
            current = None
        (moved.setdefault(current, []) if current else keep).append(line)
    if not moved:
        return []
    title = next((l for l in lines if l.startswith("# ")), "# Session log")
    written = []
    for month in sorted(moved):
        p = folder / f"{month}.md"
        p.parent.mkdir(parents=True, exist_ok=True)
        head = "" if p.exists() else f"{title} — {month}\n\n"
        with p.open("a", encoding="utf-8", newline="\n") as f:
            f.write(head + "\n".join(moved[month]).rstrip("\n") + "\n")
        written.append(p)
    log.write_text("\n".join(keep).rstrip("\n") + "\n", encoding="utf-8", newline="\n")
    return written


def feature_branch(top):
    """True on a branch other than main, or a detached worktree (references/branches.md)."""
    branch = git(top, "symbolic-ref", "-q", "--short", "HEAD").stdout.strip()
    if not branch:
        dirs = [git(top, "rev-parse", "--path-format=absolute", f"--git-{k}dir").stdout.strip()
                for k in ("", "common-")]
        return dirs[0] != dirs[1]
    head = git(top, "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD").stdout.strip()
    main = head.removeprefix("origin/") if head else next(
        (b for b in ("main", "master") if git(top, "show-ref", "--verify", "-q", f"refs/heads/{b}").returncode == 0), "")
    return bool(main) and branch != main


def counts(secs, total):
    parts = []
    for name in CAPS:
        s = section(secs, name)
        parts.append(f"{name} {len(items(s[1])) if s else 0}")
    return " · ".join(parts) + f" · {total} lines"


def close(args):
    repo = Path(args.repo).resolve()
    today = dt.date.fromisoformat(args.today) if args.today else dt.date.today()
    sdir = session_dir(repo)
    if not sdir.is_dir():  # never fall back to the project repo: it may be a shared one
        print(f"**Not closed** — the `Session files:` folder {sdir} does not exist.")
        return 1
    state, log = sdir / "SESSION_STATE.md", sdir / "SESSION_LOG.md"
    if not state.exists():
        print(f"No SESSION_STATE.md in {sdir}.")
        return 1
    top = git(sdir, "rev-parse", "--show-toplevel")
    if top.returncode != 0:
        print(f"{sdir} is not inside a git repository.")
        return 1
    top = Path(top.stdout.strip())
    stuck = unfinished(top)
    if stuck:
        print(f"**Not closed** — {stuck} in {top}. Finish or abort it, then run the close again.")
        return 1
    link = linked(sdir)
    if link:
        print(f"**Not closed** — {link} is a link, or sits under one. Nothing was written.")
        return 1
    rel = state.resolve().relative_to(top.resolve()).as_posix()

    pre, secs = split_sections(read(state).splitlines())
    if sdir.resolve() == repo and feature_branch(top):
        # The STATE belongs to main: the branch only commits its WIP block and the LOG.
        day = args.mode in ("day", "full")
        return commit_and_push(top, [state, log], args, ["Feature branch: STATE sections left to main"],
                               only=not day, day=day)
    renamed = [n for n, _ in secs if n in RENAMES or n == "Debt"]
    secs = migrate(secs)
    day = args.mode in ("day", "full")
    moved, kept_due = expire(secs, today) if day else ([], [])
    if day:
        # files.md: an empty section is left out, except WIP: its header tells the start this is not 1.x
        secs = [s for s in secs if s[0] == "WIP" or any(l.strip() for l in s[1])]
    lines = join_sections(pre, secs)
    if day:
        lines = set_frontmatter(lines, "last-session", today.isoformat())
        if args.mode == "full":
            lines = set_frontmatter(lines, "last-full-end", today.isoformat())
        errors = check(secs, len(lines))
        if errors:
            print("**Not closed — over a hard limit.** Nothing was written:")
            for e in errors:
                print(f"- {e}")
            return 2

    state.write_text("\n".join(lines).rstrip("\n") + "\n", encoding="utf-8", newline="\n")
    paths = [state, log]
    out = []
    if renamed:
        out.append(f"Migrated: {', '.join(renamed)} → 3.0 names")
    if moved:
        out.append("Backlog → Now: " + "; ".join(moved))
    if kept_due:
        out.append("Due, Now full: " + "; ".join(kept_due))
    if day:
        folder = sdir / "docs" / "sessions"
        arch = folder / "archive.md"
        added = append_archive(arch, today, archived_lines(committed_versions(top, rel), secs))
        if added:
            out.append(f"Archived: {added} → {arch.relative_to(sdir).as_posix()}")
        rotated = rotate(log, folder, today)
        # every month file, not only what this run wrote: a failed commit may have left some behind
        paths += sorted({arch, *(p for p in folder.glob("*.md") if MONTH_RE.match(p.name))})
        if rotated:
            out.append("Rotated: " + ", ".join(p.name for p in rotated))
    out.append("STATE: " + counts(secs, len(lines)))
    return commit_and_push(top, paths, args, out, only=not day or sdir.resolve() != repo, day=day)


def unfinished(top):
    """What a previous git operation left half done, or None."""
    files = git(top, "diff", "--name-only", "--diff-filter=U").stdout.split()
    if files:
        return "unresolved conflicts (" + ", ".join(files) + ")"
    for name in ("rebase-merge", "rebase-apply", "MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD"):
        if Path(git(top, "rev-parse", "--path-format=absolute", "--git-path", name).stdout.strip()).exists():
            return "a rebase, merge, cherry-pick or revert is in progress"
    return None


def linked(sdir):
    """A session file or folder that is a link, or None. The repo may be someone else's: a write
    through a link would land outside it, or inside .git."""
    root = sdir.resolve()
    folder = sdir / "docs" / "sessions"
    # every entry, not a *.md glob: on macOS `2026-11.MD` is the file that opening 2026-11.md reaches
    entries = folder.iterdir() if folder.is_dir() else ()
    for p in (sdir / "SESSION_STATE.md", sdir / "SESSION_LOG.md", folder / "archive.md", *entries):
        if os.path.normcase(p.resolve()) != os.path.normcase(root / p.relative_to(sdir)):
            return p.relative_to(sdir).as_posix()
    return None


def commit_and_push(top, paths, args, out, only, day):
    present = [p for p in paths if p.exists()]
    ignored = [p for p in present if git(top, "check-ignore", "-q", "--", str(p)).returncode == 0]
    existing = [str(p) for p in present if p not in ignored]
    if ignored:
        out.append("Ignored by git, not committed: " + ", ".join(p.name for p in ignored))

    def failed(r):
        print("\n".join(out))
        print(f"**Commit failed:** {(r.stderr or r.stdout).strip()}")
        return 1

    added = git(top, "add", "--", *existing)  # with no path left it adds nothing
    if added.returncode != 0:
        return failed(added)
    scope = ["--", *existing] if only else []
    if (only and not existing) or git(top, "diff", "--cached", "--quiet", *scope).returncode == 0:
        out.append("Commit: nothing to commit")
    else:
        c = git(top, "commit", "-q", "-m", args.message, *(["--only", *scope] if only else []))
        if c.returncode != 0:
            return failed(c)
        out.append("Commit: " + git(top, "rev-parse", "--short", "HEAD").stdout.strip())
    if day:
        out.append(push(top))
    else:
        out.append("Push: not run (" + args.mode + ")")
    print("\n".join(out))
    return 0 if not out[-1].startswith("**Push failed") else 1


def push(top):
    if not git(top, "remote").stdout.strip():
        return "Push: no remote"
    branch = git(top, "symbolic-ref", "-q", "--short", "HEAD").stdout.strip()
    if not branch:
        return "Push: not run (detached HEAD)"
    if git(top, "rev-parse", "--abbrev-ref", "@{upstream}").returncode != 0:
        p = git(top, "push", "-u", "origin", branch)
    elif git(top, "config", f"branch.{branch}.merge").stdout.strip() != f"refs/heads/{branch}":
        # a worktree created from origin/main, or a local master for it: which one it is cannot be told
        up = git(top, "rev-parse", "--abbrev-ref", "@{upstream}").stdout.strip()
        return f"**Push failed** — {branch} tracks {up}: not rebased, not pushed. Push it yourself."
    else:
        r = git(top, "pull", "--rebase", "--autostash", "-q")
        if r.returncode != 0:
            git(top, "rebase", "--abort")  # leaves the local commit and the autostash as before
            return "**Push failed** — pull --rebase stopped: " + " ".join((r.stderr or r.stdout).split())
        stuck = unfinished(top)  # an autostash that no longer applies still exits 0
        if stuck:
            return f"**Push failed** — after the pull, {stuck}; resolve them and run the close again"
        p = git(top, "push", "-q")
    if p.returncode != 0:
        return "**Push failed:** " + " ".join((p.stderr or p.stdout).split())
    return "Push: ok"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("close")
    c.add_argument("--repo", default=".")
    c.add_argument("--mode", choices=["day", "full", "partial", "checkpoint"], default="day")
    c.add_argument("-m", "--message", required=True)
    c.add_argument("--today", help="YYYY-MM-DD, for tests")
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    return close(args)


if __name__ == "__main__":
    sys.exit(main())
