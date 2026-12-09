# Dark World — relatório de manutenção

Data: 2026-12-09

## Proteção e Git

- Branch atual: `main`, alinhada com `origin/main`. Commit inicial: `c40c199eb5e7e402d60cc2eb756d21fdb3c3e376`.
- O clone começou limpo e é completo, não shallow. Antes da autorização de entrega, não houve commits, pushes nem acionamento de workflows remotos. O envio desta versão foi autorizado pelo usuário em 2026-12-09.
- Backup integral: `../dark-world-backups/20261209T183930Z/baseline` (427 MB); commit e estado Git conferidos.
- Backups adicionais por etapa: `20261209T184048Z/before-tests`, `20261209T184534Z/before-death-lock`, `20261209T185456Z/before-menu-integration`, `20261209T185744Z/before-save-verification`, `20261209T185854Z/before-contract-fix`, `20261209T190414Z/before-final-report`, `20261209T190532Z/before-dialog-polish` e `20261209T190613Z/before-report-update`. Os hashes dos arquivos copiados conferiram em cada etapa.

## Auditoria e correções

- O projeto declara Godot 4.3 e usa renderer `GL Compatibility`. A orientação está configurada para paisagem; o preset Android visa ARM64, SDK 34 e APK de depuração.
- A tela inicial agora usa o front-end que já existia no projeto; `scenes/main.tscn` continua sendo a cena de jogo. O fluxo de visitante abre o menu.
- A opção “Novo Jogo” agora pede confirmação. Se existir save, o jogo copia `user://tobi_breu_save.cfg` para `user://dark_world_backups/`, compara SHA-256 e só então remove o original. Se a cópia falhar ou não passar na verificação, mantém o original. Se a abertura do jogo falhar depois do reset, tenta restaurar o backup sem sobrescrever um save que já exista.
- Os botões da confirmação foram localizados em português e o fluxo bloqueia pedidos de início duplicados.
- Durante a derrota, movimento, salto e ações de gameplay por toque/teclado ficam bloqueados até o respawn.
- A arte, as cenas originais do mundo, texturas e arquivos de recursos visuais não foram modificados. Foi adicionada uma cena de front-end que usa o script de interface existente.
- Contratos automatizados do workflow Android foram alinhados ao workflow atual. O teste de dimensões PNG passou a ler IHDR com Python padrão e deixou de depender de Pillow.
- A primeira compilação Android no GitHub Actions ficou parada instalando o template Gradle. Como o projeto usa o APK padrão do Godot e não depende de plugins Android, o workflow foi simplificado para exportar pelo template pré-compilado, sem a instalação Gradle.
- O primeiro log real do Godot 4.3 revelou erros GDScript existentes (`ConeMesh`, tipos inferidos e variáveis usadas antes de declaração); foram corrigidos. A validação seguinte passou pela análise dos scripts, mas apontou opções Min/Target SDK que só podem ser usadas com Gradle. Essas opções foram removidas do preset para o exportador APK padrão.
- A compilação GitHub Actions nº 1305 passou: importação Godot e abertura das cenas frontend e jogo em OpenGL virtual sem erros. O APK ARM64 de depuração foi gerado e contém `AndroidManifest.xml`, biblioteca `arm64-v8a` e dados das cenas.
- Durante uma atualização do relatório, o arquivo foi brevemente recriado; a versão anterior está preservada em `../dark-world-backups/20261209T190414Z/before-final-report/`. Nenhum arquivo original do jogo foi apagado.

## Problemas e pendências

- Não há executável Godot 4.3, Java, Android SDK ou `adb` neste ambiente. A sintaxe GDScript, abertura de cenas, compilação do shader e execução Android não foram verificadas no motor.
- O APK de depuração foi gerado e validado como arquivo. Ainda falta instalá-lo e testar o jogo em um aparelho Android; este ambiente não tem dispositivo conectado.
- Ataques usam distância/direção sem checagem de linha de visão; impactos através de obstáculos continuam possíveis e precisam de teste no jogo.
- A IA dos inimigos usa perseguição direta, sem pathfinding. Animações e modelos são majoritariamente procedurais; GLBs externos seguem ausentes, incluindo `ancient_tree.glb`, que tem fallback procedural.
- Login Google e multiplayer continuam placeholders. Controles, HUD e desempenho precisam de teste em Android físico; não houve ajuste visual ou perfil de desempenho nesta etapa.
- O workflow `.github/workflows/extrair-projeto.yml` tem permissão para criar commit e fazer push; foi mantido intacto e não acionado manualmente.

## Testes realizados

- Antes da correção: 74 testes declarados; 71 passaram, 2 falharam por expectativas antigas de workflow e 1 erro ocorreu pela dependência Pillow ausente.
- Depois das correções: `python3 -m unittest discover -s tests -v` — **77 testes passaram**.
- `python3 tools/validate_project.py` — passou; ele não compila GDScript nem carrega cenas.
- `git diff --check` — passou.
- GitHub Actions nº 1305 — importação Godot concluída; cenas `frontend.tscn` e `main.tscn` iniciaram em OpenGL virtual por 120 quadros cada sem mensagens de erro; exportação Android concluída. Artefato `TobiEBreu-APK`: 24.993.656 bytes; APK: 25.236.629 bytes; SHA-256 `9a9853dfc3d1100bb8c5aa0b0c1b9bf43f8e6fe95dedf2ecb10e4201020023a7`. ZIP íntegro, manifesto presente e `lib/arm64-v8a/libgodot_android.so` incluída.
- Execução em aparelho e interação real de toque não foram testadas.
- Varredura estática de caminhos `res://` — nenhuma referência obrigatória ausente. O GLB opcional da Árvore Anciã segue coberto por fallback.
- A existência e a assinatura das APIs `ConfirmationDialog`, `DirAccess` e `FileAccess.get_sha256` foram conferidas na [documentação Godot 4.3 de ConfirmationDialog](https://docs.godotengine.org/en/4.3/classes/class_confirmationdialog.html), [DirAccess](https://docs.godotengine.org/en/4.3/classes/class_diraccess.html) e [FileAccess](https://docs.godotengine.org/en/4.3/classes/class_fileaccess.html). Isso não substitui executar o projeto no motor.

## Arquivos alterados

- `project.godot`
- `scenes/frontend.tscn` (novo)
- `scripts/frontend_ui.gd`
- `scripts/player.gd`
- `scripts/world.gd`
- `tests/test_gameplay_contracts.py`
- `DARK-WORLD-MANUTENCAO-2026-12-09.md`

## Próximas tarefas

1. Abrir/importar no Godot 4.3, corrigir qualquer erro de parser e validar as duas cenas.
2. Exercitar fluxo de menu e save em perfil de teste, controles, combate, colisões, missões e respawn.
3. Testar toque, resolução, orientação e desempenho em aparelho Android.
4. Com Godot, Java e SDK Android disponíveis, exportar e instalar o APK ARM64 de depuração.
5. Revisar os impactos de ataques através de obstáculos e a navegação dos inimigos; preservar o estilo visual original.
