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
SESSION_FILES_RE = re.compile(r"^\*\*Session files:\*\*\s*`([^`]+)`")


def git(cwd, *args, check=False):
    r = subprocess.run(["git", "-C", str(cwd), *args], capture_output=True, text=True, encoding="utf-8")
    if check and r.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {(r.stderr or r.stdout).strip()}")
    return r


def session_dir(repo):
    """The folder declared on a **Session files:** line (CLAUDE.local.md first), or the repo."""
    for name in ("CLAUDE.local.md", "CLAUDE.md"):
        p = repo / name
        if not p.exists():
            continue
        for line in p.read_text(encoding="utf-8").splitlines():
            m = SESSION_FILES_RE.match(line)
            if m:
                d = Path(m.group(1).strip())
                return d if d.is_dir() else repo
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


def items(body):
    return [l for l in body if ITEM_RE.match(l)]


def norm(line):
    return ITEM_RE.sub("", line).strip()


def migrate(secs):
    """2.x names → 3.0; Debt items join the end of Backlog."""
    secs = [[RENAMES.get(n, n), list(b)] for n, b in secs]
    debt = [s for s in secs if s[0] == "Debt"]
    if debt:
        secs = [s for s in secs if s[0] != "Debt"]
        moved = items(debt[0][1])
        backlog = next((s for s in secs if s[0] == "Backlog"), None)
        if backlog is None:
            backlog = ["Backlog", []]
            secs.append(backlog)
        insert_items(backlog[1], [f"- {norm(l)}" for l in moved])
    return secs


def insert_items(body, new):
    """Append item lines after the last item of a section body (before trailing blanks)."""
    last = max((i for i, l in enumerate(body) if ITEM_RE.match(l)), default=-1)
    if last < 0:
        while body and not body[-1].strip():
            body.pop()
        body.extend(new)
        body.append("")
    else:
        body[last + 1:last + 1] = new


def back_date(line, today):
    """The `back DD/MM` date of a line, the year chosen nearest to today; None if absent."""
    m = BACK_RE.search(line)
    if not m or not m.group(1):
        return None
    day, month = int(m.group(1)), int(m.group(2))
    for year in (today.year, today.year - 1, today.year + 1):
        try:
            d = dt.date(year, month, day)
        except ValueError:
            return None
        if abs((d - today).days) <= 183:
            return d
    return None


def section(secs, name):
    return next((s for s in secs if s[0] == name), None)


def expire(secs, today):
    """Backlog items whose back date passed move to the end of Now while it has room."""
    backlog, now = section(secs, "Backlog"), section(secs, "Now")
    if not backlog or not now:
        return [], []
    moved, kept_due = [], []
    for line in items(backlog[1]):
        d = back_date(line, today)
        if d and d <= today:
            if len(items(now[1])) + len(moved) < CAPS["Now"]:
                moved.append(line)
            else:
                kept_due.append(norm(line))
    if moved:
        backlog[1] = [l for l in backlog[1] if l not in moved]
        start = len(items(now[1]))
        insert_items(now[1], [f"{start + i + 1}. {norm(l)}" for i, l in enumerate(moved)])
    return [norm(l) for l in moved], kept_due


def check(secs, total):
    errors = []
    for name, cap in CAPS.items():
        s = section(secs, name)
        n = len(items(s[1])) if s else 0
        if n > cap:
            errors.append(f"{name} has {n} items, limit {cap}")
    s = section(secs, "Backlog")
    for line in items(s[1]) if s else []:
        if not BACK_RE.search(line):
            errors.append(f"Backlog line without `back DD/MM` or `back when <condition>`: {norm(line)}")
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
    return norm(line).split(" (", 1)[0].strip()


def archived_lines(old_text, secs):
    """Blocked/Backlog lines of the committed STATE that appear nowhere in the new one."""
    if old_text is None:
        return []
    _, old = split_sections(old_text.splitlines())
    present = {key(l) for _, body in secs for l in items(body)}
    gone = []
    for name, body in migrate(old):
        if name in ARCHIVED:
            gone += [f"- {name}: {norm(l)}" for l in items(body) if key(l) not in present]
    return gone


def append_archive(path, today, gone):
    path.parent.mkdir(parents=True, exist_ok=True)
    head = "" if path.exists() else "# Archive — lines that left SESSION_STATE.md\n"
    with path.open("a", encoding="utf-8", newline="\n") as f:
        f.write(f"{head}\n## {today.isoformat()}\n" + "\n".join(gone) + "\n")


def rotate(log, folder, today):
    """Entries from months before today's move to docs/sessions/YYYY-MM.md, in order."""
    if not log.exists():
        return []
    lines = log.read_text(encoding="utf-8").splitlines()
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
    state, log = sdir / "SESSION_STATE.md", sdir / "SESSION_LOG.md"
    if not state.exists():
        print(f"No SESSION_STATE.md in {sdir}.")
        return 1
    top = git(sdir, "rev-parse", "--show-toplevel")
    if top.returncode != 0:
        print(f"{sdir} is not inside a git repository.")
        return 1
    top = Path(top.stdout.strip())
    rel = state.resolve().relative_to(top.resolve()).as_posix()
    old = git(top, "show", f"HEAD:{rel}")
    old_text = old.stdout if old.returncode == 0 else None

    pre, secs = split_sections(state.read_text(encoding="utf-8").splitlines())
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
        gone = archived_lines(old_text, secs)
        if gone:
            arch = sdir / "docs" / "sessions" / "archive.md"
            append_archive(arch, today, gone)
            paths.append(arch)
            out.append(f"Archived: {len(gone)} → {arch.relative_to(sdir).as_posix()}")
        rotated = rotate(log, sdir / "docs" / "sessions", today)
        paths += rotated
        if rotated:
            out.append("Rotated: " + ", ".join(p.name for p in rotated))
    out.append("STATE: " + counts(secs, len(lines)))
    return commit_and_push(top, paths, args, out, only=not day or sdir.resolve() != repo, day=day)


def commit_and_push(top, paths, args, out, only, day):
    existing = [str(p) for p in paths if p.exists()]
    git(top, "add", "--", *existing, check=True)
    commit_args = ["commit", "-q", "-m", args.message] + (["--only", "--", *existing] if only else [])
    c = git(top, *commit_args)
    if c.returncode != 0:
        msg = (c.stdout + c.stderr).strip()
        if "nothing" in msg and ("commit" in msg or "added" in msg):
            out.append("Commit: nothing to commit")
        else:
            print("\n".join(out))
            print(f"**Commit failed:** {msg}")
            return 1
    else:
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
    if git(top, "rev-parse", "--abbrev-ref", "@{upstream}").returncode != 0:
        branch = git(top, "symbolic-ref", "--short", "HEAD").stdout.strip()
        p = git(top, "push", "-u", "origin", branch)
    else:
        r = git(top, "pull", "--rebase", "--autostash", "-q")
        if r.returncode != 0:
            return "**Push failed** — pull --rebase stopped: " + " ".join((r.stderr or r.stdout).split())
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
