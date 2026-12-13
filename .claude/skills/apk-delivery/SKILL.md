---
name: apk-delivery
description: Orienta a entrega e o teste do APK de debug do porte libGDX do Dark World via artifact do CI (dark-world-port-debug-apk). Use quando o usuário quiser baixar/testar a build no Android.
---

# Entrega do APK (artifact do CI)

## Onde está o APK
- Cada run de CI verde nas branches `port/**` publica o artifact **`dark-world-port-debug-apk`**.
- Baixar: página do run em `https://github.com/REALMLIFE-design/dark-fantasia-tobi-e-breu-/actions` → run da branch → seção **Artifacts** → baixar o ZIP → descompactar → `android-debug.apk` (ou nome similar).
- Via CLI (opcional): `gh run download <run-id> --name dark-world-port-debug-apk -D /tmp/apk`.

## Instalação no Android
1. Copie o APK pro celular (Drive, cabo USB, etc.).
2. Ative "Instalar apps desconhecidos" para o gerenciador de arquivos.
3. Instale o APK (ele é debug, assinado automaticamente).

## O que esperar do estado atual
- Jogo 3D landscape: herói Tobi (GLB cavaleiro), inimigos Goblin/Corrompido/Guardião (GLBs originais), chão texturizado com a terra de pedras original, 6 obeliscos rúnicos, 8 árvores antigas, névoa de Breu que escurece o mundo, campanha com 4 capítulos verbatim, ondas, elite dourado, Breu na onda 10, fragmentos de alma, poções, save automático.

## O que NÃO está validado
- Ninguém testou em aparelho físico (diretriz do projeto proíbe teste pela IA). Escala/origem dos GLBs e materiais PBR podem precisar de ajuste visual — relate o que vir na tela.

## Diretriz
A IA não instala nem testa em aparelho. Quem instala e reporta o que vê é o usuário.
