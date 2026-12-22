---
last-session: 2026-10-28
last-full-end: 2026-10-21
---

# Session state — session-ritual

**Scope:** the public `session-ritual` plugin (three skills, references, scripts, hook, manifests).
The author's personal extension lives in `Camarota-234/claude-config` (`ritual-extend.md`) and is not part of this repo.

## WIP

### 3.0 — publicada, exercitar (since 20/12)
- Publicada em 22/12 (3.0.1, que mantém o `## WIP` vazio), plugin instalado no pc e `sync-global.ps1` rodado; `claude-config` em `6b1b76c`.
- Provado só em headless, num repo descartável. Falta: um fim real aqui; notebook (Python 3, `marketplace update`, `plugin update`, `sync-global.ps1`) antes da próxima sessão dele.
- 3.0.2 (review de código e segurança) publicada em 22/12 e instalada no pc; a suíte do ritual passa contra o script do cache.
- 3.0.3 (segurança: repo bare embutido e `.MD` symlink; `fix/3.0.3`) **não publicada**: com o ok, ff em `main`, push, marketplace e plugin update. Até lá, sem `session-end` em repo escrito por outra pessoa.
- Próximo passo: sessão nova, `/session-ritual:session-end` num repo 2.x e conferir migração, poda do Backlog e o `Co-Authored-By` no commit do script.

### 2.0.3 — detached worktree, on `main` (since 01/12)
- Done: `session-start.ps1`/`.sh` print the `Feature branch:` line in a detached-HEAD worktree too (Orca, agent isolation); a detached main checkout still does not. Tests green in both shells (`73ef753`), installed on the pc.
- Next step: in an Orca worktree session, check the briefing shows the `Feature branch:` line.

## Current state
- **3.0.2 em `main` e instalada no pc (22/12):** fim sem confirmação, `scripts/ritual.py`, `## WIP`/`## Questions`/`## Backlog`. Spec: `docs/superpowers/specs/2026-12-20-session-ritual-3.0-design.md`. Notebook ainda na 2.0.3 ou anterior.
- **2.0.0 on `main`** (22/10, `56805e6`; built 21/10 from `d2c362d`): three skills (`session-start`, `session-checkpoint`, `session-end`), `references/` (files, adoption, multi-repo, branches, extension), `scripts/session-start.ps1` and `.sh` with identical output, `hooks/hooks.json` → `scripts/session-hook.sh`, README in English, CHANGELOG, MIT. `claude plugin validate .` passes clean.
- Tests green on 21/10: `tests/session-start.tests.ps1` (30 checks), `tests/session-start.tests.sh` (parity with the ps1 included), `tests/session-hook.tests.sh`.
- `origin/main` 1.4.0 (`1d3db50`) merged into `v2.0` on 22/10, manifests stay 2.0.0. Its `## A exercitar` is ported as `## To exercise` (`references/files.md`, the three skills, `tests/format-contract.tests.sh`; green 22/10).
- Two gaps found on 22/10 in the open Avex sessions (four repos still on a 1.x STATE, one keeping its files in the vault) closed in the same day: `session-end` migrates a 1.x STATE through `adoption.md`; a `**Session files:** `<folder>`` line in `CLAUDE.local.md`/`CLAUDE.md` moves the STATE and LOG (script `.ps1`/`.sh`, hook, three skills, `files.md` "Where the files live"; tests green).

## To exercise
- 3.0 close — **proof:** a real `session-end` on a 2.x STATE migrates it, asks nothing, and the script's commit carries `Co-Authored-By` (since 22/12)
- The three 2.0 skills in a real session — **proof:** `/session-ritual:session-start`, `-checkpoint` and `-end` run after reinstall with no 1.x warning (since 21/10)
- The hook under Claude Code — **proof:** a fresh session in a repo with a STATE opens with the `# Session start by hook` block (since 21/10)
- `session-end` on a 1.x STATE — **proof:** in a repo still on 1.x, the start or end migrates it to 3.0 and the day's commit carries the new file (since 22/10)
- `**Session files:**` in `avex-connect-hub` — **proof:** `/session-ritual:session-start` there prints `- Session files:` with the vault folder and creates no `SESSION_*.md` in the repo; `session-end` commits only the vault (since 22/10)
- `## To exercise` itself — **proof:** a `session-end` turns a *Done, not exercised* into a line here, and a no-focus briefing prints `### To exercise (N)` (since 22/10)

## Now
1. Restart, then run a real `session-end` here and check the `To exercise` line for the 3.0 close. [15min] (measured 22/12)
2. Update the notebook to 3.0 (Python 3, marketplace, plugin, `sync-global.ps1`) before its next session there. [30min] (measured 22/12)
3. Run `session-start` once without `ritual-extend.md`, to prove nothing from the vault leaks into the base. (measured 08/09: never run)
4. `/code-review` on the 22/10 diff (`56805e6..03fb840`), not run. [30min] (measured 22/10)

## Backlog
- `skill-creator` evals e `/skill-doctor` antes de taguear (22/10: nunca rodou; back when for taguear uma versão)
