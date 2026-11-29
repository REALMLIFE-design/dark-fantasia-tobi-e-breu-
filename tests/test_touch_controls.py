from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "scripts" / "world.gd"
TOUCH_CONTROL = ROOT / "scripts" / "touch_action_control.gd"


class AndroidMultitouchControlTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = WORLD.read_text(encoding="utf-8")
        cls.control = TOUCH_CONTROL.read_text(encoding="utf-8")

    def test_gameplay_actions_use_native_screen_touch_controls(self):
        self.assertIn("TouchActionControl.new()", self.world)
        self.assertIn("action_btn.action_pressed.connect(_touch_action)", self.world)
        self.assertNotIn('var action_btn := Button.new()', self.world)

    def test_touch_controls_track_independent_pointer_ids(self):
        self.assertIn("var _active_pointers: Dictionary = {}", self.control)
        self.assertIn("event is InputEventScreenTouch", self.control)
        self.assertIn("_active_pointers.has(event.index)", self.control)
        self.assertIn("_active_pointers.erase(event.index)", self.control)

    def test_emulated_mouse_events_do_not_duplicate_touch_actions(self):
        self.assertIn("InputEvent.DEVICE_ID_EMULATION", self.control)
        self.assertIn("accept_event()", self.control)

    def test_landscape_action_buttons_keep_bottom_safe_margin(self):
        self.assertIn('"dodge": [Vector2(0.78, 0.90), 54.0]', self.world)
        self.assertIn('"potion": [Vector2(0.96, 0.90), 54.0]', self.world)

    def test_mobile_layout_uses_touch_action_control(self):
        self.assertIn('as TouchActionControl', self.world)
        self.assertIn('button.set_display_text(touch_labels[action])', self.world)

    def test_touch_action_labels_fit_compact_landscape_buttons(self):
        world = self.world
        for label in ['"attack":"⚔\\nATQ"', '"jump":"↟\\nPUL"', '"interact":"E\\nINT"', '"dodge":"◇\\nESQ"', '"potion":"✚\\nVID"', '"upgrade":"⚒\\nFOR"', '"shadow":"✦\\nSOM"', '"guard":"◉\\nDEF"']:
            with self.subTest(label=label):
                self.assertIn(label, world)
        self.assertIn("TextServer.AUTOWRAP_OFF", self.control)
        self.assertIn("_label.clip_text = true", self.control)



if __name__ == "__main__":
    unittest.main()
