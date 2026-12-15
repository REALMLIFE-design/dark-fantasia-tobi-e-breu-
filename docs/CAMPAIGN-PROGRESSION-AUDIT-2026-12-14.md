# Auditoria de progressão da campanha — 14/12/2026

## Resultado da inspeção

A campanha principal já possui uma cadeia contínua de estados 0–23; esta revisão não inventa um capítulo duplicado nem altera o desfecho existente. A progressão identificada é:

- **Capítulo I:** introdução, Goblins Corrompidos, Cicatriz Rubra e Bruxa do Pântano.
- **Capítulo II:** Guardião do Rio, três Cavaleiros Afogados e Leviatã do Lodo.
- **Capítulo III:** três lanternas do Bosque dos Sussurros e bênção do Cervo Guardião.
- **Capítulo IV:** três Pedras-Âncora e três toques do Sino do Último Vigia.
- **Capítulo V / final:** Trono Obsidiano, Silêncio Cinzento e retorno a Mestre Azulan.

## Entrega desta revisão

Como a cadeia principal já existe, o trabalho desta fatia é consolidar os contratos que impedem regressões entre seus portões: desbloqueios por Azulan, contadores de objetivos, requisitos de conclusão, vitória do chefe final, encerramento e persistência do estado da campanha. Os sistemas e recompensas existentes continuam sendo a fonte de verdade.

## Compatibilidade e validação

O estado da campanha continua limitado a 0–23 no carregamento, preservando saves anteriores. Os testes adicionados são contratos de integração estática para o fluxo já implementado; a CI Godot 4.3 também executa importação e smoke test headless. Isso não equivale a uma inspeção visual de cada etapa nem a teste físico Android.
