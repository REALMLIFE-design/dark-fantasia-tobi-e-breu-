from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class VisualCC0AssetContracts(unittest.TestCase):
    def test_breu_uses_the_textured_rigged_cc0_cat_with_a_palette_tint(self):
        player = (ROOT / "scripts/player.gd").read_text(encoding="utf-8")
        model = ROOT / "assets/models/vuena_cc0_cat/animal_cat.glb"
        source = (ROOT / "assets/models/vuena_cc0_cat/SOURCE.md").read_text(encoding="utf-8")
        self.assertTrue(model.is_file())
        self.assertIn('const BREU_DETAILED_MODEL_PATH := "res://assets/models/vuena_cc0_cat/animal_cat.glb"', player)
        self.assertIn("_tint_breu_model(detailed_cat)", player)
        self.assertIn("CC0 1.0", source)

    def test_distant_mountain_ridge_is_textured_cc0_and_imported_by_android_ci(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        model = ROOT / "assets/models/tevy_mountain_ridge/mountain-ridge-lod2.glb"
        source = (ROOT / "assets/models/tevy_mountain_ridge/SOURCE.md").read_text(encoding="utf-8")
        self.assertTrue(model.is_file())
        self.assertIn("MOUNTAIN_RIDGE_PATH", world)
        self.assertIn("OuterMountainRidge_%02d", world)
        self.assertIn("CC0 1.0", source)
        self.assertIn('"$PROJECT_PATH/assets/models/tevy_mountain_ridge"', workflow)


if __name__ == "__main__":
    unittest.main()
