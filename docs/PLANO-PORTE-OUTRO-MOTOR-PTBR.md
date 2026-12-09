# Plano de porte do Dark World para outro motor — PT-BR (dez 2026)

Documento pedido pelo usuário ("duplicar o jogo e portar a versão duplicada para outro motor, convertendo texturas e modelos 3D o melhor possível"). **O jogo original em Godot 4.3 permanece intacto** — este plano opera sobre a versão duplicada congelada na branch `port/duplicate-baseline-2026-12-09`.

## 1. O que foi auditado (evidências)

| Conjunto | Volume | Porta direto? |
|---|---|---|
| Modelos 3D | GLB/GLTF (`assets/models/`, `assets/plugin_imports/thrixel/`, `assets/external_packs/itch_dark_dungeon/`) — Tobi Quaternius em peças GLTF, guardião cervo, obeliscos, dungeon completa | ✅ Sim — glTF 2.0 é o formato universal (Unity, Unreal, Bevy, Three.js, libGDX) |
| Texturas | PNG/JPG (`assets/textures/`, atlas painterly, HUD, atlas do mundo) | ✅ Sim — PNG/JPG entra em qualquer motor sem conversão |
| Mundo/scripts | `world.gd` (~6.000 linhas), `enemy.gd` (775), `player.gd` (575), + 17 scripts auxiliares | ❌ Reescrita total — GDScript não existe fora do Godot |
| Shaders | `painter_material.gdshader`, `aqueduct_stone.gdshader` (Godot Shading Language) | ❌ Reescrita na linguagem do motor alvo |
| Cenas/IO | `.tscn`, saves `.cfg`, autoloads, HTTPRequest de assets | ❌ Reescrita com APIs do motor alvo |
| Total de assets | 435 MB | — |

## 2. Realidade honesta do esforço

- **Porte completo fiel**: semanas a meses. Não existe conversor automático de GDScript; cada sistema (combate, saves, missões, Guilda, relacionamentos, culling, clima, dia/noite, HUD touch) é reescrito à mão e re-testado.
- **Nesta sessão não é possível** entregar o jogo completo em outro motor. Entregar "meio porte" sem testes seria violar a regra de transparência do dossiê.
- **Editores proprietários**: Unity e Unreal exigem editor gráfico/SDK que não roda neste ambiente; um porte nesses motores teria que ser feito em máquina do usuário ou CI limitado.

## 3. Motores candidatos para Android (avaliação)

| Motor | Pró | Contra | APK via CI? |
|---|---|---|---|
| **Godot 4.3 (atual, otimizado)** | Jogo já pronto; perfil low-memory existente; culling novo | Percepção de desempenho não medida em aparelho | ✅ Workflow já existe |
| **libGDX (Java)** | 100% código, leve, maduro em Android, CI simples (Gradle) | 3D mais "na mão"; reescrita total | ✅ Sim |
| **Unity (C#)** | Melhor toolchain mobile, loja de assets | Editor obrigatório (não roda aqui); licença; reescrita total | ⚠️ Só com editor/licença do usuário |
| **Bevy (Rust)** | Moderno, rápido, código puro | Android ainda trabalhoso; ecossistema 3D imaturo | ⚠️ Complicado |
| **Unreal** | Gráfico de ponta | Pesado demais para celular modesto; editor obrigatório | ⚠️ Não recomendado |

## 4. Plano por fases (qualquer motor)

1. **Fase 0 — Congelado (✅ feito):** branch `port/duplicate-baseline-2026-12-09` preserva o jogo completo intocado.
2. **Fase 1 — Kit de migração:** inventário completo de assets (GLB/PNG/JPG) com nomes, papéis e destino; conversão de formatos se o alvo exigir.
3. **Fase 2 — Vertical slice:** motor alvo renderizando um trecho do mundo com Tobi movendo por joystick touch, 1 inimigo e 1 golpe — APK de teste no CI.
4. **Fase 3 — Sistemas núcleo:** combate, save (formato novo), missões, HUD.
5. **Fase 4 — Conteúdo:** regiões, NPCs, Guilda, princesa, chefes.
6. **Fase 5 — Paridade e release:** regressões, desempenho, checklist.

## 5. Recomendação da Vibe Code

1. **Antes de portar: medir.** Mesclar a pilha, gerar o APK atual e testar no celular — a troca de motor sem dados pode ser meses de trabalho para resolver um problema que otimização resolve em dias.
2. **Se o porte for aprovado com dados na mão:** libGDX é o único alvo 100% executável por CI neste fluxo de trabalho; Unity só entra se o usuário puder rodar o editor na máquina dele.
3. O jogo original em Godot **nunca é apagado** — o porte vive em branches `port/**` paralelas.
