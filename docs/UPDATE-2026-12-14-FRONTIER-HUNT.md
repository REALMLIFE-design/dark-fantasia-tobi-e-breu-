# Atualização grande — Caçada das Fronteiras

## Conteúdo

A Guilda dos Vigias passa a oferecer um quarto contrato opcional, **Contrato das Fronteiras**, que conecta três inimigos de elite já existentes no mundo:

- Vigia das Raízes, na Floresta Ancestral;
- primeiro Corvo Glacial, na Montanha Gelada;
- segundo Corvo Glacial, na Montanha Gelada.

Cada alvo conta uma única vez. O progresso aparece no diário e na lista de contratos da Guilda. Ao derrotar os três, Tobi pode retornar ao quadro da Guilda para resgatar a recompensa do contrato: 7 Fragmentos Rubros, 4 Essências Sombrias, 2 Poções, 60 XP e 14 pontos de reputação.

## Persistência e compatibilidade

- Os IDs dos três alvos derrotados são salvos em uma chave opcional `progress/frontier_hunt_ids`.
- Saves antigos começam com a lista vazia; IDs inválidos e duplicados são ignorados.
- Alvos já derrotados permanecem fora de combate ao reconstruir o mundo após carregar o save.
- A identidade do inimigo derrotado é encaminhada ao sistema de progressão, sem alterar dano, IA ou aparência dos inimigos.

## Validação

A suíte de contratos verifica a oferta do contrato, a identificação individual dos alvos, a persistência e a prevenção de reaparecimento após carregar o save. A validação Godot 4.3 desta nova revisão ainda precisa terminar no GitHub Actions. Não houve exportação APK nem teste físico Android nesta entrega.
