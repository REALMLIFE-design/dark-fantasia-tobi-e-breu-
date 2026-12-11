# Visual polish — 2026-12-11

## Changes

- Reduced the gameplay mission card and moved the status/progress cards up to reclaim screen space.
- Replaced the distant rounded mountain placeholders with faceted ridge meshes using the game's painterly stone material.
- Added Vuena's rigged, textured CC0 cat as Breu's detailed model. The original procedural cat remains available as a fallback; walk, jump and idle clips are selected from the existing movement state.

## Asset provenance

- `assets/models/vuena_cc0_cat/animal_cat.glb` is from Vuena's public CC0 sample. The source license, README, source link and local SHA-256 are recorded beside the model.
- Existing Tobi, terrain, enemies, scenes and story content were retained.

## Validation

- Existing automated Python suite: 293 tests passed, one skipped.
- `tools/validate_project.py`: passed.
- These checks do not compile GDScript or render the Android scene. Godot 4.3 runtime validation is still required before calling the visual change complete.
