# Dark World — porte libGDX (arco de jogo completo em 3D)

Porte do Dark World para libGDX, autorizado pelo usuário (escolha do motor: libGDX/Java, versão exclusivamente 3D). O jogo original em Godot 4.3 permanece **intacto** nas branches de feature; este projeto vive apenas nas branches `port/**`. Plano completo em `docs/PLANO-PORTE-OUTRO-MOTOR-PTBR.md`.

## O jogo hoje (loop completo)

- **Mundo 3D** procedural com câmera de perseguição e herói Tobi controlado por toque.
- **Controles**: joystick virtual no terço esquerdo (analógico, com zona morta), tap no lado direito para andar/golpear e botão POÇÃO no canto inferior direito.
- **Combate**: espada 25 de dano (alcance 2,4, recarga 0,4s); inimigos com aggro, perseguição e ataque por contato; flash de dano; queda e renascimento do herói.
- **Bestiário original**: Goblin (rápido/fraco), Corrompido (padrão) e Guardião (lento/forte), com cor, tamanho, vida e dano próprios.
- **Modelos 3D originais**: Tobi (cavaleiro da espada erguida) e os inimigos (caranguejo do rio = Goblin, afogado = Corrompido, cervo guardião = Guardião) usam os GLB do próprio repositório via gdx-gltf, normalizados por altura; se um modelo falhar ao carregar, o jogo usa um bloco provisório e nunca quebra.
- **Ondas infinitas**: mapa limpo → nova onda em 4s nos spawns originais; dificuldade escala por onda (+15 vida, +2 dano).
- **Guardião de Elite** lidera cada quinta onda (pisca em dourado).
- **BREU, o chefão final**, desperta na onda 10; derrotá-lo dá a **VITÓRIA** (persistida), e o endgame continua infinito.
- **Progressão**: nível a cada 5 derrotas (+20 de vida máxima, cura total).
- **Economia**: Fragmentos de Alma por onda limpa (2 + nº da onda); poções compradas por 5 fragmentos e curam 30.
- **Save completo** via `Preferences` (herói, nível, ondas, fragmentos, poções, vitória) com autosave e clamps contra save corrompido.
- **😈 MODO DEMONINHO** (atualização grande de fim de semana): desbloqueia ao derrotar Breu e fica salvo no save (`demoninho_unlocked`/`demoninho_enabled`). Com ele ativo, os inimigos viram **demônios de verdade** (modelos GLB CC0 da internet — `demon`, `fire_demon` e `ice_demon` do pack codepawl/pixel-atlas-glb, convertidos de meshopt para GLB plano), 15% mais rápidos, +25 de vida e +2 de dano. O HUD ganha ícone de fragmento, ícone de poção, badge de caveira e o título vermelho "MODO DEMONINHO". Atribuição completa em `android/assets/ATTRIBUTION.md`.
- **Ícones de HUD** recortados dos packs de ícones fornecidos pelo dono do projeto (poção, fragmento, caveira, espada, escudo) — carregamento seguro: ícone ausente não quebra o jogo.
- **Seletor ON/OFF do Modo Demoninho** (tarefa diária de segunda): quando o modo está desbloqueado, uma linha no canto superior esquerdo ("MODO DEMONINHO: LIGADO / desligado — toque aqui para trocar") liga/desliga o modo e salva na hora; a troca vale na próxima partida.
- **🔊 Áudio completo** (atualização grande de segunda): 9 efeitos sonoros CC0 1.0 do pack **RPG Audio da Kenney** (kenney.nl) — golpe de espada, inimigo derrotado, dano no herói, beber/comprar poção, onda limpa, toggle do Modo Demoninho, despertar do Breu e vitória final. Carregamento tolerante (`PortAudio`): som ausente ou falha de áudio nunca quebra o jogo. Atribuição em `android/assets/sounds/LICENSE-CC0-kenney-rpg-audio.txt`.

## Estado honesto

- **Validado no CI**: build `assembleDebug` verde em todas as fatias (workflow `port-libgdx-apk.yml`), APK debug publicado como artifact a cada push/PR.
- **Não validado em aparelho físico** (diretriz do projeto proíbe teste em dispositivo): comportamento de toque, performance e feltro do jogo precisam de um teste humano no Android.
- **Próximas fases**: animações dos GLBs, texturas/atlas, música/ambiente (os efeitos sonoros já entraram), histórico da campanha.

## Como o APK é gerado

- Push/PR em branches `port/**` com mudanças em `port/libgdx/**` dispara o workflow.
- O APK debug aparece como **artifact** (`dark-world-port-debug-apk`) na execução do workflow.


## Como o APK é gerado

- Push/PR em branches `port/**` com mudanças em `port/libgdx/**` dispara o workflow.
- O APK debug aparece como **artifact** (`dark-world-port-debug-apk`) na execução do workflow.

## Estrutura

```
port/libgdx/
├── settings.gradle            # módulos core + android
├── build.gradle               # AGP 8.5.2 • libGDX 1.12.1 • JDK 17
├── core/src/main/java/design/reallife/darkworld/DarkWorldGame.java
└── android/
    ├── AndroidManifest.xml    # landscape, GL ES 2.0
    └── src/main/java/design/reallife/darkworld/AndroidLauncher.java
```
