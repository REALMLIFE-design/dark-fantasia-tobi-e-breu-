from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class LoginAndLobbyContractTests(unittest.TestCase):
    def test_bootstrap_opens_login_before_main_menu(self):
        source = (ROOT / "scripts/update_bootstrap.gd").read_text(encoding="utf-8")
        self.assertIn('change_scene_to_file("res://scenes/login.tscn")', source)

    def test_login_has_guest_path_and_google_setup_is_honest(self):
        source = (ROOT / "scripts/login_screen.gd").read_text(encoding="utf-8")
        self.assertIn("GOOGLE • DEPOIS", source)
        self.assertIn("SupabaseAuth.sign_in", source)
        self.assertIn("SupabaseAuth.sign_up", source)
        self.assertIn("JOGAR COMO CONVIDADO", source)
        self.assertIn("O login Google ficará para uma etapa posterior", source)
        self.assertNotIn("service_role", source.lower())
        self.assertNotIn("service_role", source.lower())

    def test_lobby_is_connected_from_menu_and_has_friend_room_sections(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        lobby = (ROOT / "scripts/friends_lobby.gd").read_text(encoding="utf-8")
        self.assertIn('res://scenes/friends_lobby.tscn', menu)
        self.assertIn("change_scene_to_packed(lobby)", menu)
        self.assertIn("SEUS AMIGOS", lobby)
        self.assertIn("PEDIDOS DE AMIZADE", lobby)
        self.assertIn("CRIAR SALA PRIVADA", lobby)
        self.assertIn("ENTRAR COM CÓDIGO", lobby)

    def test_loading_and_login_art_are_present(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        login = (ROOT / "scripts/login_screen.gd").read_text(encoding="utf-8")
        self.assertIn("loading_azulan.svg", menu)
        self.assertIn("OriginalAzulanMenuArtwork", menu)
        self.assertIn("login_portal.svg", login)
        self.assertIn("_build_landscape_login", login)
        self.assertIn("_build_landscape_lobby", (ROOT / "scripts/friends_lobby.gd").read_text(encoding="utf-8"))
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('load("res://assets/art/loading_azulan.svg")', world)
        self.assertIn("landscape_loading", world)
        self.assertTrue((ROOT / "assets/art/friends_lobby.svg").is_file())
        self.assertTrue((ROOT / "assets/art/loading_azulan.svg").is_file())


    def test_auth_restores_rotating_refresh_token_after_app_restart(self):
        source = (ROOT / "scripts/supabase_auth.gd").read_text(encoding="utf-8")
        self.assertIn('const SESSION_PATH := "user://dark_world_auth.cfg"', source)
        self.assertIn('config.get_value("auth", "refresh_token", "")', source)
        self.assertIn('call_deferred("refresh_session")', source)
        self.assertIn('config.set_value("auth", "refresh_token", refresh_token)', source)
        self.assertIn('config.save(SESSION_PATH)', source)
        self.assertNotIn('config.set_value("auth", "access_token"', source)

    def test_transient_auth_network_failure_preserves_saved_refresh_token(self):
        source = (ROOT / "scripts/supabase_auth.gd").read_text(encoding="utf-8")
        network_block = source.split('if result != HTTPRequest.RESULT_SUCCESS:', 1)[1].split('if response_code < 200', 1)[0]
        self.assertNotIn('_clear_session()', network_block)
        self.assertIn('response_code in [400, 401]', source)
        self.assertIn('_persist_refresh_token()', source)

    def test_sign_out_clears_persisted_refresh_token(self):
        source = (ROOT / "scripts/supabase_auth.gd").read_text(encoding="utf-8")
        clear_block = source.split('func _clear_session() -> void:', 1)[1]
        self.assertIn('refresh_token = ""', clear_block)
        self.assertIn('_persist_refresh_token()', clear_block)
        self.assertNotIn('DirAccess.remove_absolute', source)

    def test_auth_retries_session_restore_after_temporary_offline_start(self):
        source = (ROOT / "scripts/supabase_auth.gd").read_text(encoding="utf-8")
        self.assertIn('var _refresh_retry_cooldown := 0.0', source)
        self.assertIn('func _process(delta: float)', source)
        self.assertIn('if access_token.is_empty():', source)
        self.assertIn('_refresh_retry_cooldown <= 0.0', source)
        self.assertIn('_refresh_retry_cooldown = 30.0', source)



if __name__ == "__main__":
    unittest.main()
