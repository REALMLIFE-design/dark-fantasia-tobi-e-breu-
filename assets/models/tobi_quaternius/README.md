# Tobi modular — Tobi ativo com Quaternius

Esta pasta contém o Tobi montado com peças 3D Quaternius, texturas de cor, normal e ORM, e animações da Universal Animation Library. O personagem autoral original continua no script como fallback.

## Composição
- Cabeça e rig: Universal Base Characters / Regular Male OnlyHead.
- Roupa: Modular Character Outfits - Fantasy / Ranger Body, Arms, Legs e Boots.
- Capuz: Ranger Head Hood.
- A cena de montagem fica em res://scenes/characters/tobi_quaternius_candidate.tscn.

## Licenças e fontes
- Universal Base Characters: https://quaternius.com/packs/universalbasecharacters.html
- Modular Character Outfits - Fantasy: https://quaternius.com/packs/modularcharacteroutfitsfantasy.html
- Os pacotes de personagem, roupa e animação declaram CC0 1.0 nas páginas oficiais.

## Animação e escala
- O Tobi usa o rig humanoide de 65 ossos do pacote Quaternius; a biblioteca de animação usa a mesma hierarquia e os mesmos nomes de ossos.
- Idle, corrida, pulo, ataque, esquiva, dano e derrota são retargeteados para o esqueleto do personagem.
- O modelo ativo recebe um pequeno ajuste vertical para uma silhueta mais alta. O personagem procedural fica disponível como fallback.
- O workflow importa os arquivos glTF, buffers e texturas originais para esta pasta; as animações ficam em `animations/`.
- A cena ainda precisa ser aberta e inspecionada no Godot 4.3 para validar visualmente o retarget e a montagem.
