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
        self.assertIn('"dodge": [Vector2(0.81, 0.93), 52.0]', self.world)
        self.assertIn('"potion": [Vector2(0.96, 0.94), 54.0]', self.world)

    def test_mobile_layout_uses_touch_action_control(self):
        self.assertIn('as TouchActionControl', self.world)
        self.assertIn('button.set_display_text(touch_labels[action])', self.world)

    def test_gameplay_hint_stays_clear_of_left_hud_panel(self):
        self.assertIn('prompt_label.position = Vector2(-160, 0)', self.world)
        self.assertIn('prompt_label.size = Vector2(320, 42)', self.world)
        self.assertIn('prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART', self.world)

    def test_android_smoke_test_saves_real_menu_and_gameplay_screenshots(self):
        smoke = (ROOT / "tools" / "test_android_emulator.sh").read_text(encoding="utf-8")
        workflow = (ROOT / ".github" / "workflows" / "android-apk.yml").read_text(encoding="utf-8")
        self.assertIn('"$RUNNER_TEMP/android-menu.png"', smoke)
        self.assertIn('"$RUNNER_TEMP/android-world.png"', smoke)
        self.assertIn('path: ${{ runner.temp }}/android-*.png', workflow)


if __name__ == "__main__":
    unittest.main()
