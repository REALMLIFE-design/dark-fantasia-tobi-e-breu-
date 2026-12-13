---
name: glb-audit
description: Audita modelos GLB do projeto Dark World por dentro (chunks JSON/binários) para checar animações, skins, meshes e peso antes de levar ao porte. Use ao escolher novos modelos 3D.
---

# Auditoria de GLB (parse binário)

## Quando usar
Antes de copiar qualquer GLB para `port/libgdx/android/assets/models/`.

## Peso (primeiro filtro)
```bash
du -h <arquivo.glb>
```
Limite prático de APK: ~5 MB por modelo. Precedente: `cracked-runic-circle.glb` (20 MB) foi **descartado** por peso.

## Parse do chunk JSON (Python, sem dependência)
```python
import struct, json
with open(path, "rb") as f:
    magic, version, length = struct.unpack("<III", f.read(12))
    assert magic == 0x46546C67  # "glTF"
    chunk_len, chunk_type = struct.unpack("<II", f.read(8))
    data = json.loads(f.read(chunk_len))
print("animações:", len(data.get("animations", [])))
print("skins:", len(data.get("skins", [])))
print("meshes:", len(data.get("meshes", [])))
```

## Fatos já descobertos neste projeto
- Os 4 GLBs de personagens (`hero_knight`, `crab_river`, `wraith_drowned`, `guardian_stag`) têm **0 clipes de animação, só skins** → fatia de animações é INVIÁVEL sem modelos novos animados. Não prometa animação.
- Carga no porte: `new GLBLoader().load(Gdx.files.internal(path)).scene.model` (gdx-gltf 2.3.0, JitPack sem prefixo "v").
- Normalização de escala no jogo: `PortModels.normalizeToHeight(instance, targetHeight)` via BoundingBox.

## Regra
Nada de substituir ou gerar modelo. Se o GLB não serve, declare a lacuna e siga com o fallback (`PortModels.loadOrBox`).
