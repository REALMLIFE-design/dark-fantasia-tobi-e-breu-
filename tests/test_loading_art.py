from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
BOOTSTRAP = ROOT / "scripts" / "update_bootstrap.gd"
ART = ROOT / "assets" / "art" / "loading_azulan.svg"


class LoadingArtworkTests(unittest.TestCase):
    def test_bootstrap_reuses_original_azulan_vector_art(self):
        source = BOOTSTRAP.read_text(encoding="utf-8")
        self.assertTrue(ART.exists())
        self.assertIn('res://assets/art/loading_azulan.svg', source)
        self.assertIn('get_node_or_null("Background")', source)
        self.assertIn("TextureRect.new()", source)
        self.assertIn("TextureRect.STRETCH_KEEP_ASPECT_COVERED", source)
        self.assertIn("background.add_child(artwork)", source)
        self.assertIn("AzulanBootstrapShade", source)
        self.assertIn("BootstrapAtmosphere.new()", source)


if __name__ == "__main__":
    unittest.main()
