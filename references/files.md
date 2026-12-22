# Files

The single source for the format of the two files the ritual writes. The three skills cite
this file; they do not repeat it. Section headers and bullet labels below are **fixed** (the
scripts and the limits depend on them); the text inside each line is free, in any language.

## Where the files live

By default `SESSION_STATE.md` and `SESSION_LOG.md` sit at the repo root. A repo that cannot hold
them (shared with a team that should not see a personal ritual) declares the folder on one line
of its `CLAUDE.local.md` (untracked) or `CLAUDE.md`, `CLAUDE.local.md` first:

```markdown
**Session files:** `C:\vault\avex\my-project` — personal, outside the repo.
```

- The start script reads the STATE there and prints `- Session files: <folder> (declared in
  <file>)`; the hook fires for such repos too. A folder that does not exist is reported: the close
  refuses, and nothing is written in the repo instead.
- The skills read and write the two files in that folder and **never create them in the repo**.
  The monthly rotation and the archive happen there too.
- **Git:** `ritual.py close` commits the two files in the repo that contains that folder, and
  pushes it on a day end. It does **not** commit or push the project repo: its own rules decide
  (shared `main`, PR flow).
- The feature-branch rule (`branches.md`) does not apply: the branch is the project's, the files
  are not.

## SESSION_STATE.md

A photo of now. Never a diary. The skills edit it **line by line** (the Edit tool, rereading the
file right before each edit: two sessions may share the worktree); they never rewrite it whole.
`scripts/ritual.py close` does the mechanical part (dates, limits, Backlog expiry, archive,
rotation, git).

```markdown
---
last-session: 2026-12-20
last-full-end: 2026-12-15
---

# Session state — <project>

**Scope:** <what this repo covers>.
**Sibling repos:** `<path>` — <what it covers>.   (only if any; the path between backticks)

## WIP

### <task title> — branch `<branch>` (since DD/MM)
- Plan: `docs/superpowers/plans/<file>.md`, task 7 of 18.
- In flight: `src/x.ts` with the RED test for ordering; `npm test -- x` reproduces.
- Decided in conversation, not yet in code: pinning is per user, not per company.
- Next step: make the test pass; then task 8 (needs the go-ahead: touches `assignments`).

## Questions
- <a doubt the end could not settle alone> (DD/MM)

## Current state
- <what works, with the pointer to its evidence: execution id, commit, query>

## To exercise
- <what was delivered and never ran> — **proof:** <what you see when it runs> (since DD/MM)

## Now
1. <what to do next, in order — position is the priority> [2h] (measured 20/10)
2. <...>

## Blocked
- <what is waiting> (waiting on <who>: <the condition that unblocks it>) (measured 18/12)

## Backlog
- <what was skipped on purpose> (DD/MM: <reason>; back DD/MM)
- <...> (DD/MM: <reason>; back when <verifiable condition>)
```

Date in the frontmatter, never "today" in the body: write "delivered on 24/08", not "delivered
today". An event scheduled is not an event that happened: "the meeting is on 27/08" goes to
`## Now`, never to `## Current state`. An empty section is left out of the file,
except `## WIP`: the start reads its header to tell this format from 1.x.

## Limits

The STATE is read whole at every start. Over a **hard** limit the script refuses the day close
(exit 2, nothing written); the skill cuts and runs it again. The rest are targets: over one, say
so in one line and move on.

| Section | Limit |
|---|---|
| header (frontmatter, title, Scope, Sibling repos) | target: 10 lines |
| `## WIP` | target: 15 lines per `###` block |
| `## Questions` | target: 5 lines |
| `## Current state` | target: 12 bullets, each up to 2 lines |
| `## To exercise` | target: 6 items, each up to 2 lines (the item and its proof) |
| `## Now` | **hard: 7 items** |
| `## Blocked` | **hard: 6 items**, 1 line each |
| `## Backlog` | **hard: 10 items**, 1 line each, every one with `back` |
| **whole file** | **hard: 120 lines** (what is cut is already in the LOG or the archive) |

## Diet rules

- **A rule that never changes does not live here.** A permanent project rule ("never call X
  directly") belongs in the repo's `CLAUDE.md`. Moving one there is the only time the ritual
  touches `CLAUDE.md`, and the end report says so.
- **A closed item disappears.** No `~~strikethrough~~`, no "RESOLVED on DD/MM": the history is
  in the LOG. When work during the session closes an item, delete its line right then, in a
  one-line edit, with no commit of its own.
- **Evidence becomes a pointer.** "Proven in execution 9924, commit `ad35279`", not the story
  of the execution. The story lives in the LOG.
- **A bullet that needs more than 2 lines becomes a pointer** to the LOG entry that has it.

## Pending items

Three sections, by what to do with the item, not by what kind of item it is:

| Section | What goes in | Who reads it |
|---|---|---|
| `## Now` | what to do next, **ordered**, up to 7 | the briefing, whole |
| `## Blocked` | `(waiting on <who>: <condition>)` | the briefing only says which ones changed |
| `## Backlog` | skipped on purpose, with when it comes back | nobody, until it comes back |

Priority is the **position in `## Now`**. There is no priority label.

A line: `- <what is left, with the pointer to resume> [2h] (measured 20/10)`.

- `[2h]`, `[day]`, `[week]`: effort estimate, **only in `## Now`**, optional.
- `(measured DD/MM)` / `(assumed)`: how the item was established, **at the end of the line**, in
  `## Now` and `## Blocked`. An assumed item enters the briefing as a hypothesis, never as a
  fact: "the STATE says X is broken, not measured". If it will define the day's work, confirming
  it is step one.
- `back DD/MM` or `back when <condition>`: **required on every Backlog line**, after the date and
  the reason it was parked: `(20/12: no client ask; back 10/01)`. The script refuses the close
  without it. The condition is something a session can check ("back when the client sends the
  key"), never "someday".

Moves:

- **Close:** the line disappears at once (see Diet rules).
- **Park:** "leave this for later" moves the item from `## Now` to `## Backlog` with a reason and
  a `back`. With no date said, the skill picks one two weeks out and reports it.
- **Come back:** on the day close, the script moves Backlog lines whose `back DD/MM` passed to the
  end of `## Now`, while it has room, and reports `Backlog → Now`. A `back when` line comes back
  when a session sees its condition met.
- **Unblock:** a blocked item whose condition was met goes back to `## Now`, at the position the
  user says; with no answer, last.
- **Arise:** a new item is born in `## Now` (if it will be done) or `## Backlog` (if not).
- **Prune, without asking:** an obsolete, duplicated, or long-overdue item with no request behind
  it leaves; the end report lists `Backlog −N` with the reason for each. The script appends every
  Blocked/Backlog line that left the STATE since the last day close to `docs/sessions/archive.md`.
  It refuses to write through a link.

## Questions

A doubt the end cannot settle alone (which of two readings, keep or drop) is not asked in the
middle of the close: it becomes a line here, `- <the question> (DD/MM)`. The start shows them;
the answer deletes the line and is applied. Up to 5.

## To exercise

Delivered is not proven, and what never ran drops out of sight: in the LOG it is buried in old
entries, in `## Current state` it blends with what works. This section keeps it visible until
someone sees it run.

- **The proof is written with the item, and it is an observation, not a task:** "the briefing
  comes out with no stop and no vault block", "the execution writes the row in `orders`" — not
  "test the briefing". If no proof can be written, it is not an item to exercise: it is an
  `(assumed)` item in `## Now` or a Backlog line.
- **It is not a work queue.** An item enters `## Now` only if someone decides that proving it is
  the day's work; normally it is proven in passing, by a focus that touches it.
- **Who writes it:** `session-end`. Each `**Not exercised:**` item of the day's LOG entry becomes
  a line here, with its proof.
- **It leaves when the proof happens:** delete the line right then; the evidence goes to
  `## Current state` as a pointer. A proof that failed also removes the line: it becomes a
  measured item in `## Now`, with what was seen.

## WIP blocks

The hand-off between two sessions. One `###` per task in flight, first section after the header.

- **Pointer, not copy.** The plan, the spec, the LOG entry and the commit already exist; the
  block says where you stopped inside them and the literal next step. **Up to 15 lines.** A block
  that wants to grow is a plan missing or a task that should have ended.
- **Who writes it:** `session-checkpoint`. It replaces the block with the same title; creates it
  if absent. Several blocks coexist (parallel sessions on the same repo).
- **Who consumes it:** `session-start` with a declared focus reads `## WIP` **before anything
  else**. A block whose title matches the focus **is** the briefing; the session deletes the
  block when it takes the task over (a one-line edit, no commit of its own).
- **Who cleans it:** the day end deletes the blocks of tasks finished that day and keeps the
  rest. `--full` deletes blocks with no commit on their branch for 7 days and says so.

It is not the app's fork or hand-off, which carry the whole conversation. A block carries 15 lines.

## SESSION_LOG.md

Append-only, newest entry on top. What happened in each session.

```markdown
# Session log — <project>

## 2026-12-20 — <short title of the session>
- **Summary:** <one sentence: what the session changed in the project — this is what the start reads>
- **Done:** ... (with the evidence: test run, query checked, execution id)
- **Not exercised:** ... (delivered without proof that it runs; each becomes a line in `## To exercise`; omit if none)
- **Decisions:** ... (only what is not obvious from the code; omit if none)
- **Pending:** ... (each one measured or assumed, with the date it appeared)
- **Backlog −N:** ... (item: reason, one per pruned line; omit if none)

### checkpoint 14:30
- **Done:** ...
- **Pending:** ...

### parallel 15:10 — <theme>
- **Done:** ...
- **Pending:** ...
```

- `**Summary:**` is **required** and one sentence. The rest can be as long as the session deserves:
  it is only read when the day's focus asks for it.
- Between two day ends, today's entry may carry `### checkpoint HH:MM` sub-blocks (a task closed)
  and `### parallel HH:MM — <theme>` sub-blocks (another session on the same worktree, closed with
  `--partial`). The day end rewrites the entry **absorbing** them: the sub-blocks disappear and
  their content becomes the normal bullets. A parallel that closes after the day end still
  appends its sub-block; the next end absorbs it.
- Entries written by 2.x carry `**Done, not exercised:**` and `**Pruned:**`; read them as the same
  thing. Never edit entries from other days.

## Reading rules

What `session-start` reads, and nothing more:

- `SESSION_STATE.md` whole.
- From the two most recent LOG entries, the `**Summary:**` and `**Pending:**` bullets only.
  Entries written by 1.x carry `**Resumo:**` and `**Pendências:**`; read those as the same
  thing. An entry with no summary bullet: its first 10 lines.
- The rest of an entry only when the day's focus touches it.

## Monthly rotation

`SESSION_LOG.md` keeps **only the current month**. On a day end, `ritual.py close` appends the
previous months' entries, in their order, to `docs/sessions/YYYY-MM.md` (titled
`# Session log — <project> — YYYY-MM`), cuts them from the LOG, and commits it all together.

`session-start` does not change: when the LOG has fewer than two entries (new month), it completes
the reading with the last entries of the previous month's file.
