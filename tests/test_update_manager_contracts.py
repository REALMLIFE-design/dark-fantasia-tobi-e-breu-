from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
UPDATE_MANAGER = ROOT / "scripts" / "update_manager.gd"
WORLD = ROOT / "scripts" / "world.gd"
RUNTIME_TEST = ROOT / "tests" / "test_update_manager_runtime.gd"


class UpdateManagerRollbackContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = UPDATE_MANAGER.read_text(encoding="utf-8")
        cls.world = WORLD.read_text(encoding="utf-8")
        cls.runtime_test = RUNTIME_TEST.read_text(encoding="utf-8")

    def test_existing_packs_are_archived_instead_of_deleted(self):
        self.assertNotIn("DirAccess.remove_absolute", self.source)
        self.assertIn("func _archive_file", self.source)
        self.assertIn("DirAccess.rename_absolute", self.source)
        self.assertIn("PREVIOUS_PACK_PATH", self.source)

    def test_updates_are_staged_separately_from_the_active_pack(self):
        self.assertIn("STAGED_PACK_PATH", self.source)
        self.assertIn("STAGED_VERSION_PATH", self.source)
        check = self.source[self.source.index("func _check_for_updates"):self.source.index("func _get_installed_version")]
        self.assertIn("STAGED_PACK_PATH", check)
        self.assertNotIn("ProjectSettings.load_resource_pack", check)

    def test_unconfirmed_boot_rolls_back_to_previous_patch(self):
        self.assertIn("BOOT_PENDING_PATH", self.source)
        self.assertIn("func _recover_unconfirmed_patch", self.source)
        self.assertIn("func _restore_previous_patch", self.source)
        self.assertIn("func confirm_boot", self.source)
        self.assertIn("UpdateManager.confirm_boot()", self.world)
        self.assertLess(self.world.index("await STORY_CUTSCENES.play_intro(self)"), self.world.index("UpdateManager.confirm_boot()"))
        self.assertLess(self.world.index("UpdateManager.confirm_boot()"), self.world.index("TOBI_BREU_BOOT_READY"))

    def test_patch_download_streams_to_disk_instead_of_memory(self):
        check = self.source[self.source.index("func _check_for_updates"):self.source.index("func _get_installed_version")]
        self.assertIn("_http_download(download_url, TEMP_PACK_PATH)", check)
        self.assertIn("request_node.download_file = ProjectSettings.globalize_path(destination_path)", self.source)
        self.assertNotIn("var pack_bytes: PackedByteArray", check)
        self.assertIn("_sha256_file(TEMP_PACK_PATH)", check)

    def test_installed_version_metadata_is_archived_before_replacement(self):
        self.assertIn("func _write_installed_version(version: String)", self.source)
        self.assertIn('_archive_file(INSTALLED_VERSION_PATH, "previous_version")', self.source)
        self.assertIn('_write_text(PENDING_VERSION_PATH, _get_installed_version())', self.source)

    def test_download_file_hash_is_checked_in_chunks(self):
        self.assertIn("func _sha256_file(path: String)", self.source)
        self.assertIn("file.get_buffer(chunk_size)", self.source)
        self.assertNotIn("FileAccess.get_file_as_bytes(TEMP_PACK_PATH)", self.source)

    def test_godot_runtime_test_exercises_promotion_and_boot_rollback(self):
        self.assertIn('manager.call("_promote_staged_patch")', self.runtime_test)
        self.assertIn('manager.call("_recover_unconfirmed_patch")', self.runtime_test)
        self.assertIn("TOBI_OTA_ROLLBACK_FILE_TESTS_PASSED", self.runtime_test)
        self.assertIn("runtime_test_cleanup", self.runtime_test)

    def test_invalid_patch_is_quarantined_and_previous_pack_is_restored(self):
        self.assertIn('_archive_file(PENDING_PACK_PATH, "invalid_pack")', self.source)
        self.assertIn('_restore_previous_patch("invalid_pack")', self.source)
        self.assertIn("PREVIOUS_VERSION_PATH", self.source)


if __name__ == "__main__":
    unittest.main()
