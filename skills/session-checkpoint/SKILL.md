---
name: session-checkpoint
description: "End of a task, not of the day: writes a hand-off block to '## WIP' in SESSION_STATE.md and a checkpoint sub-block in today's SESSION_LOG.md entry, then commits without pushing. Use when the user closes a task to start another or hands it to a new session (\"close this one and let's do X\", \"I'll open another session\", \"note what was done\", \"pause here\", \"/session-checkpoint\"). Not for ending the day (that is session-end)."
---

# session-checkpoint

The cheap end: of a task, not of the day. It leaves the next session a 15-line hand-off instead
of a cold start. Formats: `../../references/files.md` ("WIP blocks", "SESSION_LOG.md").

## 1. No confirmation, then synthesize

A phrase about the task runs at once. Only when it could be the day: `End of the task or of the
day?` and stop. Then, since the last checkpoint (or the start), 2 to 5 bullets: done (with
evidence, or "not exercised"), decisions, new pending items.

## 2. The WIP block

In `SESSION_STATE.md`, section `## WIP`, one `###` block for this task. Edit, rereading the file
right before (another session may have written it):

```markdown
### <task title> — branch `<branch>` (since DD/MM)
- Plan: <file>, task N of M.            (pointer: plan, spec, LOG entry — never a copy)
- In flight: <file>, <failing test>, <command that reproduces>.
- Decided in conversation, not yet in code: <...>.
- Next step: <the literal first action of the next session>.
```

**Up to 15 lines.** It **replaces** the block with the same title; creates it if absent; leaves
other blocks alone. Nothing else in the STATE is touched, except pending and `## To exercise`
lines already deleted during the session. On a feature branch, same (`../../references/branches.md`).

## 3. The LOG sub-block

In today's entry of `SESSION_LOG.md`, at its end:

```markdown
### checkpoint HH:MM
- **Done:** ...
- **Pending:** ...
```

No entry today: create `## YYYY-MM-DD — <provisional title>` with only this sub-block.

## 4. Commit

```
python ../../scripts/ritual.py close --repo <repo> --mode checkpoint -m "docs: checkpoint HH:MM — <summary>"
```

It commits only the two files (a `Session files:` folder: its repo), no push, no extension. One
line back: `### ⏸️ Checkpoint · `<hash>` · no push`, then `**Done:**`, `**Not exercised:**` and
`**Next session:**` (the block's next step), in the language of the conversation.
