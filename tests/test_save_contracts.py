from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "scripts" / "world.gd"


def function_block(source: str, name: str) -> str:
    match = re.search(
        rf"(?ms)^func {re.escape(name)}\(.*?(?=^func |\Z)",
        source,
    )
    if not match:
        raise AssertionError(f"Função ausente: {name}")
    return match.group(0)


class SaveTransactionSafetyTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = WORLD.read_text(encoding="utf-8")
        cls.save = function_block(cls.source, "_save_game")
        cls.load = function_block(cls.source, "_load_save")

    def test_save_never_deletes_existing_save_or_temp_files(self):
        self.assertNotIn("DirAccess.remove_absolute", self.save)
        self.assertNotIn("DirAccess.remove_absolute", self.load)

    def test_save_uses_unique_temp_and_validates_before_replacement(self):
        self.assertIn('_unique_save_file_path(save_path + ".tmp")', self.save)
        self.assertIn("verification.load(temp_path)", self.save)
        self.assertLess(self.save.index("verification.load(temp_path)"), self.save.index("DirAccess.rename_absolute"))

    def test_previous_save_is_moved_to_verified_backup_before_new_save(self):
        self.assertIn('var backup_path := save_path + ".bak"', self.save)
        self.assertIn("DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(backup_path))", self.save)
        self.assertIn("backup_verification.load(backup_path)", self.save)
        self.assertLess(self.save.index("backup_verification.load(backup_path)"), self.save.index("DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path)"))

    def test_existing_backup_is_archived_without_overwrite(self):
        self.assertIn('_unique_save_file_path(backup_path + ".archive")', self.save)
        self.assertIn("DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_path)", self.save)

    def test_failed_save_swap_restores_previous_save(self):
        self.assertIn("swap_restore_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(save_path))", self.save)

    def test_invalid_main_save_is_archived_before_backup_restore(self):
        self.assertIn('_unique_save_file_path(save_path + ".corrupt")', self.load)
        self.assertIn("DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(corrupt_path))", self.load)
        self.assertIn("DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(save_path))", self.load)


    def test_saving_is_blocked_until_world_and_intro_are_ready(self):
        self.assertIn("var _world_ready_for_saving := false", self.source)
        self.assertIn("_world_ready_for_saving = true", self.source)
        self.assertLess(self.source.index("await STORY_CUTSCENES.play_intro(self)"), self.source.index("_world_ready_for_saving = true"))
        self.assertIn("if not _world_ready_for_saving:", self.save)
        self.assertLess(self.save.index("if not _world_ready_for_saving:"), self.save.index("var cfg := ConfigFile.new()"))


if __name__ == "__main__":
    unittest.main()
