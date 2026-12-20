# session-ritual 3.0 — desenho

Data: 2026-12-20. Autor: João Guilherme, com Claude. Estado: **aprovado em 20/12** no chat
(formato das mensagens incluído). Substitui o fechamento da 2.0.

## 1. Por que uma 3.0

Medido em 63 fechamentos com push desde 15/11:

| Medida | Valor |
|---|---|
| Tempo ativo até o push, mediana / p90 | 1,0 / 3,1 min |
| Ferramentas por fechamento, mediana / p90 / máx. | 10 / 23 / 128 |
| Fechamentos com pelo menos uma pergunta antes do push | 63 de 63 |
| `## Deferred` maiores (dialogocomdeus, day-trade, city-metas) | 24, 22, 17 itens |
| STATE da constance | 150 linhas, Blocked 17, Deferred 21 |

Três queixas: o fim parece lento (o custo é reescrever o STATE inteiro, não o git), pede
confirmação depois de "finalizamos", e o pendente cresce sem dono. Uma quarta veio depois:
duas sessões no mesmo worktree (uma de código, uma de ideias) e só uma deve fechar o dia.

Inspiração: harness de longa duração da Anthropic (arquivo de progresso + lista), Cline Memory
Bank (volátil separado do estável), cc-sessions (frase-gatilho, fim sem confirmar),
agent-handoff-skill (teto por seção, script determinístico, arquivar antes de cortar), Beads
(`defer --until`), Backlog.md (pasta de arquivo).

## 2. Decisões

1. **Sem confirmação.** Frase inequívoca ("finalizamos", "fecha o dia") fecha direto. Frase
   ambígua pergunta uma vez, e só a frase.
2. **Sem pergunta no meio do fim.** Dúvida vira linha em `## Questions` do STATE; o start
   mostra, a resposta apaga a linha.
3. **Edit cirúrgico, não reescrita.** O STATE é editado linha a linha, relendo o arquivo antes
   de cada edição (duas sessões dividem o worktree). É o que tira o tempo de geração.
4. **Script determinístico** `scripts/ritual.py close`: datas do frontmatter, tetos, vencidos
   do Backlog, arquivo do que saiu, rotação mensal, commit/pull/push. Python 3 vira requisito.
5. **Tetos rígidos:** Now 7, Blocked 6, Backlog 10, arquivo 120 linhas. O script recusa o commit
   acima deles.
6. **Backlog com volta:** toda linha diz `back DD/MM` ou `back when <condição verificável>`.
   No fim do dia, o vencido volta para o fim do `## Now` (se houver vaga).
7. **Autonomia para podar:** item obsoleto, duplicado ou vencido sem pedido sai sem perguntar;
   o relatório lista `Backlog −N` com o motivo de cada um. O que sai de Blocked e Backlog vai
   para `docs/sessions/archive.md` pelo script (o git e esse arquivo guardam).
8. **Nomes:** `## In progress` → `## WIP`, `## Deferred` → `## Backlog`. `## Debt` some: vira
   Backlog. O script aceita os nomes 2.x; o primeiro fim migra.
9. **Quatro fechamentos:**

| Comando | Gatilho natural | Escreve | Git |
|---|---|---|---|
| `session-checkpoint` | "vou abrir outra sessão", "anota o que foi feito" | bloco em `## WIP`, `### checkpoint HH:MM` no LOG | commit, sem push |
| `session-end --partial` | "fecha só essa", "a outra fecha o dia" | `### parallel HH:MM — <tema>` no LOG, itens novos no STATE | commit só dos dois arquivos, sem push |
| `session-end` | "finalizamos", "fecha o dia" | entrada do dia absorvendo checkpoints e paralelas, poda, extensão | commit, pull, push |
| `session-end --full` | "fecha a semana", ou automático após 7 dias | tudo do dia + extensão `## Full end` | commit, pull, push |

Paralela que chega depois do fim do dia acrescenta seu sub-bloco mesmo assim; o próximo fim
absorve.

10. **Code review vira aviso** na extensão pessoal (`Review pendente: <arquivos>`); roda na hora
    se o usuário pedir.

## 3. Formato das mensagens (contrato)

Um emoji só, no título. Rótulos técnicos, um item por linha, cada um com o fato que o prova.

```
### 📍 <repo> · `<branch>` · último fim DD/MM
**WIP:** ...
**Now**
1. ...
**Questions:** ...

### 💡 Paralela fechada · `<hash>` · sem push
**LOG:** ...
**Backlog +1:** ... (volta DD/MM)

### ⏸️ Checkpoint · `<hash>` · sem push
**Done:** ... · testes 14/14
**Not exercised:** ...
**Próxima sessão:** ...

### 🌙 Dia fechado · `<hash>` repo · `<hash>` vault · push ok
**Done** (um por linha, com a prova)
**Decisão:** ... → `docs/decisoes/<tema>.md`
**Backlog −N** (item: motivo, um por linha)
**Review pendente:** <arquivos>
**Próximo:** ...

### 🗓️ Semana fechada · ...
**STATE:** Now 4 · Blocked 2 · Backlog 7 · 64 linhas
```

Idioma das mensagens: o da conversa.

## 4. Fora

- O commit do vault e o review ficam na extensão pessoal (`ritual-extend.md` do claude-config).
  O plugin não conhece o vault.
- Medir o fim novo contra o antigo exige sessão nova (a 3.0 só carrega depois de reiniciar).
