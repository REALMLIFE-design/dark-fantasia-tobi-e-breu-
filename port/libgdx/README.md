# Dark World — porte libGDX (fase 2: fatia vertical)

Porte do Dark World para libGDX, autorizado pelo usuário (escolha do motor: libGDX/Java). O jogo original em Godot 4.3 permanece **intacto** nas branches de feature; este projeto vive apenas nas branches `port/**`. Plano completo em `docs/PLANO-PORTE-OUTRO-MOTOR-PTBR.md`.

## Estado honesto

- **Feito**: esqueleto Gradle (core + android), fatia vertical 3D procedural — chão painterly, herói marrom controlado por toque (tap/pan define o destino), câmera de perseguição, 6 inimigos parados de exemplo, HUD com instrução — e workflow de CI que gera APK debug (`port-libgdx-apk.yml`).
- **Não validado ainda**: este ambiente não tem Java/Gradle/SDK Android. A primeira validação real acontece no CI do GitHub (build `assembleDebug`). Nenhum APK foi gerado nem testado até este momento.
- **Próximas fases**: conversão dos modelos GLB → g3db (fbx-conv), texturas do atlas, combate, save, HUD touch completo, conteúdo.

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
