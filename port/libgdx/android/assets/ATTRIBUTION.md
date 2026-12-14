# Atribuição de assets — porte libGDX do Dark World

## Modelos de demônio (Modo Demoninho) — `models/demoninho/`

- **Arquivos:** `demon.glb`, `fire_demon.glb`, `ice_demon.glb`
- **Licença:** CC0 1.0 (domínio público — uso livre, sem atribuição obrigatória)
- **Origem:** pack `codepawl-pixel-art-atlas-models` do repositório
  [series-ai/jam-ready-assets](https://github.com/series-ai/jam-ready-assets),
  `License.txt` com `SPDX-License-Identifier: CC0-1.0` incluído ao lado dos modelos.
- **Processamento:** os GLBs originais usavam compressão `EXT_meshopt_compression`
  (que o gdx-gltf não decodifica). Foram convertidos para GLB plano (float32, sem
  extensões obrigatórias) com decode meshopt via `meshoptimizer` (Python) —
  geometria, normais e textura 16×16 embutida preservadas.

## Ícones de HUD — `icons/`

- **Arquivos:** `icon_potion.png`, `icon_fragment.png`, `icon_skull.png`,
  `icon_sword.png`, `icon_shield.png`
- **Origem:** packs de ícones **fornecidos pelo dono do projeto** (previews
  PIXARTS-STORE enviados no chat), recortados automaticamente dos grids.
  São assets do próprio usuário — nenhum asset original foi substituído.
- **Formato:** PNG 128×128, branco com alpha (a cor final é aplicada no HUD).

## Modelos GLB originais — `models/`

- `hero_knight.glb`, `crab_river.glb`, `wraith_drowned.glb`, `guardian_stag.glb`
- Originais do repositório do jogo (assets do usuário), sem alterações.
