# Auditoria de materiais e texturas — Dark World (dez 2026)

Auditoria executada pela Vibe Code conforme a seção 40 do dossiê (escopo ampliado para texturas), **antes** de qualquer alteração visual. Nenhuma textura nova foi criada e nenhum asset original foi substituído: todas as melhorias reusam o shader painterly existente (`PAINTER_SHADER` + `SURFACE_ALBEDO_ATLAS`/`SURFACE_ROUGHNESS_ATLAS` em `scripts/world.gd`), que é a identidade visual artesanal do jogo.

## O que já existia (estado encontrado)

- **Shader painterly central**: `_painter_mat(cor, brush_scale, brush_strength, pattern_mode, accent)` com 14 modos de superfície (grama, lama, madeira, água, metal gasto, cristal etc.) e atlas de albedo/roughness — usado nos biomas, construções e props do mundo.
- **Personagens**: corpos esferas com cor chapada (`_sphere`/`_mat`), legibilidade intencional no mobile. Apenas Nara, Princesa e Mercador recebiam material painterly no corpo (modo genérico 0).
- **Companheiros da Guilda** (`GuildCompanion_*`): nasciam todos idênticos — túnica marrom padrão (`a66a53`), sem cor de papel (role) e sem painterly.
- **Coroa da Princesa** (`CoroaReal`): material cru dourado, sem relevo painterly.
- **Barraca do Mercador** (caixote + toldo): cores cruas sem shader do mundo, destoando dos outros props.

## Melhorias aplicadas (locais, reversíveis, sem trocar assets)

| Item | Antes | Depois |
|---|---|---|
| Companheiros da Guilda | túnica `a66a53` idêntica para todos | cor por papel via `_guild_role_tint`/`_guild_role_accent` + painterly (Curandeiro `718b65`/`42593a`, Batedor `4e7180`/`2d4753`, Arcanista `397e82`/`1f4a4d`, Guerreira Real `7c4a63`/`d8b355`, Guerreiro `8a4a3f`/`4a2721`) |
| Coroa da Princesa | dourado cru | metal dourado painterly (modo 12 "worn metal", `d8b355`/`6b5426`) |
| Caixote do Mercador | cor crua | madeira painterly (modo 4 "wood grain", `6d5233`/`4a3524`) |
| Toldo do Mercador | cor crua | telhado painterly (modo 7 "roof tiles", `7a4a38`/`54352c`) |

## O que foi mantido de propósito (decisão de arte)

- Corpos dos NPCs continuam de leitura chapada (forte contraste e legibilidade em telas pequenas).
- Traje/cores base da Princesa, Nara e Mercador preservados — só props e novos personagens ganham acabamento painterly.
- Nenhuma textura gerada por IA; nenhum asset original substituído; nenhuma cena ou sistema tocado.

## Limites honestos

- Validação por testes de contrato estruturais (textos do código); **não houve render no Godot nem comparação visual em aparelho** nesta sessão (bloqueadas por instrução do usuário/dossiê).
- Comparação visual antes/depois fica pendente para o editor/aparelho; as cores antes/depois estão tabeladas acima para conferência.
