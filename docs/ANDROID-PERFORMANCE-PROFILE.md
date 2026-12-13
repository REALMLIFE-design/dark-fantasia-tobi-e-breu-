# Perfil de otimização Android — Dark World

## Objetivo
Reduzir o tamanho do APK e a memória ocupada por pacotes 3D opcionais sem remover regiões, missões, inimigos ou recursos usados pela versão Android.

## Exclusões específicas do preset Android
- `assets/external_packs/3dassets_dev/`: a galeria e as ruínas deste pacote são montadas por `_build_visible_3dassets_showcase()`, chamada apenas fora do perfil Android de baixa memória.
- `assets/external_packs/user_submitted/`: os modelos medievais importados são carregados por `_build_imported_medieval_hamlet()`, que é adiada no Android.
- `assets/external_packs/itch_dark_dungeon/`: os GLBs são carregados pelo streaming opcional da masmorra, que não é iniciado no perfil Android.
- `assets/textures/user_submitted_source/`: texturas-fonte usadas como material de importação, não como recursos finais da cena Android.

Essas exclusões afetam somente o preset Android. Os arquivos continuam no repositório e disponíveis para builds desktop; nenhuma arte original foi apagada.

## Conteúdo mantido
O preset continua incluindo scripts, cenas, modelos Thrixel usados pelo jogo, materiais finais, texturas de jogo, interface, áudio e os recursos necessários à aventura principal.

## Validação obrigatória
Após a alteração, executar o workflow Android para:
1. importar os recursos com Godot 4.3;
2. exportar e assinar o APK;
3. instalar e abrir o jogo no emulador;
4. confirmar a entrada no mundo 3D;
5. comparar o tamanho do APK com o build anterior de 436.209.954 bytes.

A compilação/emulador valida inicialização e compatibilidade, mas não substitui medição de FPS, RAM e temperatura em um aparelho Android físico.
