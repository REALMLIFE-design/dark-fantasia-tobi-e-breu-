# Visual polish — 2026-12-11

## Changes

- Reduced the gameplay mission card and moved the status/progress cards up to reclaim screen space.
- Replaced the cone-like mountain wall with a textured, 3,000-triangle forested ridge model (CC0 LOD2) repeated around the distant horizon. The smaller faceted fallback remains available if import fails.
- Added Vuena's rigged, textured CC0 cat as Breu's detailed model, tinted charcoal-blue to match the existing character palette. The original procedural cat remains available as a fallback; walk, jump and idle clips follow the existing movement state.
- Reduced the quest card again and removed its extra kicker row so the objective takes less screen space.
- Tested the downloaded dark-fantasy frame on the HUD cards; the Android capture showed distracting stripes, so the cards remain compact and dark while the bundled textured bar fills are used instead.
- Moved the moss and soil PBR materials onto the main forest floor and opening trail, where players see them from the start; the former distant biome accents are retained.
- Promoted only the downloaded rounded-stone albedo and normal maps needed by the opening gate from the source-only folder. The original downloaded files remain untouched.
- Tightened the card stack to return more of the gameplay screen to view; mobile action buttons remain circular.

## Asset provenance

- `assets/models/vuena_cc0_cat/animal_cat.glb` is from Vuena's public CC0 sample. The source license, README, source link and local SHA-256 are recorded beside the model.
- `assets/models/tevy_mountain_ridge/mountain-ridge-lod2.glb` is Tevy's pinned CC0 LOD2 asset. Its source link, dimensions, triangle count, license and local SHA-256 are recorded beside it.
- The 142 downloaded image references in `assets/textures/user_submitted_source/` are hidden from Godot by `.gdignore` and excluded from APK export. This pass references only two selected copies in `assets/textures/runtime/`; the rest remain preserved as received.
- Existing Tobi, terrain, enemies, scenes and story content were retained.

## Validation

- Existing automated Python suite: 295 tests passed, one skipped.
- `tools/validate_project.py`: passed.
- GitHub Actions run 1356 completed Godot 4.3 project import, startup and 3D-world smoke checks, Android APK build/signing, and emulator APK smoke checks successfully.
- The captured Android gameplay screenshot shows the forested mountain ridge, Tobi and Breu in the scene, touch controls, and the compact mission/status/progress cards. Screenshots and build output are in the workflow artifacts for run 1356; they are not tracked in the game repository.
- The detailed Tobi character model and detailed models for the distant creatures remain follow-up work; this pass adds the detailed cat and mountain ridge without replacing original characters or scenes.
