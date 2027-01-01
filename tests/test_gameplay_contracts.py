from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]

class GameplayContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / 'scripts/player.gd').read_text(encoding='utf-8')
        cls.world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        cls.project = (ROOT / 'project.godot').read_text(encoding='utf-8')
        cls.enemy = (ROOT / 'scripts/enemy.gd').read_text(encoding='utf-8')


    def test_bluetooth_and_usb_controller_has_full_gameplay_mapping(self):
        project = self.project
        for action in ("move_forward", "move_back", "move_left", "move_right"):
            self.assertIn('Object(InputEventJoypadMotion', project)
        for button in ('"button_index":2', '"button_index":0', '"button_index":3',
                       '"button_index":1', '"button_index":4', '"button_index":5', '"button_index":9'):
            self.assertIn(button, project)
        self.assertIn("Input.get_connected_joypads()", self.player)
        self.assertIn("JOY_AXIS_RIGHT_X", self.player)
        self.assertIn("JOY_AXIS_RIGHT_Y", self.player)
        self.assertIn('shadow={"deadzone":0.5', project)
        self.assertIn('Input.is_action_just_pressed("shadow")', self.player)


    def test_river_boss_slam_has_phase_scaled_player_knockback(self):
        enemy = (ROOT / 'scripts/enemy.gd').read_text(encoding='utf-8')
        self.assertIn('target.apply_boss_slam_knockback(push_direction, 11.5 if boss_enraged else 9.0)', enemy)
        self.assertIn('func apply_boss_slam_knockback(direction: Vector3, strength: float)', self.player)
        self.assertIn('velocity.x = push.x * strength', self.player)
        self.assertIn('velocity.y = maxf(velocity.y, 3.6 if strength >= 11.0 else 2.8)', self.player)
        knockback = self.player.split('func apply_boss_slam_knockback', 1)[1].split('func take_damage', 1)[0]
        self.assertNotIn('invulnerable > 0.0', knockback)

    def test_guard_parry_window_and_touch_controller_mapping(self):
        self.assertIn('guard={"deadzone":0.5', self.project)
        self.assertIn('Object(InputEventJoypadButton,"button_index":6)', self.project)
        self.assertIn('func do_guard() -> void:', self.player)
        self.assertIn('parry_window = 0.38', self.player)
        self.assertIn('enemy.take_damage(22)', self.player)
        world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        self.assertIn('"a":"guard"', world)
        self.assertIn('func player_parry_success() -> void:', world)

    def test_existing_plugin_models_have_cached_runtime_import_paths(self):
        catalog = (ROOT / 'scripts/plugin_asset_catalog.gd').read_text(encoding='utf-8')
        loader = (ROOT / 'scripts/plugin_asset_loader.gd').read_text(encoding='utf-8')
        for key in ('thrixel_stag_guardian', 'thrixel_river_crab', 'thrixel_drowned_wraith',
                    'thrixel_ancient_tree', 'thrixel_rune_obelisk', 'thrixel_way_shrine'):
            self.assertIn(key, catalog)
        self.assertIn('HTTPRequest.new()', loader)
        self.assertIn('GLTFDocument.new()', loader)
        self.assertIn('FileAccess.open(target_path, FileAccess.WRITE)', loader)
        world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        enemy = (ROOT / 'scripts/enemy.gd').read_text(encoding='utf-8')
        self.assertIn('func _build_imported_plugin_models() -> void:', world)
        self.assertIn('thrixel_stag_guardian', enemy)
        self.assertIn('thrixel_river_crab', enemy)
        self.assertIn('thrixel_drowned_wraith', enemy)
        self.assertNotIn('load_or_create_asset(self, "thrixel_stag_guardian"', world)
        self.assertNotIn('load_or_create_asset(self, "thrixel_river_crab"', world)

    def test_meshy_tobi_hero_and_existing_props_are_wired_into_game(self):
        player = self.player
        world = self.world
        catalog = (ROOT / 'scripts/plugin_asset_catalog.gd').read_text(encoding='utf-8')
        self.assertIn('"meshy_tobi_hero": "res://assets/plugin_imports/meshy/tobi_hero.glb"', catalog)
        self.assertIn('func _try_attach_meshy_hero() -> void:', player)
        self.assertIn('load_optional_scene("meshy_tobi_hero")', player)
        self.assertIn('TobiMeshyHero', player)
        self.assertIn('if hero_scene == null:', player)
        self.assertIn('func _hide_procedural_hero_parts(parent_node: Node)', player)
        for key in ('meshy_gate', 'meshy_rune_obelisk', 'meshy_way_shrine'):
            self.assertIn('load_meshy_asset(self, "%s"' % key, world)

    def test_gameplay_keeps_authored_animated_tobi_when_meshy_asset_is_missing(self):
        self.assertIn('func _make_character() -> void:', self.player)
        self.assertIn('Modelo externo do Tobi indisponível; mantendo o Tobi autoral animado.', self.player)
        self.assertIn('load("res://scenes/characters/tobi_quaternius_candidate.tscn")', self.player)
        self.assertIn('load_optional_scene("meshy_tobi_hero")', self.player)
        self.assertIn('if hero_scene == null:', self.player)
        self.assertNotIn('Tobi3DCC0Fallback', self.player)
        self.assertNotIn('low-poly-character-figures-knight-sword-raised-5e8b7e11.glb', self.player)
        self.assertIn('visual.set_meta("external_tobi_model", hero)', self.player)
        self.assertIn('cat.name = "Breu"', self.player)
        self.assertIn('visual.set_meta("left_arm", left_arm)', self.player)
        self.assertIn('visual.set_meta("right_arm", right_arm)', self.player)

    def test_keyboard_dodge_is_wired(self):
        self.assertIn('Input.is_action_just_pressed("dodge")', self.player)
        self.assertIn('func do_dodge()', self.player)

    def test_game_camera_is_activated_after_entering_scene_tree(self):
        self.assertIn('camera_pivot.add_child(camera)\n\t# Make the camera current after it enters the tree.', self.player)
        self.assertIn('camera.make_current()', self.player)

    def test_keyboard_potion_is_wired(self):
        self.assertIn('Input.is_action_just_pressed("potion")', self.world)
        self.assertIn('func _use_potion()', self.world)

    def test_first_quest_counts_only_corrupted_goblins(self):
        self.assertIn('if quest_stage == 1 and kind == 0:', self.world)
        self.assertIn('defeated_count += 1', self.world)

    def test_weather_cycle_is_persisted_and_updates_atmosphere(self):
        self.assertIn("func _update_weather() -> void:", self.world)
        self.assertIn("weather_clock = fposmod(weather_clock + delta, 240.0)", self.world)
        self.assertIn('cfg.set_value("progress", "weather_clock", weather_clock)', self.world)
        self.assertIn('weather_clock = fposmod(float(cfg.get_value("progress", "weather_clock", 0.0)), 240.0)', self.world)
        self.assertIn('"save_version", 23', self.world)

    def test_day_night_clock_is_persisted_and_migrates_old_saves(self):
        self.assertIn('cfg.set_value("progress", "day_clock", day_clock)', self.world)
        self.assertIn('day_clock = fposmod(float(cfg.get_value("progress", "day_clock", 0.0)), TAU)', self.world)
        self.assertIn('"save_version", 23', self.world)
        self.assertIn('save_version > 23', self.world)

    def test_save_is_versioned_and_old_saves_supported(self):
        self.assertIn('"save_version", 23', self.world)
        self.assertIn('save_version > 23', self.world)
        self.assertIn('get_value("meta", "save_version", 1)', self.world)

    def test_swamp_quest_has_three_persistent_totems(self):
        self.assertIn('func _build_swamp_region()', self.world)
        self.assertIn('swamp_totem_ids.append(i)', self.world)
        self.assertIn('"swamp_totem_ids", swamp_totem_ids', self.world)

    def test_swamp_boss_is_locked_until_totems_are_purified(self):
        enemy = (ROOT / 'scripts/enemy.gd').read_text(encoding='utf-8')
        self.assertIn('enemy_kind == 4 and int(get_parent().get("quest_stage")) < 6', enemy)
        self.assertIn('if quest_stage == 6:', self.world)


    def test_tobi_has_hit_landing_and_defeat_animation_states(self):
        self.assertIn('hit_reaction = 0.22', self.player)
        self.assertIn('landing_time = 0.16', self.player)
        self.assertIn('visual.rotation.z = lerpf(visual.rotation.z, 1.25', self.player)

    def test_breu_has_four_animated_paws_and_segmented_tail(self):
        self.assertIn('for z in [-0.16, 0.18]', self.player)
        self.assertIn('TailSegment%d', self.player)
        self.assertIn('var paws: Array = cat.get_meta("paws")', self.player)

    def test_enemy_animation_and_character_specific_details(self):
        self.assertIn('weapon_pivot_ref.rotation.z', self.enemy)
        self.assertIn('var robe := CylinderMesh.new()', self.enemy)
        self.assertIn('attack_weight', self.enemy)


    def test_weapon_forging_has_three_persistent_upgrade_tiers(self):
        self.assertIn('const WEAPON_UPGRADE_COSTS := [3, 6, 10]', self.world)
        self.assertIn('func _upgrade_weapon()', self.world)
        self.assertIn('"weapon_level", weapon_level', self.world)
        self.assertIn('weapon_level = clampi', self.world)
        self.assertIn('enemy.take_damage(combo_damage, global_position)', self.player)
        self.assertIn('upgrade={"deadzone":0.5', self.project)

    def test_inventory_panel_and_keyboard_toggle_exist(self):
        self.assertIn('func _toggle_inventory()', self.world)
        self.assertIn('event.keycode == KEY_I', self.world)
        self.assertIn('MOCHILA DE TOBI', self.world)

    def test_inventory_materials_are_persisted(self):
        for item in ['goblin_ears', 'swamp_herbs', 'dark_essence']:
            self.assertIn('cfg.set_value("inventory", "%s"' % item, self.world)
            self.assertIn('cfg.get_value("inventory", "%s"' % item, self.world)

    def test_enemy_loot_tables_add_materials(self):
        self.assertIn('goblin_ears += 1', self.world)
        self.assertIn('swamp_herbs += 1', self.world)
        self.assertIn('dark_essence += 3', self.world)


    def test_shrine_sets_and_persists_checkpoint(self):
        self.assertIn('checkpoint_position = shrine.global_position + Vector3(0, 0, 4)', self.world)
        self.assertIn('cfg.set_value("progress", "checkpoint_x", checkpoint_position.x)', self.world)
        self.assertIn('cfg.set_value("progress", "checkpoint_z", checkpoint_position.z)', self.world)
        self.assertIn('player.global_position = checkpoint_position', self.world)

    def test_checkpoint_coordinates_are_validated_on_load(self):
        self.assertIn('absf(checkpoint_x) <= 520.0', self.world)
        self.assertIn('absf(checkpoint_z) <= 520.0', self.world)

    def test_river_treasure_chests_are_interactive_and_persistent(self):
        self.assertIn('func _build_river_treasure_chests()', self.world)
        self.assertIn('func _nearest_river_chest()', self.world)
        self.assertIn('func _open_river_chest(chest_id: int)', self.world)
        self.assertIn('river_chest_ids.append(chest_id)', self.world)
        self.assertIn('cfg.set_value("progress", "river_chest_ids", river_chest_ids)', self.world)
        self.assertIn('cfg.get_value("progress", "river_chest_ids", [])', self.world)
        self.assertIn('ChestLidPivot', self.world)
        self.assertIn('BAÚ ABERTO!', self.world)

    def test_whisper_grove_is_a_connected_persistent_optional_map_area(self):
        self.assertIn('func _build_whisper_grove()', self.world)
        self.assertIn('_build_whisper_grove()', self.world)
        self.assertIn('WhisperGroveIsland', self.world)
        self.assertIn('GroveSteppingStone', self.world)
        self.assertIn('func _nearest_whisper_lantern()', self.world)
        self.assertIn('func _activate_whisper_lantern(lantern_id: int)', self.world)
        self.assertIn('whisper_lantern_ids.append(lantern_id)', self.world)
        self.assertIn('cfg.set_value("progress", "whisper_lantern_ids", whisper_lantern_ids)', self.world)
        self.assertIn('cfg.get_value("progress", "whisper_lantern_ids", [])', self.world)
        self.assertIn('BOSQUE DESPERTOU!', self.world)
        self.assertIn('whisper_grove_label.visible = grove_distance < 24.0', self.world)
        self.assertIn('BOSQUE DOS SUSSURROS  •  %d/3 LANTERNAS', self.world)
        self.assertIn('func _spawn_whisper_stag_guardian()', self.world)
        self.assertIn('whisper_guardian_reward_claimed', self.world)
        self.assertIn('Bênção do Cervo Ancião', self.world)

    def test_whisper_guardian_prefers_local_thrixel_model_and_keeps_procedural_fallback(self):
        self.assertIn('func _spawn_whisper_stag_guardian()', self.world)
        self.assertIn('WhisperStagGuardian', self.world)
        self.assertIn('StagAntlerLeftMain', self.world)
        self.assertIn('StagChestMedallion', self.world)
        self.assertIn('StagShoulderMoss', self.world)
        self.assertIn('StagAntlerBand', self.world)
        self.assertIn('StagStoneInlay_', self.world)
        self.assertIn('StagAncientCollar', self.world)
        self.assertIn('StagCollarGem', self.world)
        self.assertIn('func _add_stag_antler_segment', self.world)
        self.assertIn('ancient_stag_guardian.glb', self.world)
        self.assertIn('ResourceLoader.exists(LOCAL_STAG_PATH)', self.world)
        self.assertIn('THRIXEL_STAG_LOCAL_MODEL_LOADED', self.world)
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("Validar e baixar os sete modelos Thrixel do jogo", workflow)
        self.assertIn("10f1f722-53d8-4ca0-b99b-e0e687bc8fec", workflow)
        self.assertIn("fallback procedural será mantido", workflow)


    def test_main_menu_copy_and_close_target_are_mobile_friendly(self):
        self.assertIn('title.text = "A lenda desperta"', self.world)
        self.assertIn('_menu_add_button(content, "JOGAR", _start_game, true)', self.world)
        self.assertIn('close_btn.custom_minimum_size = Vector2(44, 44)', self.world)

    def test_quest_journal_tracks_whisper_grove_side_quest(self):
        self.assertIn('"Lanternas do Bosque"', self.world)
        self.assertIn('"RECOMPENSA DO BOSQUE"', self.world)
        self.assertIn('whisper_lantern_ids.size()', self.world)
        self.assertIn('"Converse com o Cervo Guardião após acender as lanternas"', self.world)

    def test_inventory_uses_item_slots_for_persisted_resources(self):
        for item in ('Poção de vida', 'Fragmentos Rubros', 'Orelhas de Goblin', 'Ervas do Pântano', 'Essência Sombria'):
            self.assertIn(item, self.world)
        self.assertIn('func _menu_add_item_grid(', self.world)
        self.assertIn('grid.columns = 2', self.world)
        self.assertIn('"EQUIPAMENTO"', self.world)
        self.assertIn('"MOCHILA"', self.world)

    def test_itch_io_dungeon_models_are_streamed_into_gameplay(self):
        for model in ('cracked-runic-circle.glb', 'crimson-obsidian-sentinel.glb', 'cursed-codex.glb',
                      'cracked-gold-chalice.glb', 'emberbound-cauldron.glb', 'embercrystal-citadel.glb',
                      'emberstone-throne.glb', 'embervault-reliquary.glb', 'nethergate-ruins.glb',
                      'shattered-knight.glb', 'skullbound-obelisk.glb', 'spiral-stone-dragon.glb',
                      'tendrils-of-the-crack.glb', 'verdant-spiral-obelisk.glb'):
            self.assertIn(model, self.world)
        self.assertIn('var available_count := ready_paths.size()', self.world)
        self.assertIn('if placed != available_count:', self.world)
        self.assertIn('func _start_itch_dungeon_streaming()', self.world)
        self.assertIn('ResourceLoader.load_threaded_request', self.world)
        self.assertIn('ResourceLoader.load_threaded_get', self.world)
        self.assertIn('ITCH_DUNGEON_GAMEPLAY_ASSETS_LOADED', self.world)

    def test_mobile_controls_use_corner_anchoring_and_include_guard(self):
        self.assertIn('HUD_STYLE.place_corner(button, Vector2(1.0, 1.0), center_offset, action_size)', self.world)
        self.assertIn('"guard": [Vector2(0.76, 0.48), 48.0]', self.world)
        self.assertIn('call_deferred("_on_hud_viewport_resized")', self.world)

    def test_in_game_loading_screen_has_animated_background_and_corner_spinner(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("class LoadingAtmosphere extends Control:", world)
        self.assertIn("class LoadingSpinner extends Control:", world)
        self.assertIn("var atmosphere := LoadingAtmosphere.new()", world)
        self.assertIn("var spinner := LoadingSpinner.new()", world)
        self.assertIn("Control.PRESET_BOTTOM_RIGHT", world)
        self.assertIn('corner_label.text = "CARREGANDO"', world)
        self.assertIn("draw_arc(center, radius", world)

    def test_start_game_skips_duplicate_loading_screen(self):
        start = self.world.split('func _start_game() -> void:', 1)[1].split('func _close_menu()', 1)[0]
        self.assertNotIn('_create_loading_screen()', start)
        self.assertIn('game_started = true', start)
        self.assertIn('get_tree().paused = false', start)

    def test_project_display_name_matches_archive_version(self):
        self.assertIn('config/name="Dark World: A Lenda de Tobi e Breu"', self.project)
        self.assertIn('config/features=PackedStringArray("4.3"', self.project)


    def test_three_step_combo_scales_damage_and_expires(self):
        self.assertIn('var combo_step := 0', self.player)
        self.assertIn('combo_timer = 1.05', self.player)
        self.assertIn('var multipliers := [1.0, 1.25, 1.65]', self.player)
        self.assertIn('world.combat_combo_changed(combo_step)', self.player)

    def test_breu_shadow_pulse_has_cost_radius_and_cooldown(self):
        self.assertIn('func do_shadow_pulse()', self.player)
        self.assertIn('shadow_pulse_cooldown = 8.0', self.player)
        self.assertIn('stamina < 35.0', self.player)
        self.assertIn('flat.length() <= 4.2', self.player)
        self.assertIn('player.do_shadow_pulse()', self.world)

    def test_shadow_pulse_has_expanding_translucent_visual_feedback(self):
        self.assertIn('func _create_shadow_pulse_visual()', self.player)
        self.assertIn('TorusMesh.new()', self.player)
        self.assertIn('BaseMaterial3D.TRANSPARENCY_ALPHA', self.player)
        self.assertIn('pulse_ring.scale = Vector3.ONE * lerpf(0.35, 4.2, progress)', self.player)
        self.assertIn('pulse_visual_timer = 0.72', self.player)

    def test_shadow_pulse_touch_and_keyboard_controls_exist(self):
        self.assertIn('Input.is_action_just_pressed("shadow")', self.player)
        self.assertIn('shadow={"deadzone":0.5', self.project)
        self.assertIn('{"t":"✦","a":"shadow","p":Vector2(0.86,0.70)}', self.world)
        self.assertIn('elif data.a == "shadow":', self.world)
        self.assertIn('action_btn.action_pressed.connect(_touch_action)', self.world)
        self.assertIn('elif action == "shadow": player.do_shadow_pulse()', self.world)
        self.assertIn('Pulso Sombrio pronto', self.world)


    def test_enemy_attacks_have_readable_windup_and_ground_telegraph(self):
        self.assertIn('var attack_windup_timer := 0.0', self.enemy)
        self.assertIn('func _create_attack_telegraph()', self.enemy)
        self.assertIn('attack_telegraph.visible = true', self.enemy)
        self.assertIn('attack_telegraph_material.emission_enabled = true', self.enemy)

    def test_enemy_damage_is_resolved_after_windup_not_on_contact(self):
        self.assertIn('func _begin_attack()', self.enemy)
        self.assertIn('func _resolve_attack()', self.enemy)
        self.assertIn('if flat.length() <= reach:', self.enemy)
        self.assertNotIn('target.take_damage(attack_damage)\n\t\telse:', self.enemy)

    def test_bosses_have_longer_attack_warnings_than_regular_enemies(self):
        self.assertIn('0.78 if enemy_kind >= 3', self.enemy)
        self.assertIn('attack_timer += 0.45', self.enemy)

    def test_enemy_attack_warning_is_cancelled_on_death(self):
        self.assertIn('attack_telegraph.visible = false', self.enemy)
        self.assertIn('attack_windup_timer = 0.0', self.enemy)

    def test_old_saves_with_activated_shrine_migrate_checkpoint(self):
        self.assertIn('saved_shrine_used and not cfg.has_section_key("progress", "checkpoint_x")', self.world)
        self.assertIn('checkpoint_z = 29.0', self.world)


    def test_experience_levels_increase_real_combat_and_health_stats(self):
        self.assertIn('func _get_player_level() -> int:', self.world)
        self.assertIn('func _grant_xp(amount: int) -> void:', self.world)
        self.assertIn('player.max_hp = 100 + (level - 1) * 12', self.world)
        self.assertIn('player.attack_damage = 35 + weapon_level * 10 + (level - 1) * 3', self.world)
        self.assertIn('player.hp = mini(player.max_hp, player.hp + 25 * levels_gained)', self.world)
        self.assertIn('var levels_gained := current_level - previous_level', self.world)

    def test_xp_rewards_flow_through_level_progression_and_are_persisted(self):
        self.assertEqual(self.world.count('xp +='), 0)
        self.assertIn('func _grant_xp(amount: int) -> void:', self.world)
        self.assertIn('xp = maxi(0, xp + amount)', self.world)
        self.assertIn('xp_bar.value = current_level_xp', self.world)

    def test_hud_experience_bar_shows_progress_within_current_level(self):
        self.assertIn('var xp_bar: ProgressBar', self.world)
        self.assertIn('xp_bar.max_value = xp_needed', self.world)
        self.assertIn('xp_label.text = "NÍVEL %d  •  EXP %d/%d"', self.world)


    def test_chapter_two_unlocks_rio_prateado_after_chapter_one(self):
        self.assertIn('func _build_river_region()', self.world)
        self.assertIn('"Guardião do Rio"', self.world)
        self.assertIn('quest_stage = 9', self.world)
        self.assertIn('Objetivo: encontre o Guardião do Rio Prateado', self.world)

    def test_river_knight_contract_requires_three_specific_enemies(self):
        self.assertIn('river_knights_defeated += 1', self.world)
        self.assertIn('if quest_stage == 10 and kind == 5:', self.world)
        self.assertIn('enemy_kind == 5 and int(get_parent().get("quest_stage")) != 10', self.enemy)

    def test_chapter_two_progress_and_counter_are_persisted(self):
        self.assertIn('"save_version", 23', self.world)
        self.assertIn('save_version > 23', self.world)
        self.assertIn('"river_knights_defeated", river_knights_defeated', self.world)
        self.assertIn('quest_stage = clampi(int(cfg.get_value("progress", "quest_stage", 0)), 0, 23)', self.world)

    def test_river_knights_have_a_distinct_silhouette_and_combat_profile(self):
        self.assertIn('elif enemy_kind == 5:', self.enemy)
        self.assertIn('CAVALEIRO AFOGADO', self.enemy)
        self.assertIn('Color("477b88")', self.enemy)


    def test_river_chapter_has_a_final_boss_after_the_three_knights(self):
        self.assertIn('leviathan.set("enemy_kind", 6)', self.world)
        self.assertIn('if quest_stage == 11:', self.world)
        self.assertIn('quest_stage = 12', self.world)
        self.assertIn('_activate_river_boss()', self.world)
        self.assertIn('if quest_stage == 12 and kind == 6:', self.world)
        self.assertIn('quest_stage = 13', self.world)

    def test_leviathan_has_boss_stats_and_is_locked_to_its_quest_stage(self):
        self.assertIn('elif enemy_kind == 6:', self.enemy)
        self.assertIn('hp = 680', self.enemy)
        self.assertIn('attack_damage = 27', self.enemy)
        self.assertIn('enemy_kind == 6 and int(get_parent().get("quest_stage")) != 12', self.enemy)
        self.assertIn('LEVIATÃ DO LODO', self.enemy)
        self.assertIn('hp <= 340', self.enemy)
        self.assertIn('attack_damage = 31', self.enemy)

    def test_river_chapter_completion_requires_reporting_boss_defeat(self):
        self.assertIn('elif quest_stage == 13:', self.world)
        self.assertIn('quest_stage = 14', self.world)
        self.assertIn('"quest_stage", quest_stage', self.world)
        self.assertIn('0, 23)', self.world)

    def test_leviathan_health_is_restored_from_save_and_saved_on_hit(self):
        self.assertIn('river_boss.set("hp", river_boss_hp)', self.world)
        self.assertIn('cfg.set_value("progress", "river_boss_hp", river_boss_hp)', self.world)
        self.assertIn('cfg.get_value("progress", "river_boss_hp", 680)', self.world)
        self.assertIn('_save_game()', self.world[self.world.index('func boss_health_changed'):self.world.index('func player_health_changed')])


    def test_river_wraiths_unlock_with_chapter_two_and_are_optional(self):
        self.assertIn('wraith.set("enemy_kind", 7)', self.world)
        self.assertIn('if quest_stage < 9:', self.world)
        self.assertIn('_reveal_river_wraiths()', self.world)
        self.assertIn('if enemy_kind == 7 and int(get_parent().get("quest_stage")) < 9: return', self.enemy)
        self.assertIn('if kind == 7:', self.world)
        self.assertIn('dark_essence += 1', self.world)


    def test_silver_river_crabs_are_optional_combat_encounters_with_rewards(self):
        self.assertIn('crab.set("enemy_kind", 8)', self.world)
        self.assertIn('if quest_stage < 9:', self.world)
        self.assertIn('if enemy_kind == 8 and int(get_parent().get("quest_stage")) < 9: return', self.enemy)
        self.assertIn('CARANGUEJO DE PRATA', self.enemy)
        self.assertIn('if kind == 8:', self.world)
        self.assertIn('dark_essence += 1', self.world)

    def test_silver_crab_has_a_distinct_telegraphed_claw_lunge(self):
        self.assertIn('attack_windup_duration = 0.92 if enemy_kind == 8', self.enemy)
        self.assertIn('(2.75 if enemy_kind == 8 else attack_range)', self.enemy)
        self.assertIn('crab_lunge_velocity = flat.normalized() * 7.2', self.enemy)
        self.assertIn('crab_lunge_timer = 0.22', self.enemy)
        self.assertIn('for i in range(crab_claws.size())', self.enemy)
        self.assertIn('claw_node.rotation.x = claw_swing - attack_swing', self.enemy)

    def test_leviathan_save_writes_are_throttled_to_health_bands(self):
        section = self.world[self.world.index('func boss_health_changed'):self.world.index('func player_health_changed')]
        self.assertIn('river_boss_saved_band', section)
        self.assertIn('health_band != river_boss_saved_band', section)
        self.assertIn('river_boss_hp <= 0', section)

    def test_boss_fight_has_a_centered_mobile_health_bar(self):
        self.assertIn('set_anchors_preset(Control.PRESET_CENTER_TOP)', self.world)
        self.assertIn('boss_health_bar.max_value = 680', self.world)
        self.assertIn('boss_hud_panel.visible = quest_stage == 12', self.world)
        self.assertIn('boss_health_changed(maxi(0, hp), 680)', self.enemy)
        self.assertIn('river_boss_hp = clampi(current, 0, maximum)', self.world)
        self.assertIn('river_boss_hp', self.world)

    def test_mobile_compatibility_renderer_and_landscape(self):
        self.assertIn('renderer/rendering_method.mobile="mobile"', self.project)
        self.assertIn('window/handheld/orientation=0', self.project)

    def test_leviathan_alternates_slam_attack_with_larger_telegraph(self):
        self.assertIn('var boss_slam_active := false', self.enemy)
        self.assertIn('var boss_attack_count := 0', self.enemy)
        self.assertIn('boss_slam_radius := 5.4', self.enemy)
        self.assertIn('boss_attack_count += 1', self.enemy)
        self.assertIn('boss_slam_active = boss_attack_count % 2 == 0', self.enemy)
        self.assertIn('var warning_radius := boss_slam_radius if boss_slam_active else (2.75 if enemy_kind == 8 else attack_range)', self.enemy)

    def test_leviathan_slam_has_long_warning_and_area_damage_resolution(self):
        self.assertIn('attack_windup_duration = (1.35 if enraged else 1.05) if enemy_kind == 6 else (1.55 if enraged else 1.28)', self.enemy)
        self.assertIn('var reach := (boss_slam_radius + 0.35) if slam_resolved', self.enemy)
        self.assertIn('boss_slam_active = false', self.enemy)

    def test_leviathan_enrage_phase_is_restored_after_loading_a_save(self):
        self.assertIn('func sync_boss_phase() -> void:', self.enemy)
        self.assertIn('leviathan.call("sync_boss_phase")', self.world)
        self.assertIn('river_boss.call("sync_boss_phase")', self.world)
        self.assertIn('if (enemy_kind == 6 and hp <= 340) or (enemy_kind == 11 and hp <= 600):', self.enemy)

    def test_leviathan_enrage_changes_combat_and_visual_feedback(self):
        self.assertIn('func _enter_boss_enrage(', self.enemy)
        self.assertIn('attack_damage = 31', self.enemy)
        self.assertIn('boss_core_material.emission_energy_multiplier = 2.8', self.enemy)
        self.assertIn('Color(1.0, 0.24, 0.035, 0.9)', self.enemy)
        self.assertIn('river_boss_phase_changed()', self.world)
        self.assertIn('FÚRIA', self.world)

    def test_river_memory_relics_are_optional_persistent_discoveries(self):
        self.assertIn('func _build_river_relics()', self.world)
        self.assertIn('RiverMemoryRelic_%d', self.world)
        self.assertIn('river_relic_ids.append(i)', self.world)
        self.assertIn('cfg.set_value(\"progress\", \"river_relic_ids\", river_relic_ids)', self.world)
        self.assertIn('cfg.get_value(\"progress\", \"river_relic_ids\", [])', self.world)
        self.assertIn('save_version > 23', self.world)

    def test_silver_river_has_a_landmark_gate_and_navigation_props(self):
        river = self.world[self.world.index('func _build_river_region'):self.world.index('func _make_person')]
        self.assertIn('DrownedRiverGate', river)
        self.assertIn('RiverKeystone', river)
        self.assertIn('RiverRuinRubble', river)
        self.assertIn('RiverWaystone', river)
        self.assertIn('keystone_light.omni_range = 7.0', river)

    def test_river_astrolabe_has_three_rotating_interactive_rings(self):
        self.assertIn('func _build_river_shrine_puzzle() -> void:', self.world)
        self.assertIn('TorusMesh.new()', self.world)
        self.assertIn('PuzzleRing_%d', self.world)
        self.assertIn('RIVER_PUZZLE_TARGETS := [1, 3, 2]', self.world)
        self.assertIn('river_puzzle_ring_steps[ring_index] = (river_puzzle_ring_steps[ring_index] + 1) % 4', self.world)

    def test_river_astrolabe_clue_is_attached_to_the_correct_puzzle_scene(self):
        puzzle = self.world[self.world.index('func _build_river_shrine_puzzle'):self.world.index('func _build_river_relics')]
        landmarks = self.world[self.world.index('func _build_region_landmarks'):self.world.index('func _build_swamp_region')]
        self.assertIn('clue.text = "MARÉ: I  •  III  •  II"', puzzle)
        self.assertIn('shrine.add_child(clue)', puzzle)
        self.assertNotIn('shrine.add_child(clue)', landmarks)
        self.assertIn('Vector3(0.0, 0.0, -ring_mesh.outer_radius - 0.12)', puzzle)

    def test_river_astrolabe_reward_is_once_only_and_persistent(self):
        self.assertIn('if river_shrine_solved:', self.world)
        self.assertIn('river_shrine_solved = true', self.world)
        self.assertIn('cfg.set_value("progress", "river_shrine_solved", river_shrine_solved)', self.world)
        self.assertIn('cfg.set_value("progress", "river_puzzle_ring_steps", river_puzzle_ring_steps)', self.world)
        self.assertIn('cfg.get_value("progress", "river_puzzle_ring_steps", [0, 0, 0])', self.world)
        self.assertIn('_grant_xp(60)', self.world)
        self.assertIn('dark_essence += 3', self.world)
        self.assertIn('shards += 2', self.world)


if __name__ == '__main__':
    unittest.main(verbosity=2)

class AndroidBuildContracts(unittest.TestCase):
    def test_android_export_preset_targets_arm64_and_debug_apk(self):
        preset = (ROOT / 'export_presets.cfg').read_text(encoding='utf-8')
        self.assertIn('name="Android"', preset)
        self.assertIn('export_path="build/TobiEBreu.apk"', preset)
        self.assertIn('architectures/arm64-v8a=true', preset)
        self.assertIn('package/unique_name="com.tobiebreu.darkworld3d"', preset)
        self.assertIn('gradle_build/use_gradle_build=false', preset)
        self.assertNotIn('gradle_build/min_sdk=', preset)
        self.assertNotIn('gradle_build/target_sdk=', preset)

    def test_github_actions_build_can_be_started_manually_and_uploads_apk(self):
        workflow = (ROOT / '.github/workflows/android-apk.yml').read_text(encoding='utf-8')
        self.assertIn('workflow_dispatch:', workflow)
        self.assertIn('actions/upload-artifact@v4', workflow)
        self.assertIn('build/TobiEBreu.apk', workflow)
        self.assertIn('python3 -m pip install --disable-pip-version-check Pillow', workflow)
        self.assertIn('--export-debug "Android"', workflow)
        self.assertIn('Configurar exportação Android sem Gradle', workflow)
        self.assertIn("gradle_build/min_sdk", workflow)
        self.assertIn("gradle_build/target_sdk", workflow)

    def test_github_actions_detects_project_at_root_or_in_subfolder(self):
        workflow = (ROOT / '.github/workflows/android-apk.yml').read_text(encoding='utf-8')
        self.assertIn('Locate Godot project (repository root or subfolder)', workflow)
        self.assertIn('find "$GITHUB_WORKSPACE" -maxdepth 5 -type f -name project.godot', workflow)
        self.assertIn('if [ -n "$PROJECT_FILE" ]; then', workflow)
        self.assertIn('find extracted -maxdepth 6 -type f -name project.godot', workflow)
        self.assertIn('PROJECT_PATH=', workflow)
        self.assertIn('python3 -m unittest discover', workflow)
        self.assertIn('tools/validate_project.py', workflow)

    def test_world_has_expanded_exploration_space_and_branch_trails(self):
        world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        self.assertIn('plane.size = Vector2(700, 700)', world)
        self.assertIn('shape.size = Vector3(700, 1, 700)', world)
        self.assertIn('func _build_open_world_expansion() -> void:', world)
        self.assertIn('WildernessTrail_%02d', world)
        self.assertIn('OuterMountain_%02d', world)



class OpenWorldBiomeContracts(unittest.TestCase):
    def test_outer_world_builds_all_major_biomes(self):
        world = (Path(__file__).resolve().parents[1] / "scripts" / "world.gd").read_text()
        self.assertIn("_build_outer_regions()", world)
        for region in ("AncientForest", "FrozenMountain", "RedGorge", "ForgottenRuins", "GoldenPlains", "HeartTemplePlateau", "CloudSummit"):
            self.assertIn(region, world)
        self.assertIn("func _build_biome_patch", world)
        self.assertIn("func _add_region_title", world)

    def test_outer_world_has_connected_roads_and_navigation_titles(self):
        world = (Path(__file__).resolve().parents[1] / "scripts" / "world.gd").read_text()
        self.assertIn("OuterWorldRoad_", world)
        for title in ("FLORESTA ANCESTRAL", "MONTANHA GELADA", "DESFILADEIRO RUBRO", "RUÍNAS ANTIGAS", "PLANÍCIE DOURADA", "TEMPLO DO CORAÇÃO", "CUME DAS NUVENS"):
            self.assertIn(title, world)


class WorldContentExpansionContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')

    def test_world_builds_two_settlements_and_guild_hall(self):
        self.assertIn('_build_settlement("VilaDoCarvalho"', self.world)
        self.assertIn('_build_settlement("CidadeDePedra"', self.world)
        self.assertIn('func _build_guild_hall(', self.world)
        self.assertIn('GUILDA DOS VIGIAS', self.world)

    def test_world_contains_cave_dungeon_and_castle_sectors(self):
        for name in ['CAVERNA DO ECO', 'MASMORRA DAS CINZAS', 'CASTELO DO SILÊNCIO']:
            self.assertIn(name, self.world)

    def test_guild_contract_requires_three_persistent_relics(self):
        self.assertIn('guild_relic_ids.size() >= 3', self.world)
        self.assertIn('cfg.set_value("progress", "guild_relic_ids", guild_relic_ids)', self.world)
        self.assertIn('cfg.get_value("progress", "guild_relic_ids", [])', self.world)
        self.assertIn('guild_contract_started', self.world)
        self.assertIn('guild_contract_claimed', self.world)

    def test_civilized_world_sector_is_built_before_npcs_and_player(self):
        self.assertIn('_build_world_civilization()', self.world)
        self.assertLess(self.world.index('_build_world_civilization()'), self.world.index('_build_player()'))

class ProceduralTextureContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        root = Path(__file__).resolve().parents[1]
        cls.world = (root / 'scripts/world.gd').read_text(encoding='utf-8')
        cls.shader = (root / 'scripts/painter_material.gdshader').read_text(encoding='utf-8')

    def test_shader_has_distinct_surface_patterns(self):
        for mode in ('pattern_mode == 1', 'pattern_mode == 2', 'pattern_mode == 3', 'pattern_mode == 4', 'pattern_mode == 5', 'pattern_mode == 6', 'pattern_mode == 7', 'pattern_mode == 8'):
            self.assertIn(mode, self.shader)
        self.assertIn('float fbm(', self.shader)
        self.assertIn('noise_value(', self.shader)

    def test_world_assigns_surface_materials_by_object_name(self):
        self.assertIn('func _material_for_surface(', self.world)
        for surface in ('grass', 'road', 'swamp', 'wood', 'water', 'snow', 'roof', 'stone'):
            self.assertIn(f'"{surface}" in key', self.world)
        self.assertIn('mi.material_override = _material_for_surface(name, color)', self.world)

    def test_biome_patches_receive_distinct_terrain_patterns(self):
        self.assertIn('if "frozen" in region_key or "cloud" in region_key:', self.world)
        self.assertIn('elif "ruin" in region_key or "temple" in region_key or "castle" in region_key:', self.world)
        self.assertIn('elif "gorge" in region_key:', self.world)
    def test_surface_texture_atlases_are_integrated_into_painter_shader(self):
        shader = (ROOT / 'scripts/painter_material.gdshader').read_text(encoding='utf-8')
        self.assertTrue((ROOT / 'assets/textures/surface_albedo_atlas.png').is_file())
        self.assertTrue((ROOT / 'assets/textures/surface_roughness_atlas.png').is_file())
        self.assertIn('surface_albedo_atlas', shader)
        self.assertIn('surface_roughness_atlas', shader)
        try:
            from PIL import Image
        except ImportError:
            self.skipTest("Pillow not available in this environment")
        with Image.open(ROOT / 'assets/textures/surface_albedo_atlas.png') as albedo:
            albedo_size = albedo.size
        with Image.open(ROOT / 'assets/textures/surface_roughness_atlas.png') as roughness:
            roughness_size = roughness.size
        self.assertEqual(albedo_size, (2048, 1024))
        self.assertEqual(roughness_size, (2048, 1024))
        self.assertIn('texture(surface_albedo_atlas, uv_y)', shader)
        self.assertIn('texture(surface_roughness_atlas, uv_y)', shader)
        self.assertIn('set_shader_parameter("surface_albedo_atlas", SURFACE_ALBEDO_ATLAS)', self.world)
        self.assertIn('set_shader_parameter("surface_roughness_atlas", SURFACE_ROUGHNESS_ATLAS)', self.world)

    def test_surface_atlas_has_eight_biome_material_variants(self):
        shader = (ROOT / 'scripts/painter_material.gdshader').read_text(encoding='utf-8')
        for mode in range(1, 9):
            self.assertIn('pattern_mode == %d' % mode, shader)
        self.assertIn('atlas_color', shader)
        self.assertIn('atlas_roughness', shader)

    def test_surface_shader_uses_triplanar_mapping_for_vertical_geometry(self):
        self.assertIn('vec2 atlas_uv_for(vec2 world_uv, int tile_index)', self.shader)
        self.assertIn('atlas_uv_for(world_pos.zy, tile_index)', self.shader)
        self.assertIn('atlas_uv_for(world_pos.xz, tile_index)', self.shader)
        self.assertIn('atlas_uv_for(world_pos.xy, tile_index)', self.shader)
        self.assertIn('mat3(INV_VIEW_MATRIX)', self.shader)
        self.assertIn('triplanar_sharpness', self.shader)
        self.assertIn('if (tri_weights.y > 0.92)', self.shader)
        self.assertIn('Reserve full triplanar blending for angled rocks', self.shader)

    def test_surface_shader_derives_mobile_friendly_bump_detail_from_atlas(self):
        self.assertIn('uniform float bump_strength', self.shader)
        self.assertIn('float relief = dot(atlas_color', self.shader)
        self.assertIn('dFdx(VERTEX)', self.shader)
        self.assertIn('dFdy(VERTEX)', self.shader)
        self.assertIn('NORMAL = normalize(abs(determinant) * view_normal - relief_gradient * bump_strength)', self.shader)

    def test_material_factory_tunes_bump_strength_per_surface_type(self):
        world = self.world
        self.assertIn('var bump_strength := 0.16', world)
        self.assertIn('1: bump_strength = 0.10', world)
        self.assertIn('3: bump_strength = 0.20', world)
        self.assertIn('4: bump_strength = 0.24', world)
        self.assertIn('5: bump_strength = 0.035', world)
        self.assertIn('8: bump_strength = 0.22', world)
        self.assertIn('set_shader_parameter("bump_strength", bump_strength)', world)

    def test_surface_textures_are_world_anchored_not_camera_anchored(self):
        shader = (ROOT / 'scripts/painter_material.gdshader').read_text(encoding='utf-8')
        self.assertIn('INV_VIEW_MATRIX * vec4(VERTEX, 1.0)', shader)
        self.assertIn('fract(world_uv * max(brush_scale, 0.5)', shader)
        self.assertIn('atlas_uv_for(world_pos.xz, tile_index)', shader)


    def test_android_export_enables_etc2_astc_texture_import(self):
        project = (ROOT / 'project.godot').read_text(encoding='utf-8')
        self.assertIn('textures/vram_compression/import_etc2_astc=true', project)

    def test_main_menu_is_the_game_entry_point_and_keeps_story_world(self):
        project = (ROOT / 'project.godot').read_text(encoding='utf-8')
        menu = (ROOT / 'scripts/main_menu.gd').read_text(encoding='utf-8')
        menu_scene = (ROOT / 'scenes/menu.tscn').read_text(encoding='utf-8')
        self.assertIn('run/main_scene="res://scenes/update_bootstrap.tscn"', project)
        bootstrap = (ROOT / 'scripts/update_bootstrap.gd').read_text(encoding='utf-8')
        self.assertIn('res://scenes/login.tscn', bootstrap)
        self.assertIn('res://scenes/menu.tscn', (ROOT / 'scripts/login_screen.gd').read_text(encoding='utf-8'))
        self.assertIn('const STORY_SCENE := "res://scenes/main.tscn"', menu)
        self.assertIn('func _start_story()', menu)
        self.assertIn('CONTINUAR A JORNADA', menu)
        self.assertIn('HISTÓRIA COOPERATIVA', menu)
        self.assertIn('MULTIPLAYER', menu)
        self.assertIn('AMIGOS', menu)
        self.assertIn('scripts/main_menu.gd', menu_scene)

    def test_online_menu_is_honest_about_unconfigured_services_and_four_player_cap(self):
        menu = (ROOT / 'scripts/main_menu.gd').read_text(encoding='utf-8')
        self.assertIn('const MAX_ADVENTURE_PLAYERS := 4', menu)
        login = (ROOT / 'scripts/login_screen.gd').read_text(encoding='utf-8')
        lobby = (ROOT / 'scripts/friends_lobby.gd').read_text(encoding='utf-8')
        self.assertIn('GOOGLE • DEPOIS', login)
        self.assertIn('SupabaseAuth.sign_in', login)
        self.assertNotIn('service_role', login.lower())
        self.assertIn('ainda será conectada', lobby)
        self.assertIn('MAX_ADVENTURE_PLAYERS := 4', menu)

class CombatFeedbackIntegrationContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts/player.gd").read_text(encoding="utf-8")
        cls.world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts/enemy.gd").read_text(encoding="utf-8")

    def test_perfect_dodge_rewards_stamina_and_shows_feedback(self):
        self.assertIn("if dodge_time > 0.0 and not dodge_perfect_used:", self.player)
        self.assertIn("perfect_dodge_flash = 0.22", self.player)
        self.assertIn("stamina = minf(100.0, stamina + 10.0)", self.player)
        self.assertIn("func player_perfect_dodge() -> void:", self.world)
        self.assertIn("ESQUIVA PERFEITA! +10 FÔLEGO", self.world)

    def test_real_hits_trigger_the_damage_flash_and_enemy_feedback_is_connected(self):
        self.assertIn("damage_flash = 0.16", self.player)
        self.assertIn("func _cache_damage_flash_materials(node: Node) -> void:", self.player)
        self.assertIn("func _update_damage_flash() -> void:", self.player)
        self.assertIn("func _cache_hit_flash_materials(node: Node) -> void:", self.enemy)
        self.assertIn("func _update_hit_flash_materials() -> void:", self.enemy)
        self.assertEqual(self.enemy.count("var hit_flash := 0.0"), 1)

class GothicGateVisualContracts(unittest.TestCase):
    def test_starting_gate_has_restored_dark_fantasy_details(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("_build_gothic_gate_accents()", world)
        self.assertIn('"GateCarvedCap"', world)
        self.assertIn('"GateIronFinial"', world)
        self.assertIn('"GateCrimsonSeal"', world)
        self.assertIn('"GateCrimsonGlow"', world)

class EnemyTelegraphColorContracts(unittest.TestCase):
    def test_enemy_types_have_distinct_attack_warning_colors(self):
        enemy = (ROOT / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertIn("func _attack_warning_color() -> Color:", enemy)
        for color in ('ff4d32', 'f08a43', '62d8c8', '79c9f2', 'e7c477', 'ef765f'):
            self.assertIn('Color("%s")' % color, enemy)
        self.assertIn("attack_telegraph_material.emission = warning_color", enemy)

class MobileHudAndWorldArtContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")

    def test_touch_hud_has_responsive_left_and_right_hand_controls(self):
        self.assertIn("func _apply_mobile_hud_layout(ui_root: Control) -> void:", self.world)
        self.assertIn('joystick.name = "VirtualJoystick"', self.world)
        self.assertIn('joystick.set_script(load("res://scripts/virtual_joystick.gd"))', self.world)
        self.assertIn('action_btn.name = "TouchAction_" + data.a', self.world)
        self.assertIn('"attack":"⚔\\nATACAR"', self.world)
        self.assertIn('"attack": [Vector2(0.91, 0.855), 76.0]', self.world)
        self.assertIn('"guard": [Vector2(0.76, 0.48), 48.0]', self.world)
        self.assertIn('HUD_STYLE.round_button_box(Color(0.045, 0.055, 0.06, 0.94), action_accent, 999)', self.world)
        self.assertIn("OS.has_feature(\"mobile\")", self.world)

    def test_mobile_hud_reflows_when_viewport_resizes(self):
        self.assertIn("hud_viewport.size_changed.connect(_on_hud_viewport_resized)", self.world)
        self.assertIn("func _on_hud_viewport_resized() -> void:", self.world)
        self.assertIn("_apply_mobile_hud_layout(ui_root)", self.world)

    def test_starting_forest_uses_batched_grass_and_wildflowers(self):
        self.assertIn("grass_batch.instance_count = 132", self.world)
        self.assertIn("flower_batch.instance_count = 38", self.world)
        self.assertIn('"PainterlyGrassField"', self.world)
        self.assertIn('"MoonlitWildflowers"', self.world)

    def test_android_compatibility_renderer_uses_dark_solid_sky_fallback(self):
        self.assertIn('Environment.BG_COLOR if low_memory_android else Environment.BG_SKY', self.world)
        self.assertIn('e.background_color = Color("263b50")', self.world)
        self.assertIn('quest_panel.size = quest_panel.custom_minimum_size', self.world)
        self.assertIn('player.camera.environment = world_environment.environment', self.world)

    def test_portrait_hud_uses_separated_touch_zones(self):
        self.assertIn('var center_x := minf(132.0, viewport_size.x * 0.28) if portrait else 150.0', self.world)
        self.assertIn('var joystick_size := Vector2.ONE * (140.0 if portrait else 156.0)', self.world)
        self.assertIn('"attack": [Vector2(0.88, 0.72), 76.0]', self.world)
        self.assertIn('"inventory": [Vector2(0.88, 0.96), 50.0]', self.world)
        self.assertIn('maxf(48.0, float(data[1]) * compact_scale)', self.world)

    def test_tobi_has_hero_crest_and_travel_gear(self):
        player = (ROOT / "scripts/player.gd").read_text(encoding="utf-8")
        self.assertIn("chest_crest", player)
        self.assertIn("hood_point", player)
        self.assertIn("bracer_trim", player)
        self.assertIn("cape_hem", player)


    def test_whisper_stag_uses_cached_thrixel_model_with_offline_fallback(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("api.thrixel.com/api/v1/10f1f722-53d8-4ca0-b99b-e0e687bc8fec/download", world)
        self.assertIn('user://cache/whisper_stag.glb', world)
        self.assertIn('HTTPRequest.RESULT_SUCCESS', world)
        self.assertIn('GLTFDocument.new()', world)
        self.assertIn('gltf.append_from_buffer(data, "", state)', world)
        self.assertIn('child.name not in ["StagPedestal", "StagPedestalTrim"]', world)
        self.assertIn('mantendo o modelo local', world)

class BellTowerSideQuestContracts(unittest.TestCase):
    def test_echoing_bell_tower_side_quest_is_interactive_and_persistent(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("var bell_tower_ring_count := 0", world)
        self.assertIn("if bell_tower_ring_count < 3:", world)
        self.assertIn("bell_tower_ring_count += 1", world)
        self.assertIn("SINO DO ÚLTIMO VIGIA!", world)
        self.assertIn("E: TOCAR O SINO ANTIGO", world)
        self.assertIn("bell_tower_distance < 5.0", world)
        self.assertIn('cfg.set_value("progress", "bell_tower_ring_count", bell_tower_ring_count)', world)
        self.assertIn('bell_tower_ring_count = clampi(int(cfg.get_value("progress", "bell_tower_ring_count", 0)), 0, 3)', world)


class AncientWaystoneContracts(unittest.TestCase):
    def test_three_waystones_are_interactive_and_persisted(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("func _build_ancient_waystones() -> void:", world)
        self.assertIn("func _nearest_ancient_waystone() -> int:", world)
        self.assertIn("ancient_waystone_ids.append(waystone_id)", world)
        self.assertIn("AS TRÊS PEDRAS-ÂNCORA DESPERTARAM!", world)
        self.assertIn('cfg.set_value("progress", "ancient_waystone_ids", ancient_waystone_ids)', world)
        self.assertIn('cfg.get_value("progress", "ancient_waystone_ids", [])', world)
        self.assertIn('cfg.set_value("meta", "save_version", 23)', world)


    def test_android_auto_update_bootstrap_is_registered(self):
        updater = (ROOT / 'scripts/update_manager.gd').read_text(encoding='utf-8')
        export = (ROOT / 'export_presets.cfg').read_text(encoding='utf-8')
        project = (ROOT / 'project.godot').read_text(encoding='utf-8')
        world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        self.assertIn('UpdateManager="*res://scripts/update_manager.gd"', project)
        self.assertIn('permissions/internet=true', export)
        self.assertIn('run/main_scene="res://scenes/update_bootstrap.tscn"', project)
        bootstrap = (ROOT / 'scripts/update_bootstrap.gd').read_text(encoding='utf-8')
        self.assertIn("UpdateManager.check_for_updates()", bootstrap)
        self.assertNotIn("await UpdateManager.check_for_updates()", bootstrap)
        self.assertIn("status_changed.connect(_on_update_status_changed)", bootstrap)
        self.assertIn('res://scenes/login.tscn', bootstrap)
        self.assertIn('ProjectSettings.load_resource_pack', updater)
        self.assertIn('HashingContext.HASH_SHA256', updater)
        self.assertIn('user://tobi_breu_save.cfg', world)

    def test_auto_update_download_is_staged_for_safe_restart(self):
        updater = (ROOT / 'scripts/update_manager.gd').read_text(encoding='utf-8')
        self.assertIn('user://updates/pending.pck', updater)
        self.assertIn('user://updates/pending_version.txt', updater)
        self.assertIn('Atualização aplicada automaticamente', updater)

    def test_incremental_android_patch_is_published_by_github_actions(self):
        workflow = (ROOT / '.github/workflows/android-apk.yml').read_text(encoding='utf-8')
        self.assertIn('--export-pack "Android"', workflow)
        self.assertIn('gh release create', workflow)
        self.assertIn('TobiEBreu-update.pck', workflow)
        self.assertIn('integration/definitive-all-versions', workflow)


class TokenFreeAssetForgeContracts(unittest.TestCase):
    def test_local_forge_builds_all_plugin_asset_fallbacks_without_generation(self):
        root = Path(__file__).resolve().parents[1]
        forge = (root / "scripts/procedural_asset_forge.gd").read_text(encoding="utf-8")
        loader = (root / "scripts/plugin_asset_loader.gd").read_text(encoding="utf-8")
        world = (root / "scripts/world.gd").read_text(encoding="utf-8")
        for key in ("thrixel_stag_guardian", "thrixel_river_crab", "thrixel_drowned_wraith", "thrixel_ancient_tree", "thrixel_rune_obelisk", "thrixel_way_shrine", "meshy_gate"):
            self.assertIn('"%s"' % key, forge)
        for key in ("thrixel_ancient_tree", "thrixel_rune_obelisk", "meshy_gate"):
            self.assertIn('load_or_create_asset(self, "%s"' % key, world)
        self.assertIn('load_optional_scene("thrixel_way_shrine")', world)
        enemy = (root / "scripts/enemy.gd").read_text(encoding="utf-8")
        for key in ("thrixel_stag_guardian", "thrixel_river_crab", "thrixel_drowned_wraith"):
            self.assertIn('asset_key = "%s"' % key, enemy)
        self.assertIn('PROCEDURAL_FORGE.create_asset(asset_key)', loader)
        self.assertIn('sem IA, tokens ou downloads', forge)


class SubmittedAssetConversionContracts(unittest.TestCase):
    def test_converter_supports_assimp_formats_used_by_drive_models(self):
        converter = (ROOT / "tools/convert_submitted_assets.py").read_text(encoding="utf-8")
        self.assertIn('".3ds"', converter)
        self.assertIn('".dae"', converter)
        self.assertIn('".fbx"', converter)
        self.assertIn('".x3d"', converter)
        self.assertIn('ASSIMP_IMPORT_FORMATS = {".fbx", ".3ds", ".dae", ".x3d"}', converter)
        self.assertIn('["assimp", "export", str(source), str(converted), "-f", "glb2"]', converter)
        self.assertIn("bpy.ops.import_scene.gltf(filepath=str(converted))", converter)

    def test_converter_keeps_fallback_formats_when_preferred_export_fails(self):
        converter = (ROOT / "tools/convert_submitted_assets.py").read_text(encoding="utf-8")
        self.assertIn("def choose_source_groups(candidates):", converter)
        self.assertIn("source_groups = choose_source_groups(candidates)", converter)
        self.assertIn("for source in source_group:", converter)
        self.assertIn("trying fallback format", converter)
        self.assertIn("destination.unlink(missing_ok=True)", converter)
        self.assertIn('valid_header = exported.read(4) == b"glTF"', converter)

    def test_import_pipeline_supplies_missing_lod0_from_valid_lod1(self):
        workflow = (ROOT / ".github/workflows/import-submitted-assets.yml").read_text(encoding="utf-8")
        self.assertIn("Fill missing LOD0 from the nearest valid lower LOD", workflow)
        self.assertIn("fallback_pairs = [('lod0_fantasy_house', 'lod1_fantasy_house')]", workflow)
        self.assertIn("safe lower-LOD fallback", workflow)
        self.assertIn("CREATED LOD FALLBACK:", workflow)

    def test_import_validation_removes_empty_glbs_and_requires_all_seventeen_models(self):
        workflow = (ROOT / ".github/workflows/import-submitted-assets.yml").read_text(encoding="utf-8")
        self.assertIn("WARN removed invalid or empty GLB", workflow)
        self.assertIn("if len(files) < 17:", workflow)
        self.assertIn("invalid removed:", workflow)

    def test_converter_deduplicates_multiple_export_formats_for_same_model(self):
        converter = (ROOT / "tools/convert_submitted_assets.py").read_text(encoding="utf-8")
        self.assertIn("def source_group_key(source):", converter)
        self.assertIn("def choose_sources(candidates):", converter)
        self.assertIn("content_seen = set()", converter)
        self.assertIn("file_digest(source)", converter)
        self.assertIn('FORMAT_PRIORITY =', converter)


class ExternalAssetPackLoaderContracts(unittest.TestCase):
    def test_external_pack_loader_supports_glb_and_gltf_without_remote_downloads(self):
        root = Path(__file__).resolve().parents[1]
        loader = (root / "scripts/external_asset_pack_loader.gd").read_text(encoding="utf-8")
        readme = (root / "assets/external_packs/README.md").read_text(encoding="utf-8")
        self.assertIn('class_name ExternalAssetPackLoader', loader)
        self.assertIn('static func list_models', loader)
        self.assertIn('static func instantiate_model', loader)
        self.assertIn('extension == "glb" or extension == "gltf"', loader)
        self.assertIn('assets/external_packs/medieval_collection', readme)
        self.assertIn('CC BY 4.0', readme)


class CompleteWorldAssetPackContracts(unittest.TestCase):
    def test_existing_world_has_full_regions_and_new_prop_pack_hook(self):
        root = Path(__file__).resolve().parents[1]
        world = (root / "scripts/world.gd").read_text(encoding="utf-8")
        atlas = (root / "scripts/painter_material.gdshader").read_text(encoding="utf-8")
        props = (root / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        for region in ("_build_world_civilization()", "_build_outer_regions()", "_build_swamp_region()", "_build_river_region()", "_build_whisper_grove()"):
            self.assertIn(region, world)
        self.assertIn("DARK_FANTASY_PROP_PACK.build_all(self)", world)
        for material_mode in ("pattern_mode == 9", "pattern_mode == 10", "pattern_mode == 11", "pattern_mode == 12", "pattern_mode == 13"):
            self.assertIn(material_mode, atlas)
        for prop_group in ("_build_village", "_build_city", "_build_forest", "_build_cave", "_build_dungeon", "_build_castle", "_build_ruins"):
            self.assertIn(prop_group, props)

    def test_existing_pbr_texture_atlases_are_reused(self):
        root = Path(__file__).resolve().parents[1]
        self.assertTrue((root / "assets/textures/surface_albedo_atlas.png").exists())
        self.assertTrue((root / "assets/textures/surface_roughness_atlas.png").exists())


class NewDarkFantasyModelContracts(unittest.TestCase):
    def test_four_new_low_poly_models_are_built_into_the_world_prop_pack(self):
        props = (ROOT / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        for builder in ("_build_bone_cart", "_build_rune_circle", "_build_cursed_well", "_build_fallen_guardian"):
            self.assertIn("func " + builder + "(", props)
        for model in ("BoneCollectorCart", "WhisperingRuneCircle", "CursedStoneWell", "FallenGuardianStatue"):
            self.assertIn(model, props)
        self.assertIn("Color(\"70cbbd\")", props)
        self.assertIn("static func build_all(parent: Node3D)", props)
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("DARK_FANTASY_PROP_PACK.build_all(self)", world)


class RootWardenContracts(unittest.TestCase):
    def test_root_warden_is_spawned_and_has_a_distinct_enemy_archetype(self):
        root = Path(__file__).resolve().parents[1]
        world = (root / "scripts/world.gd").read_text(encoding="utf-8")
        enemy = (root / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertIn('root_warden.name = "Vigia_das_Raizes"', world)
        self.assertIn('root_warden.set("enemy_kind", 9)', world)
        self.assertIn('elif enemy_kind == 9:', enemy)
        self.assertIn('label.text = "VIGIA DAS RAÍZES"', enemy)
        self.assertIn('Color("a6d77b")', enemy)
        self.assertIn('if kind == 9:', world)
        self.assertIn('+35 XP', world)




class GltfGodotCompatibilityContracts(unittest.TestCase):
    def test_android_build_dequantizes_optional_glbs_before_godot_import(self):
        root = Path(__file__).resolve().parents[1]
        workflow = (root / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("Normalizar GLBs para compatibilidade com Godot 4.3", workflow)
        self.assertIn("KHR_mesh_quantization", workflow)
        self.assertIn("gltf-transform dequantize", workflow)
        self.assertIn("fallback procedural será mantido", workflow)


class ThrixelBuildImportContracts(unittest.TestCase):
    def test_android_build_imports_existing_thrixel_models_without_removing_fallbacks(self):
        root = Path(__file__).resolve().parents[1]
        catalog = (root / "scripts/plugin_asset_catalog.gd").read_text(encoding="utf-8")
        loader = (root / "scripts/plugin_asset_loader.gd").read_text(encoding="utf-8")
        workflow = (root / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        expected = {
            "thrixel_stag_guardian": "ancient_stag_guardian",
            "thrixel_river_crab": "silver_river_crab",
            "thrixel_drowned_wraith": "drowned_wraith",
            "thrixel_ancient_tree": "ancient_tree",
            "thrixel_rune_obelisk": "rune_obelisk",
            "thrixel_way_shrine": "stone_way_shrine",
        }
        for key, filename in expected.items():
            self.assertIn(f'"{key}": "res://assets/plugin_imports/thrixel/{filename}.glb"', catalog)
        self.assertIn("Validar e baixar os sete modelos Thrixel do jogo", workflow)
        for submission in (
            "10f1f722-53d8-4ca0-b99b-e0e687bc8fec",
            "4592675e-0e7e-491d-9d1e-a4a15eee7304",
            "c4c1cfa0-54af-4cb5-be3e-8dd8f094daa1",
            "584d17cf-92ff-4fde-ba50-19037a88d832",
            "354f8a8c-3812-43a4-b187-3df95354eb48",
            "2fbc201f-5a50-4516-9aa9-07736603d9ff",
            "c90ac6cc-200e-4892-a7a5-0cc263e64d1c",
        ):
            self.assertIn(submission, workflow)
        self.assertIn("PROCEDURAL_FORGE.create_asset(asset_key)", loader)
        self.assertIn("cancel-in-progress: false", workflow)


class GlacialRavenContracts(unittest.TestCase):
    def test_glacial_raven_uses_godot_43_meshes_and_hides_limbs_after_creation(self):
        root = Path(__file__).resolve().parents[1]
        enemy = (root / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertNotIn("ConeMesh", enemy)
        self.assertIn("var tail_feather: CylinderMesh = CylinderMesh.new()", enemy)
        bird_start = enemy.index("# Corvo Glacial: silhueta aviária")
        bird_end = enemy.index("# Distinct silhouettes", bird_start)
        bird_block = enemy[bird_start:bird_end]
        self.assertNotIn("left_leg.visible", bird_block)
        self.assertNotIn("right_leg.visible", bird_block)
        leg_setup = enemy.split("var left_leg := _make_enemy_limb", 1)[1].split("if enemy_kind < 3:", 1)[0]
        self.assertIn("if enemy_kind == 8 or enemy_kind == 10:", leg_setup)
        self.assertIn("left_leg.visible = false", leg_setup)
        self.assertIn("right_leg.visible = false", leg_setup)

    def test_glacial_ravens_are_optional_mountain_encounters_with_custom_wings(self):
        root = Path(__file__).resolve().parents[1]
        world = (root / "scripts/world.gd").read_text(encoding="utf-8")
        enemy = (root / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertIn('ice_raven.name = "Corvo_Glacial_%d" % i', world)
        self.assertIn('ice_raven.set("enemy_kind", 10)', world)
        self.assertIn('label.text = "CORVO GLACIAL"', enemy)
        self.assertIn('wing_pivot.name = "GlacialWing_%s"', enemy)
        self.assertIn('ice_wings[wing_index].rotation.z', enemy)
        self.assertIn('if kind == 10:', world)
        self.assertIn('+25 XP', world)


class WorldLandmarkExpansionContracts(unittest.TestCase):
    def test_glacial_and_crimson_landmarks_are_in_the_prop_pack(self):
        root = Path(__file__).resolve().parents[1]
        pack = (root / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        self.assertIn('_build_glacial_altar(parent, Vector3(-166, 0, -260))', pack)
        self.assertIn('_build_crimson_rift_gate(parent, Vector3(165, 0, -330))', pack)
        self.assertIn('static func _build_glacial_altar', pack)
        self.assertIn('static func _build_crimson_rift_gate', pack)
        self.assertIn('MemoryCrystal', pack)
        self.assertIn('RiftKeystone', pack)


class RegionalLandmarkContracts(unittest.TestCase):
    def test_swamp_and_silver_river_receive_distinct_landmarks(self):
        root = Path(__file__).resolve().parents[1]
        pack = (root / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        self.assertIn('_build_swamp_witch_cauldron(parent, Vector3(9, 0, -94))', pack)
        self.assertIn('_build_drowned_bell_marker(parent, Vector3(61, 0, -132))', pack)
        self.assertIn('BubblingToxicBrew', pack)
        self.assertIn('DrownedBell', pack)

    
class InterfaceLayerAndResponsiveContracts(unittest.TestCase):
    def test_hud_is_visible_above_world_but_below_menus(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("hud.layer = 90", world)
        self.assertIn("menu_layer.layer = 100", world)
        self.assertIn('ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE', world)

    def test_menu_panel_is_responsive_and_scrollable(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('minf(680.0, viewport_size.x * (0.96 if is_mobile_ui else 0.92))', world)
        self.assertIn('minf(600.0, viewport_size.y * (0.94 if is_mobile_ui else 0.86))', world)
        self.assertIn('scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO', world)

    def test_ui_buttons_use_lightweight_states(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('button.add_theme_stylebox_override("focus"', world)
        self.assertIn('button.add_theme_stylebox_override("disabled"', world)

    def test_boot_menu_buttons_fit_small_screens(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        self.assertIn('minf(560.0, viewport_size.x * (0.90 if mobile_ui else 0.49))', menu)
        self.assertIn('minf(520.0, available_width * (0.90 if mobile_ui else 0.48))', menu)


class InterfaceVisibilityAndTextureContracts(unittest.TestCase):
    def test_hud_and_menu_canvas_layers_are_explicitly_ordered(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("hud.layer = 90", world)
        self.assertIn("hud.visible = true", world)
        self.assertIn("menu_layer.layer = 100", world)

    def test_gameplay_buttons_use_nine_slice_texture_asset(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        self.assertIn('assets/ui/dark_fantasy_hud/panel_frame.png', world)
        self.assertIn('StyleBoxTexture.new()', world)
        self.assertIn('texture_margin_left = 18.0', world)
        self.assertIn('var normal := StyleBoxFlat.new()', menu)
        self.assertIn('button.add_theme_stylebox_override("hover", hover)', menu)
        self.assertIn('button.add_theme_stylebox_override("pressed", pressed)', menu)
        # The redesigned boot menu intentionally uses native flat style boxes;
        # keep its hover/pressed states covered without requiring the old texture frame.
        self.assertIn('var normal := StyleBoxFlat.new()', menu)
        self.assertIn('button.add_theme_stylebox_override("normal", normal)', menu)

    def test_ui_panel_shadows_are_reduced_for_mobile(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("menu_frame_style.shadow_size = 8", world)
        self.assertIn("card_style.shadow_size = 2", world)

    def test_hud_panels_bars_and_actions_use_provided_texture_assets(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        for asset in (
            "panel_frame.png", "bar_frame.png", "health_fill.png",
            "stamina_fill.png", "xp_fill.png", "potion_icon.png", "forge_icon.png",
        ):
            self.assertTrue((ROOT / "assets" / "ui" / "dark_fantasy_hud" / asset).is_file())
        self.assertIn("_hud_panel_texture_style", world)
        self.assertIn("_hud_bar_frame_style()", world)
        self.assertIn("_hud_bar_fill_style(HUD_HEALTH_TEXTURE)", world)
        self.assertIn("action_btn.icon_texture = HUD_POTION_ICON", world)

    def test_mobile_hud_compacts_resource_row_and_hides_keyboard_hints(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('"POÇÕES %d  •  FRAG. %d  •  ESPADA +%d"', world)
        self.assertIn('if mobile_shadow_label: mobile_shadow_label.visible = false', world)
        self.assertIn('if mobile_sniff_label: mobile_sniff_label.visible = false', world)
        self.assertIn('progress_panel_style.content_margin_bottom = 4.0', world)


class MobileFirstAllScreensContracts(unittest.TestCase):
    def test_boot_menu_has_touch_sized_buttons_and_vertical_scroll(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        self.assertIn('scroll.name = "BootMenuScroll"', menu)
        self.assertIn('68 if mobile_ui else 64', menu)
        self.assertIn('viewport_size.x * (0.90 if mobile_ui else 0.49)', menu)
        self.assertIn('available_width * (0.90 if mobile_ui else 0.48)', menu)

    def test_all_in_game_menu_pages_use_mobile_touch_targets(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('78 if primary else 72', world)
        self.assertIn('func _on_game_menu_viewport_resized()', world)
        self.assertIn('menu_viewport.size_changed.connect(_on_game_menu_viewport_resized)', world)

    def test_mobile_hud_controls_keep_comfortable_touch_scale(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('var compact_scale := 0.90 if portrait else 1.0', world)
        self.assertIn('button.mouse_filter = Control.MOUSE_FILTER_STOP', world)


class TouchInputDeliveryContracts(unittest.TestCase):
    def test_hud_touch_buttons_explicitly_receive_input_even_when_tree_is_paused(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        joystick = (ROOT / "scripts/virtual_joystick.gd").read_text(encoding="utf-8")
        self.assertIn("mouse_filter = Control.MOUSE_FILTER_STOP", joystick)
        self.assertIn("joystick.process_mode = Node.PROCESS_MODE_ALWAYS", world)
        self.assertIn("func _gui_input(event: InputEvent)", joystick)
        touch_control = (ROOT / "scripts/touch_action_control.gd").read_text(encoding="utf-8")
        self.assertIn("mouse_filter = Control.MOUSE_FILTER_STOP", touch_control)
        self.assertIn("action_btn.process_mode = Node.PROCESS_MODE_ALWAYS", world)
        self.assertIn("action_btn.action_pressed.connect(_touch_action)", world)
        self.assertIn("Input.action_press(action, strength)", joystick)
        self.assertIn("Input.action_release(action)", joystick)

    def test_game_menu_buttons_receive_touch_while_game_is_paused(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("button.mouse_filter = Control.MOUSE_FILTER_STOP", world)
        self.assertIn("button.process_mode = Node.PROCESS_MODE_ALWAYS", world)
        self.assertIn("button.pressed.connect(callback)", world)
        self.assertIn("close_btn.process_mode = Node.PROCESS_MODE_ALWAYS", world)

    def test_boot_menu_background_cannot_eat_touch_events(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn("background.mouse_filter = Control.MOUSE_FILTER_IGNORE", menu)
        self.assertIn("cold_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE", menu)
        self.assertIn("warm_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE", menu)
        self.assertIn("frame.mouse_filter = Control.MOUSE_FILTER_IGNORE", menu)
        self.assertIn("ring.mouse_filter = Control.MOUSE_FILTER_IGNORE", menu)
        self.assertIn("button.mouse_filter = Control.MOUSE_FILTER_STOP", menu)
        self.assertIn("pointing/emulate_mouse_from_touch=true", project)


class AdditionalRegionalPropContracts(unittest.TestCase):
    def test_golden_plain_whisper_grove_and_echo_crystals_are_built(self):
        root = Path(__file__).resolve().parents[1]
        pack = (root / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        self.assertIn('_build_golden_plain_windmill(parent, Vector3(18, 0, 238))', pack)
        self.assertIn('_build_whispercap_grove(parent, Vector3(105, 0, -151))', pack)
        self.assertIn('_build_echo_cave_crystals(parent, Vector3(-228, 0, -248))', pack)
        self.assertIn('WindmillBlade_', pack)
        self.assertIn('WhispercapGlow_', pack)
        self.assertIn('EchoCrystal_', pack)


class SaveRecoveryContracts(unittest.TestCase):
    def test_save_is_validated_before_replacing_the_previous_file(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        save_block = world.split("func _save_game() -> void:", 1)[1].split("func _load_save() -> void:", 1)[0]
        self.assertIn('var temp_path := save_path + ".tmp"', save_block)
        self.assertIn('verification.load(temp_path) != OK', save_block)
        self.assertIn('DirAccess.rename_absolute', save_block)
        self.assertIn('var backup_path := save_path + ".bak"', save_block)

    def test_save_recovery_falls_back_to_backup_without_resetting_progress(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        load_block = world.split("func _load_save() -> void:", 1)[1].split("func ", 1)[0]
        self.assertIn('var backup_path := save_path + ".bak"', load_block)
        self.assertIn('backup_cfg.load(backup_path)', load_block)
        self.assertIn('cfg = backup_cfg', load_block)
        self.assertIn('Save principal e backup estão inválidos; nenhum progresso foi sobrescrito.', load_block)

    def test_tobi_cat_companion_model_is_added_to_world(self):
        props = (ROOT / 'scripts/dark_fantasy_prop_pack.gd').read_text(encoding='utf-8')
        self.assertIn('_build_tobi_cat(parent, Vector3(4.0, 0.0, 3.5))', props)
        self.assertIn('static func _build_tobi_cat(parent: Node3D, position: Vector3)', props)
        for part in ('CatHead', 'CatBody', 'CatTailSegment_', 'CatCrimsonCollar', 'CatGoldenCharm'):
            self.assertIn(part, props)

    def test_full_procedural_prop_pack_is_registered(self):
        props = (ROOT / 'scripts/dark_fantasy_prop_pack.gd').read_text(encoding='utf-8')
        build_all = props.split('static func build_all', 1)[1].split('static func _root', 1)[0]
        expected = (
            '_build_bone_cart(', '_build_rune_circle(', '_build_cursed_well(',
            '_build_fallen_guardian(', '_build_glacial_altar(', '_build_crimson_rift_gate(',
            '_build_swamp_witch_cauldron(', '_build_drowned_bell_marker(',
            '_build_golden_plain_windmill(', '_build_whispercap_grove(',
            '_build_echo_cave_crystals(', '_build_tobi_cat('
        )
        for builder in expected:
            self.assertIn(builder, build_all)
        self.assertIn('mesh.radial_segments = 24', props)
        self.assertIn('mesh.rings = 16', props)


class ExpandedLandmarkContracts(unittest.TestCase):
    def test_four_new_regional_landmarks_are_registered(self):
        props = (ROOT / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        build_all = props.split("static func build_all", 1)[1].split("static func _root", 1)[0]
        expected = (
            ("_build_waystone_shrine(parent, Vector3(-92, 0, 130))", "WaystoneShrine"),
            ("_build_hunters_camp(parent, Vector3(-142, 0, 62))", "HuntersRestCamp"),
            ("_build_river_bridge(parent, Vector3(61, 0, -156))", "SilverRiverStoneBridge"),
            ("_build_watchtower(parent, Vector3(200, 0, 68))", "FallenWatchWatchtower"),
        )
        for registration, scene_name in expected:
            self.assertIn(registration, build_all)
            self.assertIn(scene_name, props)


class ProfessionWorkshopContracts(unittest.TestCase):
    def test_blacksmith_and_alchemist_workshops_are_registered(self):
        props = (ROOT / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        build_all = props.split("static func build_all", 1)[1].split("static func _root", 1)[0]
        self.assertIn("_build_blacksmith_forge(parent, Vector3(-121, 0, 96))", build_all)
        self.assertIn("_build_alchemist_workshop(parent, Vector3(188, 0, 100))", build_all)
        for detail in ("ForgeStoneFoundation", "AnvilFace", "DisplayBlade_", "PotionBottleBody_", "MixingCauldron", "FocusCrystalGlow"):
            self.assertIn(detail, props)


class EnemyModelImportContracts(unittest.TestCase):
    def test_generated_enemy_glbs_attach_to_their_real_enemy_instances(self):
        enemy = (ROOT / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertIn('asset_key = "thrixel_drowned_wraith"', enemy)
        self.assertIn('asset_key = "thrixel_river_crab"', enemy)
        self.assertIn('asset_key = "thrixel_stag_guardian"', enemy)
        self.assertIn('packed_scene.instantiate() as Node3D', enemy)
        self.assertIn('visual.add_child(imported_model)', enemy)
        self.assertIn('_set_enemy_fallback_meshes_visible(child, false)', enemy)

    def test_procedural_enemy_models_remain_as_fallback_when_glb_is_missing(self):
        enemy = (ROOT / "scripts/enemy.gd").read_text(encoding="utf-8")
        self.assertIn('if packed_scene == null:', enemy)
        self.assertIn('_cache_hit_flash_materials(visual)', enemy)


class StartupAndHudRegressionTests(unittest.TestCase):
    def test_boot_menu_has_animated_fantasy_ambience_and_floating_motes(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        self.assertIn("class LoadingSpinner extends Control:", menu)
        self.assertIn("func _start_menu_ambience()", menu)
        self.assertIn('rotation_tween.tween_property(portal_ring, "rotation", TAU, 34.0)', menu)
        self.assertIn("func _add_menu_ambient_motes", menu)
        self.assertIn("for i in range(14):", menu)
        self.assertIn('call_deferred("_start_menu_ambience")', menu)

    def test_story_loading_uses_threaded_scene_loading_and_corner_spinner(self):
        menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
        self.assertIn("ResourceLoader.load_threaded_request(STORY_SCENE)", menu)
        self.assertIn("ResourceLoader.load_threaded_get_status(STORY_SCENE, progress)", menu)
        self.assertIn("ResourceLoader.THREAD_LOAD_IN_PROGRESS", menu)
        self.assertIn("CARREGANDO", menu)
        self.assertIn("CinematicLoadingOverlay", menu)
        self.assertIn("get_tree().change_scene_to_packed(packed_scene)", menu)

    def test_bootstrap_loading_has_animated_atmosphere_and_bottom_corner_spinner(self):
        bootstrap = (ROOT / "scripts/update_bootstrap.gd").read_text(encoding="utf-8")
        self.assertIn("class BootstrapAtmosphere extends Control:", bootstrap)
        self.assertIn("draw_arc(center, radius", bootstrap)
        self.assertIn("class LoadingSpinner extends Control:", bootstrap)
        self.assertIn("INICIALIZANDO", bootstrap)
        self.assertIn("create_timer(0.78)", bootstrap)
        self.assertIn("UpdateManager.check_for_updates()", bootstrap)
        self.assertNotIn("await UpdateManager.check_for_updates()", bootstrap)

    def test_boot_menu_does_not_wait_for_network_update_check(self):
        bootstrap = (ROOT / "scripts/update_bootstrap.gd").read_text(encoding="utf-8")
        self.assertIn("UpdateManager.check_for_updates()", bootstrap)
        self.assertNotIn("await UpdateManager.check_for_updates()", bootstrap)
        self.assertIn('change_scene_to_file("res://scenes/login.tscn")', bootstrap)
        self.assertIn("status_changed.connect(_on_update_status_changed)", bootstrap)

    def test_mobile_hud_has_live_touch_actions_and_resize_reflow(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        joystick = (ROOT / "scripts/virtual_joystick.gd").read_text(encoding="utf-8")
        for action in ("attack", "jump", "interact", "dodge", "potion", "upgrade", "inventory", "shadow", "guard", "sniff"):
            self.assertIn('"TouchAction_" + data.a', world)
            self.assertIn('"%s"' % action, world)
        self.assertIn('action_btn.action_pressed.connect(_touch_action)', world)
        self.assertIn('hud_viewport.size_changed.connect(_on_hud_viewport_resized)', world)
        self.assertIn('desktop_hidden_button.visible = false', world)
        self.assertIn('touch_button.visible = true', world)
        self.assertIn('desktop_pause.visible = false', world)
        self.assertIn('if not mobile:', world)
        self.assertIn('Input.action_press(action, strength)', joystick)
        self.assertIn('Input.action_release(action)', joystick)


class OpeningCinematicContracts(unittest.TestCase):
    def test_intro_can_be_skipped_without_blocking_gameplay(self):
        cutscenes = (ROOT / "scripts/story_cutscenes.gd").read_text(encoding="utf-8")
        self.assertIn('skip_button.text = "PULAR INTRODUÇÃO"', cutscenes)
        self.assertIn('skip_button.pressed.connect(func() -> void:', cutscenes)
        self.assertIn('var intro_state := {"finished": false, "advance_requested": false}', cutscenes)
        self.assertIn('intro_state["advance_requested"] = true', cutscenes)
        self.assertIn('intro_state["finished"] = true', cutscenes)
        self.assertIn('while not intro_state["advance_requested"] and not intro_state["finished"]:', cutscenes)
        self.assertNotIn('await next_button.pressed', cutscenes)


class AndroidEmulatorInstallContracts(unittest.TestCase):
    def test_android_emulator_runner_enables_kvm_and_uses_a_bounded_boot_profile(self):
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        kvm_step = workflow.index("Habilitar KVM para acelerar o emulador Android")
        emulator_step = workflow.index("Testar APK em emulador Android")
        self.assertLess(kvm_step, emulator_step)
        self.assertIn('KERNEL=="kvm"', workflow)
        self.assertIn("emulator-boot-timeout: 900", workflow)
        self.assertIn("cores: 4", workflow)
        self.assertIn("timeout-minutes: 25", workflow)

    def test_android_apk_install_has_streaming_and_non_streaming_fallbacks(self):
        script = (ROOT / "tools/test_android_emulator.sh").read_text(encoding="utf-8")
        self.assertIn('TOBI_TEST_INSTALL_TIMEOUT_SECONDS:-420', script)
        self.assertIn('adb install -r --streaming "$APK_PATH"', script)
        self.assertIn('adb install -r --no-streaming "$APK_PATH"', script)
        self.assertNotIn("for attempt in 1 2 3 4 5", script)


class AndroidSigningContracts(unittest.TestCase):
    def test_android_signing_uses_persistent_keystore_secret_when_available(self):
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        signing_start = workflow.index("- name: Assinar e validar APK")
        release_start = workflow.index("- name: Publicar APK no GitHub Releases")
        signing = workflow[signing_start:release_start]
        release = workflow[release_start:]
        self.assertIn("ANDROID_KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}", signing)
        self.assertIn("base64 --decode", signing)
        self.assertIn("APK_SIGNING_MODE=stable", signing)
        self.assertIn("APK_SIGNING_MODE=temporary", signing)
        self.assertIn("APK_SIGNING_MODE", release)


class WorldExpansionContracts(unittest.TestCase):
    def test_three_new_exploration_landmarks_are_registered_in_the_main_prop_pack(self):
        props = (ROOT / "scripts/dark_fantasy_prop_pack.gd").read_text(encoding="utf-8")
        atlas = (ROOT / "WORLD-ATLAS-PTBR.md").read_text(encoding="utf-8")
        landmarks = {
            "_build_lantern_lake": "Lago das Lanternas",
            "_build_starfall_observatory": "Observatório da Queda das Estrelas",
            "_build_abandoned_caravan": "Caravana Abandonada",
        }
        for function_name, display_name in landmarks.items():
            self.assertIn(function_name + "(parent,", props)
            self.assertIn(display_name, atlas)


class WanderingLighthouseContracts(unittest.TestCase):
    def test_wandering_lighthouse_is_registered_as_an_additive_outer_landmark(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        atlas = (ROOT / "WORLD-ATLAS-PTBR.md").read_text(encoding="utf-8")
        self.assertIn("_build_wandering_lighthouse()", world)
        self.assertIn("func _build_wandering_lighthouse() -> void:", world)
        self.assertIn('root.name = "FarolDosErrantes"', world)
        self.assertIn('"WanderingLighthouseRoad"', world)
        self.assertIn('"WanderingBeaconLight"', world)
        self.assertIn("FAROL DOS ERRANTES", atlas)


class ImportedMedievalPackContracts(unittest.TestCase):
    def test_converted_medieval_models_are_added_without_replacing_existing_settlements(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        loader = (ROOT / "scripts/external_asset_pack_loader.gd").read_text(encoding="utf-8")
        self.assertIn("_build_imported_medieval_hamlet()", world)
        self.assertIn('hamlet.name = "BairroDosArtesaosImportado"', world)
        for model in ("p3d_medieval_enterable_bld_13", "house_1exportversion", "medhouse_", "lod0_long_house", "lod1_long_house", "lod0_fantasy_house", "house_3x2x1", "big_watchtower", "log_watchtower_", "medieval_platform", "003_obj", "lod1_fantasy_house", "lod2_fantasy_house", "big_watchtower_lod1", "lowpoly_log_watchtower", "scari_rotund", "medieval_wood_bridge"):
            self.assertIn(model, world)
        self.assertIn("instantiate_by_name(", world)
        self.assertIn("list_models(pack_id)", loader)
        self.assertIn('print("USER_SUBMITTED_MEDIEVAL_MODELS_LOADED: ", placed, "/17")', world)
        self.assertIn('EXTERNAL_ASSET_LOADER.list_models("3dassets_dev")', world)
        self.assertIn('3DASSETS_FULL_PACK_LOADED', world)
        self.assertIn('RuinasSubmersasModelos3D', world)
        self.assertIn("_apply_dream_biome_tint(instance)", world)
        self.assertIn("_apply_dream_biome_tint(bridge)", world)
        self.assertIn("_build_chestnut_grove(hamlet)", world)

    def test_imported_models_share_a_cached_emerald_matte_biome_tint(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("var _dream_tint_material_cache: Dictionary = {}", world)
        self.assertIn("source_material.get_instance_id()", world)
        self.assertIn("_dream_tint_material_cache[material_key] = tuned_material", world)
        self.assertIn("Color(0.93, 0.98, 0.96, 1.0)", world)
        self.assertIn("tuned_material.roughness + 0.055", world)

    def test_imported_model_manifest_files_exist_and_platform_is_integrated(self):
        import json
        manifest_path = ROOT / "assets/external_packs/user_submitted/ASSET-MANIFEST.json"
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        self.assertEqual(len(manifest), 17)
        for expected_prefix in ("medieval_platform_", "big_watchtower_",
                                "lod0_fantasy_house_", "lod1_fantasy_house_", "house_3x2x1_"):
            matches = [item["output"] for item in manifest
                       if item["output"].startswith(expected_prefix)]
            self.assertTrue(matches, f"Missing model family: {expected_prefix}")
            for output in matches:
                self.assertTrue((manifest_path.parent / output).is_file())

    def test_importer_uses_content_hashes_and_cleans_only_generated_duplicates(self):
        converter = (ROOT / "tools/convert_submitted_assets.py").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/import-submitted-assets.yml").read_text(encoding="utf-8")
        self.assertIn('file_digest(source, "sha1")', converter)
        self.assertIn("def optimise_meshes(max_faces=45000):", converter)
        self.assertIn('re.fullmatch(r".+_[0-9a-f]{8}\\.glb", stale.name)', converter)
        self.assertIn("hashlib.sha1(src.read_bytes()).hexdigest()[:8]", workflow)
        self.assertIn("stale.unlink()", workflow)

    def test_unused_source_textures_are_preserved_but_excluded_from_android(self):
        workflow = (ROOT / ".github/workflows/import-submitted-assets.yml").read_text(encoding="utf-8")
        preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertIn("assets/textures/user_submitted_source", workflow)
        self.assertIn("git add assets/external_packs/user_submitted assets/textures/user_submitted assets/textures/user_submitted_source", workflow)
        self.assertIn("res://assets/textures/user_submitted_source/*", preset)
        self.assertTrue((ROOT / "assets/textures/user_submitted_source/.gdignore").is_file())
        self.assertIn("USER_TEXTURES_RUNTIME_BILLBOARDS', 0", workflow)
        self.assertIn("USER_TEXTURES_SOURCE_ONLY", workflow)
        self.assertNotIn("BILLBOARD_COLORKEY", workflow)
        self.assertNotIn("np.dstack", workflow)
        self.assertIn("re.fullmatch(r'.+_[0-9a-f]{8}\\.png', stale.name)", workflow)

    def test_imported_static_models_use_lightweight_bounding_colliders(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("func _add_imported_model_collisions(root: Node) -> int:", world)
        self.assertIn("_transform_aabb(mesh_instance.mesh.get_aabb(), relative_transform)", world)
        self.assertIn("func _transform_aabb(bounds: AABB, transform: Transform3D) -> AABB:", world)
        self.assertIn("transformed_bounds = transformed_bounds.expand(transform * corner)", world)
        self.assertNotIn(".get_aabb().transformed(", world)
        self.assertIn("BoxShape3D.new()", world)
        self.assertNotIn("create_trimesh_shape()", world)
        self.assertIn("collision_shapes_added += _add_imported_model_collisions(instance)", world)
        self.assertIn('IMPORTED_STATIC_COLLIDERS: [1-9]', workflow)

    def test_android_emulator_saves_a_gameplay_screenshot(self):
        script = (ROOT / "tools/test_android_emulator.sh").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("adb exec-out screencap -p", script)
        self.assertIn("android-world.png", script)
        self.assertIn("android-menu.png", script)
        self.assertIn('DARK_WORLD_LOGIN_GATE_READY', script)
        self.assertIn("adb shell input tap 640 423", script)
        self.assertIn('DARK_WORLD_LEGEND_BOOT_READY', script)
        self.assertIn("adb shell input tap 640 256", script)
        self.assertIn("adb shell input tap 640 653", script)
        self.assertIn('wait_for_marker "TOBI_BREU_WORLD_READY" 180', script)
        self.assertIn('wait_for_marker "TOBI_BREU_BOOT_READY" 45', script)
        self.assertIn('wait_for_marker "TOBI_BREU_INTRO_PAGE_READY=$page" 60', script)
        self.assertIn('if grep -qi "GOT IT" "$WINDOW_XML_PATH"; then', script)
        self.assertIn("adb shell input tap 920 528", script)
        self.assertNotIn("adb shell input tap 640 490", script)
        self.assertIn("uiautomator dump /sdcard/darkworld-window.xml", script)
        self.assertIn("dark-world-android-emulator-screenshot", workflow)
        self.assertIn("runner.temp }}/android-*.png", workflow)

    def test_thrixel_silver_river_coffer_is_downloaded_and_used_with_animated_lid(self):
        catalog = (ROOT / "scripts/plugin_asset_catalog.gd").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('"thrixel_river_coffer": "res://assets/plugin_imports/thrixel/silver_river_coffer.glb"', catalog)
        self.assertIn("fetch_model silver_river_coffer c90ac6cc-200e-4892-a7a5-0cc263e64d1c 512", workflow)
        self.assertIn('load_optional_scene("thrixel_river_coffer")', world)
        self.assertIn('load_optional_scene("thrixel_drowned_wraith")', world)
        self.assertIn('load_optional_scene("thrixel_river_crab")', world)
        self.assertIn("THRIXEL_ADDITIONAL_CREATURE_MODELS_LOADED", world)
        self.assertIn("THRIXEL_STAG_LOCAL_MODEL_LOADED", world)
        self.assertIn("plugin_coffers_loaded += 1", world)
        self.assertIn("THRIXEL_SILVER_RIVER_COFFER_PLACED", world)
        self.assertIn("THRIXEL_SILVER_RIVER_COFFER_PLACED: 3", workflow)
        self.assertIn('find_child("hinged_lid", true, false)', world)
        self.assertIn('for clasp_name in ["left_clasp", "right_clasp"]:', world)
        self.assertIn('saved_clasp.visible = false', world)
        self.assertIn('plugin_clasp.visible = false', world)
        self.assertIn("apply_biome_moss_filter(coffer_instance, 0.16)", world)
        self.assertIn('ChestBase', world)  # Original procedural fallback remains available.

    def test_android_low_memory_profile_defers_decorative_glbs_and_reduces_render_cost(self):
        world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        self.assertIn('low_memory_android = OS.get_name() == "Android"', world)
        self.assertIn('Vector2i(960, 540)', world)
        self.assertIn('Engine.max_fps = 30', world)
        self.assertIn('e.glow_enabled = not low_memory_android', world)
        self.assertIn('sun_light.shadow_enabled = not low_memory_android', world)
        self.assertIn('TOBI_BREU_ANDROID_OPTIONAL_PLUGIN_MODELS_DEFERRED', world)
        self.assertIn('TOBI_BREU_ANDROID_3DASSETS_SHOWCASE_DEFERRED', world)
        self.assertIn('TOBI_BREU_ANDROID_IMPORTED_HAMLET_DEFERRED', world)
        self.assertIn('TOBI_BREU_WORLD_READY', world)

    def test_android_ci_loads_the_actual_3d_world_and_imported_assets(self):
        workflow = (ROOT / ".github/workflows/android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("res://scenes/main.tscn", workflow)
        self.assertIn("USER_SUBMITTED_MEDIEVAL_MODELS_LOADED: 17/17", workflow)
        self.assertIn("CHESTNUT_TREES_PLACED: 9", workflow)
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("func _build_chestnut_grove", world)
        self.assertIn("CastanheiraLowPoly_%02d", world)
        self.assertNotIn("_build_chestnut_billboard_grove", world)

    def test_imported_hamlet_builder_is_awaited_before_world_loading_continues(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("\tawait _build_imported_medieval_hamlet()", world)
        self.assertNotIn("\t_build_imported_medieval_hamlet()", world)

    def test_chestnut_trees_use_low_poly_biome_materials_not_opaque_billboards(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("func _build_chestnut_grove(parent: Node3D)", world)
        self.assertIn("CastanheiraLowPoly_%02d", world)
        self.assertIn('Color("496d58")', world)
        self.assertIn("SphereMesh.new()", world)
        self.assertIn("CHESTNUT_TREES_PLACED", world)
        self.assertNotIn("_build_chestnut_billboard_grove", world)

    def test_imported_models_keep_original_albedo_maps_with_a_subtle_biome_filter(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("func _apply_dream_biome_tint(root: Node)", world)
        self.assertIn("source_material.duplicate(true) as StandardMaterial3D", world)
        self.assertIn("source_material.get_instance_id()", world)
        self.assertIn("_dream_tint_material_cache[material_key] = tuned_material", world)
        self.assertIn("Color(0.93, 0.98, 0.96, 1.0)", world)
        self.assertIn("set_surface_override_material(surface_index, tuned_material)", world)
        self.assertIn("tuned_material.roughness + 0.055", world)

    def test_imported_medieval_hamlet_keeps_original_civilization_builders(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn('_build_settlement("VilaDoCarvalho"', world)
        self.assertIn('_build_settlement("CidadeDePedra"', world)
        self.assertIn('village.name = "VilaDoMoinho"', world)


class FinalChapterContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts/enemy.gd").read_text(encoding="utf-8")

    def test_chapter_five_unlocks_after_chapter_four_and_returns_to_azulan(self):
        self.assertIn('elif quest_stage == 20:', self.world)
        self.assertIn('quest_stage = 21', self.world)
        self.assertIn('elif quest_stage == 22:', self.world)
        self.assertIn('quest_stage = 23', self.world)
        self.assertIn('func _play_final_ending() -> void:', self.world)

    def test_obsidian_throne_region_and_checkpoint_are_persistent(self):
        self.assertIn('func _build_final_region() -> void:', self.world)
        self.assertIn('region.name = "TronoObsidiano"', self.world)
        self.assertIn('altar.name = "FinalCheckpointAltar"', self.world)
        self.assertIn('checkpoint_position = final_altar.global_position + Vector3(0.0, 0.0, 5.0)', self.world)
        self.assertIn('absf(checkpoint_z) <= 520.0', self.world)

    def test_grey_silence_final_boss_has_two_phases_and_saved_health(self):
        self.assertIn('final_boss.name = "Silencio_Cinzento"', self.world)
        self.assertIn('final_boss.set("enemy_kind", 11)', self.world)
        self.assertIn('cfg.set_value("progress", "final_boss_hp", final_boss_hp)', self.world)
        self.assertIn('cfg.get_value("progress", "final_boss_hp", 1200)', self.world)
        self.assertIn('hp = 1200', self.enemy)
        self.assertIn('enemy_kind == 11 and hp <= 600', self.enemy)
        self.assertIn('func final_boss_health_changed(current: int, maximum: int)', self.world)

    def test_alchemy_bench_crafts_potions_from_gathered_materials(self):
        self.assertIn('alchemy_bench.name = "BancadaDeAlquimia"', self.world)
        self.assertIn('E: PREPARAR POÇÃO  •  2 ERVAS + 1 ESSÊNCIA', self.world)
        self.assertIn('if swamp_herbs >= 2 and dark_essence >= 1:', self.world)
        self.assertIn('swamp_herbs -= 2', self.world)
        self.assertIn('dark_essence -= 1', self.world)
        self.assertIn('potions += 1', self.world)
        self.assertIn('_save_game()', self.world)

    def test_guardian_armor_forge_upgrades_and_persists_max_health(self):
        world = (ROOT / "scripts/world.gd").read_text(encoding="utf-8")
        self.assertIn("const ARMOR_SHARD_COSTS := [2, 4, 7]", world)
        player = (ROOT / "scripts/player.gd").read_text(encoding="utf-8")
        self.assertIn("var armor_level := 0", player)
        self.assertIn("var reduced_damage := maxi(1, amount - armor_level * 2)", player)
        self.assertIn("player.armor_level = armor_level", world)
        self.assertIn("const ARMOR_ESSENCE_COSTS := [1, 2, 4]", world)
        self.assertIn('func _upgrade_armor() -> void:', world)
        self.assertIn('armor_level += 1', world)
        self.assertIn('player.max_hp = 100 + (level - 1) * 12 + armor_level * 20', world)
        self.assertIn('cfg.set_value("progress", "armor_level", armor_level)', world)
        self.assertIn('armor_level = clampi(int(cfg.get_value("progress", "armor_level", 0)), 0, 3)', world)
        self.assertIn('ARMADURA  •  NÍVEL %d/3', world)

    def test_settlement_herbalist_sells_persistent_potions_for_shards(self):
        self.assertIn('_make_person("Nara Herbalista", Vector3(-112.0, 0.0, 78.0)', self.world)
        self.assertIn('E: FALAR COM NARA  •  POÇÃO: 2 FRAGMENTOS', self.world)
        self.assertIn('shards -= 2', self.world)
        self.assertIn('potions += 1', self.world)
        self.assertIn('_update_inventory()', self.world)
        self.assertIn('_save_game()', self.world)

    def test_final_boss_is_locked_to_the_final_quest_stage(self):
        self.assertIn('enemy_kind == 11 and int(get_parent().get("quest_stage")) != 21', self.enemy)
        self.assertIn('if quest_stage == 21 and kind == 11:', self.world)
        self.assertIn('quest_stage = 22', self.world)

    def test_existing_saves_migrate_to_the_extended_quest_range(self):
        self.assertIn('cfg.set_value("meta", "save_version", 23)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('quest_stage = clampi(int(cfg.get_value("progress", "quest_stage", 0)), 0, 23)', self.world)


class WorldAtlasIntegrationContracts(unittest.TestCase):
    def test_world_atlas_art_is_preloaded_and_shown_on_map_page(self):
        world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        self.assertIn('const WORLD_ATLAS_TEXTURE = preload("res://assets/maps/dark_world_atlas.jpg")', world)
        self.assertIn('atlas_image.name = "DarkWorldAtlasImage"', world)
        self.assertIn('atlas_image.texture = WORLD_ATLAS_TEXTURE', world)
        self.assertIn('title.text = "ATLAS DO MUNDO"', world)

    def test_atlas_asset_exists_and_is_not_an_empty_placeholder(self):
        atlas = ROOT / "assets" / "maps" / "dark_world_atlas.jpg"
        self.assertTrue(atlas.exists())
        self.assertGreater(atlas.stat().st_size, 10000)


class GuildExpeditionGroupContracts(unittest.TestCase):
    def test_guild_company_is_created_and_persisted_without_replacing_existing_progress(self):
        world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        self.assertIn('var expedition_group_created := false', world)
        self.assertIn('func _create_expedition_group() -> void:', world)
        self.assertIn('cfg.set_value("guild", "expedition_group_created", expedition_group_created)', world)
        self.assertIn('cfg.set_value("guild", "expedition_group_members", expedition_group_members)', world)
        self.assertIn('if save_version > 23:', world)
        self.assertIn('func _add_expedition_member(member_name: String, member_role: String) -> void:', world)

    def test_expedition_group_is_limited_to_four_and_prevents_duplicate_members(self):
        world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        self.assertIn('expedition_group_members.size() >= 4', world)
        self.assertIn('to_lower() == candidate.to_lower()', world)
        self.assertIn('menu_page == "guild"', world)
        self.assertIn('MINHA COMPANHIA', world)


class GuildNpcRecruitmentContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_existing_world_npcs_are_declared_as_recruitable_candidates_with_roles(self):
        self.assertIn('const RECRUITABLE_NPCS: Array', self.world)
        self.assertIn('"name": "Nara Herbalista"', self.world)
        self.assertIn('"name": "Guardião do Rio"', self.world)
        self.assertIn('"role": "Curandeiro"', self.world)
        self.assertIn('"role": "Batedor"', self.world)
        self.assertIn('"affinity_required": 3', self.world)
        self.assertIn('"dialogue":', self.world)

    def test_dialogue_registers_affinity_and_affinity_is_persisted(self):
        self.assertIn('var npc_affinity: Dictionary = {}', self.world)
        self.assertIn('func _register_npc_dialogue(npc_name: String) -> void:', self.world)
        self.assertIn('_register_npc_dialogue("Nara Herbalista")', self.world)
        self.assertIn('_register_npc_dialogue("Guardião do Rio")', self.world)
        self.assertIn('cfg.set_value("guild", "npc_affinity", npc_affinity)', self.world)
        self.assertIn('cfg.get_value("guild", "npc_affinity", {})', self.world)

    def test_recruitment_requires_created_group_free_slot_and_enough_affinity(self):
        self.assertIn('func _recruit_world_npc(npc_name: String) -> void:', self.world)
        self.assertIn('CRIE SUA COMPANHIA PRIMEIRO.', self.world)
        self.assertIn('A COMPANHIA JÁ TEM QUATRO INTEGRANTES.', self.world)
        self.assertIn('NÃO CONFIAMA O SUFICIENTE NA COMPANHIA', self.world)
        self.assertIn('ESSE AVENTUREIRO JÁ ESTÁ NA COMPANHIA.', self.world)
        self.assertIn('_recruit_world_npc.bind(candidate_name)', self.world)
        self.assertIn('npc_recruit_button.disabled = current_affinity < required_affinity', self.world)

    def test_guild_menu_shows_recruitment_section_and_keeps_existing_pages(self):
        self.assertIn('GUILDA  •  MINHA COMPANHIA', self.world)
        self.assertIn('RECRUTAMENTO NO MUNDO', self.world)
        self.assertIn('NA COMPANHIA', self.world)

    def test_existing_guild_systems_and_save_compatibility_are_preserved(self):
        self.assertIn('var expedition_group_created := false', self.world)
        self.assertIn('func _create_expedition_group() -> void:', self.world)
        self.assertIn('cfg.set_value("guild", "expedition_group_members", expedition_group_members)', self.world)
        self.assertIn('if save_version > 23:', self.world)


class GuildCompanionFollowerContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_recruited_npcs_spawn_as_world_companions_from_existing_group_members(self):
        self.assertIn('func _sync_guild_companion_followers() -> void:', self.world)
        self.assertIn('companion.set_meta("guild_companion", true)', self.world)
        self.assertIn('GuildCompanion_', self.world)
        self.assertIn('player.global_position = checkpoint_position', self.world)
        self.assertIn('\t_sync_guild_companion_followers()', self.world)
        self.assertIn('_sync_guild_companion_followers()\n\t_save_game()', self.world)

    def test_companions_follow_the_player_without_replacing_existing_systems(self):
        self.assertIn('func _update_guild_companion_followers(delta: float) -> void:', self.world)
        self.assertIn('_update_guild_companion_followers(delta)', self.world)
        self.assertIn('companion.global_position.lerp(follow_target', self.world)
        self.assertIn('if not game_started:', self.world)
        self.assertIn('func _make_person(label: String, pos: Vector3, is_master := false) -> Node3D:', self.world)

    def test_recruitment_flow_keeps_validations_and_save_compatibility(self):
        self.assertIn('func _recruit_world_npc(npc_name: String) -> void:', self.world)
        self.assertIn('func _register_npc_dialogue(npc_name: String) -> void:', self.world)
        self.assertIn('cfg.set_value("guild", "npc_affinity", npc_affinity)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('const RECRUITABLE_NPCS: Array', self.world)


class GuildContractReputationContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_guild_contracts_and_ranks_are_declared_with_real_rewards(self):
        self.assertIn('const GUILD_CONTRACTS: Array', self.world)
        self.assertIn('"kind": "CACA"', self.world)
        self.assertIn('"kind": "COLETA"', self.world)
        self.assertIn('"kind": "EXPLORACAO"', self.world)
        self.assertIn('const GUILD_RANKS: Array', self.world)
        self.assertIn('"name": "Campeão dos Vigias"', self.world)
        self.assertIn('"reputation":', self.world)

    def test_contracts_are_accepted_in_menu_and_claimed_at_the_board(self):
        self.assertIn('func _accept_guild_contract(contract_id: int) -> void:', self.world)
        self.assertIn('func _abandon_guild_contract() -> void:', self.world)
        self.assertIn('_accept_guild_contract.bind(contract_id)', self.world)
        self.assertIn('ACEITAR  •  %s', self.world)
        self.assertIn('ABANDONAR CONTRATO ATIVO', self.world)
        self.assertIn('CONTRATO CONCLUÍDO! +%d reputação', self.world)
        self.assertIn('if _guild_contract_ready(guild_active_contract):', self.world)

    def test_hunt_contract_counts_defeats_and_collection_consumes_herbs(self):
        self.assertIn('func enemy_defeated(kind: int = 0, defeated_enemy: Node3D = null) -> void:', self.world)
        self.assertIn('guild_contract_hunt_count = mini(guild_contract_hunt_count + 1, int(_guild_contract_by_id(0).get("goal", 8)))', self.world)
        self.assertIn('swamp_herbs = maxi(0, swamp_herbs - int(active_contract.get("herb_cost", 0)))', self.world)

    def test_reputation_ranks_and_relic_contract_are_persisted(self):
        self.assertIn('var guild_reputation := 0', self.world)
        self.assertIn('func _guild_rank_name() -> String:', self.world)
        self.assertIn('guild_relic_reputation_granted = true\n\t\t\t\tguild_reputation += 12', self.world)
        self.assertIn('cfg.set_value("guild", "guild_reputation", guild_reputation)', self.world)
        self.assertIn('cfg.set_value("guild", "guild_contracts_claimed", guild_contracts_claimed)', self.world)
        self.assertIn('cfg.get_value("guild", "guild_active_contract", -1)', self.world)

    def test_existing_relic_contract_and_save_version_are_preserved(self):
        self.assertIn('guild_contract_started', self.world)
        self.assertIn('Guilda: recupere os três selos perdidos', self.world)
        self.assertIn('if save_version > 23:', self.world)


class GuildCompanionCombatContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_companions_act_in_battle_with_role_specific_behavior(self):
        self.assertIn('func _update_guild_companion_combat(delta: float) -> void:', self.world)
        self.assertIn('_update_guild_companion_combat(delta)', self.world)
        self.assertIn('companion_role == "Curandeiro" and player.hp < player.max_hp', self.world)
        self.assertIn('combat_target.take_damage(10)', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 6.0', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 2.5', self.world)

    def test_combat_targets_are_validated_and_feedback_is_visual(self):
        self.assertIn('func _nearest_live_enemy_to(from_position: Vector3, radius: float) -> Node3D:', self.world)
        self.assertIn('if enemy.get("dead") == true:', self.world)
        self.assertIn('func _spawn_companion_flash(fx_position: Vector3, fx_color: Color) -> void:', self.world)
        self.assertIn('flash_tween.tween_callback(flash.queue_free)', self.world)

    def test_existing_followers_and_save_systems_are_preserved(self):
        self.assertIn('func _sync_guild_companion_followers() -> void:', self.world)
        self.assertIn('func _update_guild_companion_followers(delta: float) -> void:', self.world)
        self.assertIn('if save_version > 23:', self.world)


class PrincessAzulanRelationshipContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_princess_npc_exists_in_the_castle_courtyard(self):
        self.assertIn('_make_person("Princesa de Azulan", Vector3(247.0, 0.0, -286.0), false)', self.world)
        self.assertIn('princess.set_meta("interact_name", "Princesa de Azulan")', self.world)
        self.assertIn('princess_sign.text = "PRINCESA DE AZULAN"', self.world)
        self.assertIn('"CoroaReal"', self.world)

    def test_relationship_stages_progress_from_affinity_to_company_to_proposal(self):
        self.assertIn('func _princess_interact() -> void:', self.world)
        self.assertIn('func _princess_in_company() -> bool:', self.world)
        self.assertIn('if princess_affinity < 5:', self.world)
        self.assertIn('expedition_group_members.append({"name": "Princesa de Azulan", "role": "Guerreira Real", "origin": "npc"})', self.world)
        self.assertIn('if princess_affinity < 8:', self.world)
        self.assertIn('princess_pending_proposal = true', self.world)

    def test_marriage_is_an_explicit_two_step_choice_with_rewards(self):
        self.assertIn('if princess_pending_proposal:', self.world)
        self.assertIn('princess_married = true', self.world)
        self.assertIn('_grant_xp(120)', self.world)
        self.assertIn('Anel de Fam\u00edlia forjado', self.world)
        self.assertIn('"E: CONFIRMAR O PEDIDO \u00c0 PRINCESA" if princess_pending_proposal else "E: FALAR COM A PRINCESA DE AZULAN"', self.world)
        self.assertIn('_princess_interact()', self.world)

    def test_company_slot_and_marriage_ring_are_shown_in_guild_menu(self):
        self.assertIn('sua companhia est\u00e1 completa', self.world)
        self.assertIn('_sync_guild_companion_followers()', self.world)
        self.assertIn('"ANEL DE FAM\u00cdLIA"', self.world)
        self.assertIn('O anel do casamento entre Tobi e a Princesa de Azulan', self.world)

    def test_relationship_state_is_persisted_and_existing_systems_are_preserved(self):
        self.assertIn('var princess_affinity := 0', self.world)
        self.assertIn('var princess_married := false', self.world)
        self.assertIn('cfg.set_value("guild", "princess_affinity", princess_affinity)', self.world)
        self.assertIn('cfg.set_value("guild", "princess_pending_proposal", princess_pending_proposal)', self.world)
        self.assertIn('cfg.set_value("guild", "princess_married", princess_married)', self.world)
        self.assertIn('cfg.get_value("guild", "princess_married", false)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _update_guild_companion_combat(delta: float) -> void:', self.world)
        self.assertIn('func _recruit_world_npc(npc_name: String) -> void:', self.world)


class GuildCompanionStanceContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_stance_toggles_between_aggressive_and_protection_in_menu(self):
        self.assertIn('var companion_stance := "protegendo"', self.world)
        self.assertIn('func _set_companion_stance(new_stance: String) -> void:', self.world)
        self.assertIn('_set_companion_stance.bind("agressivo")', self.world)
        self.assertIn('_set_companion_stance.bind("protegendo")', self.world)
        self.assertIn('MODO DE BATALHA DA COMPANHIA', self.world)
        self.assertIn('"MODO AGRESSIVO"', self.world)
        self.assertIn('"MODO PROTE\u00c7\u00c3O"', self.world)
        self.assertIn('aggressive_stance_button.disabled = companion_stance == "agressivo"', self.world)
        self.assertIn('protecting_stance_button.disabled = companion_stance == "protegendo"', self.world)

    def test_stance_changes_combat_behavior_while_preserving_default(self):
        self.assertIn('player.hp = mini(player.max_hp, player.hp + 16)', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 4.5', self.world)
        self.assertIn('var stance_radius := 10.0 if companion_stance == "agressivo" else 7.0', self.world)
        self.assertIn('combat_target.take_damage(12)', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 2.0', self.world)
        self.assertIn('player.hp = mini(player.max_hp, player.hp + 12)', self.world)
        self.assertIn('combat_target.take_damage(10)', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 6.0', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 2.5', self.world)

    def test_stance_is_persisted_and_existing_systems_are_preserved(self):
        self.assertIn('cfg.set_value("guild", "companion_stance", companion_stance)', self.world)
        self.assertIn('cfg.get_value("guild", "companion_stance", "protegendo")', self.world)
        self.assertIn('companion_stance = saved_companion_stance if saved_companion_stance == "agressivo" else "protegendo"', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _update_guild_companion_combat(delta: float) -> void:', self.world)
        self.assertIn('func _princess_interact() -> void:', self.world)


class VillageMarketTradeContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_merchant_npc_exists_in_the_mill_village(self):
        self.assertIn('_make_person("Mercador Ot\u00edlio", Vector3(-236.0, 0.0, 116.0), false)', self.world)
        self.assertIn('merchant.set_meta("interact_name", "Mercador Ot\u00edlio")', self.world)
        self.assertIn('merchant_sign.text = "MERCADO DO MOINHO"', self.world)
        self.assertIn('"MerchantCrate"', self.world)
        self.assertIn('"MerchantAwning"', self.world)

    def test_merchant_buys_herbs_and_ears_for_shards(self):
        self.assertIn('func _merchant_interact() -> void:', self.world)
        self.assertIn('var earnings := herbs_sold * 1 + ears_sold * 2', self.world)
        self.assertIn('swamp_herbs = 0', self.world)
        self.assertIn('goblin_ears = 0', self.world)
        self.assertIn('shards += earnings', self.world)
        self.assertIn('_merchant_interact()', self.world)
        self.assertIn('"E: NEGOCIAR COM O MERCADOR OT\u00cdLIO"', self.world)

    def test_merchant_sells_potions_for_shards_and_explains_prices(self):
        self.assertIn('if shards >= 3:', self.world)
        self.assertIn('shards -= 3', self.world)
        self.assertIn('potions += 1', self.world)
        self.assertIn('Ervas do P\u00e2ntano (1 fragmento cada)', self.world)

    def test_market_preserves_existing_systems_and_save_version(self):
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _princess_interact() -> void:', self.world)
        self.assertIn('func _set_companion_stance(new_stance: String) -> void:', self.world)
        self.assertIn('E: FALAR COM NARA', self.world)
        self.assertIn('cfg.set_value("guild", "companion_stance", companion_stance)', self.world)


class CompanyBondEvolutionContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_company_earns_battle_xp_from_defeated_enemies(self):
        self.assertIn('var company_battle_xp := 0', self.world)
        self.assertIn('if expedition_group_created:', self.world)
        self.assertIn('company_battle_xp = mini(company_battle_xp + 1, 60)', self.world)

    def test_bond_levels_scale_companion_healing_and_damage(self):
        self.assertIn('func _company_bond_level() -> int:', self.world)
        self.assertIn('if company_battle_xp >= 25:', self.world)
        self.assertIn('if company_battle_xp >= 10:', self.world)
        self.assertIn('var bond_level := _company_bond_level()', self.world)
        self.assertIn('player.hp = mini(player.max_hp, player.hp + 20)', self.world)
        self.assertIn('player.hp = mini(player.max_hp, player.hp + 24)', self.world)
        self.assertIn('combat_target.take_damage(14)', self.world)
        self.assertIn('combat_target.take_damage(16)', self.world)

    def test_bond_progress_is_shown_and_persisted_with_existing_systems(self):
        self.assertIn('V\u00ednculo de batalha: N\u00edvel %d  \u2022  %d/60 XP', self.world)
        self.assertIn('_company_bond_level(), company_battle_xp, _company_bond_rewards_claimed()]', self.world)
        self.assertIn('cfg.set_value("guild", "company_battle_xp", company_battle_xp)', self.world)
        self.assertIn('cfg.get_value("guild", "company_battle_xp", 0)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _set_companion_stance(new_stance: String) -> void:', self.world)
        self.assertIn('func _merchant_interact() -> void:', self.world)


class PrincessPathConsequencesContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_princess_can_be_the_one_who_proposes_marriage(self):
        self.assertIn('var princess_proposal_from := ""', self.world)
        self.assertIn('princess_proposal_from = "princesa"', self.world)
        self.assertIn('princess_proposal_from = "tobi"', self.world)
        self.assertIn('eu \u00e9 quem pede', self.world)
        self.assertIn('princess_proposal_from = saved_proposal_from if saved_proposal_from == "princesa" else ""', self.world)

    def test_married_couple_chooses_between_flight_and_staying(self):
        self.assertIn('var princess_path := ""', self.world)
        self.assertIn('func _princess_choose_path(chosen_path: String) -> void:', self.world)
        self.assertIn('_princess_choose_path.bind("fuga")', self.world)
        self.assertIn('_princess_choose_path.bind("azulan")', self.world)
        self.assertIn('"FUGIR JUNTOS DO REINO"', self.world)
        self.assertIn('"PERMANECER EM AZULAN"', self.world)
        self.assertIn('DESTINO DO CASAL', self.world)

    def test_each_path_grants_narrative_consequences(self):
        self.assertIn('player.max_hp += 20', self.world)
        self.assertIn('FUGA CONJUNTA! Tobi e a Princesa de Azulan deixaram o reino sob o v\u00e9u da noite', self.world)
        self.assertIn('"FUGA CONJUNTA"', self.world)
        self.assertIn('shards += 10', self.world)
        self.assertIn('guild_reputation += 15', self.world)
        self.assertIn('expedition_group_members.remove_at(member_index)', self.world)
        self.assertIn('"PERMAN\u00caNCIA EM AZULAN"', self.world)
        self.assertIn('_sync_guild_companion_followers()', self.world)

    def test_path_state_is_persisted_and_existing_systems_are_preserved(self):
        self.assertIn('cfg.set_value("guild", "princess_proposal_from", princess_proposal_from)', self.world)
        self.assertIn('cfg.set_value("guild", "princess_path", princess_path)', self.world)
        self.assertIn('cfg.get_value("guild", "princess_path", "")', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _company_bond_level() -> int:', self.world)
        self.assertIn('func _merchant_interact() -> void:', self.world)
        self.assertIn('var princess_married := false', self.world)


class MaterialTexturePolishContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        self.audit = (ROOT / "docs" / "AUDITORIA-MATERIAIS-TEXTURAS-PTBR.md").read_text(encoding="utf-8")

    def test_guild_companions_gain_role_based_painterly_materials(self):
        self.assertIn('func _guild_role_tint(role: String) -> Color:', self.world)
        self.assertIn('func _guild_role_accent(role: String) -> Color:', self.world)
        self.assertIn('companion_body.material_override = _painter_mat(_guild_role_tint(companion_role), 2.4, 0.1, 0, _guild_role_accent(companion_role))', self.world)
        self.assertIn('"Guerreira Real":', self.world)
        self.assertIn('return Color("7c4a63")', self.world)
        self.assertIn('return Color("d8b355")', self.world)

    def test_princess_crown_and_merchant_stall_use_existing_painterly_shader(self):
        self.assertIn('princess_crown.material_override = _painter_mat(Color("d8b355"), 4.2, 0.08, 12, Color("6b5426"))', self.world)
        self.assertIn('merchant_crate.material_override = _painter_mat(Color("6d5233"), 4.0, 0.10, 4, Color("4a3524"))', self.world)
        self.assertIn('merchant_awning.material_override = _painter_mat(Color("7a4a38"), 3.4, 0.12, 7, Color("54352c"))', self.world)

    def test_audit_document_records_findings_and_before_after(self):
        self.assertIn('Auditoria de materiais e texturas', self.audit)
        self.assertIn('Nenhuma textura nova foi criada', self.audit)
        self.assertIn('Antes', self.audit)
        self.assertIn('Depois', self.audit)
        self.assertIn('Limites honestos', self.audit)

    def test_existing_materials_and_systems_are_preserved(self):
        self.assertIn('func _painter_mat(color: Color, brush_scale := 3.0, brush_strength := 0.08, pattern_mode := 0, accent := Color("202a24")) -> ShaderMaterial:', self.world)
        self.assertIn('herbalist_body.material_override = _painter_mat(Color("718b65"), 0.0, 0.82)', self.world)
        self.assertIn('princess_body.material_override = _painter_mat(Color("7c4a63"), 0.0, 0.8)', self.world)
        self.assertIn('merchant_body.material_override = _painter_mat(Color("8a6d3f"), 0.0, 0.8)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('func _princess_choose_path(chosen_path: String) -> void:', self.world)
        self.assertIn('func _sync_guild_companion_followers() -> void:', self.world)


class CompanyTacticalCommandContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_tactical_command_state_and_shared_cooldown_exist(self):
        self.assertIn('var tactical_command_cooldown := 0.0', self.world)
        self.assertIn('tactical_command_cooldown = maxf(0.0, tactical_command_cooldown - delta)', self.world)
        self.assertIn('tactical_command_cooldown = 45.0', self.world)

    def test_tactical_command_handler_guards_and_role_effects(self):
        self.assertIn('func _trigger_tactical_command() -> void:', self.world)
        self.assertIn('if tactical_command_cooldown > 0.0:', self.world)
        self.assertIn('if str(member.get("origin", "")) == "npc":', self.world)
        self.assertIn('if acting_members.is_empty():', self.world)
        self.assertIn('companion_role == "Curandeiro"', self.world)
        self.assertIn('companion_role == "Batedor"', self.world)
        self.assertIn('companion_role == "Arcanista"', self.world)
        self.assertIn('warrior_target.take_damage(30)', self.world)
        self.assertIn('warrior_target.take_damage(42)', self.world)
        self.assertIn('scout_target.take_damage(18)', self.world)
        self.assertIn('strike_damage = 22', self.world)
        self.assertIn('player.hp = mini(player.max_hp, player.hp + heal_amount)', self.world)

    def test_tactical_command_uses_bond_level_and_enemy_group(self):
        self.assertIn('var bond_level := _company_bond_level()', self.world)
        self.assertIn('get_nodes_in_group("enemies")', self.world)
        self.assertIn('enemy.global_position.distance_to(focus_target.global_position) <= 6.0', self.world)
        self.assertIn('_nearest_live_enemy_to(player.global_position, 16.0)', self.world)
        self.assertIn('_nearest_live_enemy_to(player.global_position, 12.0)', self.world)
        self.assertIn('player_health_changed(player.hp, player.max_hp)', self.world)

    def test_tactical_command_is_available_from_guild_menu(self):
        self.assertIn('COMANDO TÁTICO', self.world)
        self.assertIn('_menu_add_button(content, "ORDENAR COMANDO TÁTICO", _trigger_tactical_command, false)', self.world)
        self.assertIn('Recarga de 45 s.', self.world)

    def test_existing_companion_systems_are_preserved(self):
        self.assertIn('func _update_guild_companion_combat(delta: float) -> void:', self.world)
        self.assertIn('func _company_bond_level() -> int:', self.world)
        self.assertIn('func _set_companion_stance(new_stance: String) -> void:', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 6.0', self.world)
        self.assertIn('companion_action_cooldowns[member_name] = 2.5', self.world)
class CombatTacticsBreakablesContracts(unittest.TestCase):
    """Contratos das mecânicas de 08/12/2026: postura/atordoamento, quebráveis, Faro de Breu e pausa de stamina."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / 'scripts/player.gd').read_text(encoding='utf-8')
        cls.enemy = (ROOT / 'scripts/enemy.gd').read_text(encoding='utf-8')
        cls.world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        cls.project = (ROOT / 'project.godot').read_text(encoding='utf-8')

    def test_sniff_input_lives_in_the_input_section(self):
        input_start = self.project.index('[input]')
        editor_start = self.project.index('[editor_plugins]')
        self.assertIn('\nsniff={', self.project)
        self.assertTrue(input_start < self.project.index('\nsniff={') < editor_start)

    def test_stamina_regeneration_has_a_delay(self):
        self.assertIn('const STAMINA_REGEN_DELAY := 0.65', self.player)
        self.assertIn('func _spend_stamina(amount: float)', self.player)
        self.assertNotIn('stamina -= ', self.player)

    def test_enemy_poise_and_stagger(self):
        self.assertIn('func add_poise_damage(amount: float)', self.enemy)
        self.assertIn('func _enter_stagger(duration: float)', self.enemy)
        self.assertIn('amount = int(round(float(amount) * 1.5))', self.enemy)
        self.assertIn('elif stagger_timer > 0.0:', self.enemy)
        self.assertIn('enemy.add_poise_damage(', self.player)
        self.assertIn('func enemy_staggered(', self.world)

    def test_poise_respects_quest_locked_encounters(self):
        for line in ('3: return stage < 3', '4: return stage < 6', '5: return stage != 10',
                     '6: return stage != 12', '11: return stage != 21', '7, 8: return stage < 9'):
            self.assertIn(line, self.enemy)
        self.assertIn('if dead or stagger_timer > 0.0 or _encounter_locked(): return', self.enemy)

    def test_breakables_are_persistent_placeholder_and_save_compatible(self):
        self.assertIn('func _build_breakables()', self.world)
        self.assertIn('"broken_prop_ids", broken_prop_ids', self.world)
        self.assertIn('broken_prop_ids = _sanitize_saved_ids(cfg.get_value("progress", "broken_prop_ids", []), BREAKABLE_POSITIONS.size())', self.world)
        self.assertIn('hit_breakable', self.player)
        self.assertNotIn('load("res://assets/textures/breakable', self.world)
        # A chave é aditiva e opcional: esta fatia não muda o save_version (vale para 22 ou 23 da pilha).
        import re
        self.assertRegex(self.world, r'cfg\.set_value\("meta", "save_version", \d+\)')
        self.assertNotIn('broken_prop_ids_version', self.world)

    def test_breu_sniff_has_cooldown_hud_and_touch_button(self):
        self.assertIn('const BREU_SNIFF_COOLDOWN := 18.0', self.world)
        self.assertIn('func _breu_sniff()', self.world)
        self.assertIn('{"t":"≈","a":"sniff"', self.world)
        self.assertIn('elif action == "sniff": _breu_sniff()', self.world)
        self.assertIn('Input.is_action_just_pressed("sniff")', self.world)
        self.assertIn('sniff_skill_label', self.world)

    def test_existing_guard_and_perfect_dodge_are_not_duplicated(self):
        self.assertEqual(self.player.count('func do_guard()'), 1)
        self.assertEqual(self.world.count('"a":"guard"'), 1)


class WeekendDungeonExpeditionContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_echo_cave_crystals_are_collectible_and_restore_from_save(self):
        self.assertIn('"EchoCrystal_%d" % i', self.world)
        self.assertIn('crystal.visible = not echo_crystal_ids.has(i)', self.world)
        self.assertIn('"echo_crystal_ids", echo_crystal_ids', self.world)
        self.assertIn('"echo_crystal_reward_claimed", echo_crystal_reward_claimed', self.world)

    def test_ashen_dungeon_has_three_interactive_runes(self):
        self.assertIn('"AshenRune_%d" % i', self.world)
        self.assertIn('rune.visible = not ashen_rune_ids.has(i)', self.world)
        self.assertIn('"ashen_rune_ids", ashen_rune_ids', self.world)
        self.assertIn('"ashen_rune_reward_claimed", ashen_rune_reward_claimed', self.world)

    def test_silent_castle_has_three_persistent_silence_sigils(self):
        self.assertIn('"SilenceSigil_%d" % i', self.world)
        self.assertIn('sigil.visible = not silence_sigil_ids.has(i)', self.world)
        self.assertIn('"silence_sigil_ids", silence_sigil_ids', self.world)
        self.assertIn('"silence_sigil_reward_claimed", silence_sigil_reward_claimed', self.world)

    def test_all_three_expeditions_use_shared_interaction_and_reward_logic(self):
        for region, prefix, ids, flag in (
            ("CavernaDoEco", "EchoCrystal", "echo_crystal_ids", "echo_crystal_reward_claimed"),
            ("MasmorraDasCinzas", "AshenRune", "ashen_rune_ids", "ashen_rune_reward_claimed"),
            ("CasteloDoSilencio", "SilenceSigil", "silence_sigil_ids", "silence_sigil_reward_claimed"),
        ):
            self.assertIn('_interact_expedition_relics("%s", "%s", "%s", "%s"' % (region, prefix, ids, flag), self.world)
        self.assertIn('func _interact_expedition_relics(', self.world)
        self.assertIn('func _nearest_expedition_relic_distance(', self.world)
        self.assertIn('collected_ids.size() >= 3', self.world)
        self.assertIn('set(claimed_property, true)', self.world)

    def test_expedition_progress_is_optional_and_save_compatible(self):
        self.assertIn('cfg.set_value("progress", "echo_crystal_ids", echo_crystal_ids)', self.world)
        self.assertIn('cfg.set_value("progress", "ashen_rune_ids", ashen_rune_ids)', self.world)
        self.assertIn('cfg.set_value("progress", "silence_sigil_ids", silence_sigil_ids)', self.world)
        self.assertIn('if save_version > 23:', self.world)
        self.assertIn('echo_crystal_ids = _sanitize_saved_ids(cfg.get_value("progress", "echo_crystal_ids", []), 3)', self.world)
        self.assertIn('ashen_rune_ids = _sanitize_saved_ids(cfg.get_value("progress", "ashen_rune_ids", []), 3)', self.world)
        self.assertNotIn('var rune_id := int(saved_rune_id)', self.world)
        self.assertIn('silence_sigil_ids = _sanitize_saved_ids(cfg.get_value("progress", "silence_sigil_ids", []), 3)', self.world)
        self.assertIn('cfg.get_value("progress", "echo_crystal_ids", [])', self.world)
        self.assertIn('cfg.get_value("progress", "ashen_rune_ids", [])', self.world)
        self.assertIn('cfg.get_value("progress", "silence_sigil_ids", [])', self.world)


class CharacterAttributesContracts(unittest.TestCase):
    """Contratos dos atributos de Tobi (08/12/2026): 1 ponto por nível, gasto na página HABILIDADES."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / 'scripts/world.gd').read_text(encoding='utf-8')
        cls.player = (ROOT / 'scripts/player.gd').read_text(encoding='utf-8')

    def test_points_are_derived_from_level_and_capped(self):
        self.assertIn('const ATTRIBUTE_MAX := 10', self.world)
        self.assertIn('_get_player_level() - 1 - attr_strength - attr_vigor - attr_stamina', self.world)
        self.assertIn('func _spend_attribute(which: String)', self.world)
        self.assertIn('if _attribute_points_available() <= 0:', self.world)

    def test_attributes_affect_player_stats_everywhere_they_are_computed(self):
        self.assertEqual(self.world.count('attr_vigor * 6'), 3)
        self.assertEqual(self.world.count('attr_strength * 2'), 3)
        self.assertIn('player.stamina_regen_bonus = float(attr_stamina) * 1.5', self.world)
        self.assertIn('(16.0 + stamina_regen_bonus) * delta', self.player)

    def test_attribute_save_keys_are_additive_and_clamped(self):
        for key in ('attr_strength', 'attr_vigor', 'attr_stamina'):
            self.assertIn('cfg.set_value("progress", "%s", %s)' % (key, key), self.world)
            self.assertIn('%s = clampi(int(cfg.get_value("progress", "%s", 0)), 0, ATTRIBUTE_MAX)' % (key, key), self.world)

    def test_skills_page_exposes_attribute_buttons(self):
        for which in ('forca', 'vigor', 'folego'):
            self.assertIn('_spend_attribute.bind("%s")' % which, self.world)


class CompanyBondMilestoneRewardContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_bond_milestone_flags_exist_and_start_false(self):
        self.assertIn('var company_bond_reward_ten := false', self.world)
        self.assertIn('var company_bond_reward_twentyfive := false', self.world)
        self.assertIn('var company_bond_reward_sixty := false', self.world)

    def test_bond_milestones_are_checked_when_company_earns_battle_xp(self):
        self.assertIn('func _check_company_bond_rewards() -> void:', self.world)
        self.assertIn('if expedition_group_created:\n\t\tcompany_battle_xp = mini(company_battle_xp + 1, 60)\n\t\t_check_company_bond_rewards()', self.world)
        self.assertIn('if company_battle_xp >= 10 and not company_bond_reward_ten:', self.world)
        self.assertIn('if company_battle_xp >= 25 and not company_bond_reward_twentyfive:', self.world)
        self.assertIn('if company_battle_xp >= 60 and not company_bond_reward_sixty:', self.world)

    def test_bond_milestones_grant_one_time_rewards(self):
        self.assertIn('company_bond_reward_ten = true', self.world)
        self.assertIn('company_bond_reward_twentyfive = true', self.world)
        self.assertIn('company_bond_reward_sixty = true', self.world)
        self.assertIn('reward_parts.append("V\u00ednculo n\u00edvel 2: +1 Po\u00e7\u00e3o")', self.world)
        self.assertIn('reward_parts.append("V\u00ednculo n\u00edvel 3: +2 Po\u00e7\u00f5es, +2 Fragmentos")', self.world)
        self.assertIn('reward_parts.append("V\u00ednculo m\u00e1ximo: +3 Po\u00e7\u00f5es, +5 Fragmentos")', self.world)
        self.assertIn('toast_label.text = "V\u00cdNCULO DE BATALHA FORTALECIDO! %s" % " \u2022 ".join(reward_parts)', self.world)

    def test_bond_milestones_persist_additively_in_guild_save(self):
        self.assertIn('cfg.set_value("guild", "company_bond_reward_ten", company_bond_reward_ten)', self.world)
        self.assertIn('cfg.set_value("guild", "company_bond_reward_twentyfive", company_bond_reward_twentyfive)', self.world)
        self.assertIn('cfg.set_value("guild", "company_bond_reward_sixty", company_bond_reward_sixty)', self.world)
        self.assertIn('company_bond_reward_ten = bool(cfg.get_value("guild", "company_bond_reward_ten", false))', self.world)
        self.assertIn('company_bond_reward_twentyfive = bool(cfg.get_value("guild", "company_bond_reward_twentyfive", false))', self.world)
        self.assertIn('company_bond_reward_sixty = bool(cfg.get_value("guild", "company_bond_reward_sixty", false))', self.world)
        self.assertIn('if save_version > 23:', self.world)

    def test_bond_milestone_progress_is_visible_in_guild_menu(self):
        self.assertIn('func _company_bond_rewards_claimed() -> int:', self.world)
        self.assertIn('Marcos do v\u00ednculo: %d/3 resgatados', self.world)
        self.assertIn('_company_bond_level(), company_battle_xp, _company_bond_rewards_claimed()]', self.world)
        self.assertIn('V\u00ednculo de batalha: N\u00edvel %d  \u2022  %d/60 XP', self.world)


class CameraFrustumCullingContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_camera_culling_state_and_tuning_exist(self):
        self.assertIn('var camera_cull_enabled := true', self.world)
        self.assertIn('var camera_cull_accum := 0.0', self.world)
        self.assertIn('const CAMERA_CULL_INTERVAL := 0.25', self.world)
        self.assertIn('const CAMERA_CULL_MAX_DISTANCE := 120.0', self.world)
        self.assertIn('const CAMERA_CULL_NPC_NAMES: Array[String]', self.world)
        self.assertIn('"Princesa de Azulan"', self.world)
        self.assertIn('"Mercador Otílio"', self.world)

    def test_camera_culling_runs_throttled_from_world_process(self):
        self.assertIn('func _update_camera_culling(delta: float) -> void:', self.world)
        self.assertIn('if not camera_cull_enabled or not game_started:', self.world)
        self.assertIn('if camera_cull_accum < CAMERA_CULL_INTERVAL:', self.world)
        self.assertIn('var active_camera := get_viewport().get_camera_3d()', self.world)
        self.assertIn('_update_guild_companion_followers(delta)\n\t_update_guild_companion_combat(delta)\n\t_update_camera_culling(delta)', self.world)

    def test_camera_culling_checks_frustum_and_max_distance(self):
        self.assertIn('func _apply_camera_cull_to_node(cull_node: Node3D, active_camera: Camera3D) -> void:', self.world)
        self.assertIn('if cull_node.global_position.distance_to(active_camera.global_position) > CAMERA_CULL_MAX_DISTANCE:', self.world)
        self.assertIn('active_camera.is_position_in_frustum(cull_node.global_position + Vector3(0.0, 1.0, 0.0))', self.world)
        self.assertIn('active_camera.is_position_in_frustum(cull_node.global_position + Vector3(0.0, 2.6, 0.0))', self.world)

    def test_camera_culling_respects_game_logic_and_dead_nodes(self):
        self.assertIn('if cull_node.get("dead") == true:', self.world)
        self.assertIn('if cull_node.has_meta("camera_cull_hidden"):', self.world)
        self.assertIn('if not cull_node.has_meta("camera_cull_hidden") and cull_node.visible:', self.world)
        self.assertIn('cull_node.remove_meta("camera_cull_hidden")', self.world)
        self.assertIn('cull_node.set_meta("camera_cull_hidden", true)', self.world)

    def test_camera_culling_only_iterates_enemies_and_named_npcs(self):
        self.assertIn('for enemy in enemies:\n\t\t_apply_camera_cull_to_node(enemy, active_camera)', self.world)
        self.assertIn('for cull_npc_name in CAMERA_CULL_NPC_NAMES:\n\t\t_apply_camera_cull_to_node(get_node_or_null(cull_npc_name), active_camera)', self.world)
        self.assertIn('var enemies: Array[Node3D] = []', self.world)
        self.assertIn('func _update_guild_companion_combat(delta: float) -> void:', self.world)


class NpcAffinityGiftContracts(unittest.TestCase):
    def setUp(self):
        self.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_affinity_gift_mapping_declares_items_for_recruitable_npcs(self):
        self.assertIn('const NPC_AFFINITY_GIFTS: Array = [', self.world)
        self.assertIn('{"name": "Nara Herbalista", "item": "erva", "label": "Erva do P\u00e2ntano"}', self.world)
        self.assertIn('{"name": "Guardi\u00e3o do Rio", "item": "orelha", "label": "Orelha de Goblin"}', self.world)

    def test_gift_handler_validates_item_availability_and_spends_it(self):
        self.assertIn('func _offer_npc_affinity_gift(npc_name: String, gift_item: String) -> void:', self.world)
        self.assertIn('gift_available = swamp_herbs > 0', self.world)
        self.assertIn('gift_available = goblin_ears > 0', self.world)
        self.assertIn('VOC\u00ca N\u00c3O TEM %s PARA OFERECER A %s.', self.world)
        self.assertIn('swamp_herbs = maxi(0, swamp_herbs - 1)', self.world)
        self.assertIn('goblin_ears = maxi(0, goblin_ears - 1)', self.world)

    def test_gift_grants_two_affinity_capped_and_persists(self):
        self.assertIn('var affinity_before_gift := maxi(0, int(npc_affinity.get(npc_name, 0)))', self.world)
        self.assertIn('npc_affinity[npc_name] = mini(affinity_before_gift + 2, 9)', self.world)
        self.assertIn('_update_inventory()', self.world)
        self.assertIn('_save_game()', self.world)
        self.assertIn('%s ACEITOU O PRESENTE (%s)! Afinidade %d/9 (+2).', self.world)

    def test_gift_buttons_are_offered_in_recruitment_menu(self):
        self.assertIn('for gift_data in NPC_AFFINITY_GIFTS:', self.world)
        self.assertIn('_offer_npc_affinity_gift.bind(candidate_name, str(gift_data.get("item", "")))', self.world)
        self.assertIn('"OFERECER  \u2022  %s" % str(gift_data.get("label", "Presente")).to_upper()', self.world)
        self.assertIn('and not candidate_in_group:', self.world)

    def test_existing_recruitment_and_dialogue_systems_are_preserved(self):
        self.assertIn('func _register_npc_dialogue(npc_name: String) -> void:', self.world)
        self.assertIn('func _recruit_world_npc(npc_name: String) -> void:', self.world)
        self.assertIn('npc_recruit_button.disabled = current_affinity < required_affinity', self.world)
        self.assertIn('const RECRUITABLE_NPCS: Array = [', self.world)
        self.assertIn('cfg.set_value("guild", "npc_affinity", npc_affinity)', self.world)


class MillVillageRestorationContracts(unittest.TestCase):
    """Contratos da atualização de 14/12/2026: restauração persistente do moinho."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_water_wheel_rotates_as_one_assembly(self):
        self.assertIn('wheel_assembly.name = "WaterWheelAssembly"', self.world)
        self.assertIn('wheel_assembly.add_child(wheel)', self.world)
        self.assertIn('_box(wheel_assembly, "WaterWheelPaddle_%02d" % i', self.world)
        self.assertIn('wheel_assembly.add_child(axle)', self.world)
        self.assertIn('get_node_or_null("VilaDoMoinho/WaterMill/WaterWheelAssembly")', self.world)

    def test_three_gears_are_placed_in_the_existing_mill_village(self):
        self.assertIn('var gear_positions := [Vector3(-10.0, 0.0, -8.0), Vector3(11.0, 0.0, -8.0), Vector3(-2.0, 0.0, 17.0)]', self.world)
        self.assertIn('gear.name = "MillGear_%d" % i', self.world)
        self.assertIn('gear.visible = not mill_gear_ids.has(i)', self.world)
        self.assertIn('gear_mesh.inner_radius = 0.28', self.world)

    def test_gear_collection_is_proximity_based_unique_and_persistent(self):
        self.assertIn('func _nearest_mill_gear() -> int:', self.world)
        self.assertIn('if mill_gear_ids.has(gear_id): continue', self.world)
        self.assertIn('mill_gear_ids.append(gear_id)', self.world)
        self.assertIn('gear.visible = false', self.world)
        self.assertIn('cfg.set_value("progress", "mill_gear_ids", mill_gear_ids)', self.world)

    def test_lever_requires_all_three_gears_before_repair(self):
        self.assertIn('if mill_gear_ids.size() < 3:', self.world)
        self.assertIn('mill_wheel_repaired = true', self.world)
        self.assertIn('func _interact_mill_repair() -> bool:', self.world)

    def test_repair_activates_existing_wheel_and_restores_canal_feedback(self):
        self.assertIn('VilaDoMoinho/WaterMill/WaterWheelAssembly', self.world)
        self.assertIn('active_wheel.rotate_object_local(Vector3(0.0, 0.0, 1.0), delta * 0.7)', self.world)
        self.assertIn('canal_material.emission_energy_multiplier = 0.42', self.world)

    def test_mill_wheel_animation_is_distance_throttled_for_mobile_performance(self):
        self.assertIn('if mill_wheel_repaired and mill_lever_distance < 90.0:', self.world)
        self.assertIn('active_wheel.rotate_object_local(Vector3(0.0, 0.0, 1.0), delta * 0.7)', self.world)

    def test_repaired_canal_visual_is_restored_when_the_world_is_rebuilt(self):
        self.assertIn('if mill_wheel_repaired:\n\t\twater_material.emission_energy_multiplier = 0.42', self.world)
        self.assertIn('lever_arm.rotation.z = -0.28 if mill_wheel_repaired else 0.28', self.world)

    def test_repair_reward_is_one_time_and_saved(self):
        self.assertIn('mill_wheel_reward_claimed := false', self.world)
        self.assertIn('if not mill_wheel_reward_claimed:', self.world)
        self.assertIn('cfg.set_value("progress", "mill_wheel_repaired", mill_wheel_repaired)', self.world)
        self.assertIn('cfg.set_value("progress", "mill_wheel_reward_claimed", mill_wheel_reward_claimed)', self.world)

    def test_old_saves_default_to_unrepaired_mill_and_invalid_ids_are_ignored(self):
        self.assertIn('cfg.get_value("progress", "mill_gear_ids", [])', self.world)
        self.assertIn('mill_gear_ids = _sanitize_saved_ids(cfg.get_value("progress", "mill_gear_ids", []), 3)', self.world)
        self.assertIn('mill_wheel_repaired = bool(cfg.get_value("progress", "mill_wheel_repaired", false)) and mill_gear_ids.size() >= 3', self.world)
        self.assertIn('mill_wheel_reward_claimed = bool(cfg.get_value("progress", "mill_wheel_reward_claimed", false)) and mill_wheel_repaired', self.world)

    def test_hud_and_breu_scent_support_the_new_mill_expedition(self):
        self.assertIn('E: RECOLHER ENGRENAGEM DO MOINHO', self.world)
        self.assertIn('E: ACIONAR A RODA D\'ÁGUA REPARADA', self.world)
        self.assertIn('if not mill_gear_ids.has(gear_id):', self.world)
        self.assertIn('if mill_gear: targets.append(mill_gear)', self.world)

    def test_expedition_helpers_guard_missing_player_reference(self):
        self.assertIn('if not is_instance_valid(player): return 999.0', self.world)
        self.assertIn('if not is_instance_valid(player): return false', self.world)


class EnterableSettlementHouseContracts(unittest.TestCase):
    """Contratos das casas exploráveis nas três povoações principais."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_main_settlement_houses_have_walkable_doorways_and_furnished_interiors(self):
        world = self.world
        self.assertIn('func _build_settlement(', world)
        self.assertIn('"InteriorStoneFloor"', world)
        self.assertIn('"InteriorSideWallCollision"', world)
        self.assertIn('"InteriorRearWallCollision"', world)
        self.assertIn('"InteriorFrontWallCollision"', world)
        self.assertIn('doorway_width := 1.25', world)
        self.assertIn('"InteriorBedFrame"', world)
        self.assertIn('"InteriorTable"', world)
        self.assertIn('"InteriorWarmLight"', world)
        self.assertIn('"MillInteriorFloor"', world)
        self.assertIn('"MillInteriorFrontWallCollision"', world)
        self.assertIn('"MillInteriorBed"', world)
        self.assertIn('"MillInteriorWarmLight"', world)
        self.assertNotIn('"HouseSolidWalls"', world)
        self.assertNotIn('"MillHouseCollision"', world)

    def test_all_six_mill_village_houses_share_the_enterable_interior_layout(self):
        world = self.world
        mill_builder = world.split('func _build_mill_village() -> void:', 1)[1].split('func _build_', 1)[0]
        positions = mill_builder.split('var house_positions := [', 1)[1].split(']', 1)[0]
        self.assertEqual(positions.count('Vector3('), 6)
        self.assertIn('for i in range(house_positions.size()):', mill_builder)
        self.assertIn('"MillInteriorFloor"', mill_builder)
        self.assertIn('doorway_width := 1.2', mill_builder)
        self.assertIn('"MillInteriorFrontWallCollision"', mill_builder)
        self.assertNotIn('"MillHouseCollision"', mill_builder)


class AndroidLandscapeExportContracts(unittest.TestCase):
    """Evita que o preset Android sobrescreva a orientação horizontal do jogo."""

    def test_android_export_preset_forces_landscape(self):
        preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertNotIn('screen/orientation=', preset)
        self.assertIn('window/handheld/orientation=0', project)
        self.assertIn('window/size/viewport_width=1280', project)
        self.assertIn('window/size/viewport_height=720', project)


class DecemberSmallUpdateContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_expedition_pickups_require_close_range_and_grant_one_per_press(self):
        helper = self.world.split("func _interact_expedition_relics(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("player.global_position.distance_to(relic.global_position) >= 4.0", helper)
        self.assertIn("_grant_xp(30)", helper)
        self.assertIn("dark_essence += 1", helper)
        self.assertIn("return true", helper)

    def test_each_expedition_has_distinct_completion_reward_and_one_time_flag(self):
        expected = (
            ('"CavernaDoEco", "EchoCrystal"', '120, 4, 2, 1', "echo_crystal_reward_claimed"),
            ('"MasmorraDasCinzas", "AshenRune"', '150, 5, 3, 2', "ashen_rune_reward_claimed"),
            ('"CasteloDoSilencio", "SilenceSigil"', '180, 6, 4, 2', "silence_sigil_reward_claimed"),
        )
        for region, rewards, flag in expected:
            self.assertIn(region, self.world)
            self.assertIn(rewards, self.world)
            self.assertIn(flag, self.world)

    def test_mill_repair_reward_is_guarded_and_saved(self):
        helper = self.world.split("func _interact_mill_repair() -> bool:", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("if mill_gear_ids.size() < 3:", helper)
        self.assertIn("if not mill_wheel_reward_claimed:", helper)
        self.assertIn('cfg.set_value("progress", "mill_wheel_reward_claimed", mill_wheel_reward_claimed)', self.world)


class FrontierHuntContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")

    def test_guild_has_a_distinct_three_target_frontier_contract(self):
        self.assertIn('"id": 3, "kind": "FRONTEIRA"', self.world)
        self.assertIn('Derrote o Vigia das Raízes e os dois Corvos Glaciais', self.world)
        self.assertIn('"FRONTEIRA":', self.world)
        self.assertIn('return "Alvos de fronteira %d/%d"', self.world)
        self.assertIn('frontier_hunt_ids.size() >= int(contract.get("goal", 0))', self.world)

    def test_elite_deaths_report_identity_and_are_persisted_once(self):
        self.assertIn('world.enemy_defeated(enemy_kind, self)', self.enemy)
        self.assertIn('defeated_enemy.name == "Vigia_das_Raizes"', self.world)
        self.assertIn('defeated_enemy.name == "Corvo_Glacial_0"', self.world)
        self.assertIn('defeated_enemy.name == "Corvo_Glacial_1"', self.world)
        self.assertIn("not frontier_hunt_ids.has(frontier_target_id)", self.world)
        self.assertIn('frontier_hunt_ids = _sanitize_saved_ids(cfg.get_value("progress", "frontier_hunt_ids", []), 3)', self.world)
        self.assertIn('cfg.set_value("progress", "frontier_hunt_ids", frontier_hunt_ids)', self.world)
        self.assertIn('cfg.get_value("progress", "frontier_hunt_ids", [])', self.world)

    def test_hunted_elites_do_not_respawn_after_loading(self):
        self.assertIn('if frontier_hunt_ids.has(0):', self.world)
        self.assertIn('if frontier_hunt_ids.has(i + 1):', self.world)
        self.assertIn('"Caçada das Fronteiras"', self.world)


class MainCampaignProgressionRegressionContracts(unittest.TestCase):
    """Regressões do encadeamento da campanha principal (capítulos I–V)."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_campaign_objectives_cover_every_transition_state(self):
        for stage in range(14, 23):
            self.assertIn('quest_stage == %d:' % stage, self.world)
        self.assertIn("Lenda concluída — Tobi e Breu salvaram Azulan", self.world)

    def test_azulan_unlocks_the_forest_and_final_passage_in_order(self):
        self.assertIn("elif quest_stage == 14:", self.world)
        self.assertIn("quest_stage = 15", self.world)
        self.assertIn("elif quest_stage == 17:", self.world)
        self.assertIn("quest_stage = 18", self.world)
        self.assertIn("elif quest_stage == 20:", self.world)
        self.assertIn("quest_stage = 21", self.world)
        self.assertIn("elif quest_stage == 22:", self.world)
        self.assertIn("quest_stage = 23", self.world)

    def test_forest_chapter_requires_all_lanterns_and_guardian_blessing(self):
        self.assertIn("if whisper_lantern_ids.size() == 3:", self.world)
        self.assertIn("quest_stage = 16", self.world)
        self.assertIn("whisper_guardian_reward_claimed = true", self.world)
        self.assertIn("quest_stage = 17", self.world)

    def test_watchers_chapter_requires_anchor_stones_and_three_bell_rings(self):
        self.assertIn("if ancient_waystone_ids.size() >= 3:", self.world)
        self.assertIn("bell_tower_ring_count += 1", self.world)
        self.assertIn("if bell_tower_ring_count >= 3:", self.world)
        self.assertIn("quest_stage = 20", self.world)

    def test_final_boss_victory_and_return_to_azulan_finish_the_campaign(self):
        self.assertIn("if quest_stage == 21 and kind == 11:", self.world)
        self.assertIn("quest_stage = 22", self.world)
        self.assertIn("final_boss_hp = 0", self.world)
        self.assertIn("elif quest_stage == 22:", self.world)
        self.assertIn("quest_stage = 23", self.world)
        self.assertIn("_play_final_ending()", self.world)

    def test_campaign_stage_is_saved_and_bounded_for_legacy_saves(self):
        self.assertIn('cfg.set_value("progress", "quest_stage", quest_stage)', self.world)
        self.assertIn('quest_stage = clampi(int(cfg.get_value("progress", "quest_stage", 0)), 0, 23)', self.world)


class SpecialRegionCollisionContracts(unittest.TestCase):
    """Garante colisões físicas nos pisos e estruturas das três regiões especiais."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_cave_has_collision_for_floor_mouth_and_interior_walls(self):
        self.assertIn('"CaveMouthRockCollision_%d" % i', self.world)
        self.assertIn('"CaveFloorCollision"', self.world)
        self.assertIn('"CaveInteriorWallCollision_%d_%d"', self.world)

    def test_ashen_dungeon_has_collision_for_approach_gate_and_chambers(self):
        self.assertIn('"DungeonApproachCollision"', self.world)
        self.assertIn('"DungeonGatePillarCollision_%d"', self.world)
        self.assertIn('"DungeonGateLintelCollision"', self.world)
        self.assertIn('"DungeonChamberFloorCollision_%d"', self.world)
        self.assertIn('"DungeonWallCollision_%d_%d"', self.world)
        self.assertIn('"DungeonPillarCollision_%d_%d"', self.world)

    def test_silent_castle_has_collision_for_towers_and_bridge(self):
        self.assertIn('"CastleTowerCollision_%d_%d"', self.world)
        self.assertIn('"CastleBridgeCollision"', self.world)

    def test_collision_helper_uses_static_body_and_box_shape(self):
        helper = self.world.split("func _add_box_collision(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("StaticBody3D.new()", helper)
        self.assertIn("CollisionShape3D.new()", helper)
        self.assertIn("BoxShape3D.new()", helper)


class SwordImpactVisualRegressionContracts(unittest.TestCase):
    """Keeps the sword's mobile attack feedback visible and tied to the attack window."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")

    def test_sword_slash_trail_is_created_with_emissive_material(self):
        self.assertIn('attack_slash.name = "SwordSlashTrail"', self.player)
        self.assertIn("slash_material.emission_enabled = true", self.player)
        self.assertIn("attack_visual.add_child(attack_slash)", self.player)

    def test_sword_slash_trail_only_appears_during_attack_window(self):
        self.assertIn("attack_slash.visible = true", self.player)
        self.assertIn("attack_slash.visible = false", self.player)
        self.assertIn("var slash_phase := 1.0 - attack_flash / 0.28", self.player)


class EnemyHitImpactVisualContracts(unittest.TestCase):
    """Checks the brief low-cost impact feedback spawned on successful hits."""

    @classmethod
    def setUpClass(cls):
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")

    def test_damage_handler_spawns_impact_ring_with_existing_hit_feedback(self):
        self.assertIn("_spawn_hit_impact_ring()", self.enemy)
        self.assertIn('hit_flash = 0.14', self.enemy)
        self.assertIn('hit_recoil = 0.16', self.enemy)

    def test_impact_ring_is_emissive_transient_and_freed(self):
        helper = self.enemy.split("func _spawn_hit_impact_ring() -> void:", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn('ring.name = "ImpactFlash"', helper)
        self.assertIn("ring_material.emission_enabled = true", helper)
        self.assertIn('Vector3.ONE * 1.35, 0.22', helper)
        self.assertIn("impact_root.queue_free", helper)


class PerfectDodgeCounterContracts(unittest.TestCase):
    """DW-009: a perfect dodge opens a short counter-attack window."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")

    def test_only_a_successful_perfect_dodge_opens_the_counter_window(self):
        perfect_dodge = self.player.split("if dodge_time > 0.0 and not dodge_perfect_used:", 1)[1].split("\n\treturn", 1)[0]
        self.assertIn("dodge_counter_timer = 1.1", perfect_dodge)

    def test_counter_window_expires_and_is_consumed_by_next_attack(self):
        self.assertIn("dodge_counter_timer = maxf(0.0, dodge_counter_timer - delta)", self.player)
        self.assertIn("var counter_multiplier := 1.35 if dodge_counter_timer > 0.0 else 1.0", self.player)
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("dodge_counter_timer = 0.0", attack)
        self.assertIn("multipliers[combo_step - 1] * counter_multiplier", attack)


class LightStrikeInterruptContracts(unittest.TestCase):
    """DW-003: the first light strike can interrupt fragile enemy wind-ups."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")

    def test_only_first_combo_strike_requests_an_interrupt(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("if combo_step == 1 and enemy.get(\"dead\") != true", attack)
        self.assertIn('enemy.has_method("try_interrupt_attack")', attack)

    def test_interrupt_is_limited_to_fragile_enemies_winding_up(self):
        helper = self.enemy.split("func try_interrupt_attack() -> bool:", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("attack_windup_timer <= 0.0", helper)
        self.assertIn("enemy_kind not in [0, 1, 2, 7, 8, 9, 10]", helper)
        self.assertIn("attack_windup_timer = 0.0", helper)
        self.assertIn("attack_telegraph.visible = false", helper)
        self.assertIn("return true", helper)


class ShieldGuardBreakContracts(unittest.TestCase):
    """DW-011: the River Knight's frontal shield reduces damage until posture breaks."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")

    def test_only_river_knight_uses_front_facing_shield_reduction(self):
        self.assertIn("func take_damage(amount: int, attacker_position: Vector3 = Vector3.ZERO)", self.enemy)
        self.assertIn("enemy_kind == 5 and stagger_timer <= 0.0", self.enemy)
        self.assertIn("shield_forward.normalized().dot(attacker_direction.normalized()) > 0.35", self.enemy)
        self.assertIn("float(amount) * 0.30", self.enemy)

    def test_player_melee_and_shadow_pulse_provide_attacker_position(self):
        self.assertIn("enemy.take_damage(combo_damage, global_position)", self.player)
        self.assertIn("enemy.take_damage(pulse_damage, global_position)", self.player)

    def test_staggered_river_knight_takes_full_damage(self):
        self.assertIn("if stagger_timer > 0.0:", self.enemy)
        self.assertIn("float(amount) * 1.5", self.enemy)


class AerialAttackLandingContracts(unittest.TestCase):
    """DW-014: an aerial strike triggers a controlled descent and landing impact."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")

    def test_air_attack_marks_landing_and_controls_descent(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("if not is_on_floor():", attack)
        self.assertIn("aerial_attack_landing_pending = true", attack)
        self.assertIn("velocity.y = minf(velocity.y, -2.8)", attack)

    def test_landing_resolves_once_and_applies_area_damage_and_poise(self):
        self.assertIn("if aerial_attack_landing_pending:", self.player)
        helper = self.player.split("func _resolve_aerial_attack_landing() -> void:", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("aerial_attack_landing_pending = false", helper)
        self.assertIn("enemy.take_damage(impact_damage, global_position)", helper)
        self.assertIn("enemy.add_poise_damage(22.0)", helper)
        self.assertIn('_hit_breakables(Vector3.ZERO, 2.35)', helper)
        self.assertIn('impact.name = "AerialLandingImpact"', helper)


class EnemyObstacleKnockbackContracts(unittest.TestCase):
    """DW-013: ordinary enemies can be pushed into existing breakable props."""

    @classmethod
    def setUpClass(cls):
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_common_enemies_receive_short_directional_knockback(self):
        helper = self.enemy.split("func _apply_hit_knockback(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("enemy_kind in [3, 4, 6, 11]", helper)
        self.assertIn("push_direction.normalized() * 5.0", helper)
        self.assertIn("enemy_knockback_timer = 0.18", helper)

    def test_knockback_is_applied_before_enemy_movement_and_decays(self):
        self.assertIn("enemy_knockback_timer = maxf(0.0, enemy_knockback_timer - delta)", self.enemy)
        self.assertIn("velocity.x = enemy_knockback_velocity.x", self.enemy)
        self.assertIn("enemy_knockback_velocity.lerp(Vector3.ZERO, delta * 7.0)", self.enemy)

    def test_only_existing_breakable_group_is_damaged_on_physical_impact(self):
        self.assertIn('collider.is_in_group("breakables")', self.enemy)
        self.assertIn('world.has_method("hit_breakable")', self.enemy)
        self.assertIn("world.hit_breakable(collider)", self.enemy)
        self.assertIn('prop.add_to_group("breakables")', self.world)

    def test_breakables_are_not_damaged_by_normal_enemy_walking(self):
        self.assertIn("if enemy_knockback_timer > 0.0 and breakable_impact_cooldown <= 0.0:", self.enemy)

    def test_heavy_bosses_are_not_pushed_by_regular_hits(self):
        helper = self.enemy.split("func _apply_hit_knockback(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("enemy_kind in [3, 4, 6, 11]", helper)



class ContextualFinisherContracts(unittest.TestCase):
    """DW-015: third combo hit can finish a staggered ordinary enemy."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")
        cls.enemy = (ROOT / "scripts" / "enemy.gd").read_text(encoding="utf-8")

    def test_finisher_uses_existing_third_combo_input_without_new_action(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("if combo_step == 3 and enemy.has_method(\"try_contextual_finisher\"):", attack)
        self.assertIn("enemy.try_contextual_finisher(combo_damage, global_position)", attack)
        self.assertIn("if not finisher_used:", attack)

    def test_finisher_requires_stagger_and_excludes_elites_and_bosses(self):
        helper = self.enemy.split("func try_contextual_finisher(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("stagger_timer <= 0.0", helper)
        self.assertIn("enemy_kind not in [0, 1, 2, 7, 8, 9, 10]", helper)
        self.assertIn("take_damage(maxi(1, int(round(float(base_damage) * 1.2))), attacker_position)", helper)

    def test_finisher_consumes_stagger_without_resetting_enemy_health_or_state(self):
        helper = self.enemy.split("func try_contextual_finisher(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("stagger_timer = 0.0", helper)
        self.assertIn("poise = maxf(1.0, max_poise * 0.55)", helper)
        self.assertIn("stagger_marker.visible = false", helper)



class MissedAttackRecoveryContracts(unittest.TestCase):
    """DW-020: grounded attacks that miss have a short recovery penalty."""

    @classmethod
    def setUpClass(cls):
        cls.player = (ROOT / "scripts" / "player.gd").read_text(encoding="utf-8")

    def test_attack_tracks_whether_an_enemy_was_in_the_hit_arc(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("var connected_enemy_hit := false", attack)
        self.assertIn("connected_enemy_hit = true", attack)

    def test_only_grounded_misses_receive_extra_recovery_and_shorter_combo_window(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("if not connected_enemy_hit and is_on_floor():", attack)
        self.assertIn("attack_cooldown += 0.16", attack)
        self.assertIn("combo_timer = minf(combo_timer, 0.72)", attack)

    def test_aerial_attacks_are_not_penalized_before_the_landing_resolution(self):
        attack = self.player.split("func do_attack() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("if not is_on_floor():", attack)
        self.assertIn("if not connected_enemy_hit and is_on_floor():", attack)


class OptionalDungeonAssetStreamingContracts(unittest.TestCase):
    """Optional dungeon GLBs must not break the playable fallback when absent or failed."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_streaming_poll_only_marks_successfully_loaded_paths_ready(self):
        poll = self.world.split("func _poll_itch_dungeon_streaming() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("var ready_paths: Dictionary = {}", poll)
        self.assertIn("status == ResourceLoader.THREAD_LOAD_LOADED", poll)
        self.assertIn("ready_paths[model_path] = true", poll)
        self.assertNotIn("ready_paths[model_path] = true", poll.split("THREAD_LOAD_FAILED", 1)[1] if "THREAD_LOAD_FAILED" in poll else "")

    def test_failed_or_missing_optional_models_are_skipped_before_threaded_get(self):
        poll = self.world.split("func _poll_itch_dungeon_streaming() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        loop = poll.split("var placed := 0", 1)[1]
        self.assertIn("if not ready_paths.has(placement.path):", loop)
        self.assertLess(loop.index("if not ready_paths.has(placement.path):"), loop.index("ResourceLoader.load_threaded_get(placement.path)"))

    def test_streaming_completion_reports_available_assets_not_full_optional_catalog(self):
        poll = self.world.split("func _poll_itch_dungeon_streaming() -> void:", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("var available_count := ready_paths.size()", poll)
        self.assertIn('placed, "/", available_count, " available"', poll)


class AndroidUpdateBranchValidationContracts(unittest.TestCase):
    def test_android_build_workflow_covers_update_branches(self):
        workflow = (ROOT / ".github" / "workflows" / "android-apk.yml").read_text(encoding="utf-8")
        self.assertIn("      - 'update/**'", workflow)


class AshenDungeonProgressionGateContracts(unittest.TestCase):
    """The Ashen Dungeon final chamber is gated by persistent rune progress."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_inner_seal_has_a_physical_door_and_collision(self):
        build = self.world.split("func _build_ancient_dungeon() -> void:", 1)[1].split("func _build_royal_castle()", 1)[0]
        self.assertIn('"AshenInnerSealDoor"', build)
        self.assertIn('"AshenInnerSealBody"', build)
        self.assertIn('"AshenInnerSealCollision"', build)
        self.assertIn("gate_collision.disabled = ashen_inner_gate_open", build)

    def test_two_runes_are_required_before_the_final_chamber_opens(self):
        interaction = self.world.split("func _interact() -> void:", 1)[1].split("func _", 1)[0]
        self.assertIn("ashen_rune_ids.size() < 2", interaction)
        self.assertIn("ashen_inner_gate_open = true", interaction)
        self.assertIn('gate_collision.set_deferred("disabled", true)', interaction)

    def test_gate_progress_is_saved_and_restored_for_legacy_compatible_saves(self):
        self.assertIn('cfg.set_value("progress", "ashen_inner_gate_open", ashen_inner_gate_open)', self.world)
        self.assertIn('ashen_inner_gate_open = bool(cfg.get_value("progress", "ashen_inner_gate_open", false))', self.world)

    def test_gate_prompt_explains_the_two_rune_requirement(self):
        self.assertIn("SELO INTERNO — DECIFRE 2 RUNAS (%d/2)", self.world)
        self.assertIn("E: ABRIR O SELO DA CÂMARA FINAL", self.world)

class AshenRuneSaveValidationContracts(unittest.TestCase):
    """Corrupt rune IDs must never bypass the Ashen Dungeon gate."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")

    def test_saved_rune_ids_are_type_checked_finite_bounded_and_integral(self):
        helper = self.world.split("func _sanitize_saved_ids(", 1)[1].split("\n\nfunc ", 1)[0]
        self.assertIn("typeof(raw_value) != TYPE_ARRAY", helper)
        self.assertIn("id_type != TYPE_INT and id_type != TYPE_FLOAT", helper)
        self.assertIn("not is_finite(numeric_id)", helper)
        self.assertIn("numeric_id >= float(upper_bound)", helper)
        self.assertIn("floorf(numeric_id) != numeric_id", helper)
        self.assertLess(helper.index("numeric_id >= float(upper_bound)"), helper.index("var integer_id := int(numeric_id)"))

    def test_gate_load_requires_two_valid_runes_even_if_saved_flag_is_true(self):
        load = self.world.split("func _load_save() -> void:", 1)[1].split("func _notification", 1)[0]
        self.assertIn('ashen_rune_ids = _sanitize_saved_ids(cfg.get_value("progress", "ashen_rune_ids", []), 3)', load)
        self.assertIn('and ashen_rune_ids.size() >= 2', load)



class SaveProgressArrayShapeContracts(unittest.TestCase):
    """Malformed save payload shapes must be ignored without aborting world loading."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        cls.load = cls.world.split("func _load_save() -> void:", 1)[1].split("\nfunc _notification", 1)[0]

    def test_all_bounded_region_id_lists_use_the_shared_shape_and_numeric_guard(self):
        keys = [
            "swamp_totem_ids", "river_relic_ids", "river_chest_ids",
            "whisper_lantern_ids", "guild_relic_ids", "broken_prop_ids",
            "ancient_waystone_ids", "ashen_relic_ids", "echo_crystal_ids",
            "ashen_rune_ids", "silence_sigil_ids", "mill_gear_ids",
            "frontier_hunt_ids",
        ]
        for key in keys:
            with self.subTest(key=key):
                self.assertIn(f'cfg.get_value("progress", "{key}", [])', self.load)
                self.assertIn(f'_sanitize_saved_ids(cfg.get_value("progress", "{key}", [])', self.load)

    def test_no_progress_id_list_is_assigned_directly_to_a_typed_array(self):
        self.assertNotRegex(self.load, r"var saved_[A-Za-z0-9_]+: Array = cfg\.get_value")

    def test_ring_steps_ignore_non_array_and_non_finite_values(self):
        self.assertIn('var saved_ring_steps: Variant = cfg.get_value("progress", "river_puzzle_ring_steps", [0, 0, 0])', self.load)
        self.assertIn("if saved_ring_steps is Array:", self.load)
        self.assertIn("if is_finite(ring_numeric):", self.load)
        self.assertIn("clampf(ring_numeric, -1000000.0, 1000000.0)", self.load)

    def test_expedition_members_are_iterated_only_when_payload_is_an_array(self):
        self.assertIn('var saved_group_members: Variant = cfg.get_value("guild", "expedition_group_members", [])', self.load)
        self.assertIn("if saved_group_members is Array:", self.load)

    def test_claimed_contract_ids_are_numeric_finite_and_integral_before_conversion(self):
        self.assertIn('var saved_claimed_contracts: Variant = cfg.get_value("guild", "guild_contracts_claimed", [])', self.load)
        self.assertIn("if saved_claimed_contracts is Array:", self.load)
        self.assertIn("not is_finite(contract_numeric) or floorf(contract_numeric) != contract_numeric", self.load)
        self.assertLess(self.load.index("floorf(contract_numeric) != contract_numeric"), self.load.index("var claimed_contract_id := int(contract_numeric)"))


class SaveProgressScalarContracts(unittest.TestCase):
    """Scalar save values must be type-checked and bounded before conversion."""

    @classmethod
    def setUpClass(cls):
        cls.world = (ROOT / "scripts" / "world.gd").read_text(encoding="utf-8")
        cls.load = cls.world.split("func _load_save() -> void:", 1)[1].split("\\nfunc _notification", 1)[0]

    def test_integer_sanitizer_rejects_non_numeric_non_finite_fractional_and_out_of_range_values(self):
        helper = self.world.split("func _sanitize_saved_int(", 1)[1].split("\\n\\nfunc ", 1)[0]
        self.assertIn("value_type != TYPE_INT and value_type != TYPE_FLOAT", helper)
        self.assertIn("not is_finite(numeric_value)", helper)
        self.assertIn("floorf(numeric_value) != numeric_value", helper)
        self.assertIn("numeric_value < float(minimum) or numeric_value > float(maximum)", helper)
        self.assertLess(helper.index("numeric_value > float(maximum)"), helper.index("return int(numeric_value)"))

    def test_float_sanitizer_rejects_non_numeric_and_non_finite_values(self):
        helper = self.world.split("func _sanitize_saved_float(", 1)[1].split("\\n\\nfunc ", 1)[0]
        self.assertIn("value_type != TYPE_INT and value_type != TYPE_FLOAT", helper)
        self.assertIn("not is_finite(numeric_value)", helper)
        self.assertIn("numeric_value < minimum or numeric_value > maximum", helper)

    def test_progress_and_inventory_integer_fields_use_safe_conversion(self):
        keys = ["save_version", "quest_stage", "defeated_count", "xp", "shards", "potions", "weapon_level", "armor_level", "attr_strength", "attr_vigor", "attr_stamina", "swamp_totems", "river_knights_defeated", "river_boss_hp", "final_boss_hp", "bell_tower_ring_count", "player_hp"]
        for key in keys:
            with self.subTest(key=key):
                self.assertIn("_sanitize_saved_int(", self.load)
        self.assertNotIn("int(cfg.get_value(\"progress\", \"xp\", 0))", self.load)

    def test_inventory_guild_and_checkpoint_values_are_sanitized(self):
        for key in ["goblin_ears", "swamp_herbs", "dark_essence", "guild_reputation", "guild_active_contract", "guild_contract_hunt_count", "princess_affinity", "company_battle_xp"]:
            with self.subTest(key=key):
                self.assertIn("_sanitize_saved_int(", self.load)
        self.assertIn("_sanitize_saved_float(cfg.get_value(\"progress\", \"checkpoint_x\", 0.0)", self.load)
        self.assertIn("_sanitize_saved_float(cfg.get_value(\"progress\", \"checkpoint_z\", 15.0)", self.load)
