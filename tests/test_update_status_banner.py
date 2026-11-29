from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
LOGIN = ROOT / "scripts" / "login_screen.gd"


class UpdateStatusBannerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = LOGIN.read_text(encoding="utf-8")

    def test_login_screen_keeps_update_status_visible_after_bootstrap(self):
        self.assertIn("UpdateManager.status_changed.connect(_on_update_status_changed)", self.source)
        self.assertIn("UpdateManager.get_status()", self.source)
        self.assertIn("func _on_update_status_changed(message: String)", self.source)
        self.assertIn("_add_update_status_label(content)", self.source)
        self.assertIn("_add_update_status_label(form)", self.source)
        self.assertIn("update_status_label.visible = should_show", self.source)


if __name__ == "__main__":
    unittest.main()
