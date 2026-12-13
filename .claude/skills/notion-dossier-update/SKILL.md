---
name: notion-dossier-update
description: Registra uma nova seção numerada no dossiê Notion do projeto Dark World (página 4279e8d9-b181-8182-bf9d-ccc2471fb329), com transparência total sobre validação. Use ao final de cada fatia entregue.
---

# Atualizar dossiê Notion

## Como registrar
1. Ferramentas Notion: `notion_notion-fetch` (ler fim da página e confirmar o último número de seção) e depois a ferramenta de append/update da página para inserir a nova seção **no fim**.
2. Página: `4279e8d9-b181-8182-bf9d-ccc2471fb329`.
3. Formato: `## <número> — <slug> (<data>)` seguido de:
   - O que foi feito (branch, commits, PR, testes, run ID do CI)
   - O que foi **validado** vs. o que **não foi** (runtime/aparelho)
   - Decisões técnicas e motivos
   - Pendências

## Seções pendentes conhecidas
- **64** — fatia 16 campanha (PR #46): `PortStory.java` com 4 capítulos verbatim de `scripts/story_cutscenes.gd` (PRÓLOGO • UMA HISTÓRIA ANTIGA, A NOITE SEM ESTRELAS, DOIS AMIGOS, CAPÍTULO I • O CHAMADO), marcos nas ondas 0/1/3/5, save `story_seen_count` com clamp, HUD com cor própria. 283 testes, CI verde (run `48525452790`).
- **65** — pacote completo (PR #47): chão texturizado (`terra_pedras/albedo.jpg`, repeat 18×18), 6 obeliscos rúnicos + 8 árvores antigas (GLBs originais), névoa de Breu com fade de 3s (lerp de AmbientLight + glClearColor), `becomeBreu(model, 4.4f)` na onda 10, campos `model/instance/ownsModel` sem `final`. 288 testes, CI verde (runs `48557350665` e `48557926735`).

## Regras
- Dossiê é **append-only** — nunca editar seções antigas.
- Transparência total: CI verde ≠ validado em aparelho.
- Se as ferramentas do Notion estiverem indisponíveis, registre a pendência e avise o usuário explicitamente.
