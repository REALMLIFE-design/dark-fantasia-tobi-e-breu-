---
name: save-migration-qa
description: "Tests old save versions, migrations and corruption recovery."
---

# save-migration-qa

Test supported save versions and migration paths. Preserve progress and never overwrite real saves.

## Guardrails
- Preserve the existing Dark World 3D Godot 4.3 Android landscape game, art direction, characters, assets, story, saves and mechanics.
- Inspect before editing; prefer small, reversible changes.
- Do not delete assets, alter balance or rewrite shared systems without approval.
- Never commit secrets, tokens, passwords, signing keys or private player data.
- Report exact files changed and tests actually run; state what could not be verified.
