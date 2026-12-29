# Progressão da câmara final — Masmorra das Cinzas

A passagem entre a segunda e a terceira câmara agora é um selo físico, mantendo o layout e a paleta painterly existentes.

- O jogador precisa decifrar duas das três runas persistentes da masmorra.
- A interação remove a barreira visual e desativa sua colisão sem trocar de cena.
- A terceira runa permanece na câmara final, além do selo.
- Abrir a passagem concede uma recompensa única de 80 XP, 2 Fragmentos e 2 Essências Sombrias.
- O estado ashen_inner_gate_open é salvo; saves antigos usam false por padrão e continuam compatíveis.
- Os contratos cobrem barreira física, requisito, prompt e persistência.

A validação Godot 4.3/importação/runtime e Android será executada pela CI da PR. Não há alegação de teste em aparelho físico.
