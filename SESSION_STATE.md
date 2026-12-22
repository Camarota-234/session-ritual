---
last-session: 2026-12-22
last-full-end: 2026-12-22
---

# Session state — session-ritual

**Scope:** the public `session-ritual` plugin (three skills, references, scripts, hook, manifests).
The author's personal extension lives in `Camarota-234/claude-config` (`ritual-extend.md`) and is not part of this repo.

## WIP

### 2.0.3 — detached worktree, on `main` (since 01/12)
- Done: `session-start.ps1`/`.sh` print the `Feature branch:` line in a detached-HEAD worktree too (Orca, agent isolation); a detached main checkout still does not. Tests green in both shells (`73ef753`), installed on the pc.
- Next step: in an Orca worktree session, check the briefing shows the `Feature branch:` line.

## Questions
- Aceitar `Session files:` só do `CLAUDE.local.md`? Hoje um `CLAUDE.md` versionado manda o fim commitar em qualquer pasta, sem confirmação (recomendado: sim).
- `avex-connect-hub` no pc não tem `CLAUDE.local.md` com `Session files:`: declarar de novo?

## Current state
- **3.0.3 em `main` e instalada no pc (22/12, `b695f4a`):** fim sem confirmação, `scripts/ritual.py`, `## WIP`/`## Questions`/`## Backlog`; suítes verdes e a do ritual também contra o cache. Spec: `docs/superpowers/specs/2026-12-20-session-ritual-3.0-design.md`. Notebook ainda na 2.0.3 ou anterior.
- `claude-config` na 3.0 (`6b1b76c`); `sync-global.ps1` rodado no pc.
- Início igual em `scripts/session-start.ps1` e `.sh`; hook em `hooks/hooks.json` → `scripts/session-hook.sh`.

## To exercise
- 3.0 close — **proof:** a real `session-end` on a 2.x STATE migrates it, asks nothing, and the script's commit carries `Co-Authored-By` (since 22/12)
- The three skills in a real session — **proof:** `/session-ritual:session-start`, `-checkpoint` and `-end` run after a restart, on 3.0.x, with no 1.x warning (since 21/10)
- Link guard with file symlinks — **proof:** `bash tests/ritual.tests.sh` on macOS or Linux with no skip (since 22/12)
- The hook under Claude Code — **proof:** a fresh session in a repo with a STATE opens with the `# Session start by hook` block (since 21/10)
- `session-end` on a 1.x STATE — **proof:** in a repo still on 1.x, the start or end migrates it to 3.0 and the day's commit carries the new file (since 22/10)
- `**Session files:**` in `avex-connect-hub` — **proof:** `/session-ritual:session-start` there prints `- Session files:` with the vault folder and creates no `SESSION_*.md` in the repo; `session-end` commits only the vault (since 22/10)
- `## To exercise` itself — **proof:** a `session-end` turns a *Done, not exercised* into a line here, and a no-focus briefing prints `### To exercise (N)` (since 22/10)

## Now
1. New session: real `session-end` in a 2.x repo (start with `carlos-camarota-site`); check migration, Backlog pruning and `Co-Authored-By`. [15min] (measured 22/12)
2. Update the notebook (Python 3, git 2.38+, both marketplaces, `plugin update`, `sync-global.ps1`) before its next session there. [30min] (measured 22/12)
3. Run `session-start` once without `ritual-extend.md`, to prove nothing from the vault leaks into the base. (measured 08/09: never run)
4. `/code-review` + security on the 3.0.3 diff (`a616149..b695f4a`), not run. [30min] (measured 22/12)

## Backlog
- `skill-creator` evals e `/skill-doctor` antes de taguear (22/10: nunca rodou; back when for taguear uma versão)
- Start scripts e hook não veem `Session files:` na 1ª linha de um arquivo com BOM (22/12: anterior à 3.0; back when um início ignorar a pasta declarada)
- `git` rodado à mão pelo modelo na pasta `Session files:` não tem a proteção contra repo bare (22/12: só o script tem; back when uma skill passar a mandar rodar git lá)
- Linha que sai do STATE pela segunda vez não é arquivada de novo (22/12: nit do review; back when faltar uma saída no arquivo morto)
- O marcador `- (none)` de um STATE antigo vai para o arquivo morto como se fosse item (22/12: ruído no primeiro fim; back when aparecer em outro repo)
