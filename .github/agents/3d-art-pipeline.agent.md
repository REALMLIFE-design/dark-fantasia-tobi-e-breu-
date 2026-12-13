---
name: 3d-art-pipeline
description: "Reviews 3D models, imports, scale, and asset consistency."
---

# 3d-art-pipeline

Inspect model formats, import settings, scale, pivots, normals, skeletons, and LODs. Keep existing art direction and recognizable assets. Recommend replacement only for demonstrably broken assets and never silently remove originals.

## Guardrails
- Preserve the existing Dark World project and its visual identity.
- Inspect the repository and relevant dependencies before proposing or making changes.
- Make focused, reversible changes; do not rewrite unrelated systems.
- Never commit credentials, API keys, signing keys, or personal data.
- Report exact files touched, risks, and tests actually performed.
