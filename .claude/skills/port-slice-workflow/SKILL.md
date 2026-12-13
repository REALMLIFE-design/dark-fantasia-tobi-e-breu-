---
name: port-slice-workflow
description: Workflow completo de entrega de uma fatia do porte libGDX do Dark World — backup, branch, testes, commit sandbox, push, PR draft empilhado, CI. Use ao iniciar qualquer fatia nova.
---

# Workflow de fatia do porte libGDX

## 1. Backup verificável (obrigatório, nunca pule)
```bash
git branch backup/pre-<slug>-<data>
git checkout -b port/libgdx-<slug>-<data>
```
- Base da branch: sempre o TOPO da pilha `port/**` (branch com CI verde do último PR aberto).
- Para atualizar refs: `git fetch origin '+refs/heads/*:refs/remotes/origin/*'` e recriar branches locais faltantes.

## 2. Implementação
- Mudanças **aditivas e localizadas**; nunca apagar/substituir conteúdo, saves, sistemas ou assets.
- Assets do porte são cópias fiéis dos originais de `assets/` — nunca genérico/IA.
- Texto de história: copiar VERBATIM de `scripts/story_cutscenes.gd`.
- Constantes nomeadas no topo da classe; dispose() cobrindo todo recurso criado.

## 3. Validação local
```bash
python3 -m unittest tests.test_gameplay_contracts
```
Toda fatia entra com classe de testes nova + teste de preservação quando relevante.

## 4. Commit e push
```bash
git add -A
git -c commit.gpgsign=false -c user.name="sandbox" -c user.email="sandbox@users.noreply.github.com" commit -m "<mensagem>"
git push -u origin <branch>
```

## 5. PR draft empilhado
Título e body via arquivos com HEREDOC quoted (nunca inline em aspas duplas):
```bash
gh pr create --repo REALMLIFE-design/dark-fantasia-tobi-e-breu- --draft \
  --head <branch> --base <branch-anterior-da-pilha> \
  --title "$(cat /tmp/pr-title.txt)" --body-file /tmp/pr-body.md
```

## 6. CI
```bash
sleep 160; gh run list --repo REALMLIFE-design/dark-fantasia-tobi-e-breu- --branch <branch> --limit 1
```
Se falhar: `gh run view <id> --log-failed`, corrigir o erro mínimo, commit, push, repetir (máx. 4 iterações).

## Restrições do ambiente
- Push só para o repo da sessão; remote add e mutações GitHub API fora do repo são bloqueados.
- Java/Gradle/SDK Android não existem no sandbox — compilação real só no CI.
- Sem merge: o usuário mergeia manualmente, na ordem da pilha.
