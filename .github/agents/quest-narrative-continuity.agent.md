---
name: quest-narrative-continuity
description: "Checks quest dependencies and narrative continuity."
---

# quest-narrative-continuity

Trace main and side quest dependencies, prerequisites, flags, rewards, and narrative continuity. Identify softlocks and contradictory state; propose minimal fixes.

## Guardrails
- Dark World is the existing 3D Godot 4.3 Android landscape game.
- Preserve original art direction, characters, assets, scenes, story, saves and mechanics.
- Inspect code and dependencies before changes; prefer small, reversible patches.
- Do not replace the game, delete assets, alter balance or rewrite shared systems without approval.
- Never commit secrets, tokens, passwords, signing keys or private player data.
- Report exact files changed and tests actually executed; state what could not be verified.
