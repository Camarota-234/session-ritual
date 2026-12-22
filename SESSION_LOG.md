# Log de sessões — session-ritual

## 2026-12-22 — 3.0 publicada: fim sem confirmação, ritual.py, WIP/Backlog/Questions (sessão no vault, pc)
- **Summary:** o fechamento passou a não pedir confirmação; a parte mecânica virou `scripts/ritual.py`.
- **Done:** `e69616f`, `c4e6f0b`, `61b25d0`, merge `b3ce6af` em `main`; quatro suítes bash, a ps1 e `claude plugin validate .` verdes; teste headless (12 turnos, push ok, dois bugs achados e corrigidos); plugin 3.0.0 instalado no pc, hook do cache respondendo.
- **Fix 3.0.1:** o fim removia o `## WIP` vazio e o início lia o STATE como 1.x; achado antes de qualquer fim real, com teste cruzando `ritual.py` e `session-start.sh`.
- **Not exercised:** um fim real com a 3.0; o `Co-Authored-By` no commit feito pelo script; o notebook.
- **Decisions:** em `C:\vault\pessoal\session-ritual\decisoes\processo.md` (20/12).
- **Review (22/12):** código e segurança no diff da 3.0; dez achados, um HIGH de segurança (escrita através de link) e dois menores corrigidos em `fix/3.0.2`, com teste que falhava antes. Symlink de arquivo não exercitado (Windows).
- **Review da 3.0.2 (22/12):** dois HIGH de segurança (git em repo bare embutido, em toda 3.0.x; `.MD` symlink no macOS) e cinco bugs corrigidos em `fix/3.0.3`, com teste antes. Symlink de arquivo não exercitado.
- **Pending:** notebook; review do diff da 3.0.3; `Session files:` no `CLAUDE.md` versionado (decisão do João).

## 2026-12-01 — 2.0.3: detached worktree (sessão no vault, pc)
### checkpoint 14:57
- **Done:** worktree em detached HEAD passa a receber a linha `Feature branch:`; `references/branches.md` diz "detached included"; teste novo nas duas suítes (ps1 e sh, as três suítes bash verdes); 2.0.3 (`73ef753`) publicada e instalada. Motivo: o Orca cria worktrees por tarefa, alguns em detached HEAD; a regra do STATE em branch já existia e valia para eles.
- **Done, not exercised:** a linha numa sessão real do Orca.
- **Pending:** exercitar no worktree `Avex-Nexus`.

## 2026-10-28 — 2.0.2: STATE de 120 linhas com alvos por seção; commit antes do pull (sessão no constance-flow-dash)
- **Summary:** o fechamento do dia no Constance precisou de duas rodadas de corte e falhou no pull antes do commit; a 2.0.2 sobe o teto e corrige a ordem.
- **Done:** `references/files.md` (limites rígidos: 120 linhas e `## Now` 7; o resto vira alvo), `session-end` passo 3 e passo 7 (commit → `pull --rebase --autostash` → push), teste `own STATE <= 120`, CHANGELOG, versão 2.0.2 (`ff42b43`); os três testes verdes; marketplace e plugin atualizados no pc.
- **Done, not exercised:** nenhum `/session-end` rodou na 2.0.2 (pede restart).
- **Decisions:** cortar custa mais turnos do que as linhas economizam; 80 linhas ≈ 2,5k tokens, um oitavo de um `CLAUDE.md` grande.
- **Pending:** exercitar (To exercise); notebook ainda sem a 2.0.

## 2026-10-22 (2) — 2.0.1 published and installed: 1.4.0 merged as `## To exercise`, 1.x at end, Session files
- **Summary:** `v2.0` absorbed the 1.4.0 from `origin/main`, went to `main` and was installed on this PC as 2.0.1, with two gaps found in the open Avex sessions closed (1.x STATE at `session-end`; STATE and LOG kept outside the repo).
- **Done:** merge of `origin/main` (1.4.0) into `v2.0`, old `skills/session-ritual/SKILL.md` dropped; the 1.4.0 `## A exercitar` ported as `## To exercise` (files.md, three skills, quotas, adoption table; `tests/format-contract.tests.sh`); the tests left uncommitted on `v2.0` exposed two real bugs, fixed (`.sh` did not see a worktree, `.ps1` printed error noise on a failed pull); `**Session files:**` in `CLAUDE.local.md`/`CLAUDE.md` read by `.ps1`, `.sh`, hook and skills, `session-end` migrating a 1.x STATE, tests for all of it; `v2.0` fast-forwarded into `main` (`56805e6`), 2.0.1 (`03fb840`) pushed; marketplaces and plugin updated, `claude-config` pushed (`6913c8a`), `sync-global.ps1` run; `avex-connect-hub` declared its vault folder. Evidence: four suites green, `claude plugin validate .` clean, both hooks fired by hand, the installed 2.0.1 skill loaded in a session opened before the update.
- **Done, not exercised:** the three skills as slash commands in a fresh session; `session-end` migrating a 1.x STATE; `Session files:` at an end in `avex-connect-hub`; the hook under Claude Code.
- **Decisions:** in `C:\vault\pessoal\session-ritual\decisoes\processo.md` (22/10): 2.0 to `main` by fast-forward (no protection, no PRs); the plugin cache is keyed by version, so every fix bumps it; a files-elsewhere declaration instead of a script-only flag.
- **Pending:** no `/code-review` or `/security-review` ran on the 22/10 diff (`56805e6..03fb840`; the scripts only read local files); notebook still on 1.3.0; `skill-creator` and `/skill-doctor` before tagging 2.0.0.

## 2026-10-22 — v1.4.0: seção `## A exercitar` no STATE
- **Resumo:** o que foi entregue e nunca rodou ganha seção própria no STATE, cada item com a prova observável que o fecha, em vez de ficar misturado no "Estado atual" ou enterrado no LOG.
- **Feito:** `SKILL.md` com a seção no template, uma subseção de regras (prova é observação, não tarefa; não é fila de trabalho; sai quando a prova acontece; migração de STATE antigo), o briefing sem foco com `### A exercitar (N)` e o com foco com o item que o foco pode provar, "Durante a sessão" e checkpoint estendidos, passo 2 do fim ligando *Feito, não exercitado* à seção. README, manifests 1.4.0, `id` fora do `marketplace.json`; `claude plugin validate .` passou sem aviso. STATE deste repo migrado para o formato.
- **Feito, não exercitado:** a 1.4.0 numa sessão real (briefing e fim). Instalada no pc em 22/10.
- **Decisões:** a contagem fica com o modelo, não com o `session-start.ps1` — o STATE já é lido inteiro, e o script continua só lendo git. Sessão aberta em `C:\vault` com foco declarado provou o início com foco da 1.3.0.
- **Pendências:** `skill-creator` e notebook seguem (medidas); `description` na listagem (suposta).

## 2026-10-21 (2) — 2.0.0 built on branch `v2.0`: three skills, hand-off block, hook and scripts shipped
- **Summary:** the plugin was rebuilt as 2.0 on branch `v2.0` (three skills, `## In progress` hand-off, four pending sections, quotas, monthly rotation, hook plus bash/PowerShell scripts, English), not yet merged, installed or exercised in a session.
- **Done:** spec and plan in `docs/superpowers/`; plan tasks 1–10, each committed with its tests or checks (`d2c362d`..`e46f95d`): `session-start.ps1` rewritten on the 2.0 output contract with 30 checks; `session-start.sh` with a parity diff against the ps1; `session-hook.sh` + `hooks/hooks.json` with 13 checks; five `references/`; three `SKILL.md` within their line caps (79/50/93); manifests 2.0.0 (`id` field removed, validate clean); README and CHANGELOG. Measured in October across nine Avex repos before designing: 30 app sessions in five weeks on one repo, 8 LOG entries in a day, 47 LOG commits in 20 days, checkpoint never used.
- **Done, not exercised:** the skills in a real session; the hook under Claude Code; the migration performed by the skill.
- **Decisions:** in `C:\vault\pessoal\session-ritual\decisoes\processo.md` (21/10): the unit is the task; names kept; English with fixed section headers; 2.0 with a one-time migration; tests without a framework; `.sh` wrapper that delegates to the `.ps1` on Windows.
- **Migration 2.0:** this STATE migrated by hand from 1.x. Cut: the 1.3.x history bullets (now in `CHANGELOG.md`); closed: "description may be truncated" (the listing truncates at 1,536 chars combined; the new descriptions are under 500) and "validate warns about `id`" (field removed).
- **Pending:** final review and merge (measured 21/10); reinstall and exercise (measured 21/10); `skill-creator` and run without the extension (measured 08/09).

## 2026-10-21 — Licença MIT e topics no GitHub
- **Resumo:** o repo passa a ter licença MIT e topics, como parte de arrumar o perfil público do autor; nenhuma mudança na skill ou no script.
- **Feito:** `LICENSE` (MIT, João Guilherme Camarota, 2026) e `"license": "MIT"` no `plugin.json`, versão mantida em 1.3.1; topics `claude-code`, `claude-code-skill`, `ai-agents`, `developer-tools`, `productivity`, `powershell` via `gh repo edit`. Conferido pela API do GitHub e por `claude plugin validate .` (passou com um aviso). Este fechamento rodou pela skill 1.3.1, de uma sessão aberta em `C:\vault`.
- **Decisões:** MIT, e não Apache-2.0 ou GPL: ferramenta pequena em PowerShell, sem risco de patente, e GPL afastaria quem quer usar em repo fechado. Sem bump de versão, porque nada que o plugin carrega mudou.
- **Pendências:** aviso `id` desconhecido em `marketplace.json` (medida, desde 21/10); as de 08/09 seguem.

## 2026-10-15 — v1.3.1: início aproveita a saída do hook SessionStart
- **Resumo:** o passo 1 do início passa a usar a saída do `session-start.ps1` quando um hook `SessionStart` já a imprimiu, sem rodar o script de novo.
- **Feito:** uma frase no passo 1 do `SKILL.md`, manifests em 1.3.1 (`9f5cece`), `claude plugin update` no pc. O hook em si é da extensão pessoal (`claude-config/scripts/session-hook.ps1`) e foi exercitado numa sessão real no ufg. Este fechamento rodou pela skill 1.3.1.
- **Feito, não exercitado:** o início com o passo 1 pulado. A sessão nova do ufg recebeu o bloco, mas não vi o briefing que ela montou.
- **Pendências:** as de 08/09 (validação sem extend; `skill-creator`) seguem; notebook na 1.3.0.

## 2026-09-28 — v1.3.0: início com foco, detecção de sessão não fechada, Resumo no LOG
- **Resumo:** o ritual passa a servir a sessão que já chega com foco, avisa quando o STATE ficou para trás, e troca cobrança por data por ordem de execução.
- **Feito:** `SKILL.md` com os dois modos de início (foco declarado / sem foco, com o item 1 do planejado proposto), seção "Durante a sessão" (pendência fechada sai na hora), `Resumo` obrigatório no LOG e leitura parcial no início, `(desde DD/MM)` e `(aguardando <quem>)` nas pendências. `session-start.ps1` imprime os commits posteriores a `ultima-sessao` — testado no Constance (nenhum), em pasta sem git e neste repo. README e manifests 1.3.0.
- **De onde veio:** leitura do FGSD (`VancheeZze/FGSD`, sistema de coaching com CONTEXT/GOALS/TODO e manutenção contínua) contra os repos da Avex: STATE do Constance em 117 linhas, LOG em 844 com entradas de 40 linhas de prosa que o início lia inteiras, e o `plano.md` do vault cravando go-live já passado enquanto o STATE dizia outra coisa. Do FGSD entraram manutenção contínua, abrir com direção e uma fonte por tipo de informação; persona, cobrança por prazo e catálogo de autossabotagem ficaram de fora.
- **Decisões:** data em pendência não vira gatilho de nada — atraso de cliente é normal e cobrança por idade só estressa; a ordem de "Próxima sessão" é o único critério. Risco e "em espera" saem do `sprints.md` do vault (mudança na extensão pessoal, não no plugin).
- **Feito, não exercitado:** nenhuma sessão real abriu ou fechou pela skill 1.3.0. Plugin reinstalado em 28/09 (cache `1.3.0`); este fechamento seguiu o `SKILL.md` novo à mão. Script revisado inline (guarda de arquivo ausente e de frontmatter sem data; sem review formal).
- **Pendências:** as de validação (sem extend; `skill-creator`) seguem desde 08/09; usar a 1.3.0 uma semana antes de mexer de novo.

## 2026-09-08 — v1.2.0: fim leve por padrão, checkpoint e teto do STATE
- **Feito:** `scripts/session-start.ps1` (pull, `status -sb` com ahead/behind, últimos commits, do repo e dos irmãos lidos de `**Repos-irmãos:**`), testado em quatro cenários. `SKILL.md` reescrito: início por script, `/session-checkpoint`, fim leve/completo com o gatilho de 7 dias, regras de dieta do STATE (teto 120), extensão em três seções com compatibilidade para `## Fim`. README e manifests 1.2.0.
- **De onde veio:** leitura dos quatro repos da Avex na volta das férias. O STATE do Constance tinha 569 linhas (40 KB); o fim de sessão fazia 12 passos, dos quais 3 eram o ritual; havia até 4 "partes" por dia no mesmo repo; e entre 24 e 28/08 foram 8 pendências herdadas que se revelaram falsas — o STATE virou narrativa que ninguém reconfere.
- **Decisões:** graphify sai do ritual (caro, adiado três dias seguidos, export degradou o vault três vezes); 120 linhas como teto porque abaixo disso a foto cabe numa leitura; o fim completo é por data, não por reflexo, e a skill decide e avisa em vez de perguntar; o script não roda testes nem sobe nada — só lê e puxa.
- **Feito, não exercitado:** nenhuma sessão real fechou com a 1.2.0.
- **Pendências:** as duas de validação (sem extend; `skill-creator`) seguem; a primeira sessão real da 1.2.0 é o teste.

## 2026-08-24 (parte 2) — A v1.1.0 fecha a sessão que a gerou, em dois repos
- **Feito:** o `/session-end` da mesma sessão rodou já na v1.1.0, sobre os dois repos do SegurIA. As seis regras foram exercitadas: `ultima-sessao` no frontmatter dos dois `SESSION_STATE.md`, escopo e repos-irmãos no topo de cada um, pendências marcadas medida/suposta, `Feito` com evidência separado do que ficou sem exercício, e o STATE reescrito como foto do agora — os itens fechados durante o dia saíram em vez de virarem lista de riscados.
- **O que a regra de multi-repo evitou na prática:** pendência do runtime não foi duplicada no STATE do painel; cada uma ficou no repo que consegue fechá-la, com ponteiro cruzado. Sem isso, os dois arquivos teriam divergido no mesmo dia — houve pendência fechada de um lado e aberta do outro.
- **Pendências:** as três de 16/08 seguem quanto à validação sem `ritual-extend.md` e ao `skill-creator`. A de "usar em projeto real" está fechada: dois repos migrados e uma sessão inteira aberta e encerrada pela skill.

## 2026-08-24 — v1.1.0: seis melhorias vindas do primeiro uso real em produção
- **Feito:** seis mudanças no `SKILL.md`, todas nascidas de dor observada na migração do SegurIA feita hoje. (1) Seção **"Projeto que já registra sessões em outro formato"** — as três saídas, com a regra dura de que ao terminar existe **um** log vivo. (2) Seção **"Projeto em mais de um repo"** — linha de escopo e repos-irmãos no topo do STATE, cada pendência com um repo dono, proibição de repetir a mesma pendência nos dois. (3) Frontmatter `ultima-sessao` e proibição de "hoje"/"esta sessão" no corpo. (4) Pendência marcada como **medida** ou **suposta**, e a suposta entra no briefing como hipótese. (5) O bullet **Feito** carrega a evidência, e o que foi entregue sem prova vira **"Feito, não exercitado"**. (6) O passo 3 do Início usa `git status -sb` e reporta ahead/behind. Bump 1.1.0 nos dois manifestos.
- **De onde veio cada uma:** a (1) é o vale onde o `seguro-mente-assistida` caiu em 18/08, e a conta foi a mesma sessão escrita duas vezes até hoje. A (2) é o briefing de hoje, que só ficou honesto porque li os dois repos na mão — o ritual ao pé da letra teria lido um. A (4) é o projeto que teve **quatro** riscos herdados que não existiam, e no quarto o risco mal descrito escondeu o real. A (5) é o gargalo declarado daquele projeto: não falta implementar, falta exercitar.
- **Decisões:** a regra "o ritual não escreve no `CLAUDE.md`" ganhou **uma** exceção, a adoção num repo que já registrava sessões de outro jeito — sem ela a instrução de fim de sessão continua mandando escrever no arquivo antigo. Duas contradições que as próprias edições criaram foram reconciliadas antes de fechar (essa, e "dois arquivos na raiz do projeto" contra um par por repo).
- **Pendências:** as três de 16/08 seguem abertas quanto à validação; a de migrar os projetos do autor **fechou** — `segurIA` e `seguro-mente-assistida` estão no formato novo desde hoje.

## 2026-08-16 — Nasce o plugin: extração do ritual genérico do claude-config
- **Feito:** SKILL.md (Início/Fim, ponto de extensão, templates), manifests v1.0.0, README; repo público criado e pushado; instalado localmente. No `claude-config`: `session-start`/`session-end` removidas, `ritual-extend.md` criado (vault: pull, decisoes.md, export do grafo, dois commits, `update-index --refresh`), `vault-export.py` movido para `scripts/`, `global-CLAUDE.md` e README ajustados, bump 2.0.0.
- **Decisões:** repo/marketplace próprios em vez de segundo plugin no claude-config; extend global em `~/.claude/ritual-extend.md` em vez de por projeto; vault fora da base (não configurável); sem detecção de `HISTORICO.md` legado — projetos migram. Detalhes em `C:\vault\pessoal\session-ritual\decisoes.md`.
- **Erros:** o push do `claude-config` bateu em 4 commits da outra máquina (v1.4.2, session-end com export do grafo e stat cache) que a versão em cache 1.2.0 não tinha; resolvido no rebase levando tudo para o extend.
- **Pendências:** validar sem/com extend; checar description na listagem; migrar projetos sob demanda.
