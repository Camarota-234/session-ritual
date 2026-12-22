# Log de sessões — session-ritual

## 2026-12-22 — 3.0 publicada e endurecida até a 3.0.3 (sessão no vault, pc)
- **Summary:** o fim passou a não pedir confirmação e a parte mecânica virou `scripts/ritual.py`; três rodadas de review levaram à 3.0.3, instalada no pc e ainda sem um fim real em repo 2.x.
- **Done:**
  - 3.0.0 (`e69616f`, `c4e6f0b`, `61b25d0`, merge `b3ce6af`); teste headless com 12 turnos e push ok.
  - 3.0.1 (`adf3483`): o fim removia o `## WIP` vazio e o início lia o STATE como 1.x.
  - 3.0.2 (`267bf90`): achados do review da 3.0, entre eles escrita através de link, itens de várias linhas e conflito de pull commitado; `.pyc` commitado por engano removido (`a616149`).
  - 3.0.3 (`02310b8`, `b695f4a`): git em repo bare embutido e `.MD` symlink no macOS executavam comando de um clone hostil; mais cinco bugs.
  - Suítes verdes (1 teste pulado) e a do ritual contra o script do cache; `claude-config` em `6b1b76c`.
- **Not exercised:** um fim com a 3.0 num repo 2.x; symlink de arquivo (macOS/Linux); o notebook; review do diff da 3.0.3.
- **Decisions:** em `C:\vault\pessoal\session-ritual\decisoes\processo.md` (20/12 e 22/12).
- **Pending:** notebook; `Session files:` no `CLAUDE.md` versionado e a declaração do `avex-connect-hub` (em `## Questions`).

## 2026-12-01 — 2.0.3: detached worktree (sessão no vault, pc)
### checkpoint 14:57
- **Done:** worktree em detached HEAD passa a receber a linha `Feature branch:`; `references/branches.md` diz "detached included"; teste novo nas duas suítes (ps1 e sh, as três suítes bash verdes); 2.0.3 (`73ef753`) publicada e instalada. Motivo: o Orca cria worktrees por tarefa, alguns em detached HEAD; a regra do STATE em branch já existia e valia para eles.
- **Done, not exercised:** a linha numa sessão real do Orca.
- **Pending:** exercitar no worktree `Avex-Nexus`.
