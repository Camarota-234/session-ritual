---
name: session-end
description: "Closes the session: edits SESSION_STATE.md line by line, writes today's SESSION_LOG.md entry, and runs scripts/ritual.py to check limits, commit and push. Use when the user ends the day (\"we're done\", \"close the day\", \"/session-end\"), the week (\"close the week\", \"--full\"), or only this session while another one keeps going on the same repo (\"close just this one\", \"the other one closes the day\", \"--partial\"). Not for finishing one task (session-checkpoint)."
---

# session-end

Three sizes. **The day is the default**; `--full` runs on request or by date; `--partial` closes
one of two sessions sharing the worktree. Formats and limits: `../../references/files.md`.

## 1. No confirmation

An unambiguous phrase ("finalizamos", "fecha o dia", "close the week", "fecha só essa") closes
right away. Only an ambiguous one ("let's wrap up", with a task open) gets one question, and the
question is just: `End of the task or of the day?`. A task → `session-checkpoint`.

- **Full** when the user asked or the STATE's `last-full-end` is missing or older than 7 days.
- **Partial** only when the user said another session closes the day.

Nothing else is asked: a doubt that needs the user becomes a line in `## Questions`.

## 2. Synthesize

What was done, decisions (not obvious from the code), what is left, what comes next. Today's
`### checkpoint` and `### parallel` sub-blocks enter this synthesis (day and full only).

**Verified apart from written:** each done item carries its evidence (test run, query, screen,
execution id, commit) or, said in full, *not exercised*. Never run the test suite here.

## 3. Edit SESSION_STATE.md, line by line

Use Edit, never a whole-file Write, and **reread the file right before each edit**: another
session may have written it a minute ago. Touch only the lines that change.

**Partial:** only the new items this session created (a `## Now` line at the end, a Backlog line
with `back`, a Question). Nothing is deleted or reordered: the day end does that.

**Day and full:**

- `## WIP`: delete the blocks of tasks finished today; keep the rest without asking. On
  `--full`, also blocks with no commit on their branch for 7 days.
- `## Current state`: add what now works, with its pointer; delete what is no longer true.
- `## To exercise`: each `**Not exercised:**` item becomes a line with its **proof**; a line whose
  proof happened today leaves.
- Pending: a closed item disappears; "leave it for later" goes to `## Backlog` with a reason and a
  `back`; a new item is born in `## Now` or `## Backlog`.
- **Prune without asking:** Backlog or Blocked lines that are obsolete, duplicated, or overdue
  with no request behind them leave. Each one goes to the report as `Backlog −N` with its reason.
  The script archives them.
- `## Questions` answered in this session: delete the line.

The frontmatter and the 2.x names are the script's. A 1.x STATE: migrate it first
(`../../references/adoption.md`). Feature branch: only its `## WIP` block and the LOG
(`branches.md`). Sibling repos: each one touched, script included (`multi-repo.md`).

## 4. The LOG entry

**Partial:** append `### parallel HH:MM — <theme>` to today's entry (create
`## YYYY-MM-DD — <provisional title>` if absent) with `**Done:**` and `**Pending:**`.

**Day and full:** at the top of `SESSION_LOG.md`, today's entry `## YYYY-MM-DD — <short title>`
with `**Summary:**` (required, one sentence: it is what the next start reads), `**Done:**`,
`**Not exercised:**`, `**Decisions:**`, `**Pending:**`, `**Backlog −N:**`. If today's entry
exists, rewrite it **absorbing** its `### checkpoint` and `### parallel` sub-blocks. Never edit
other days' entries.

## 5. Extension (day and full)

If `~/.claude/ritual-extend.md` exists: run `## End` on a day, `## Full end` on `--full`
(`../../references/extension.md`). Missing file or section: nothing happens, nothing is said.

## 6. Script

```
python ../../scripts/ritual.py close --repo <repo> --mode day|full|partial -m "<type>: <one-line summary>"
```

(`python3` where `python` is missing; 3.9+.) On a day end `git add` the session's code first:
the script commits it with the session files, then `pull --rebase --autostash` and push. Partial
commits only the two files. A `Session files:` folder: the script commits its repo, not the project. The commit
message is the whole `-m`, trailers included (a `Co-Authored-By` the harness asks for).

- **Exit 2, over a hard limit:** nothing was written. Cut what the message names (prune, merge
  two lines, move a stale `## Now` item to Backlog with `back`) and run it again.
- **Push failed:** say the error; do not claim the session is closed.

## 7. Report

One message. Day:

```
### 🌙 Day closed · `<hash>` · push ok
**Done** (one per line, with its proof)
**Not exercised:** ...
**Decision:** ... → <where it was recorded>
**Backlog −N** (item: reason, one per line)
**Next:** item 1 of `## Now`
```

Week: title `### 🗓️ Week closed`, plus the script's `STATE:` line. Partial:
`### 💡 Parallel closed · `<hash>` · no push`, with `**LOG:**` and what entered the STATE
(`**Backlog +1:** ... (back DD/MM)`). Script lines (`Backlog → Now`, `Archived`, `Rotated`,
`Migrated`) go in as they came; the extension may add its own (a second repo's hash, a pending
review). Labels in the language of the conversation; omit empty lines.
