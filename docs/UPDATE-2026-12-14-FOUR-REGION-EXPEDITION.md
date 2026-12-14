# Atualização de 14/12 — Expedição das Quatro Regiões

## Escopo desta entrega

Esta branch parte da atualização de expedições das três regiões antigas e amplia o ciclo de exploração para a **Vila do Moinho**, preservando o mapa, os materiais, as construções e o estilo visual já existentes.

### Quatro áreas trabalhadas
1. **Caverna do Eco** — os três cristais de expedição existentes são recuperáveis e persistem no save.
2. **Masmorra das Cinzas** — três runas nas câmaras existentes são recuperáveis e persistem.
3. **Castelo do Silêncio** — três selos do pátio são recuperáveis e persistem.
4. **Vila do Moinho** — três engrenagens são encontradas na praça; a alavanca só funciona após recuperar as três.

### 15 interações/elementos de gameplay do pacote
- 3 cristais coletáveis na Caverna do Eco.
- 3 runas coletáveis na Masmorra das Cinzas.
- 3 selos coletáveis no Castelo do Silêncio.
- 3 engrenagens coletáveis na Vila do Moinho.
- 1 alavanca que valida o conjunto completo antes de reparar o moinho.
- 1 roda d'água que passa a girar depois do reparo.
- 1 retorno visual do canal e recompensa única do reparo (XP, fragmentos e poção).

Os três conjuntos de relíquias e suas recompensas vêm da PR #54, agora incluída como base desta atualização. A mudança nova nesta branch é o ciclo de reparo da Vila do Moinho.

## Mudanças novas nesta branch
- Engrenagens com aparência low-poly, paleta e materiais compatíveis com a praça existente.
- Coleta por proximidade, prompt contextual e progresso 0/3.
- A alavanca impede ativação prematura e informa quantas peças faltam.
- A roda existente gira em baixa velocidade após o reparo; não cria partículas pesadas nem novos modelos.
- O material do canal recebe um reforço discreto de emissão quando a roda é restaurada.
- Breu consegue farejar engrenagens ainda não recolhidas.
- Recompensa de reparo é única e persistida.
- Saves antigos recebem valores padrão seguros; IDs inválidos são descartados. A versão do save continua 23.

## Validação
- Foram adicionados 13 testes de contrato adicionais para coleta, proximidade, alavanca, interiores, save, compatibilidade, orientação horizontal, restauração visual e otimização mobile.
- A execução dos testes e a importação/runtime do Godot 4.3 precisam ser confirmadas pela GitHub Actions desta branch.
- Não há alegação de exportação APK nem teste em aparelho Android físico nesta etapa.

## Próximos passos antes de integrar
1. Executar a suíte Python completa.
2. Importar o projeto com Godot 4.3 headless e executar smoke test.
3. Revisar a interação da roda e as posições das três engrenagens em runtime.
4. Coordenar a integração com a PR #53, que também altera `scripts/world.gd`.
5. Só depois considerar merge; preservar a PR #53 e não descartar mudanças concorrentes.

## Auditoria da orientação Android

O projeto já declara `window/handheld/orientation=0` (Landscape) e viewport 1280×720. A auditoria confirmou que, na Godot 4.3, a orientação efetiva vem dessa configuração do projeto; `screen/orientation` não é uma opção documentada do preset Android. Removemos essa chave antiga/desconhecida do `export_presets.cfg` para evitar configuração enganosa e adicionamos um teste de regressão para manter a orientação horizontal no projeto.

- Correção de restauração: ao carregar um save com o moinho já reparado, o canal também recupera o brilho e a alavanca permanece na posição acionada; não é necessário interagir novamente.
- Otimização mobile: a roda só atualiza sua rotação quando o jogador está a menos de 90 m do moinho; longe da região, a animação fica suspensa.
- Correção de acabamento: roda, pás e eixo agora compartilham um único pivô de rotação; antes, apenas o aro girava e as pás ficavam paradas. Foi incluído um teste de regressão para manter o conjunto sincronizado.
