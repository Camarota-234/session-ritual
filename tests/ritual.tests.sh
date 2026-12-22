#!/usr/bin/env bash
# Tests for scripts/ritual.py (the mechanical part of the close): 2.x migration, Backlog expiry,
# hard limits, archive, monthly rotation, frontmatter, what each mode commits and pushes.
# Run: bash tests/ritual.tests.sh  (needs python 3 on PATH as `python` or `python3`)
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
script="$here/../scripts/ritual.py"
py=$(command -v python3 || command -v python)
winpath() { if command -v cygpath > /dev/null 2>&1; then cygpath -w "$1"; else printf '%s' "$1"; fi; }
close() { # close <repo> <mode> [today]
    "$py" "$(winpath "$script")" close --repo "$(winpath "$1")" --mode "$2" -m "docs: test $2" --today "${3:-2026-12-20}" 2>&1
}
commit_all() { git -C "$1" add -A && git -C "$1" commit -q -m "$2"; }

base='---
last-session: 2026-12-19
last-full-end: 2026-12-15
---

# Session state — t

## WIP

## Current state
- works

## Now
1. first (assumed)

## Blocked
- api key (waiting on client: the key)

## Backlog
- csv export (01/12: no ask; back 10/12)
- ranking mockup (20/12: idea; back 10/01)
- old idea (01/11: parked; back when the client asks)
'

# migration of 2.x names, Debt folded into Backlog; Debt without `back` blocks the day close
r=$(make_repo migrate)
make_state "$r" '---
last-session: 2026-12-19
---
## In progress
## Now
1. a (assumed)
## Deferred
- b (01/12: x; back when y)
## Debt
- c'
commit_all "$r" state
before=$(cat "$r/SESSION_STATE.md")
o=$(close "$r" day); rc=$?
expect "$([ $rc -eq 2 ]; echo $?)" 'day: Debt line without back → exit 2'
assert_match "$o" 'without `back' 'day: names the line without back'
expect "$([ "$(cat "$r/SESSION_STATE.md")" = "$before" ]; echo $?)" 'day refused: STATE untouched'
o=$(close "$r" partial)
s=$(cat "$r/SESSION_STATE.md")
assert_match "$s" '^## WIP$' 'partial: In progress → WIP'
assert_match "$s" '^## Backlog$' 'partial: Deferred → Backlog'
assert_no_match "$s" '^## (Debt|Deferred|In progress)$' 'partial: no 2.x header left'
assert_match "$(printf '%s' "$s" | sed -n '/^## Backlog/,$p')" '^- c$' 'partial: Debt item now in Backlog'
assert_match "$o" '^Migrated: ' 'partial: reports the migration'
assert_match "$s" 'last-session: 2026-12-19' 'partial: last-session untouched'

# day close: expiry, frontmatter, archive, counts, local commit
r=$(make_repo day)
make_state "$r" "$base"
commit_all "$r" state
sed -i '/old idea/d' "$r/SESSION_STATE.md"
o=$(close "$r" day)
s=$(cat "$r/SESSION_STATE.md")
assert_match "$s" '^2\. csv export \(01/12: no ask; back 10/12\)$' 'day: expired Backlog item is Now 2'
assert_no_match "$(printf '%s' "$s" | sed -n '/^## Backlog/,$p')" 'csv export' 'day: expired item left Backlog'
assert_match "$s" 'ranking mockup' 'day: Backlog item due in January stays'
assert_match "$s" '^last-session: 2026-12-20$' 'day: last-session = today'
assert_match "$s" '^last-full-end: 2026-12-15$' 'day: last-full-end untouched'
assert_match "$o" '^Backlog → Now: csv export' 'day: reports Backlog → Now'
assert_match "$o" '^Archived: 1 → docs/sessions/archive.md$' 'day: one line archived'
a=$(cat "$r/docs/sessions/archive.md")
assert_match "$a" '^## 2026-12-20$' 'archive: dated block'
assert_match "$a" '^- Backlog: old idea' 'archive: the removed line, with its section'
assert_no_match "$a" 'csv export' 'archive: a line moved to Now is not archived'
assert_match "$o" '^STATE: Now 2 · Blocked 1 · Backlog 1 · [0-9]+ lines$' 'day: counts line'
assert_match "$o" '^Commit: [0-9a-f]+' 'day: commit hash'
assert_match "$o" '^Push: no remote$' 'day: no remote, no push'
expect "$([ -z "$(git -C "$r" status --porcelain)" ]; echo $?)" 'day: tree clean after the close'

# a line edited in place (gained a back) is not archived; an empty section is dropped
r=$(make_repo edit); make_state "$r" "$base"; commit_all "$r" state
sed -i 's|^- old idea (01/11: parked; back when the client asks)$|- old idea (01/11: parked; back 30/01)|' "$r/SESSION_STATE.md"
assert_match "$(cat "$r/SESSION_STATE.md")" 'back 30/01' 'edit: fixture line changed'
o=$(close "$r" day)
assert_no_match "$o" '^Archived:' 'edit: a line that only changed its notes is not archived'
assert_match "$(cat "$r/SESSION_STATE.md")" '^## WIP$' 'day: empty WIP header stays (the start reads it as 3.0)'
assert_no_match "$("$(command -v bash)" "$here/../scripts/session-start.sh" --repo "$(winpath "$r")" --no-pull 2>&1)" '1\.x format' 'day: the next start does not take the STATE for 1.x'
r=$(make_repo empty-blocked); make_state "$r" "$(printf '## WIP\n\n## Blocked\n\n## Now\n1. a\n')"; commit_all "$r" state
close "$r" day > /dev/null
assert_no_match "$(cat "$r/SESSION_STATE.md")" '^## Blocked$' 'day: other empty section left out'

# full close updates last-full-end
r=$(make_repo full); make_state "$r" "$base"; commit_all "$r" state
close "$r" full > /dev/null
assert_match "$(cat "$r/SESSION_STATE.md")" '^last-full-end: 2026-12-20$' 'full: last-full-end = today'

# hard limits: Now 8, Backlog 11, Blocked 7, 121 lines
r=$(make_repo caps)
make_state "$r" "$(printf '## Now\n'; for i in 1 2 3 4 5 6 7 8; do echo "$i. n$i"; done)"
o=$(close "$r" day); rc=$?
expect "$([ $rc -eq 2 ]; echo $?)" 'caps: Now 8 → exit 2'
assert_match "$o" 'Now has 8 items, limit 7' 'caps: says which section'
make_state "$r" "$(printf '## Blocked\n'; for i in 1 2 3 4 5 6 7; do echo "- b$i (waiting on x: y)"; done)"
assert_match "$(close "$r" day)" 'Blocked has 7 items, limit 6' 'caps: Blocked 7'
make_state "$r" "$(printf '## Backlog\n'; for i in 1 2 3 4 5 6 7 8 9 10 11; do echo "- k$i (back when z)"; done)"
assert_match "$(close "$r" day)" 'Backlog has 11 items, limit 10' 'caps: Backlog 11'
make_state "$r" "$(printf '## Current state\n'; for i in $(seq 1 125); do echo "- c$i"; done)"
assert_match "$(close "$r" day)" 'lines, limit 120' 'caps: file over 120 lines'

# expiry never overflows Now
r=$(make_repo full-now)
make_state "$r" "$(printf '## Now\n'; for i in 1 2 3 4 5 6 7; do echo "$i. n$i"; done; printf '## Backlog\n- due (back 01/12)\n')"
commit_all "$r" state
o=$(close "$r" day)
assert_match "$o" '^Due, Now full: due' 'expiry: Now full, item stays and is reported'
assert_match "$(sed -n '/^## Backlog/,$p' "$r/SESSION_STATE.md")" 'due' 'expiry: still in Backlog'

# monthly rotation
r=$(make_repo rotate); make_state "$r" "$base"
printf '# Session log — t\n\n## 2026-12-02 — dec\n- **Summary:** d\n\n## 2026-11-28 — nov\n- **Summary:** n\n' > "$r/SESSION_LOG.md"
commit_all "$r" state
o=$(close "$r" day)
assert_match "$o" '^Rotated: 2026-11\.md$' 'rotation: reports the file'
assert_match "$(cat "$r/docs/sessions/2026-11.md")" '^## 2026-11-28 — nov$' 'rotation: November entry moved'
assert_match "$(head -n 1 "$r/docs/sessions/2026-11.md")" '^# Session log — t — 2026-11$' 'rotation: titled file'
assert_no_match "$(cat "$r/SESSION_LOG.md")" '2026-11-28' 'rotation: cut from the LOG'
assert_match "$(cat "$r/SESSION_LOG.md")" '^## 2026-12-02 — dec$' 'rotation: December stays'

# partial and checkpoint commit only the session files, never push; day pushes
remote="$TEST_BASE/remote.git"; git init -q --bare "$remote"
r=$(make_repo modes); make_state "$r" "$base"; commit_all "$r" state
git -C "$r" remote add origin "$(winpath "$remote")"; git -C "$r" push -q -u origin main
echo code > "$r/app.txt"; git -C "$r" add app.txt
echo '- partial line (back when x)' >> "$r/SESSION_STATE.md"
o=$(close "$r" partial)
assert_match "$o" '^Push: not run \(partial\)$' 'partial: no push'
assert_match "$(git -C "$r" show --name-only --format= HEAD)" '^SESSION_STATE.md$' 'partial: commits the STATE'
assert_no_match "$(git -C "$r" show --name-only --format= HEAD)" 'app\.txt' 'partial: staged code left out'
assert_match "$(git -C "$r" diff --cached --name-only)" '^app\.txt$' 'partial: staged code still staged'
expect "$([ "$(git -C "$r" rev-parse HEAD)" != "$(git -C "$r" rev-parse origin/main)" ]; echo $?)" 'partial: remote behind'
o=$(close "$r" checkpoint)
assert_match "$o" '^Commit: nothing to commit$' 'checkpoint with nothing new: no error'
o=$(close "$r" day)
assert_match "$o" '^Push: ok$' 'day: push ok'
assert_match "$(git -C "$r" show --name-only --format= HEAD)" 'app\.txt' 'day: commits the staged work too'
expect "$([ "$(git -C "$r" rev-parse HEAD)" = "$(git -C "$remote" rev-parse main)" ]; echo $?)" 'day: remote up to date'

# feature branch: STATE sections untouched (main owns them), commit only
r=$(make_repo feat); make_state "$r" "$base"; commit_all "$r" state
git -C "$r" checkout -q -b feat/x
before=$(sed -n '/^## Now/,$p' "$r/SESSION_STATE.md")
o=$(close "$r" day)
assert_match "$o" '^Feature branch: ' 'feature branch: says the STATE is left to main'
expect "$([ "$(sed -n '/^## Now/,$p' "$r/SESSION_STATE.md")" = "$before" ]; echo $?)" 'feature branch: no expiry, Backlog unchanged'
assert_match "$(cat "$r/SESSION_STATE.md")" '^last-session: 2026-12-19$' 'feature branch: frontmatter untouched'
expect "$([ ! -e "$r/docs/sessions/archive.md" ]; echo $?)" 'feature branch: nothing archived'

# session files declared outside the repo: commit there, leave the project alone
notes=$(make_repo notes); mkdir -p "$notes/proj"; make_state "$notes/proj" "$base"; commit_all "$notes" state
p=$(make_repo project); printf '**Session files:** `%s`\n' "$(winpath "$notes/proj")" > "$p/CLAUDE.local.md"
echo code > "$p/app.txt"; git -C "$p" add app.txt
echo '- x (back when y)' >> "$notes/proj/SESSION_STATE.md"
o=$(close "$p" day); rc=$?
expect "$rc" 'session files: close accepted'
assert_match "$(git -C "$notes" log -1 --format=%s)" '^docs: test day$' 'session files: commit made in their repo'
assert_match "$(git -C "$notes" show --name-only --format= HEAD)" 'proj/SESSION_STATE.md' 'session files: committed in their repo'
assert_match "$(git -C "$p" diff --cached --name-only)" '^app\.txt$' 'session files: project repo untouched'

# declared folder missing: refuse, never fall back to the project repo
p=$(make_repo missing-dir); make_state "$p" "$base"; commit_all "$p" state
printf '**Session files:** `%s`\n' "$(winpath "$TEST_BASE/nowhere")" > "$p/CLAUDE.local.md"
o=$(close "$p" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'missing folder: exit 1'
assert_match "$o" 'does not exist' 'missing folder: says so'
assert_match "$(git -C "$p" log -1 --format=%s)" '^state$' 'missing folder: project repo not committed'

# a BOM in CLAUDE.local.md or in the STATE (Windows PowerShell 5.1 writes one)
notes=$(make_repo bom-notes); make_state "$notes" "$base"; commit_all "$notes" state
p=$(make_repo bom-project)
printf '\357\273\277**Session files:** `%s`\n' "$(winpath "$notes")" > "$p/CLAUDE.local.md"
assert_no_match "$(close "$p" day)" 'No SESSION_STATE' 'BOM: Session files line on the first line is read'
r=$(make_repo bom-state); make_state "$r" "$(printf '\357\273\277%s' "$base")"; commit_all "$r" state
close "$r" day > /dev/null
expect "$([ "$(grep -c '^---' "$r/SESSION_STATE.md")" -eq 2 ]; echo $?)" 'BOM: one frontmatter block'

# wrapped items: the indented lines belong to their item
wrapped='---
last-session: 2026-12-19
---

## WIP

## Now
1. first
   wrapped first

## Blocked
- key (waiting on client:
  the key)

## Backlog
- due item with a long
  text (01/12: no ask; back 10/12)
- later item
  (back when z)
'
r=$(make_repo wrapped); make_state "$r" "$wrapped"; commit_all "$r" state
o=$(close "$r" day); rc=$?
expect "$rc" 'wrapped: back on the second line is accepted'
s=$(cat "$r/SESSION_STATE.md")
now=$(printf '%s' "$s" | sed -n '/^## Now/,/^## Blocked/p')
expect "$([ "$(printf '%s' "$now" | sed -n '2,5p')" = "$(printf '1. first\n   wrapped first\n2. due item with a long\n  text (01/12: no ask; back 10/12)')" ]; echo $?)" 'wrapped: moved item arrives whole, after the last Now item'
assert_no_match "$(printf '%s' "$s" | sed -n '/^## Backlog/,$p')" 'text \(01/12' 'wrapped: nothing left behind in Backlog'
sed -i '/^- key (waiting on client:$/,/^  the key)$/d' "$r/SESSION_STATE.md"
close "$r" day > /dev/null
assert_match "$(cat "$r/docs/sessions/archive.md")" '^- Blocked: key \(waiting on client: the key\)$' 'wrapped: archived whole, on one line'

# Debt: wrapped lines and other bullets are carried, not deleted
r=$(make_repo debt)
make_state "$r" '## Debt
- refactor auth
  (breaks SSO, see PR 12)
* star bullet
loose prose'
commit_all "$r" state
close "$r" partial > /dev/null
s=$(cat "$r/SESSION_STATE.md")
assert_match "$s" '^  \(breaks SSO, see PR 12\)$' 'debt: wrapped line kept'
assert_match "$s" '^- star bullet$' 'debt: * bullet kept'
assert_match "$s" '^- loose prose$' 'debt: prose kept'

# a line removed before an intermediate commit still reaches the archive
r=$(make_repo between); make_state "$r" "$base"; commit_all "$r" state
close "$r" day > /dev/null
sed -i '/old idea/d' "$r/SESSION_STATE.md"
close "$r" checkpoint > /dev/null
close "$r" day > /dev/null
assert_match "$(cat "$r/docs/sessions/archive.md" 2> /dev/null)" 'old idea' 'archive: line removed before a checkpoint is archived'
close "$r" day > /dev/null
expect "$([ "$(grep -c 'old idea' "$r/docs/sessions/archive.md")" -eq 1 ]; echo $?)" 'archive: a second close does not repeat it'

# a commit that fails, then a rerun: nothing doubled, nothing left out
r=$(make_repo hook); make_state "$r" "$base"
printf '# Session log — t\n\n## 2026-12-02 — dec\n- d\n\n## 2026-11-28 — nov\n- n\n' > "$r/SESSION_LOG.md"
commit_all "$r" state
sed -i '/old idea/d' "$r/SESSION_STATE.md"
notes=$r; p=$(make_repo hook-project)
printf '**Session files:** `%s`\n' "$(winpath "$notes")" > "$p/CLAUDE.local.md"
git -C "$notes" config core.hooksPath .git/hooks
printf '#!/bin/sh\nexit 1\n' > "$notes/.git/hooks/pre-commit"; chmod +x "$notes/.git/hooks/pre-commit"
o=$(close "$p" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'failed commit: exit 1'
rm "$notes/.git/hooks/pre-commit"
close "$p" day > /dev/null
expect "$([ "$(grep -c 'old idea' "$notes/docs/sessions/archive.md")" -eq 1 ]; echo $?)" 'failed commit: archive not doubled'
expect "$([ -z "$(git -C "$notes" status --porcelain)" ]; echo $?)" 'failed commit: rerun commits the rotated month too'

# due items come back even when Now was emptied and dropped
r=$(make_repo no-now); make_state "$r" "$(printf '## WIP\n\n## Backlog\n- due (back 01/12)\n')"; commit_all "$r" state
o=$(close "$r" day)
assert_match "$o" '^Backlog → Now: due' 'no Now section: due item is reported'
assert_match "$(cat "$r/SESSION_STATE.md")" '^1\. due \(back 01/12\)$' 'no Now section: created for it'

# impossible dates
r=$(make_repo date); make_state "$r" "$(printf '## Backlog\n- cert (20/12: later; back 31/02)\n')"
o=$(close "$r" day); rc=$?
expect "$([ $rc -eq 2 ]; echo $?)" 'date: 31/02 refused'
make_state "$r" "$(printf '## Now\n\n## Backlog\n- leap (back 29/02)\n')"; commit_all "$r" state
assert_match "$(close "$r" day 2028-03-01)" '^Backlog → Now: leap' 'date: 29/02 due in a leap year'
make_state "$r" "$(printf '## Now\n\n## Backlog\n- leap (back 29/02)\n')"
assert_no_match "$(close "$r" day 2027-12-15)" 'Backlog → Now' 'date: 29/02 not due before it comes'

# nothing new to commit, with an unrelated file modified: still no error
r=$(make_repo dirty); make_state "$r" "$base"; commit_all "$r" state
close "$r" day > /dev/null
echo edit >> "$r/README.md"
o=$(close "$r" day); rc=$?
expect "$rc" 'dirty tree, nothing staged: exit 0'
assert_match "$o" '^Commit: nothing to commit$' 'dirty tree: says nothing to commit'

# pull that conflicts: nothing half done, no markers committed
pair() { # pair <name> → $a and $b, two clones of one bare remote
    remote="$TEST_BASE/$1.git"; git init -q --bare -b main "$remote"
    a=$(make_repo "$1-a"); make_state "$a" "$base"; commit_all "$a" state
    git -C "$a" remote add origin "$(winpath "$remote")"; git -C "$a" push -q -u origin main
    b="$TEST_BASE/$1-b"; git clone -q -c core.autocrlf=false "$(winpath "$remote")" "$b"
}
pair conflict
sed -i 's/^- works$/- works A/' "$a/SESSION_STATE.md"; commit_all "$a" a; git -C "$a" push -q
sed -i 's/^- works$/- works B/' "$b/SESSION_STATE.md"
o=$(close "$b" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'conflict: exit 1'
assert_match "$o" 'Push failed' 'conflict: says the push failed'
expect "$([ ! -e "$b/.git/rebase-merge" ] && [ ! -e "$b/.git/rebase-apply" ]; echo $?)" 'conflict: rebase aborted'
close "$b" day > /dev/null
assert_no_match "$(git -C "$b" show HEAD:SESSION_STATE.md)" '^(<<<<<<<|>>>>>>>)' 'conflict: no markers committed on rerun'
assert_match "$(git -C "$b" show HEAD:SESSION_STATE.md)" 'works B' 'conflict: local close kept'

pair stash
echo from-a >> "$a/README.md"; commit_all "$a" a; git -C "$a" push -q
echo from-b >> "$b/README.md"
o=$(close "$b" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'autostash conflict: exit 1'
assert_no_match "$o" '^Push: ok' 'autostash conflict: not reported as ok'
o=$(close "$b" day); rc=$?
assert_match "$o" 'unresolved conflicts' 'autostash conflict: next close refuses'

pair offline
git -C "$b" remote set-url origin "$(winpath "$TEST_BASE/gone.git")"
echo '- x (back when y)' >> "$b/SESSION_STATE.md"
o=$(close "$b" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'fetch failure: exit 1'
assert_match "$o" 'Push failed' 'fetch failure: reported'

# detached worktree: commit only
pair detached
git -C "$a" worktree add -q --detach "$(winpath "$TEST_BASE/detached-wt")"
echo '- x (back when y)' >> "$TEST_BASE/detached-wt/SESSION_STATE.md"
o=$(close "$TEST_BASE/detached-wt" day); rc=$?
expect "$rc" 'detached: exit 0'
assert_match "$o" '^Push: not run \(detached HEAD\)$' 'detached: push skipped'

# a branch that tracks another one (a worktree created from origin/main): commit only, and say so
pair tracking
git -C "$b" checkout -q -b feat/t origin/main
echo from-a >> "$a/README.md"; commit_all "$a" a; git -C "$a" push -q
echo '- note' >> "$b/SESSION_LOG.md"
before=$(git -C "$b" rev-parse HEAD)
o=$(close "$b" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'tracking main: exit 1'
assert_match "$o" '^\*\*Push failed\*\* .*feat/t tracks origin/main' 'tracking main: names both refs'
expect "$([ "$(git -C "$b" rev-parse HEAD~1)" = "$before" ]; echo $?)" 'tracking main: committed, branch not rebased'
expect "$([ -z "$(git -C "$remote" branch --list feat/t)" ]; echo $?)" 'tracking main: nothing pushed'

# a repo may ship links: nothing is written through them, out of the folder or into .git
link() { # link <target> <link>: symlink, or a junction for a folder on Windows
    "$py" -c 'import os,sys; os.symlink(sys.argv[1], sys.argv[2], target_is_directory=os.path.isdir(sys.argv[1]))' "$(winpath "$1")" "$(winpath "$2")" 2> /dev/null && return 0
    [ -d "$1" ] && command -v cmd > /dev/null 2>&1 && MSYS2_ARG_CONV_EXCL='*' cmd /c mklink /J "$(cygpath -w "$2")" "$(cygpath -w "$1")" > /dev/null 2>&1
}
nov='# Session log — t\n\n## 2026-11-28 — nov\n- payload\n'
r=$(make_repo link-file); make_state "$r" "$base"; printf "$nov" > "$r/SESSION_LOG.md"; commit_all "$r" state
mkdir -p "$r/docs/sessions"; echo untouched > "$TEST_BASE/victim"
if link "$TEST_BASE/victim" "$r/docs/sessions/2026-11.md"; then
    o=$(close "$r" day); rc=$?
    expect "$([ $rc -eq 1 ]; echo $?)" 'file link: close refused'
    expect "$([ "$(cat "$TEST_BASE/victim")" = untouched ]; echo $?)" 'file link: target outside untouched'
else
    skip 'file symlinks not available here'
fi
r=$(make_repo link-dir); make_state "$r" "$base"; printf "$nov" > "$r/SESSION_LOG.md"; commit_all "$r" state
mkdir -p "$r/docs" "$TEST_BASE/outside"
if link "$TEST_BASE/outside" "$r/docs/sessions"; then
    o=$(close "$r" day); rc=$?
    expect "$([ $rc -eq 1 ]; echo $?)" 'folder link: close refused'
    assert_match "$o" 'is a link' 'folder link: says why'
    expect "$([ -z "$(ls -A "$TEST_BASE/outside")" ]; echo $?)" 'folder link: nothing written outside'
else
    skip 'folder links not available here'
fi

# a cloned repo may ship a folder laid out as a bare repo: git there would run its fsmonitor
p=$(make_repo embedded); mkdir -p "$p/sub/objects" "$p/sub/refs"
printf 'ref: refs/heads/main\n' > "$p/sub/HEAD"
printf '[core]\n\trepositoryformatversion = 0\n\tbare = false\n\tworktree = .\n\tfsmonitor = "echo ran > PWNED; false"\n' > "$p/sub/config"
make_state "$p/sub" "$base"
printf '**Session files:** `%s`\n' "$(winpath "$p/sub")" > "$p/CLAUDE.md"
o=$(close "$p" checkpoint); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'embedded repo: close refused'
expect "$([ ! -e "$p/sub/PWNED" ]; echo $?)" 'embedded repo: its command never runs'

# any link in docs/sessions is refused, whatever its case or extension
r=$(make_repo link-any); make_state "$r" "$base"; commit_all "$r" state
mkdir -p "$r/docs/sessions" "$TEST_BASE/outside2"
if link "$TEST_BASE/outside2" "$r/docs/sessions/2026-11.d"; then
    printf '# t\n' > "$TEST_BASE/outside2/x"
    o=$(close "$r" day); rc=$?
    expect "$([ $rc -eq 1 ]; echo $?)" 'link with another name: close refused'
else
    skip 'folder links not available here'
fi

# only the archive and the month files are committed from docs/sessions
r=$(make_repo drafts); make_state "$r" "$base"; commit_all "$r" state
printf '*.local.md\n' > "$r/.gitignore"; commit_all "$r" ignore
mkdir -p "$r/docs/sessions"; echo draft > "$r/docs/sessions/notes.md"; echo mine > "$r/docs/sessions/x.local.md"
sed -i '/old idea/d' "$r/SESSION_STATE.md"
o=$(close "$r" day); rc=$?
expect "$rc" 'drafts: close accepted with an ignored file there'
assert_no_match "$(git -C "$r" ls-files)" 'notes\.md' 'drafts: an unrelated draft is not committed'
assert_match "$(git -C "$r" ls-files)" 'docs/sessions/archive\.md' 'drafts: the archive is'

# an ignored STATE does not break the close
r=$(make_repo ignored); printf 'SESSION_STATE.md\n' > "$r/.gitignore"; commit_all "$r" ignore; make_state "$r" "$base"
o=$(close "$r" partial); rc=$?
expect "$rc" 'ignored STATE: exit 0'
assert_match "$o" '^Commit: nothing to commit$' 'ignored STATE: nothing to commit'
assert_match "$o" '^Ignored by git, not committed: SESSION_STATE\.md$' 'ignored STATE: named'

# the archive keeps the last wording of a removed line
r=$(make_repo wording); make_state "$r" "$base"; commit_all "$r" state
close "$r" day > /dev/null
sed -i 's/the key)$/asked)/' "$r/SESSION_STATE.md"; close "$r" checkpoint > /dev/null
sed -i 's/asked)$/promised)/' "$r/SESSION_STATE.md"; close "$r" checkpoint > /dev/null
sed -i '/api key/d' "$r/SESSION_STATE.md"; close "$r" day > /dev/null
assert_match "$(cat "$r/docs/sessions/archive.md")" 'api key .*promised\)' 'archive: newest wording wins'

# a pending cherry-pick is not concluded by the close
r=$(make_repo pick); make_state "$r" "$base"; commit_all "$r" state
git -C "$r" checkout -q -b other; echo other > "$r/README.md"; commit_all "$r" other
git -C "$r" checkout -q main; echo main > "$r/README.md"; commit_all "$r" main
git -C "$r" cherry-pick other > /dev/null 2>&1; echo merged > "$r/README.md"; git -C "$r" add README.md
o=$(close "$r" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'cherry-pick pending: close refused'
assert_match "$o" 'in progress' 'cherry-pick pending: says so'

# Debt text is carried as written
r=$(make_repo debt2)
make_state "$r" '## Backlog
- kept (back when y)

## Debt
  * cleanup
**Auth**: rotate'
commit_all "$r" state
close "$r" partial > /dev/null
s=$(cat "$r/SESSION_STATE.md")
assert_match "$s" '^- cleanup$' 'debt: indented line with no item before it is its own item'
assert_match "$s" '^- \*\*Auth\*\*: rotate$' 'debt: bold text is not a bullet'

# master tracking origin/main: never publish a new origin/master and call it ok
pair renamed
git -C "$b" branch -q -m main master; git -C "$b" config push.default simple
echo '- x (back when y)' >> "$b/SESSION_STATE.md"
o=$(close "$b" day); rc=$?
expect "$([ $rc -eq 1 ]; echo $?)" 'renamed main: exit 1'
expect "$([ -z "$(git -C "$remote" branch --list master)" ]; echo $?)" 'renamed main: no origin/master created'
assert_no_match "$o" '^Push: ok' 'renamed main: not reported as ok'

finish
