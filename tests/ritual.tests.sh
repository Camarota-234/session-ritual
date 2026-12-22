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
echo '- x' >> "$notes/proj/SESSION_STATE.md"
o=$(close "$p" day)
assert_match "$(git -C "$notes" show --name-only --format= HEAD)" 'proj/SESSION_STATE.md' 'session files: committed in their repo'
assert_match "$(git -C "$p" diff --cached --name-only)" '^app\.txt$' 'session files: project repo untouched'

finish
