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


if __name__ == "__main__":
    unittest.main()
