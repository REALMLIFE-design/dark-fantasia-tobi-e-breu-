extends Node3D

class LoadingAtmosphere extends Control:
	var elapsed := 0.0

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(size.x * 0.5, size.y * 0.48)
		var base_radius := minf(size.x, size.y) * 0.22
		for i in range(5):
			var radius := base_radius + float(i) * 34.0 + sin(elapsed * 0.48 + float(i)) * 6.0
			var start := elapsed * 0.065 + float(i) * 0.7
			draw_arc(center, radius, start, start + PI * 1.62, 96, Color(0.29, 0.58, 0.62, 0.10 + float(i) * 0.018), 1.5, true)
		for i in range(28):
			var angle := float(i) * TAU / 28.0 + elapsed * 0.09
			var radius := base_radius + 48.0 + sin(elapsed * 0.58 + float(i)) * 26.0
			var point := center + Vector2(cos(angle), sin(angle)) * radius
			draw_circle(point, 1.2 if i % 4 else 1.8, Color(0.77, 0.67, 0.48, 0.28))

class LoadingSpinner extends Control:
	var phase := 0.0

	func _process(delta: float) -> void:
		phase = fposmod(phase + delta * 4.2, TAU)
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		draw_arc(center, 14.0, 0.0, TAU, 48, Color(0.34, 0.55, 0.58, 0.42), 2.4, true)
		draw_arc(center, 14.0, phase, phase + TAU * 0.68, 48, Color("d8b77c"), 3.2, true)

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const PAINTER_SHADER = preload("res://scripts/painter_material.gdshader")
const SURFACE_ALBEDO_ATLAS = preload("res://assets/textures/surface_albedo_atlas.png")
const SURFACE_ROUGHNESS_ATLAS = preload("res://assets/textures/surface_roughness_atlas.png")
const WORLD_ATLAS_TEXTURE = preload("res://assets/maps/dark_world_atlas.jpg")
const PLUGIN_ASSET_LOADER = preload("res://scripts/plugin_asset_loader.gd")
const DARK_FANTASY_PROP_PACK = preload("res://scripts/dark_fantasy_prop_pack.gd")
const EXTERNAL_ASSET_LOADER = preload("res://scripts/external_asset_pack_loader.gd")
const HUD_STYLE = preload("res://scripts/hud_style.gd")
const HUD_PANEL_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/panel_frame.png")
const HUD_BAR_FRAME_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/bar_frame.png")
const HUD_HEALTH_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/health_fill.png")
const HUD_STAMINA_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/stamina_fill.png")
const HUD_XP_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/xp_fill.png")
const HUD_BOSS_TEXTURE = preload("res://assets/ui/dark_fantasy_hud/health_fill.png")
const HUD_POTION_ICON = preload("res://assets/ui/dark_fantasy_hud/potion_icon.png")
const HUD_FORGE_ICON = preload("res://assets/ui/dark_fantasy_hud/forge_icon.png")
const ASHEN_VILLAGE = preload("res://scripts/ashen_village.gd")
const STORY_CUTSCENES = preload("res://scripts/story_cutscenes.gd")
const GUILD_CONTRACTS: Array = [
	{"id": 0, "kind": "CACA", "title": "Contrato de Caça", "desc": "Abata 8 criaturas corrompidas em qualquer região.", "goal": 8, "reward_shards": 4, "reward_essence": 1, "reward_potions": 1, "reputation": 8},
	{"id": 1, "kind": "COLETA", "title": "Contrato de Coleta", "desc": "Entregue 5 Ervas do Pântano ao quadro da Guilda.", "goal": 5, "herb_cost": 5, "reward_shards": 3, "reward_essence": 0, "reward_potions": 2, "reputation": 8},
	{"id": 2, "kind": "EXPLORACAO", "title": "Contrato de Exploração", "desc": "Desperte as 3 Pedras-Âncora antigas do interior.", "goal": 3, "reward_shards": 5, "reward_essence": 2, "reward_potions": 0, "reputation": 10},
	{"id": 3, "kind": "FRONTEIRA", "title": "Contrato das Fronteiras", "desc": "Derrote o Vigia das Raízes e os dois Corvos Glaciais nas terras afastadas.", "goal": 3, "reward_shards": 7, "reward_essence": 4, "reward_potions": 2, "reputation": 14}
]
const GUILD_RANKS: Array = [
	{"name": "Batedor de Novato", "min_reputation": 0},
	{"name": "Vigia Confirmado", "min_reputation": 10},
	{"name": "Guarda-Relíquias", "min_reputation": 25},
	{"name": "Lâmina da Guilda", "min_reputation": 50},
	{"name": "Campeão dos Vigias", "min_reputation": 90}
]
const RECRUITABLE_NPCS: Array = [
	{"name": "Nara Herbalista", "role": "Curandeiro", "affinity_required": 3, "dialogue": "Nara: conheço cada erva do pântano. Prove que sua companhia tem bom coração e eu cuidarei dos seus ferimentos."},
	{"name": "Guardião do Rio", "role": "Batedor", "affinity_required": 3, "dialogue": "Guardião: quem escuta o rio com respeito caminha seguro. Continue conversando comigo e eu guiarei sua expedição."}
]
var player: CharacterBody3D
var low_memory_android := false
var quest_stage := 0
var quest_text := "Fale com Mestre Azulan"
var hud: CanvasLayer
var quest_label: Label
var prompt_label: Label
var toast_label: Label
var health_label: Label
var health_value_label: Label
var health_bar: ProgressBar
var combo_label: Label
var objective_label: Label
var defeated_count := 0
var enemies: Array[Node3D] = []
var camera_cull_enabled := true
var camera_cull_accum := 0.0
const CAMERA_CULL_INTERVAL := 0.25
const CAMERA_CULL_MAX_DISTANCE := 120.0
const CAMERA_CULL_NPC_NAMES: Array[String] = ["Mestre Azulan", "Guardião do Rio", "Nara Herbalista", "Princesa de Azulan", "Mercador Otílio", "WhisperStagGuardian"]
var _dream_tint_material_cache: Dictionary = {}
var xp := 0
var shards := 0
var potions := 3
var weapon_level := 0
var armor_level := 0
const WEAPON_UPGRADE_COSTS := [3, 6, 10]
const ARMOR_SHARD_COSTS := [2, 4, 7]
const ARMOR_ESSENCE_COSTS := [1, 2, 4]
var save_path := "user://tobi_breu_save.cfg"
var settings_path := "user://tobi_breu_settings.cfg"
var camera_sensitivity_setting := 0.006
var menu_layer: CanvasLayer
var loading_layer: CanvasLayer
var loading_progress: ProgressBar
var loading_status: Label
var menu_panel: PanelContainer
var menu_body: VBoxContainer
var menu_feedback: Label
var menu_page := "main"
var game_started := false
var day_clock := 0.0
var weather_clock := 0.0
var weather_state := -1
var sun_light: DirectionalLight3D
var world_environment: WorldEnvironment
var stamina_bar: ProgressBar
var xp_label: Label
var xp_bar: ProgressBar
var boss_health_bar: ProgressBar
var boss_health_label: Label
var boss_hud_panel: PanelContainer
var inventory_label: Label
var inventory_panel: PanelContainer
var inventory_details: Label
var goblin_ears := 0
var swamp_herbs := 0
var dark_essence := 0
var save_toast_timer := 0.0
var shadow_skill_label: Label
var whisper_grove_label: Label
var saved_shrine_used := false
var saved_player_hp := 100
var checkpoint_position := Vector3(0, 0, 15)
var swamp_totems := 0
var swamp_totem_ids: Array[int] = []
var swamp_boss_defeated := false
var river_knights_defeated := 0
var river_relic_ids: Array[int] = []
var river_chest_ids: Array[int] = []
var whisper_lantern_ids: Array[int] = []
var whisper_guardian_reward_claimed := false
var river_boss_hp := 680
var final_boss_hp := 1200
var final_boss_saved_band := -1
var river_boss_saved_band := -1
var river_shrine_solved := false
var river_puzzle_ring_steps: Array[int] = [0, 0, 0]
var guild_relic_ids: Array[int] = []
var guild_contract_started := false
var guild_contract_claimed := false
var expedition_group_created := false
var expedition_group_name := "Companhia dos Errantes"
var expedition_group_members: Array = []
var npc_affinity: Dictionary = {}
var guild_reputation := 0
var guild_active_contract := -1
var guild_contract_hunt_count := 0
var frontier_hunt_ids: Array[int] = []
var guild_contracts_claimed: Array[int] = []
var guild_relic_reputation_granted := false
const NPC_AFFINITY_GIFTS: Array = [
	{"name": "Nara Herbalista", "item": "erva", "label": "Erva do Pântano"},
	{"name": "Guardião do Rio", "item": "orelha", "label": "Orelha de Goblin"}
]
var companion_action_cooldowns: Dictionary = {}
var tactical_command_cooldown := 0.0
var princess_affinity := 0
var princess_pending_proposal := false
var princess_married := false
var companion_stance := "protegendo"
# Atributos de Tobi: 1 ponto por nível (nível-1 no total). Chaves de save aditivas e opcionais.
const ATTRIBUTE_MAX := 10
var attr_strength := 0
var attr_vigor := 0
var attr_stamina := 0
var company_battle_xp := 0
var company_bond_reward_ten := false
var company_bond_reward_twentyfive := false
var company_bond_reward_sixty := false
var princess_proposal_from := ""
var princess_path := ""
# Barris e caixotes quebráveis (visual provisório, sem textura). Posições a validar no editor.
const BREAKABLE_POSITIONS := [Vector3(6, 0, 8), Vector3(-7, 0, 11), Vector3(12, 0, 20), Vector3(-14, 0, 24), Vector3(3, 0, -6), Vector3(-9, 0, -18), Vector3(15, 0, -30), Vector3(-6, 0, -62), Vector3(10, 0, -84), Vector3(-17, 0, -98), Vector3(34, 0, -104), Vector3(52, 0, -121), Vector3(75, 0, -138), Vector3(90, 0, -146)]
const BREU_SNIFF_COOLDOWN := 18.0
const BREU_SNIFF_RADIUS := 38.0
const BREU_SNIFF_MARKER_TIME := 8.0
var broken_prop_ids: Array[int] = []
var breu_sniff_cooldown := 0.0
var sniff_skill_label: Label
var bell_tower_ring_count := 0
var ancient_waystone_ids: Array[int] = []
var ashen_relic_ids: Array[int] = []
var ashen_reward_claimed := false
var echo_crystal_ids: Array[int] = []
var echo_crystal_reward_claimed := false
var ashen_rune_ids: Array[int] = []
var ashen_rune_reward_claimed := false
var ashen_inner_gate_open := false
var silence_sigil_ids: Array[int] = []
var silence_sigil_reward_claimed := false
var mill_gear_ids: Array[int] = []
var mill_wheel_repaired := false
var mill_wheel_reward_claimed := false
var itch_dungeon_stream_requested := false
var itch_dungeon_assets_loaded := false
var nature_models_stream_requested := false
const ITCH_DUNGEON_MODEL_PATHS := [
	"res://assets/external_packs/itch_dark_dungeon/cracked-runic-circle.glb",
	"res://assets/external_packs/itch_dark_dungeon/crimson-obsidian-sentinel.glb",
	"res://assets/external_packs/itch_dark_dungeon/cursed-codex.glb",
	"res://assets/external_packs/itch_dark_dungeon/cracked-gold-chalice.glb",
	"res://assets/external_packs/itch_dark_dungeon/emberbound-cauldron.glb",
	"res://assets/external_packs/itch_dark_dungeon/embercrystal-citadel.glb",
	"res://assets/external_packs/itch_dark_dungeon/emberstone-throne.glb",
	"res://assets/external_packs/itch_dark_dungeon/embervault-reliquary.glb",
	"res://assets/external_packs/itch_dark_dungeon/nethergate-ruins.glb",
	"res://assets/external_packs/itch_dark_dungeon/shattered-knight.glb",
	"res://assets/external_packs/itch_dark_dungeon/skullbound-obelisk.glb",
	"res://assets/external_packs/itch_dark_dungeon/spiral-stone-dragon.glb",
	"res://assets/external_packs/itch_dark_dungeon/tendrils-of-the-crack.glb",
	"res://assets/external_packs/itch_dark_dungeon/verdant-spiral-obelisk.glb"
]
const RIVER_PUZZLE_TARGETS := [1, 3, 2]

func _configure_adaptive_4k() -> void:
	# Android de entrada recebe uma resolução interna menor e limite de FPS,
	# sem alterar a resolução física da tela ou remover conteúdo do projeto.
	low_memory_android = OS.get_name() == "Android"
	if low_memory_android:
		get_window().content_scale_size = Vector2i(960, 540)
		Engine.max_fps = 30
		print("TOBI_BREU_LOW_MEMORY_ANDROID_PROFILE: 960x540, 30 FPS, decorative GLBs deferred")
	elif OS.has_feature("pc"):
		var screen_size := DisplayServer.screen_get_size()
		if screen_size.x >= 3840 and screen_size.y >= 2160:
			get_window().content_scale_size = Vector2i(3840, 2160)
			print("TOBI_BREU_4K_DESKTOP_ENABLED: 3840x2160")
		else:
			get_window().content_scale_size = Vector2i(1920, 1080)
			print("TOBI_BREU_HIGH_RES_DESKTOP_ENABLED: 1920x1080")
	else:
		print("TOBI_BREU_ADAPTIVE_MOBILE_RESOLUTION: native device resolution")


func _ready() -> void:
	_configure_adaptive_4k()
	_create_loading_screen()
	_set_loading_progress(4.0, "Acendendo as runas...")
	await get_tree().process_frame
	_load_save()
	_load_settings()
	river_boss_saved_band = floori(float(river_boss_hp) / 68.0)
	final_boss_saved_band = floori(float(final_boss_hp) / 120.0)
	_set_loading_progress(10.0, "Moldando o mundo...")
	await get_tree().process_frame
	_build_environment()
	await get_tree().process_frame
	_build_landscape()
	await get_tree().process_frame
	_build_downloaded_pbr_surface_patches()
	await get_tree().process_frame
	_set_loading_progress(24.0, "Erguendo as terras esquecidas...")
	_build_open_world_expansion()
	await get_tree().process_frame
	_build_ruins_and_props()
	await get_tree().process_frame
	_build_region_landmarks()
	await get_tree().process_frame
	_build_plugin_world_expansion()
	await get_tree().process_frame
	if not low_memory_android:
		await _build_imported_plugin_models()
		await get_tree().process_frame
	else:
		print("TOBI_BREU_ANDROID_OPTIONAL_PLUGIN_MODELS_DEFERRED")
	await DARK_FANTASY_PROP_PACK.build_all(self)
	await get_tree().process_frame
	if not low_memory_android:
		await _build_visible_3dassets_showcase()
		await get_tree().process_frame
	else:
		print("TOBI_BREU_ANDROID_3DASSETS_SHOWCASE_DEFERRED")
	_set_loading_progress(40.0, "Despertando as regiões...")
	_build_swamp_region()
	await get_tree().process_frame
	_build_river_region()
	await get_tree().process_frame
	_build_whisper_grove()
	await get_tree().process_frame
	_build_outer_regions()
	await get_tree().process_frame
	_build_wandering_lighthouse()
	await get_tree().process_frame
	_build_ancient_waystones()
	await get_tree().process_frame
	_build_final_region()
	await get_tree().process_frame
	_set_loading_progress(62.0, "Reacendendo as cidades...")
	_build_world_civilization()
	await get_tree().process_frame
	if not low_memory_android:
		await _build_imported_medieval_hamlet()
	else:
		print("TOBI_BREU_ANDROID_IMPORTED_HAMLET_DEFERRED")
	await _build_drive_weapon_gallery()
	await get_tree().process_frame
	ASHEN_VILLAGE.build(self, ashen_relic_ids)
	await get_tree().process_frame
	_build_npcs()
	await get_tree().process_frame
	_build_breakables()
	_build_enemies()
	await get_tree().process_frame
	_set_loading_progress(78.0, "Preparando Tobi e Breu...")
	await get_tree().process_frame
	_build_player()
	# Bind the world profile directly to the active camera as well as the
	# WorldEnvironment node; some Android GLES compatibility drivers ignore the
	# scene-level environment during the first frames after scene replacement.
	if is_instance_valid(player.camera) and is_instance_valid(world_environment):
		player.camera.environment = world_environment.environment
	player.camera_sensitivity = camera_sensitivity_setting
	player.hp = clampi(saved_player_hp, 1, player.max_hp)
	player.global_position = checkpoint_position
	_sync_guild_companion_followers()
	_build_hud()
	if quest_stage == 12:
		boss_hud_panel.visible = true
		boss_health_changed(river_boss_hp, 680)
	elif quest_stage == 21:
		boss_hud_panel.visible = true
		final_boss_health_changed(final_boss_hp, 1200)
	_update_quest()
	if quest_stage == 0: objective_label.text = "Objetivo: encontre Mestre Azulan"
	elif quest_stage == 1: objective_label.text = "Objetivo: derrote 3 goblins corrompidos"
	elif quest_stage == 2: objective_label.text = "Objetivo: retorne ao Mestre Azulan"
	elif quest_stage == 3: objective_label.text = "Objetivo: derrote o Guardião do Silêncio ao norte"
	elif quest_stage == 4: objective_label.text = "Objetivo: volte ao Mestre Azulan"
	elif quest_stage == 5: objective_label.text = "Objetivo: purifique os 3 totens do Pântano dos Ratos (%d/3)" % swamp_totems
	elif quest_stage == 6: objective_label.text = "Objetivo: derrote a Bruxa do Pântano"
	elif quest_stage == 7: objective_label.text = "Objetivo: volte ao Mestre Azulan"
	elif quest_stage == 8: objective_label.text = "Objetivo: fale com Azulan sobre o Rio Prateado"
	elif quest_stage == 9: objective_label.text = "Objetivo: encontre o Guardião do Rio Prateado"
	elif quest_stage == 10: objective_label.text = "Objetivo: derrote 3 Cavaleiros Afogados (%d/3)" % river_knights_defeated
	elif quest_stage == 11: objective_label.text = "Objetivo: retorne ao Guardião do Rio"
	elif quest_stage == 12: objective_label.text = "Objetivo: derrote o Leviatã do Lodo no coração do rio"
	elif quest_stage == 13: objective_label.text = "Objetivo: retorne ao Guardião do Rio"
	elif quest_stage == 14: objective_label.text = "CAPÍTULO II CONCLUÍDO — fale com Azulan para seguir ao Bosque dos Sussurros"
	elif quest_stage == 15: objective_label.text = "Objetivo: acenda as 3 lanternas do Bosque dos Sussurros (%d/3)" % whisper_lantern_ids.size()
	elif quest_stage == 16: objective_label.text = "Objetivo: receba a bênção do Cervo Guardião no bosque"
	elif quest_stage == 17: objective_label.text = "CAPÍTULO III CONCLUÍDO — fale com Azulan para iniciar a próxima jornada"
	elif quest_stage == 18: objective_label.text = "Objetivo: desperte as 3 Pedras-Âncora antigas (%d/3)" % ancient_waystone_ids.size()
	elif quest_stage == 19: objective_label.text = "Objetivo: toque o Sino do Último Vigia 3 vezes (%d/3)" % bell_tower_ring_count
	elif quest_stage == 20: objective_label.text = "CAPÍTULO IV CONCLUÍDO — fale com Azulan para iniciar a última jornada"
	elif quest_stage == 21: objective_label.text = "Objetivo: encontre o Trono Obsidiano e derrote o Silêncio Cinzento"
	elif quest_stage == 22: objective_label.text = "Objetivo: retorne a Mestre Azulan para encerrar a lenda"
	else: objective_label.text = "Lenda concluída — Tobi e Breu salvaram Azulan"
	_update_inventory()
	player_health_changed(player.hp, player.max_hp)
	_build_menus()
	_set_loading_progress(100.0, "A jornada aguarda...")
	await get_tree().create_timer(0.2, true).timeout
	await _hide_loading_screen()
	print("TOBI_BREU_WORLD_READY low_memory_android=", low_memory_android, " quest_stage=", quest_stage)
	if quest_stage == 0 and not STORY_CUTSCENES.intro_was_seen():
		await STORY_CUTSCENES.play_intro(self)
		# Depois da cinemática de abertura o jogador já está dentro da história:
		# entrar direto no mundo evita um segundo "JOGAR" e telas vazias em
		# aparelhos lentos. Quem já viu a introdução continua vendo o menu.
		if not game_started:
			_start_game()
	print("TOBI_BREU_BOOT_READY")
	# Diagnóstico de renderização para o smoke test Android: confirma que a
	# câmera está ativa e que as malhas do mundo entraram na árvore.
	await get_tree().create_timer(4.0, true).timeout
	_print_render_diag()


func _print_render_diag() -> void:
	var cam := get_viewport().get_camera_3d()
	var mesh_count := 0
	var visible_count := 0
	for node in find_children("*", "MeshInstance3D", true, false):
		mesh_count += 1
		if node.is_visible_in_tree():
			visible_count += 1
	var cam_pos := cam.global_position if is_instance_valid(cam) else Vector3.ZERO
	var cam_rot := cam.global_rotation_degrees if is_instance_valid(cam) else Vector3.ZERO
	var ground_info := "none"
	for node in find_children("*", "MeshInstance3D", true, false):
		if node.mesh is PlaneMesh and (node.mesh as PlaneMesh).size.x >= 300.0:
			ground_info = "pos=%s visible=%s in_tree=%s" % [node.global_position, node.visible, node.is_visible_in_tree()]
			break
	var cam_flags := "none"
	if is_instance_valid(cam):
		cam_flags = "cull=%d near=%.2f far=%.2f env=%s" % [cam.cull_mask, cam.near, cam.far,
			is_instance_valid(cam.environment)]
	print("TOBI_BREU_RENDER_DIAG camera=", is_instance_valid(cam), " pos=", cam_pos,
		" rot=", cam_rot, " meshes=", mesh_count, " visible=", visible_count,
		" ground=", ground_info, " ", cam_flags, " low_memory=", low_memory_android,
		" game_started=", game_started)




func _build_downloaded_pbr_surface_patches() -> void:
	# Mapas PBR CC0 em pequenas áreas de transição: o terreno painterly original permanece intacto.
	var patches := [
		{"folder": "lama", "position": Vector3(-27.0, 0.012, -111.0), "size": Vector2(9.0, 12.0)},
		{"folder": "lama", "position": Vector3(27.0, 0.012, -111.0), "size": Vector2(9.0, 12.0)},
		{"folder": "pedra_musgo", "position": Vector3(40.0, 0.012, -148.0), "size": Vector2(6.0, 8.0)},
		{"folder": "pedra_musgo", "position": Vector3(70.0, 0.012, -148.0), "size": Vector2(6.0, 8.0)},
		{"folder": "terra_pedras", "position": Vector3(40.0, 0.012, -108.0), "size": Vector2(6.0, 8.0)},
		{"folder": "terra_pedras", "position": Vector3(70.0, 0.012, -108.0), "size": Vector2(6.0, 8.0)}
	]
	for patch_data in patches:
		var folder: String = patch_data["folder"]
		var base_path := "res://assets/textures/polyhaven/" + folder + "/"
		var albedo := load(base_path + "albedo.jpg") as Texture2D
		if albedo == null:
			continue
		var material := StandardMaterial3D.new()
		material.albedo_texture = albedo
		material.roughness = 0.92
		material.uv1_scale = Vector3(2.5, 2.5, 1.0)
		var normal := load(base_path + "normal.jpg") as Texture2D
		if normal != null:
			material.normal_enabled = true
			material.normal_texture = normal
		var roughness_map := load(base_path + "roughness.jpg") as Texture2D
		if roughness_map != null:
			material.roughness_texture = roughness_map
		var patch_mesh := PlaneMesh.new()
		patch_mesh.size = patch_data["size"]
		var patch := MeshInstance3D.new()
		patch.name = "CC0_PBR_" + folder
		patch.mesh = patch_mesh
		patch.position = patch_data["position"]
		patch.material_override = material
		add_child(patch)


func _build_downloaded_nature_models() -> void:
	# Conteúdo opcional de regiões distantes é carregado em lotes, quando o jogador se aproxima.
	# Nenhum modelo é removido; cada lote cede um frame para evitar congelar a gameplay.
	var models := EXTERNAL_ASSET_LOADER.list_models("quaternius_stylized_nature")
	if not models.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261121
		var placed := 0
		for model_path in models:
			var file_name := model_path.get_file().to_lower()
			# Apenas árvores, arbustos, plantas, flores e rochas combinam com esta área.
			if not ("tree" in file_name or "bush" in file_name or "plant" in file_name or "flower" in file_name or "rock" in file_name or "grass" in file_name):
				continue
			var row := placed / 6
			var column := placed % 6
			var x := -190.0 + float(column) * 18.0 + rng.randf_range(-5.0, 5.0)
			var z := -205.0 + float(row) * 18.0 + rng.randf_range(-5.0, 5.0)
			var scale_factor := rng.randf_range(0.85, 1.35)
			var instance := EXTERNAL_ASSET_LOADER.instantiate_model(self, model_path, Vector3(x, 0.0, z), Vector3.ONE * scale_factor)
			if instance != null:
				instance.rotation.y = rng.randf_range(0.0, TAU)
				placed += 1
				await get_tree().process_frame
			if placed >= 24:
				break

	# LazyTextures: selecionar apenas modelos de natureza/pedra e posicioná-los
	# como detalhes adicionais, sem tocar nos marcos, NPCs ou construções existentes.
	var community_models := EXTERNAL_ASSET_LOADER.list_models("lazytextures")
	var community_rng := RandomNumberGenerator.new()
	community_rng.seed = 20261122
	var community_placed := 0
	for model_path in community_models:
		if not "/models/" in model_path:
			continue
		var file_name := model_path.get_file().to_lower()
		if not ("tree" in file_name or "forest" in file_name or "bush" in file_name or "plant" in file_name or "flower" in file_name or "rock" in file_name or "mushroom" in file_name or "stone" in file_name or "ruin" in file_name):
			continue
		var x := -150.0 + float(community_placed % 4) * 13.0 + community_rng.randf_range(-2.0, 2.0)
		var z := -155.0 - float(community_placed / 4) * 13.0 + community_rng.randf_range(-2.0, 2.0)
		var instance := EXTERNAL_ASSET_LOADER.instantiate_model(self, model_path, Vector3(x, 0.0, z), Vector3.ONE * community_rng.randf_range(0.8, 1.2))
		if instance != null:
			instance.rotation.y = community_rng.randf_range(0.0, TAU)
			community_placed += 1
			await get_tree().process_frame
		if community_placed >= 12:
			break

	# 3DAssets.dev is placed as a complete pack by _build_visible_3dassets_showcase().


func _build_visible_3dassets_showcase() -> void:
	# Mantém os sete modelos já expostos perto do começo da aventura.
	var showcase := [
		{"file": "low-poly-character-figures-knight-sword-raised-5e8b7e11.glb", "position": Vector3(-6.5, 0.0, -8.0), "scale": 1.25},
		{"file": "low-poly-character-figures-villager-man-bfcdf400.glb", "position": Vector3(7.0, 0.0, -8.5), "scale": 1.25},
		{"file": "sunken-city-and-underwater-ruins-doorway-frame-1292bfb7.glb", "position": Vector3(-10.0, 0.0, -18.0), "scale": 1.35},
		{"file": "sunken-city-and-underwater-ruins-standing-column-96caec95.glb", "position": Vector3(10.0, 0.0, -17.0), "scale": 1.8},
		{"file": "sunken-city-and-underwater-ruins-cargo-crate-waterlogg-8761132f.glb", "position": Vector3(5.5, 0.0, -13.0), "scale": 1.5},
		{"file": "sunken-city-and-underwater-ruins-glowing-crystal-clust-897febc9.glb", "position": Vector3(-5.5, 0.0, -14.0), "scale": 1.8},
		{"file": "sunken-city-and-underwater-ruins-fountain-basin-0149d19f.glb", "position": Vector3(0.0, 0.0, -23.0), "scale": 1.2}
	]
	var already_showcased := PackedStringArray()
	var initial_placed := 0
	for item in showcase:
		already_showcased.append(str(item.file))
		var model_path: String = "res://assets/external_packs/3dassets_dev/" + str(item.file)
		var instance := EXTERNAL_ASSET_LOADER.instantiate_model(self, model_path, item.position, Vector3.ONE * float(item.scale))
		if instance != null:
			instance.rotation.y = 0.35 if initial_placed % 2 == 0 else -0.25
			initial_placed += 1
			await get_tree().process_frame

	# Os demais treze GLBs formam uma área explorável de ruínas submersas.
	# Assim todos os arquivos do pacote aparecem sem empilhar modelos na vila inicial.
	var ruins := Node3D.new()
	ruins.name = "RuinasSubmersasModelos3D"
	ruins.position = Vector3(112.0, 0.0, -190.0)
	add_child(ruins)
	var model_paths := EXTERNAL_ASSET_LOADER.list_models("3dassets_dev")
	var additional_placed := 0
	for model_path in model_paths:
		if already_showcased.has(model_path.get_file()):
			continue
		var column := additional_placed % 4
		var row := floori(float(additional_placed) / 4.0)
		var local_position := Vector3((float(column) - 1.5) * 9.0, 0.0, (float(row) - 1.5) * 9.0)
		var filename := model_path.get_file().to_lower()
		var scale_factor := 0.82
		if filename.contains("starter-scene"):
			scale_factor = 0.28
		elif filename.contains("wreck-on-the-sand"):
			scale_factor = 0.48
		elif filename.contains("coral") or filename.contains("anemone") or filename.contains("kelp") or filename.contains("sea-grass") or filename.contains("sea-fan"):
			scale_factor = 1.2
		var instance := EXTERNAL_ASSET_LOADER.instantiate_model(ruins, model_path, local_position, Vector3.ONE * scale_factor)
		if instance != null:
			instance.rotation.y = float(additional_placed % 4) * 0.27
			additional_placed += 1
			await get_tree().process_frame
	_add_region_title("RUÍNAS SUBMERSAS", ruins.position + Vector3(0.0, 15.0, 0.0), Color("8fc4c5"))
	var total_placed := initial_placed + additional_placed
	print("3DASSETS_FULL_PACK_LOADED: ", total_placed, "/", model_paths.size())
	if total_placed != model_paths.size():
		push_warning("Nem todos os modelos 3DAssets.dev foram instanciados.")

func _build_imported_plugin_models() -> void:
	# Modelos Thrixel e materiais Aqueduct preservados, com fallbacks para os assets Meshy.
	var imported_count := 0
	var plugin_colliders := 0
	var ancient_tree := PLUGIN_ASSET_LOADER.load_or_create_asset(self, "thrixel_ancient_tree", Vector3(-185.0, 0.0, -104.0), Vector3.ONE * 1.35)
	if ancient_tree != null:
		PLUGIN_ASSET_LOADER.apply_biome_moss_filter(ancient_tree, 0.10)
		if ancient_tree.get_meta("plugin_asset_loaded", false):
			imported_count += 1
	await get_tree().process_frame

	var rune_obelisk := PLUGIN_ASSET_LOADER.load_or_create_asset(self, "thrixel_rune_obelisk", Vector3(27.0, 0.0, -55.0), Vector3.ONE * 1.2)
	if rune_obelisk != null:
		PLUGIN_ASSET_LOADER.apply_biome_moss_filter(rune_obelisk, 0.18)
		if rune_obelisk.get_meta("plugin_asset_loaded", false):
			imported_count += 1
		_animate_plugin_obelisk(rune_obelisk)
	await get_tree().process_frame

	# Criaturas Thrixel ficam como marcos visuais junto dos encontros do Rio Prateado.
	var extra_creatures_loaded := 0
	var wraith_scene := PLUGIN_ASSET_LOADER.load_optional_scene("thrixel_drowned_wraith")
	if wraith_scene != null:
		var wraith_root := Node3D.new()
		wraith_root.name = "ThrixelDrownedWraithLandmark"
		wraith_root.position = Vector3(82.0, 0.0, -157.0)
		add_child(wraith_root)
		var wraith_model := wraith_scene.instantiate() as Node3D
		if wraith_model != null:
			wraith_model.scale = Vector3.ONE * 0.72
			wraith_root.add_child(wraith_model)
			PLUGIN_ASSET_LOADER.apply_biome_moss_filter(wraith_model, 0.10)
			extra_creatures_loaded += 1
	await get_tree().process_frame

	var crab_scene := PLUGIN_ASSET_LOADER.load_optional_scene("thrixel_river_crab")
	if crab_scene != null:
		var crab_root := Node3D.new()
		crab_root.name = "ThrixelSilverRiverCrabLandmark"
		crab_root.position = Vector3(31.0, 0.0, -113.0)
		add_child(crab_root)
		var crab_model := crab_scene.instantiate() as Node3D
		if crab_model != null:
			crab_model.scale = Vector3.ONE * 0.52
			crab_root.add_child(crab_model)
			PLUGIN_ASSET_LOADER.apply_biome_moss_filter(crab_model, 0.12)
			extra_creatures_loaded += 1
	await get_tree().process_frame

	# O altar Thrixel é montado dentro do puzzle do Rio Prateado; os baús usam o cofre original.
	var meshy_gate := PLUGIN_ASSET_LOADER.load_meshy_asset(self, "meshy_gate", Vector3(-18.0, 0.0, -42.0), Vector3.ONE * 1.35)
	if meshy_gate == null:
		PLUGIN_ASSET_LOADER.load_or_create_asset(self, "meshy_gate", Vector3(-18.0, 0.0, -42.0), Vector3.ONE * 1.35)
	var meshy_obelisk := PLUGIN_ASSET_LOADER.load_meshy_asset(self, "meshy_rune_obelisk", Vector3(36.0, 0.0, -58.0), Vector3.ONE * 1.2)
	if meshy_obelisk == null:
		PLUGIN_ASSET_LOADER.load_or_create_asset(self, "meshy_rune_obelisk", Vector3(36.0, 0.0, -58.0), Vector3.ONE * 1.2)
	var meshy_shrine := PLUGIN_ASSET_LOADER.load_meshy_asset(self, "meshy_way_shrine", Vector3(91.0, 0.0, -137.0), Vector3.ONE)
	if meshy_shrine == null:
		PLUGIN_ASSET_LOADER.load_or_create_asset(self, "meshy_way_shrine", Vector3(91.0, 0.0, -137.0), Vector3.ONE)

	print("THRIXEL_WORLD_MODELS_LOADED: %d/2" % imported_count)
	print("THRIXEL_ADDITIONAL_CREATURE_MODELS_LOADED: %d/2" % extra_creatures_loaded)
	print("THRIXEL_STATIC_COLLIDERS: %d" % plugin_colliders)

func _animate_plugin_obelisk(root: Node3D) -> int:
	if root == null:
		return 0
	var ring_names := ["Lower_Ring", "Middle_Ring", "Upper_Ring"]
	var animated := 0
	for index in range(ring_names.size()):
		var ring := root.find_child(ring_names[index], true, false) as Node3D
		if ring == null:
			continue
		var duration := 18.0 + float(index) * 4.0
		var tween := create_tween().set_loops()
		tween.tween_property(ring, "rotation:y", ring.rotation.y + TAU, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		animated += 1
	print("THRIXEL_OBELISK_RINGS_ANIMATED: %d/3" % animated)
	return animated


func _create_loading_screen() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.name = "DarkFantasyLoading"
	loading_layer.layer = 100
	loading_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(loading_layer)
	var loading_root := Control.new()
	loading_root.name = "LoadingRoot"
	loading_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_layer.add_child(loading_root)
	var loading_art := TextureRect.new()
	loading_art.name = "AzulanLoadingArtwork"
	loading_art.texture = load("res://assets/art/loading_azulan.svg")
	loading_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	loading_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_root.add_child(loading_art)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.035, 0.045, 0.38)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_root.add_child(backdrop)

	var atmosphere := LoadingAtmosphere.new()
	atmosphere.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_root.add_child(atmosphere)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var landscape_loading: bool = viewport_size.x > viewport_size.y
	frame.position = Vector2(-230.0, -94.0) if landscape_loading else Vector2(-160.0, -112.0)
	frame.size = Vector2(460.0, 188.0) if landscape_loading else Vector2(320.0, 224.0)
	frame.add_theme_stylebox_override("panel", _hud_button_style(Color(0.025, 0.035, 0.035, 0.98), Color("9d7546"), 20))
	loading_root.add_child(frame)

	var corner := HBoxContainer.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.offset_left = -206.0
	corner.offset_top = -62.0
	corner.offset_right = -22.0
	corner.offset_bottom = -20.0
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 10)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_root.add_child(corner)
	var spinner := LoadingSpinner.new()
	spinner.custom_minimum_size = Vector2(34, 34)
	corner.add_child(spinner)
	var corner_label := Label.new()
	corner_label.text = "CARREGANDO"
	corner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	corner_label.add_theme_font_size_override("font_size", 10)
	corner_label.add_theme_color_override("font_color", Color("c9c0aa"))
	corner.add_child(corner_label)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 9 if landscape_loading else 12)
	frame.add_child(stack)
	var heading := Label.new()
	heading.text = "TOBI  &  BREU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color("e5c58c"))
	stack.add_child(heading)
	loading_progress = ProgressBar.new()
	loading_progress.custom_minimum_size = Vector2(380.0, 15.0) if landscape_loading else Vector2(250.0, 15.0)
	loading_progress.min_value = 0.0
	loading_progress.max_value = 100.0
	loading_progress.value = 0.0
	loading_progress.show_percentage = false
	loading_progress.add_theme_stylebox_override("background", _hud_bar_style(Color("242a28")))
	loading_progress.add_theme_stylebox_override("fill", _hud_bar_style(Color("b18a52")))
	stack.add_child(loading_progress)
	loading_status = Label.new()
	loading_status.text = "Preparando a aventura..."
	loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status.add_theme_font_size_override("font_size", 11)
	loading_status.add_theme_color_override("font_color", Color("c9c0aa"))
	stack.add_child(loading_status)



func _set_loading_progress(value: float, message: String) -> void:
	if is_instance_valid(loading_progress):
		loading_progress.value = clampf(value, 0.0, 100.0)
	if is_instance_valid(loading_status):
		loading_status.text = message


func _hide_loading_screen() -> void:
	if not is_instance_valid(loading_layer):
		return
	var layer_to_remove := loading_layer
	loading_layer = null
	var fade_target := layer_to_remove.get_node_or_null("LoadingRoot") as Control
	if is_instance_valid(fade_target):
		var fade := layer_to_remove.create_tween()
		fade.tween_property(fade_target, "modulate:a", 0.0, 0.28)
		await fade.finished
	layer_to_remove.queue_free()


func _mat(color: Color, roughness := 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.0
	return m


func _painter_mat(color: Color, brush_scale := 3.0, brush_strength := 0.08, pattern_mode := 0, accent := Color("202a24")) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PAINTER_SHADER
	material.set_shader_parameter("surface_albedo_atlas", SURFACE_ALBEDO_ATLAS)
	material.set_shader_parameter("surface_roughness_atlas", SURFACE_ROUGHNESS_ATLAS)
	material.set_shader_parameter("base_tint", color)
	material.set_shader_parameter("accent_tint", accent)
	material.set_shader_parameter("brush_scale", brush_scale)
	material.set_shader_parameter("brush_strength", brush_strength)
	material.set_shader_parameter("pattern_mode", pattern_mode)
	var detail_scale := 1.0
	var triplanar_sharpness := 4.5
	match pattern_mode:
		1:
			detail_scale = 0.92
			triplanar_sharpness = 3.8
		2:
			detail_scale = 1.18
			triplanar_sharpness = 4.2
		3:
			detail_scale = 1.05
			triplanar_sharpness = 3.6
		4:
			detail_scale = 1.28
			triplanar_sharpness = 5.0
		5:
			detail_scale = 0.78
			triplanar_sharpness = 3.0
		6:
			detail_scale = 1.0
			triplanar_sharpness = 4.0
		7:
			detail_scale = 1.12
			triplanar_sharpness = 5.2
		8:
			detail_scale = 1.08
			triplanar_sharpness = 5.4
	material.set_shader_parameter("detail_scale", detail_scale)
	material.set_shader_parameter("triplanar_sharpness", triplanar_sharpness)
	# Relief is tuned by surface so stone and timber read clearly without
	# making grass noisy, snow jagged, or water look embossed.
	var bump_strength := 0.16
	match pattern_mode:
		1: bump_strength = 0.10 # grass
		2: bump_strength = 0.14 # dirt
		3: bump_strength = 0.20 # wet mud
		4: bump_strength = 0.24 # wood grain
		5: bump_strength = 0.035 # water
		6: bump_strength = 0.075 # snow and ice
		7: bump_strength = 0.18 # roof tiles
		8: bump_strength = 0.22 # cut stone
		9: bump_strength = 0.28 # obsidian
		10: bump_strength = 0.19 # mossy stone
		11: bump_strength = 0.16 # blood-stained stone
		12: bump_strength = 0.12 # worn metal
		13: bump_strength = 0.08 # magical crystal
	material.set_shader_parameter("bump_strength", bump_strength)
	return material


func _material_for_surface(surface_name: String, color: Color) -> ShaderMaterial:
	var key := surface_name.to_lower()
	if "obsidian" in key or "blackglass" in key:
		return _painter_mat(color, 3.8, 0.12, 9, Color("541f2a"))
	if "moss" in key or "lichen" in key:
		return _painter_mat(color, 3.2, 0.13, 10, Color("465d3b"))
	if "blood" in key or "crimson" in key:
		return _painter_mat(color, 3.6, 0.11, 11, Color("702b36"))
	if "metal" in key or "iron" in key or "steel" in key or "chain" in key:
		return _painter_mat(color, 4.2, 0.08, 12, Color("41494b"))
	if "crystal" in key or "rune" in key or "arcane" in key:
		return _painter_mat(color, 3.0, 0.08, 13, Color("397e82"))
	if "grass" in key or "forest" in key or "meadow" in key or "brush" in key or "canopy" in key:
		return _painter_mat(color, 2.8, 0.12, 1, color.darkened(0.28))
	if "road" in key or "trail" in key or "dirt" in key or "path" in key:
		return _painter_mat(color, 3.4, 0.12, 2, color.darkened(0.3))
	if "swamp" in key or "mire" in key or "mud" in key or "toxic" in key or "pool" in key:
		return _painter_mat(color, 3.0, 0.14, 3, Color("263c35"))
	if "wood" in key or "timber" in key or "bark" in key or "door" in key or "beam" in key:
		return _painter_mat(color, 4.0, 0.10, 4, color.darkened(0.3))
	if "water" in key or "river" in key:
		return _painter_mat(color, 2.2, 0.08, 5, color.lightened(0.15))
	if "snow" in key or "ice" in key or "frost" in key:
		return _painter_mat(color, 3.0, 0.08, 6, Color("d8e7e5"))
	if "roof" in key or "tile" in key or "brick" in key:
		return _painter_mat(color, 3.0, 0.10, 7, color.darkened(0.25))
	if "stone" in key or "rock" in key or "wall" in key or "castle" in key or "ruin" in key:
		return _painter_mat(color, 3.2, 0.10, 8, color.darkened(0.24))
	return _painter_mat(color, 4.2, 0.085, 0, color.darkened(0.2))

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color, bevel := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _material_for_surface(name, color)
	parent.add_child(mi)
	return mi

func _sphere(parent: Node3D, name: String, pos: Vector3, radius: float, color: Color, height := -1.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _material_for_surface(name, color)
	parent.add_child(mi)
	return mi


func _add_box_collision(parent: Node3D, collision_name: String, local_pos: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = collision_name
	body.position = local_pos
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _update_weather() -> void:
	if not is_instance_valid(world_environment) or world_environment.environment == null:
		return
	var next_state := 0
	if weather_clock >= 150.0 and weather_clock < 205.0:
		next_state = 1
	elif weather_clock >= 205.0:
		next_state = 2
	if next_state == weather_state:
		return
	weather_state = next_state
	var env := world_environment.environment
	match weather_state:
		0:
			env.fog_density = 0.009
			env.fog_light_color = Color("8c9b9b")
			env.ambient_light_color = Color("9a9bb0")
		1:
			env.fog_density = 0.018
			env.fog_light_color = Color("9aabb0")
			env.ambient_light_color = Color("849b9d")
		2:
			env.fog_density = 0.014
			env.fog_light_color = Color("887d9f")
			env.ambient_light_color = Color("9a83ad")
	if is_instance_valid(toast_label) and game_started:
		var weather_names := ["O céu se abre sobre as terras.", "Uma névoa fria cobre as trilhas.", "A névoa arcana colore o horizonte."]
		toast_label.text = weather_names[weather_state]

func _build_environment() -> void:
	# Dreamlike fantasy grade: warm sunlight, cool magical shadows and a soft
	# lavender-teal horizon. Keep the effect in Environment so every existing
	# biome, imported model and quest area inherits the same visual identity.
	world_environment = WorldEnvironment.new()
	var e := Environment.new()
	# Procedural skies render as solid white on some Android Compatibility
	# drivers. Use a dark clear color there so the world never disappears.
	e.background_mode = Environment.BG_COLOR if low_memory_android else Environment.BG_SKY
	e.background_color = Color("263b50")
	# Alguns drivers GLES de Android pintam o céu procedural de branco sólido.
	# No perfil móvel nem criamos o recurso Sky: o fundo fica o cor escura acima.
	if not low_memory_android:
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("263b50")
		sky_mat.sky_horizon_color = Color("b99a9a")
		sky_mat.ground_bottom_color = Color("172321")
		sky_mat.ground_horizon_color = Color("64736b")
		sky_mat.sun_angle_max = 18.0
		sky_mat.sun_curve = 0.12
		sky.sky_material = sky_mat
		e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9a9bb0")
	e.ambient_light_energy = 0.72
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	# Filme/ajustes ficam só no desktop: no Compatibility de Android podem
	# estourar o branco e apagar completamente a cena 3D.
	if not low_memory_android:
		e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		e.tonemap_exposure = 1.04
		e.tonemap_white = 1.12
		e.adjustment_enabled = true
		e.adjustment_brightness = 1.025
		e.adjustment_contrast = 1.045
		e.adjustment_saturation = 1.10
	e.glow_enabled = not low_memory_android
	e.glow_intensity = 0.28
	e.glow_strength = 0.62
	e.glow_bloom = 0.08
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.glow_hdr_threshold = 1.35
	e.glow_hdr_scale = 1.35
	e.fog_enabled = not low_memory_android
	if e.fog_enabled:
		e.fog_light_color = Color("8c9b9b")
		e.fog_density = 0.009
		e.fog_sun_scatter = 0.18
	world_environment.environment = e
	add_child(world_environment)
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-42, -28, 0)
	sun_light.light_color = Color("ffe0b5")
	sun_light.light_energy = 1.12
	sun_light.shadow_enabled = not low_memory_android
	add_child(sun_light)

func _build_landscape() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	ground.mesh = plane
	ground.position.y = -0.12
	ground.material_override = _painter_mat(Color("34483a"), 2.2, 0.10, 1, Color("263a2e"))
	add_child(ground)
	var static_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(700, 1, 700)
	col.shape = shape
	col.position.y = -0.5
	static_body.add_child(col)
	add_child(static_body)
	# layered hills create a painterly silhouette while keeping draw calls modest
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var hill := _sphere(self, "DistantHill_%02d" % i, Vector3(cos(angle)*285, 5.5, sin(angle)*285), 13.0 + float(i%4)*2.0, Color("34433f"), 19.0 + float(i%4)*3.0)
		hill.scale = Vector3(1.5, 0.72, 1.0)
	# distant layered silhouettes and vegetation clusters frame the playable space
	for i in range(28):
		var side := -1.0 if i % 2 == 0 else 1.0
		var shrub := _sphere(self, "MossShrub", Vector3(side * randf_range(18.0, 38.0), 0.45, randf_range(-42.0, 42.0)), randf_range(0.8, 1.6), Color("3e5742"), 1.2)
		shrub.scale = Vector3(1.5, 0.8, 1.0)
	# path
	var path := _box(self, "OldTrail", Vector3(0, 0.015, 5), Vector3(8, 0.06, 500), Color("75634c"))
	path.material_override = _painter_mat(Color("75634c"), 5.0, 0.07, 2, Color("493f34"))
	path.rotation.y = -0.08
	# Low-cost rock clusters and painterly ground accents frame the playable trail.
	for i in range(22):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -34.0 + float(i) * 3.1
		var rock := _sphere(self, "TrailStone", Vector3(side * randf_range(7.0, 13.0), 0.28, z), randf_range(0.35, 0.8), Color("625f55"), 0.75)
		rock.scale = Vector3(1.35,0.7,0.9)
	# Vegetação de primeiro plano em MultiMesh: muito mais cheia sem criar
	# centenas de nós individuais nem sacrificar o desempenho no Android.
	var grass_mesh := SphereMesh.new()
	grass_mesh.radius = 0.34
	grass_mesh.height = 0.62
	grass_mesh.radial_segments = 7
	grass_mesh.rings = 4
	var grass_batch := MultiMesh.new()
	grass_batch.transform_format = MultiMesh.TRANSFORM_3D
	grass_batch.mesh = grass_mesh
	grass_batch.instance_count = 132
	for i in range(grass_batch.instance_count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * randf_range(6.5, 34.0)
		var z := randf_range(-54.0, 58.0)
		var scale := Vector3(randf_range(0.75, 1.8), randf_range(0.7, 1.5), randf_range(0.75, 1.45))
		var transform := Transform3D(Basis().scaled(scale), Vector3(x, 0.18, z))
		grass_batch.set_instance_transform(i, transform)
	var grass_field := MultiMeshInstance3D.new()
	grass_field.name = "PainterlyGrassField"
	grass_field.multimesh = grass_batch
	grass_field.material_override = _painter_mat(Color("526b46"), 3.2, 0.12, 1, Color("304b37"))
	add_child(grass_field)

	# Pequenas flores pálidas pontuam a borda da trilha e guiam o olhar do jogador.
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.12
	flower_mesh.height = 0.16
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 3
	var flower_batch := MultiMesh.new()
	flower_batch.transform_format = MultiMesh.TRANSFORM_3D
	flower_batch.mesh = flower_mesh
	flower_batch.instance_count = 38
	for i in range(flower_batch.instance_count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * randf_range(7.0, 25.0)
		var z := randf_range(-48.0, 52.0)
		var flower_scale := randf_range(0.7, 1.35)
		flower_batch.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * flower_scale), Vector3(x, 0.24, z)))
	var flowers := MultiMeshInstance3D.new()
	flowers.name = "MoonlitWildflowers"
	flowers.multimesh = flower_batch
	flowers.material_override = _mat(Color("b5aa83"))
	add_child(flowers)

func _build_open_world_expansion() -> void:
	# Expanded wilderness ring: gives the connected regions breathing room without
	# adding thousands of expensive individual meshes on mobile.
	var trail_specs := [
		[Vector3(0.0, 0.02, -170.0), Vector3(7.0, 0.05, 150.0), 0.0],
		[Vector3(125.0, 0.02, -110.0), Vector3(150.0, 0.05, 6.0), 0.12],
		[Vector3(-115.0, 0.02, -95.0), Vector3(135.0, 0.05, 6.0), -0.18],
		[Vector3(0.0, 0.02, 175.0), Vector3(7.0, 0.05, 130.0), 0.0]
	]
	for i in range(trail_specs.size()):
		var spec: Array = trail_specs[i]
		var branch := _box(self, "WildernessTrail_%02d" % i, spec[0], spec[1], Color("665a48"))
		branch.rotation.y = float(spec[2])
	# Four discoverable clearings at the edges of the current playable regions.
	var clearings := [Vector3(-145, 0, -145), Vector3(150, 0, -55), Vector3(-150, 0, 75), Vector3(135, 0, 165)]
	var clearing_colors := [Color("53664a"), Color("4d625e"), Color("665947"), Color("555d4b")]
	for i in range(clearings.size()):
		var clearing := _sphere(self, "WildernessClearing_%02d" % i, clearings[i], 1.0, clearing_colors[i], 0.12)
		clearing.scale = Vector3(18.0, 0.08, 15.0)
		for j in range(7):
			var angle := TAU * float(j) / 7.0
			var tree_pos: Vector3 = clearings[i] + Vector3(cos(angle) * 20.0, 0.0, sin(angle) * 17.0)
			_build_tree(tree_pos, randf_range(0.8, 1.25))
	# Distant mountain wall makes the larger map read as a continuous landmass.
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		var peak := _sphere(self, "OuterMountain_%02d" % i, Vector3(cos(angle) * 320.0, 18.0, sin(angle) * 320.0), 1.0, Color("303e3d"), 42.0 + float(i % 5) * 5.0)
		peak.scale = Vector3(1.8, 1.0, 1.25)


func _build_outer_regions() -> void:
	# Outer world expansion: five large, named biomes linked by broad dirt roads.
	# Geometry is deliberately low-cost and deterministic for Android devices.
	var routes := [
		[Vector3(0.0, 0.025, -205.0), Vector3(12.0, 0.05, 115.0), 0.0],
		[Vector3(-82.0, 0.025, -238.0), Vector3(150.0, 0.05, 7.0), -0.12],
		[Vector3(92.0, 0.025, -238.0), Vector3(150.0, 0.05, 7.0), 0.12],
		[Vector3(-155.0, 0.025, -125.0), Vector3(8.0, 0.05, 170.0), 0.0],
		[Vector3(155.0, 0.025, -125.0), Vector3(8.0, 0.05, 170.0), 0.0],
		[Vector3(0.0, 0.025, 205.0), Vector3(12.0, 0.05, 90.0), 0.0]
	]
	for i in range(routes.size()):
		var route: Array = routes[i]
		var road := _box(self, "OuterWorldRoad_%02d" % i, route[0], route[1], Color("665844"))
		road.rotation.y = float(route[2])
	# Ancient Forest — western woodland with a monumental ring of old trees.
	_build_biome_patch("AncientForest", Vector3(-158.0, 0.0, -104.0), Vector2(92.0, 104.0), Color("354d3c"))
	for i in range(19):
		var a := TAU * float(i) / 19.0
		var r := 25.0 + float(i % 4) * 5.0
		_build_tree(Vector3(-158.0 + cos(a) * r, 0.0, -104.0 + sin(a) * r), randf_range(1.1, 1.8))
	var ancient_stone := Node3D.new()
	ancient_stone.name = "AncientForestStandingStone"
	ancient_stone.position = Vector3(-158.0, 0.0, -104.0)
	add_child(ancient_stone)
	_box(ancient_stone, "StandingStone", Vector3(0.0, 3.0, 0.0), Vector3(3.0, 6.0, 1.5), Color("777b67"))
	_box(ancient_stone, "StoneCap", Vector3(0.0, 6.1, 0.0), Vector3(4.4, 0.7, 1.9), Color("8a896f"))
	_add_region_title("FLORESTA ANCESTRAL", Vector3(-158.0, 9.0, -104.0), Color("b5d09a"))
	# Frozen Mountain — icy shelves, blue crystal outcrops and a summit marker.
	_build_biome_patch("FrozenMountain", Vector3(-166.0, 0.0, -260.0), Vector2(104.0, 88.0), Color("697d80"))
	for i in range(13):
		var a := TAU * float(i) / 13.0
		var xz := Vector3(-166.0 + cos(a) * randf_range(22.0, 45.0), 0.0, -260.0 + sin(a) * randf_range(18.0, 38.0))
		var peak := _sphere(self, "FrozenMountainPeak", xz + Vector3(0.0, 7.0, 0.0), randf_range(5.0, 9.0), Color("71878a"), randf_range(18.0, 29.0))
		peak.scale = Vector3(1.25, 1.0, 1.1)
	for i in range(8):
		var crystal := _sphere(self, "FrostCrystal", Vector3(-190.0 + float(i) * 6.0, 1.8 + float(i % 3), -252.0 + randf_range(-8.0, 8.0)), 0.8, Color("9bc6c9"), 3.8)
		crystal.scale = Vector3(0.5, 1.5, 0.55)
	_add_region_title("MONTANHA GELADA", Vector3(-166.0, 15.0, -260.0), Color("c4e5e7"))
	# Red Gorge — broken canyon walls and a crimson fissure landmark.
	_build_biome_patch("RedGorge", Vector3(166.0, 0.0, -260.0), Vector2(108.0, 94.0), Color("62413c"))
	for i in range(17):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -300.0 + float(i) * 5.0
		var cliff := _box(self, "RedGorgeCliff", Vector3(166.0 + side * randf_range(24.0, 42.0), randf_range(4.0, 9.0), z), Vector3(randf_range(7.0, 13.0), randf_range(9.0, 18.0), randf_range(5.0, 11.0)), Color("765047"))
		cliff.rotation.z = randf_range(-0.12, 0.12)
	for i in range(6):
		var shard := _sphere(self, "GorgeCrimsonShard", Vector3(145.0 + float(i) * 8.0, 2.0, -260.0 + randf_range(-10.0, 10.0)), 0.75, Color("a83c43"), 4.5)
		shard.scale = Vector3(0.55, 1.7, 0.6)
	_add_region_title("DESFILADEIRO RUBRO", Vector3(166.0, 13.0, -260.0), Color("e4a29a"))
	# Forgotten Ruins — ruined plaza, fallen columns and a sealed gate.
	_build_biome_patch("ForgottenRuins", Vector3(164.0, 0.0, -65.0), Vector2(88.0, 82.0), Color("555750"))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var pos := Vector3(164.0 + cos(a) * 19.0, 0.0, -65.0 + sin(a) * 17.0)
		var column := _box(self, "ForgottenColumn", pos + Vector3(0.0, 2.1, 0.0), Vector3(1.5, 4.2, 1.5), Color("77766c"))
		column.rotation.z = randf_range(-0.15, 0.15)
	_box(self, "ForgottenGateLintel", Vector3(164.0, 5.0, -43.0), Vector3(14.0, 1.2, 2.0), Color("898579"))
	_add_region_title("RUÍNAS ANTIGAS", Vector3(164.0, 10.0, -65.0), Color("d0c8ae"))
	# Golden Plains — open southern grassland with scattered boulders and wind markers.
	_build_biome_patch("GoldenPlains", Vector3(0.0, 0.0, 246.0), Vector2(136.0, 82.0), Color("77704b"))
	for i in range(24):
		var x := randf_range(-62.0, 62.0)
		var z := randf_range(212.0, 278.0)
		var grass := _sphere(self, "GoldenGrassClump", Vector3(x, 0.22, z), randf_range(0.7, 1.4), Color("9b8b50"), 0.6)
		grass.scale = Vector3(1.8, 0.55, 1.0)
	for i in range(5):
		var marker := _box(self, "PlainsWaystone", Vector3(-38.0 + float(i) * 19.0, 1.3, 240.0 + sin(float(i)) * 8.0), Vector3(0.55, 2.6, 0.55), Color("8a8162"))
		marker.rotation.z = randf_range(-0.08, 0.08)
	_add_region_title("PLANÍCIE DOURADA", Vector3(0.0, 8.0, 246.0), Color("e4d39a"))
	# Heart Temple — the late-game destination on the far eastern ridge.
	_build_biome_patch("HeartTemplePlateau", Vector3(165.0, 0.0, -330.0), Vector2(76.0, 56.0), Color("51464a"))
	for x in [-9.0, 9.0]:
		_box(self, "HeartTemplePillar", Vector3(165.0 + x, 5.0, -332.0), Vector3(2.4, 10.0, 2.4), Color("77716e"))
	_box(self, "HeartTempleRoof", Vector3(165.0, 10.5, -332.0), Vector3(25.0, 2.0, 8.0), Color("494348"))
	var heart := _sphere(self, "CrimsonHeartBeacon", Vector3(165.0, 7.0, -327.0), 1.5, Color("b33e50"), 2.5)
	heart.material_override = _painter_mat(Color("b33e50"), 8.0, 0.24)
	_add_region_title("TEMPLO DO CORAÇÃO", Vector3(165.0, 16.0, -330.0), Color("e7a1aa"))
	# Cloud Summit — a remote highland shrine reached by the northern road.
	_build_biome_patch("CloudSummit", Vector3(0.0, 0.0, -325.0), Vector2(86.0, 54.0), Color("59666a"))
	for i in range(7):
		var rock := _sphere(self, "CloudSummitBoulder", Vector3(-28.0 + float(i) * 9.0, 2.2, -325.0 + randf_range(-12.0, 12.0)), randf_range(2.0, 3.5), Color("778084"), randf_range(3.0, 5.0))
		rock.scale = Vector3(1.4, 1.0, 1.2)
	_box(self, "CloudSummitAltar", Vector3(0.0, 1.0, -325.0), Vector3(5.0, 2.0, 4.0), Color("8d9188"))
	_add_region_title("CUME DAS NUVENS", Vector3(0.0, 8.0, -325.0), Color("d3dcde"))


func _build_world_civilization() -> void:
	# Three settlements, a guild hub, a mountain cave, a buried dungeon and a ruined royal keep.
	# Every structure uses low-cost meshes and keeps the established painterly palette.
	_build_settlement("VilaDoCarvalho", Vector3(-112.0, 0.0, 92.0), "VILA DO CARVALHO", 7, Color("6b5948"), Color("8c765a"))
	_build_settlement("CidadeDePedra", Vector3(174.0, 0.0, 88.0), "CIDADE DE PEDRA", 11, Color("62645f"), Color("827f72"))
	# Nova vila independente: arquitetura de madeira, canal, roda d'água e mercado.
	_build_mill_village()

	# Dirt roads connect the new civil hubs to the original trail and outer regions.
	for road_spec in [
		[Vector3(-42.0, 0.025, 42.0), Vector3(7.0, 0.05, 74.0), -0.22],
		[Vector3(-75.0, 0.025, 76.0), Vector3(85.0, 0.05, 7.0), -0.08],
		[Vector3(70.0, 0.025, 82.0), Vector3(120.0, 0.05, 7.0), 0.02],
		[Vector3(205.0, 0.025, 45.0), Vector3(7.0, 0.05, 90.0), 0.0]
	]:
		var civil_road := _box(self, "CivilizationRoad", road_spec[0], road_spec[1], Color("6a5b49"))
		civil_road.rotation.y = float(road_spec[2])
	_build_guild_hall(Vector3(-34.0, 0.0, 66.0))
	_build_cave_complex()
	_build_royal_castle()
	_build_ancient_dungeon()
	_build_guild_relics()


func _build_imported_medieval_hamlet() -> void:
	# Modelos convertidos do Drive: integração aditiva, preservando as vilas originais.
	# O LOD0 ausente é fornecido como fallback seguro a partir do LOD1, preservando a silhueta da casa.
	var hamlet := Node3D.new()
	hamlet.name = "BairroDosArtesaosImportado"
	hamlet.position = Vector3(-300.0, 0.0, 150.0)
	add_child(hamlet)

	var road := _box(self, "ArtisanQuarterRoad", Vector3(-270.0, 0.035, 132.0), Vector3(68.0, 0.07, 4.2), Color("6a5947"))
	road.rotation.y = -0.55

	var placements := [
		{"fragment": "p3d_medieval_enterable_bld_13", "position": Vector3(-15.0, 0.0, -8.0), "scale": 0.82},
		{"fragment": "house_1exportversion", "position": Vector3(12.0, 0.0, -10.0), "scale": 0.82},
		{"fragment": "medhouse_", "position": Vector3(-3.0, 0.0, 10.0), "scale": 0.82},
		{"fragment": "lod0_long_house", "position": Vector3(19.0, 0.0, 10.0), "scale": 0.72},
		{"fragment": "lod1_long_house", "position": Vector3(31.0, 0.0, -8.0), "scale": 0.62},
		{"fragment": "lod0_fantasy_house", "position": Vector3(-34.0, 0.0, -10.0), "scale": 0.66},
		{"fragment": "house_3x2x1", "position": Vector3(35.0, 0.0, 3.0), "scale": 0.62},
		{"fragment": "big_watchtower", "position": Vector3(-40.0, 0.0, 18.0), "scale": 0.72},
		{"fragment": "log_watchtower_", "position": Vector3(41.0, 0.0, -19.0), "scale": 0.68},
		{"fragment": "medieval_platform", "position": Vector3(0.0, 0.0, -28.0), "scale": 0.72},
		# Modelos restantes: versões leves criam uma silhueta de vila ao fundo.
		{"fragment": "003_obj", "position": Vector3(-53.0, 0.0, -12.0), "scale": 0.46},
		{"fragment": "lod1_fantasy_house", "position": Vector3(-51.0, 0.0, -31.0), "scale": 0.54},
		{"fragment": "lod2_fantasy_house", "position": Vector3(49.0, 0.0, -31.0), "scale": 0.58},
		{"fragment": "big_watchtower_lod1", "position": Vector3(-48.0, 0.0, 31.0), "scale": 0.56},
		{"fragment": "lowpoly_log_watchtower", "position": Vector3(48.0, 0.0, 29.0), "scale": 0.58},
		{"fragment": "scari_rotund", "position": Vector3(0.0, 0.0, -40.0), "scale": 0.72}
	]
	var placed := 0
	var collision_shapes_added := 0
	for item in placements:
		var instance := EXTERNAL_ASSET_LOADER.instantiate_by_name(
			hamlet, "user_submitted", str(item.fragment), item.position, Vector3.ONE * float(item.scale)
		)
		if instance != null:
			instance.rotation.y = -0.18 if placed % 2 == 0 else 0.22
			_apply_dream_biome_tint(instance)
			collision_shapes_added += _add_imported_model_collisions(instance)
			placed += 1
			await get_tree().process_frame

	# Água fria e ponte de madeira dão uma entrada visual ao bairro.
	var stream_mesh := PlaneMesh.new()
	stream_mesh.size = Vector2(13.0, 5.0)
	var stream := MeshInstance3D.new()
	stream.name = "ArtisanQuarterStream"
	stream.mesh = stream_mesh
	stream.position = Vector3(1.0, 0.035, 25.0)
	var stream_material := _mat(Color("416e70"), 0.22)
	stream_material.metallic = 0.12
	stream_material.emission_enabled = true
	stream_material.emission = Color("244b50")
	stream_material.emission_energy_multiplier = 0.16
	stream.material_override = stream_material
	hamlet.add_child(stream)

	var bridge := EXTERNAL_ASSET_LOADER.instantiate_by_name(
		hamlet, "user_submitted", "medieval_wood_bridge", Vector3(1.0, 0.08, 25.0), Vector3.ONE * 0.82
	)
	if bridge != null:
		bridge.rotation.y = PI * 0.5
		_apply_dream_biome_tint(bridge)
		collision_shapes_added += _add_imported_model_collisions(bridge)
		placed += 1

	_build_chestnut_grove(hamlet)
	_add_region_title("BAIRRO DOS ARTESÃOS", hamlet.position + Vector3(0.0, 12.0, 0.0), Color("d9bd91"))
	print("IMPORTED_STATIC_COLLIDERS: ", collision_shapes_added)
	print("USER_SUBMITTED_MEDIEVAL_MODELS_LOADED: ", placed, "/17")



func _build_drive_weapon_gallery() -> void:
	# Cena de armas fornecida pelo usuário: uma galeria estática e leve perto da vila inicial.
	var model_path := "res://assets/external_packs/google_drive_weapons/PP_FreeFantasyRPGWeapons_v2.0_ListScene.fbx"
	if not ResourceLoader.exists(model_path):
		print("GOOGLE_DRIVE_WEAPON_GALLERY_DEFERRED: source asset unavailable")
		return
	var gallery := EXTERNAL_ASSET_LOADER.instantiate_model(self, model_path, Vector3.ZERO, Vector3.ONE)
	if gallery == null:
		push_warning("O FBX de armas do Google Drive não pôde ser importado pelo Godot 4.3.")
		return
	gallery.name = "GaleriaDeArmasDoGoogleDrive"
	var mesh_nodes := gallery.find_children("*", "MeshInstance3D", true, false)
	if gallery is MeshInstance3D:
		mesh_nodes.push_front(gallery)
	var combined_bounds := AABB()
	var has_bounds := false
	var root_inverse := gallery.global_transform.affine_inverse()
	for mesh_node in mesh_nodes:
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative_transform := root_inverse * mesh_instance.global_transform
		var mesh_bounds := _transform_aabb(mesh_instance.mesh.get_aabb(), relative_transform)
		if mesh_bounds.size.length_squared() <= 0.0001:
			continue
		combined_bounds = mesh_bounds if not has_bounds else combined_bounds.merge(mesh_bounds)
		has_bounds = true
	if not has_bounds:
		gallery.queue_free()
		push_warning("O FBX de armas não contém malhas renderizáveis.")
		return
	var horizontal_extent := maxf(combined_bounds.size.x, combined_bounds.size.z)
	var scale_factor := minf(8.0 / maxf(horizontal_extent, 0.1), 3.2 / maxf(combined_bounds.size.y, 0.1))
	gallery.scale = Vector3.ONE * scale_factor
	gallery.position = Vector3(-12.0, 0.0, 6.0) - Vector3(
		combined_bounds.position.x + combined_bounds.size.x * 0.5,
		combined_bounds.position.y,
		combined_bounds.position.z + combined_bounds.size.z * 0.5
	) * scale_factor
	var plinth := _box(self, "GaleriaArmasBase", Vector3(-12.0, 0.12, 6.0), Vector3(9.0, 0.24, 7.0), Color("4d4941"))
	plinth.material_override = _material_for_surface("dark carved stone", Color("4d4941"))
	var title := Label3D.new()
	title.name = "GaleriaArmasTitulo"
	title.text = "ARSENAL DOS VIAJANTES"
	title.position = Vector3(-12.0, 3.8, 6.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size = 42
	title.modulate = Color("dfc18f")
	add_child(title)
	print("GOOGLE_DRIVE_WEAPON_GALLERY_LOADED: meshes=", mesh_nodes.size(), " scale=", scale_factor)



func _add_imported_model_collisions(root: Node) -> int:
	# Mantém todas as malhas visuais, mas usa uma colisão simples por construção.
	# Trimesh por submalha multiplicava memória e custo físico no Android.
	var model_root := root as Node3D
	if model_root == null:
		return 0
	if not model_root.find_children("*", "CollisionShape3D", true, false).is_empty():
		return 0
	var mesh_nodes := model_root.find_children("*", "MeshInstance3D", true, false)
	if model_root is MeshInstance3D:
		mesh_nodes.push_front(model_root)
	var combined_bounds := AABB()
	var has_bounds := false
	var root_inverse := model_root.global_transform.affine_inverse()
	for mesh_node in mesh_nodes:
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative_transform := root_inverse * mesh_instance.global_transform
		var mesh_bounds := _transform_aabb(mesh_instance.mesh.get_aabb(), relative_transform)
		if mesh_bounds.size.length_squared() <= 0.0001:
			continue
		combined_bounds = mesh_bounds if not has_bounds else combined_bounds.merge(mesh_bounds)
		has_bounds = true
	if not has_bounds:
		return 0
	var box := BoxShape3D.new()
	box.size = Vector3(
		maxf(combined_bounds.size.x, 0.25),
		maxf(combined_bounds.size.y, 0.25),
		maxf(combined_bounds.size.z, 0.25)
	)
	var body := StaticBody3D.new()
	body.name = "ImportedStaticCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = combined_bounds.position + combined_bounds.size * 0.5
	var collision := CollisionShape3D.new()
	collision.name = "ImportedBoundsShape"
	collision.shape = box
	body.add_child(collision)
	model_root.add_child(body)
	return 1


func _transform_aabb(bounds: AABB, transform: Transform3D) -> AABB:
	# Godot 4.3 não oferece AABB.transformed(); transforma os oito cantos e
	# reconstrói os limites no espaço local da raiz do modelo.
	var first_corner := transform * bounds.position
	var transformed_bounds := AABB(first_corner, Vector3.ZERO)
	for x in range(2):
		for y in range(2):
			for z in range(2):
				var corner := bounds.position + Vector3(
					bounds.size.x * float(x),
					bounds.size.y * float(y),
					bounds.size.z * float(z)
				)
				transformed_bounds = transformed_bounds.expand(transform * corner)
	return transformed_bounds


func _build_chestnut_grove(parent: Node3D) -> void:
	# As imagens recebidas são opacas (sem recorte alpha real). Em vez de exibir
	# retângulos no cenário, criamos castanheiras low-poly com a paleta do bioma.
	var spots := [
		Vector3(-27.0, 0.0, 24.0), Vector3(-20.0, 0.0, 32.0),
		Vector3(-8.0, 0.0, 35.0), Vector3(10.0, 0.0, 34.0),
		Vector3(25.0, 0.0, 29.0), Vector3(34.0, 0.0, 17.0),
		Vector3(-34.0, 0.0, 9.0), Vector3(-29.0, 0.0, -2.0),
		Vector3(31.0, 0.0, -20.0)
	]
	var grove := Node3D.new()
	grove.name = "BosqueDeCastanheiras"
	parent.add_child(grove)
	var leaf_palette := [
		Color("496d58"), Color("5c785a"), Color("74815e")
	]
	for index in range(spots.size()):
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261125 + index
		var tree := Node3D.new()
		tree.name = "CastanheiraLowPoly_%02d" % index
		tree.position = spots[index]
		tree.scale = Vector3.ONE * rng.randf_range(0.88, 1.12)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		grove.add_child(tree)

		var trunk := MeshInstance3D.new()
		trunk.name = "Tronco"
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.16
		trunk_mesh.bottom_radius = 0.27
		trunk_mesh.height = 3.3
		trunk_mesh.radial_segments = 7
		trunk.mesh = trunk_mesh
		trunk.position = Vector3(0.0, 1.65, 0.0)
		trunk.material_override = _mat(Color("76513a"), 0.94)
		tree.add_child(trunk)

		for crown_index in range(3):
			var crown := MeshInstance3D.new()
			crown.name = "Copa_%02d" % crown_index
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 1.55 if crown_index == 0 else 1.28
			crown_mesh.height = 2.35 if crown_index == 0 else 1.95
			crown_mesh.radial_segments = 8
			crown_mesh.rings = 4
			crown.mesh = crown_mesh
			var side := -1.0 if crown_index == 1 else 1.0
			crown.position = Vector3(0.0, 4.0, 0.0) if crown_index == 0 else Vector3(side * 0.82, 3.75, 0.0)
			crown.material_override = _mat(leaf_palette[(index + crown_index) % leaf_palette.size()], 0.96)
			tree.add_child(crown)
	print("CHESTNUT_TREES_PLACED: ", spots.size())


func _apply_dream_biome_tint(root: Node) -> void:
	# Filtro leve de pigmento frio-esmeralda/lavanda: mantém mapas albedo e detalhes originais.
	if root == null:
		return
	var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
	for mesh_node in mesh_nodes:
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.get_active_material(surface_index)
			if source_material == null:
				continue
			var material_key := source_material.get_instance_id()
			var tuned_material := _dream_tint_material_cache.get(material_key) as StandardMaterial3D
			if tuned_material == null:
				tuned_material = source_material.duplicate(true) as StandardMaterial3D
				if tuned_material == null:
					continue
				# Pigmento esmeralda frio e acabamento mais mate, sem apagar a textura original.
				tuned_material.albedo_color = tuned_material.albedo_color * Color(0.93, 0.98, 0.96, 1.0)
				tuned_material.roughness = clampf(tuned_material.roughness + 0.055, 0.0, 1.0)
				_dream_tint_material_cache[material_key] = tuned_material
			mesh_instance.set_surface_override_material(surface_index, tuned_material)


func _build_mill_village() -> void:
	var village_road := _box(self, "RoadToMillVillage", Vector3(-176.0, 0.035, 103.0), Vector3(132.0, 0.07, 5.0), Color("665844"))
	village_road.rotation.y = -0.07
	var center := Vector3(-238.0, 0.0, 112.0)
	var village := Node3D.new()
	village.name = "VilaDoMoinho"
	village.position = center
	add_child(village)

	# Praça de madeira e pedra, com canal raso atravessando a vila.
	var plaza := _box(village, "MillVillagePlaza", Vector3(0.0, 0.06, 0.0), Vector3(30.0, 0.16, 25.0), Color("786b55"))
	plaza.material_override = _painter_mat(Color("786b55"), 3.0, 0.12, 0, Color("51483b"))
	var canal := _box(village, "MillVillageCanal", Vector3(0.0, 0.12, -13.0), Vector3(34.0, 0.12, 3.2), Color("426b70"))
	var water_material := _mat(Color("426b70"), 0.2)
	water_material.metallic = 0.18
	water_material.emission_enabled = true
	water_material.emission = Color("244d55")
	water_material.emission_energy_multiplier = 0.18
	canal.material_override = water_material
	if mill_wheel_repaired:
		water_material.emission_energy_multiplier = 0.42

	# Casas assimétricas de madeira e pedra, diferentes das duas cidades existentes.
	var house_positions := [
		Vector3(-12.0, 0.0, 7.0), Vector3(-3.0, 0.0, 10.0),
		Vector3(10.0, 0.0, 7.0), Vector3(14.0, 0.0, -5.0),
		Vector3(-12.0, 0.0, -4.0), Vector3(3.0, 0.0, 2.0)
	]
	for i in range(house_positions.size()):
		var house := Node3D.new()
		house.name = "MillHouse_%02d" % i
		house.position = house_positions[i]
		village.add_child(house)
		var width := 4.2 + float(i % 3) * 0.45
		var depth := 4.0 + float(i % 2) * 0.55
		var wall_color := Color("75624b") if i % 2 == 0 else Color("625b4c")
		_box(house, "StoneFoundation", Vector3(0.0, 0.35, 0.0), Vector3(width + 0.35, 0.7, depth + 0.35), Color("575950"))
		# Abertura central real: o jogador pode atravessar a fachada e explorar
		# o interior das casas da vila sem carregar outra cena.
		_box(house, "MillInteriorFloor", Vector3(0.0, 0.12, 0.0), Vector3(width - 0.3, 0.24, depth - 0.3), wall_color.darkened(0.22))
		var wall_thickness := 0.28
		var side_wall_size := Vector3(wall_thickness, 3.2, depth)
		for side in [-1.0, 1.0]:
			var side_pos := Vector3(side * (width - wall_thickness) * 0.5, 1.75, 0.0)
			_box(house, "MillInteriorSideWall", side_pos, side_wall_size, wall_color)
			_add_box_collision(house, "MillInteriorSideWallCollision", side_pos, side_wall_size)
		var rear_pos := Vector3(0.0, 1.75, -depth * 0.5)
		var rear_size := Vector3(width, 3.2, wall_thickness)
		_box(house, "MillInteriorRearWall", rear_pos, rear_size, wall_color)
		_add_box_collision(house, "MillInteriorRearWallCollision", rear_pos, rear_size)
		var doorway_width := 1.2
		var segment_width := (width - doorway_width) * 0.5
		for side in [-1.0, 1.0]:
			var segment_pos := Vector3(side * (doorway_width * 0.5 + segment_width * 0.5), 1.75, depth * 0.5)
			var segment_size := Vector3(segment_width, 3.2, wall_thickness)
			_box(house, "MillInteriorFrontWall", segment_pos, segment_size, wall_color)
			_add_box_collision(house, "MillInteriorFrontWallCollision", segment_pos, segment_size)
		var lintel_pos := Vector3(0.0, 2.92, depth * 0.5)
		var lintel_size := Vector3(doorway_width, 0.56, wall_thickness)
		_box(house, "MillDoorwayLintel", lintel_pos, lintel_size, wall_color.darkened(0.12))
		_add_box_collision(house, "MillDoorwayLintelCollision", lintel_pos, lintel_size)
		for side in [-1.0, 1.0]:
			_box(house, "MillTimberDoorFrame", Vector3(side * doorway_width * 0.5, 1.46, depth * 0.5 + 0.04), Vector3(0.16, 2.92, 0.22), Color("49372b"))
		var bed_pos := Vector3(-width * 0.22, 0.42, -depth * 0.2)
		_box(house, "MillInteriorBed", bed_pos, Vector3(1.35, 0.62, 1.45), Color("80684f"))
		_add_box_collision(house, "MillInteriorBedCollision", bed_pos, Vector3(1.35, 0.72, 1.45))
		var table_pos := Vector3(width * 0.2, 0.48, -depth * 0.12)
		_box(house, "MillInteriorTable", table_pos, Vector3(0.95, 0.85, 0.78), Color("654a35"))
		_add_box_collision(house, "MillInteriorTableCollision", table_pos, Vector3(0.95, 0.9, 0.78))
		_box(house, "MillInteriorChest", Vector3(width * 0.2, 0.38, -depth * 0.39), Vector3(0.78, 0.72, 0.58), Color("765438"))
		var interior_light := OmniLight3D.new()
		interior_light.name = "MillInteriorWarmLight"
		interior_light.position = Vector3(0.0, 2.5, -0.2)
		interior_light.light_color = Color("e6b879")
		interior_light.light_energy = 0.38
		interior_light.omni_range = 4.8
		house.add_child(interior_light)
		var roof := _box(house, "SteepRoof", Vector3(0.0, 3.75, 0.0), Vector3(width + 1.0, 0.55, depth + 1.0), Color("704b3e") if i % 2 == 0 else Color("665747"))
		roof.rotation.z = 0.08 if i % 2 == 0 else -0.08
		_box(house, "RoofRidge", Vector3(0.0, 4.08, 0.0), Vector3(width + 1.1, 0.25, 0.48), Color("493a32"))
		for side in [-1.0, 1.0]:
			_box(house, "TimberPost", Vector3(side * width * 0.43, 1.95, depth * 0.52), Vector3(0.18, 3.25, 0.18), Color("49372b"))
		if i % 2 == 0:
			_box(house, "Window", Vector3(width * 0.27, 2.25, depth * 0.515), Vector3(0.78, 0.82, 0.12), Color("d3ad70"))

	# Moinho: roda vertical, pás e edifício de moagem junto ao canal.
	var mill := Node3D.new()
	mill.name = "WaterMill"
	mill.position = Vector3(0.0, 0.0, -18.0)
	village.add_child(mill)
	# Roda, pás e eixo compartilham o mesmo pivô para girarem como uma peça só.
	var wheel_assembly := Node3D.new()
	wheel_assembly.name = "WaterWheelAssembly"
	mill.add_child(wheel_assembly)
	_box(mill, "MillBuilding", Vector3(0.0, 2.1, -2.8), Vector3(8.0, 4.2, 6.0), Color("695844"))
	_box(mill, "MillBuildingRoof", Vector3(0.0, 4.45, -2.8), Vector3(9.0, 0.5, 7.0), Color("594238"))
	var wheel := MeshInstance3D.new()
	wheel.name = "WaterWheel"
	var wheel_mesh := TorusMesh.new()
	wheel_mesh.inner_radius = 1.45
	wheel_mesh.outer_radius = 1.72
	wheel_mesh.rings = 12
	wheel_mesh.ring_segments = 10
	wheel.mesh = wheel_mesh
	wheel.position = Vector3(0.0, 2.0, 0.35)
	wheel.rotation.x = PI * 0.5
	wheel.material_override = _mat(Color("79563a"))
	wheel_assembly.add_child(wheel)
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var paddle := _box(wheel_assembly, "WaterWheelPaddle_%02d" % i, Vector3(cos(angle) * 1.56, 2.0 + sin(angle) * 1.56, 0.35), Vector3(0.22, 0.82, 0.16), Color("8a6543"))
		paddle.rotation.z = -angle
	var axle := MeshInstance3D.new()
	var axle_mesh := CylinderMesh.new()
	axle_mesh.top_radius = 0.16
	axle_mesh.bottom_radius = 0.16
	axle_mesh.height = 1.2
	axle.mesh = axle_mesh
	axle.position = Vector3(0.0, 2.0, 0.35)
	axle.rotation.x = PI * 0.5
	axle.material_override = _mat(Color("49372b"))
	wheel_assembly.add_child(axle)

	# Ponte, barracas e iluminação dão identidade própria ao povoado.
	var bridge := _box(village, "CanalBridge", Vector3(0.0, 0.55, -13.0), Vector3(5.5, 0.28, 4.2), Color("806044"))
	for side in [-1.0, 1.0]:
		_box(village, "BridgeRail", Vector3(side * 2.45, 1.05, -13.0), Vector3(0.18, 0.9, 4.0), Color("4b392d"))
	var market := Node3D.new()
	market.name = "MillVillageMarket"
	market.position = Vector3(8.0, 0.0, 14.0)
	village.add_child(market)
	_box(market, "MarketCounter", Vector3(0.0, 0.8, 0.0), Vector3(4.8, 1.6, 2.0), Color("654a35"))
	_box(market, "MarketCanopy", Vector3(0.0, 2.0, 0.0), Vector3(5.5, 0.22, 3.0), Color("9a6248"))
	for x in [-2.2, 2.2]:
		_box(market, "MarketPost", Vector3(x, 1.5, 0.0), Vector3(0.16, 3.0, 0.16), Color("49372b"))
	for i in range(4):
		var lamp_position := Vector3(-12.0 + float(i) * 8.0, 2.2, 15.0)
		_box(village, "LanternPost", lamp_position, Vector3(0.16, 3.2, 0.16), Color("44372d"))
		var lantern := _sphere(village, "LanternGlow", lamp_position + Vector3(0.0, 1.25, 0.0), 0.24, Color("e4b16b"), 0.38)
		lantern.material_override = _painter_mat(Color("e4b16b"), 7.0, 0.1)
	# Três engrenagens antigas estão espalhadas pela praça; recolhê-las permite reparar a roda d'água.
	var gear_positions := [Vector3(-10.0, 0.0, -8.0), Vector3(11.0, 0.0, -8.0), Vector3(-2.0, 0.0, 17.0)]
	for i in range(gear_positions.size()):
		var gear := Node3D.new()
		gear.name = "MillGear_%d" % i
		gear.position = gear_positions[i]
		gear.set_meta("collected", mill_gear_ids.has(i))
		gear.visible = not mill_gear_ids.has(i)
		village.add_child(gear)
		var gear_mesh := TorusMesh.new()
		gear_mesh.inner_radius = 0.28
		gear_mesh.outer_radius = 0.43
		gear_mesh.rings = 20
		gear_mesh.ring_segments = 8
		var gear_visual := MeshInstance3D.new()
		gear_visual.name = "GearVisual"
		gear_visual.mesh = gear_mesh
		gear_visual.rotation.x = PI * 0.5
		gear_visual.material_override = _painter_mat(Color("c09a62"), 7.0, 0.16)
		gear.add_child(gear_visual)
		var gear_core := _sphere(gear, "GearCore", Vector3.ZERO, 0.13, Color("66503b"), 0.2)
		gear_core.material_override = _painter_mat(Color("66503b"), 6.0, 0.12)
	var wheel_lever := Node3D.new()
	wheel_lever.name = "MillWheelLever"
	wheel_lever.position = Vector3(5.0, 0.0, -18.0)
	village.add_child(wheel_lever)
	_box(wheel_lever, "LeverBase", Vector3(0.0, 0.18, 0.0), Vector3(0.8, 0.36, 0.8), Color("5a5144"))
	var lever_arm := _box(wheel_lever, "LeverArm", Vector3(0.0, 0.95, 0.0), Vector3(0.16, 1.55, 0.18), Color("b18a58"))
	lever_arm.rotation.z = -0.28 if mill_wheel_repaired else 0.28
	_add_region_title("VILA DO MOINHO", center + Vector3(0.0, 10.0, 0.0), Color("e8c99a"))


func _build_settlement(settlement_name: String, center: Vector3, title_text: String, house_count: int, wall_color: Color, roof_color: Color) -> void:
	var root := Node3D.new()
	root.name = settlement_name
	root.position = center
	add_child(root)
	var plaza := _box(root, "CentralPlaza", Vector3(0.0, 0.025, 0.0), Vector3(34.0, 0.08, 28.0), Color("766b59"))
	plaza.material_override = _painter_mat(Color("766b59"), 3.0, 0.1, 0, Color("514b41"))
	# A small well gives the plaza a readable focal point.
	_box(root, "VillageWellBase", Vector3(0.0, 0.55, 0.0), Vector3(3.0, 1.1, 2.6), Color("686b64"))
	_box(root, "VillageWellRim", Vector3(0.0, 1.18, 0.0), Vector3(3.5, 0.22, 3.0), Color("99917d"))
	for i in range(house_count):
		var angle := TAU * float(i) / float(house_count)
		var radius := 17.0 if i % 2 == 0 else 23.0
		var house_pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var house := Node3D.new()
		house.name = "House_%02d" % i
		house.position = house_pos
		root.add_child(house)
		var w := 4.2 + float(i % 3) * 0.55
		var d := 4.0 + float(i % 2) * 0.6
		# Casas principais são realmente exploráveis: paredes separadas deixam uma
		# abertura de porta contínua, em vez de uma caixa sólida bloqueando a entrada.
		_box(house, "InteriorStoneFloor", Vector3(0.0, 0.12, 0.0), Vector3(w - 0.3, 0.24, d - 0.3), wall_color.darkened(0.22))
		var wall_thickness := 0.28
		var side_wall_size := Vector3(wall_thickness, 3.4, d)
		for side in [-1.0, 1.0]:
			var side_wall_pos := Vector3(side * (w - wall_thickness) * 0.5, 1.7, 0.0)
			_box(house, "InteriorSideWall", side_wall_pos, side_wall_size, wall_color)
			_add_box_collision(house, "InteriorSideWallCollision", side_wall_pos, side_wall_size)
		var rear_wall_pos := Vector3(0.0, 1.7, -d * 0.5)
		var rear_wall_size := Vector3(w, 3.4, wall_thickness)
		_box(house, "InteriorRearWall", rear_wall_pos, rear_wall_size, wall_color)
		_add_box_collision(house, "InteriorRearWallCollision", rear_wall_pos, rear_wall_size)
		var doorway_width := 1.25
		var front_segment_width := (w - doorway_width) * 0.5
		for side in [-1.0, 1.0]:
			var front_segment_pos := Vector3(side * (doorway_width * 0.5 + front_segment_width * 0.5), 1.7, d * 0.5)
			var front_segment_size := Vector3(front_segment_width, 3.4, wall_thickness)
			_box(house, "InteriorFrontWall", front_segment_pos, front_segment_size, wall_color)
			_add_box_collision(house, "InteriorFrontWallCollision", front_segment_pos, front_segment_size)
		var doorway_lintel_pos := Vector3(0.0, 3.08, d * 0.5)
		var doorway_lintel_size := Vector3(doorway_width, 0.64, wall_thickness)
		_box(house, "DoorwayLintel", doorway_lintel_pos, doorway_lintel_size, wall_color.darkened(0.12))
		_add_box_collision(house, "DoorwayLintelCollision", doorway_lintel_pos, doorway_lintel_size)
		for side in [-1.0, 1.0]:
			_box(house, "TimberDoorFrame", Vector3(side * doorway_width * 0.5, 1.48, d * 0.5 + 0.04), Vector3(0.16, 2.96, 0.22), Color("49382e"))
		# Mobiliário simples, com colisões próprias, dá função ao interior sem
		# acrescentar outra cena pesada ou alterar o estilo painterly do povoado.
		var bed_pos := Vector3(-w * 0.22, 0.43, -d * 0.22)
		_box(house, "InteriorBedFrame", bed_pos, Vector3(1.45, 0.38, 1.55), Color("49382e"))
		_box(house, "InteriorBedCover", bed_pos + Vector3(0.0, 0.24, 0.0), Vector3(1.34, 0.16, 1.42), Color("8a715c"))
		_add_box_collision(house, "InteriorBedCollision", bed_pos, Vector3(1.45, 0.75, 1.55))
		var table_pos := Vector3(w * 0.2, 0.48, -d * 0.12)
		_box(house, "InteriorTable", table_pos, Vector3(1.0, 0.85, 0.82), Color("654a35"))
		_add_box_collision(house, "InteriorTableCollision", table_pos, Vector3(1.0, 0.9, 0.82))
		_box(house, "InteriorChest", Vector3(w * 0.2, 0.38, -d * 0.39), Vector3(0.82, 0.72, 0.62), Color("765438"))
		var interior_light := OmniLight3D.new()
		interior_light.name = "InteriorWarmLight"
		interior_light.position = Vector3(0.0, 2.65, -0.25)
		interior_light.light_color = Color("e6b879")
		interior_light.light_energy = 0.42
		interior_light.omni_range = 5.0
		house.add_child(interior_light)
		_box(house, "RoofFront", Vector3(0.0, 3.65, 0.0), Vector3(w + 1.0, 0.45, d + 1.0), roof_color).rotation.z = 0.06 if i % 2 == 0 else -0.06
		_box(house, "RoofRidge", Vector3(0.0, 4.0, 0.0), Vector3(w + 1.2, 0.28, 0.55), roof_color.darkened(0.18))
		for side in [-1.0, 1.0]:
			_box(house, "TimberBeam", Vector3(side * (w * 0.42), 1.7, d * 0.53), Vector3(0.18, 3.5, 0.18), Color("4a392e"))
		if i % 3 == 0:
			var chimney := _box(house, "Chimney", Vector3(w * 0.28, 4.0, -d * 0.18), Vector3(0.7, 1.5, 0.75), Color("62564b"))
			chimney.rotation.z = -0.08
	for i in range(5):
		var lamp_pos := Vector3(-13.0 + float(i) * 6.5, 1.7, 11.0)
		_box(root, "PlazaLanternPost", lamp_pos, Vector3(0.18, 3.4, 0.18), Color("44372e"))
		_sphere(root, "PlazaLantern", lamp_pos + Vector3(0.0, 1.45, 0.0), 0.28, Color("e6b36c"), 0.42)
	_add_region_title(title_text, center + Vector3(0.0, 11.0, 0.0), Color("e1d2b4"))

func _build_guild_hall(center: Vector3) -> void:
	var guild := Node3D.new()
	guild.name = "GuildaDosVigias"
	guild.position = center
	add_child(guild)
	_box(guild, "GuildStoneHall", Vector3(0.0, 3.0, 0.0), Vector3(18.0, 6.0, 13.0), Color("565b58"))
	_box(guild, "GuildRoof", Vector3(0.0, 6.5, 0.0), Vector3(20.0, 1.0, 15.0), Color("51433b"))
	for x in [-6.0, 6.0]:
		_box(guild, "GuildFrontPillar", Vector3(x, 3.0, 6.7), Vector3(1.2, 6.0, 1.2), Color("898477"))
	_box(guild, "GuildCrestShield", Vector3(0.0, 5.0, 7.0), Vector3(3.4, 3.4, 0.5), Color("9a7650"))
	var board := Node3D.new()
	board.name = "GuildContractBoard"
	board.position = Vector3(0.0, 0.0, 10.0)
	board.set_meta("interact_name", "Quadro da Guilda")
	guild.add_child(board)
	_box(board, "BoardLegs", Vector3(0.0, 1.25, 0.0), Vector3(2.6, 2.5, 0.28), Color("4a382d"))
	_box(board, "BoardFace", Vector3(0.0, 2.35, 0.2), Vector3(3.2, 1.7, 0.2), Color("b49a70"))
	for i in range(3):
		_box(board, "ContractPaper_%d" % i, Vector3(-0.85 + float(i) * 0.85, 2.35, 0.34), Vector3(0.55, 0.95, 0.06), Color("e0d2ad"))
	_add_region_title("GUILDA DOS VIGIAS", center + Vector3(0.0, 10.0, 0.0), Color("e8c88f"))

func _build_cave_complex() -> void:
	var cave := Node3D.new()
	cave.name = "CavernaDoEco"
	cave.position = Vector3(-220.0, 0.0, -255.0)
	add_child(cave)
	# Dark mountain mouth, jagged stone ribs and a traversable dark chamber.
	for i in range(9):
		var angle := PI * float(i) / 8.0
		var rock := _sphere(cave, "CaveMouthRock", Vector3(cos(angle) * 12.0, 3.0 + sin(angle) * 7.0, 0.0), 1.0, Color("3b4645"), 1.0)
		rock.scale = Vector3(3.0, 4.0, 3.5)
		_add_box_collision(cave, "CaveMouthRockCollision_%d" % i, rock.position, Vector3(6.0, 8.0, 7.0))
	var mouth := _box(cave, "CaveShadow", Vector3(0.0, 3.0, 1.0), Vector3(12.0, 7.0, 0.4), Color("171e21"))
	mouth.material_override = _mat(Color("171e21"))
	_box(cave, "CaveFloor", Vector3(0.0, 0.0, -17.0), Vector3(18.0, 0.3, 38.0), Color("454b47"))
	_add_box_collision(cave, "CaveFloorCollision", Vector3(0.0, 0.0, -17.0), Vector3(18.0, 0.3, 38.0))
	for side in [-1.0, 1.0]:
		for i in range(5):
			var wall := _sphere(cave, "CaveInteriorWall", Vector3(side * 9.0, 2.0, -5.0 - float(i) * 7.0), 1.0, Color("394341"), 1.0)
			wall.scale = Vector3(3.0, 5.0, 4.2)
			_add_box_collision(cave, "CaveInteriorWallCollision_%d_%d" % [int(side), i], wall.position, Vector3(6.0, 10.0, 8.4))
	for i in range(6):
		var crystal_name := "EchoCrystal_%d" % i if i < 3 else "EchoCrystalGlow_%d" % i
		var crystal := _sphere(cave, crystal_name, Vector3(-5.0 + float(i) * 2.0, 1.3 + float(i % 2), -20.0 - float(i % 3) * 4.0), 0.7, Color("6b9c9b"), 2.8)
		crystal.scale = Vector3(0.55, 1.6, 0.6)
		crystal.material_override = _painter_mat(Color("6b9c9b"), 7.0, 0.22)
		if i < 3:
			crystal.visible = not echo_crystal_ids.has(i)
	_add_region_title("CAVERNA DO ECO", Vector3(-220.0, 12.0, -255.0), Color("a9c9c1"))

func _start_itch_dungeon_streaming() -> void:
	if itch_dungeon_stream_requested:
		return
	itch_dungeon_stream_requested = true
	for model_path in ITCH_DUNGEON_MODEL_PATHS:
		if not ResourceLoader.exists(model_path):
			push_warning("Asset do itch.io ausente no pacote exportado: " + model_path)
			continue
		var request_error := ResourceLoader.load_threaded_request(model_path, "PackedScene", true)
		if request_error != OK and request_error != ERR_BUSY:
			push_warning("Não foi possível iniciar carregamento do modelo: " + model_path)


func _poll_itch_dungeon_streaming() -> void:
	var all_finished := true
	var ready_paths: Dictionary = {}
	for model_path in ITCH_DUNGEON_MODEL_PATHS:
		# Missing optional models were already reported when requests were started.
		if not ResourceLoader.exists(model_path):
			continue
		var status := ResourceLoader.load_threaded_get_status(model_path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			all_finished = false
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			ready_paths[model_path] = true
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_warning("Falha ao importar modelo do itch.io: " + model_path)
	if not all_finished:
		return
	itch_dungeon_assets_loaded = true
	var dungeon := get_node_or_null("MasmorraDasCinzas") as Node3D
	if not is_instance_valid(dungeon):
		return
	var placements := [
		{"path": ITCH_DUNGEON_MODEL_PATHS[0], "name": "ItchRunicCircle", "position": Vector3(0.0, 0.18, -20.0), "scale": 0.72},
		{"path": ITCH_DUNGEON_MODEL_PATHS[1], "name": "ItchObsidianSentinel", "position": Vector3(0.0, 0.0, -39.0), "scale": 0.62},
		{"path": ITCH_DUNGEON_MODEL_PATHS[2], "name": "ItchCursedCodex", "position": Vector3(0.0, 1.8, -58.0), "scale": 0.58},
		{"path": ITCH_DUNGEON_MODEL_PATHS[3], "name": "ItchCrackedGoldChalice", "position": Vector3(-7.0, 0.0, -20.0), "scale": 0.48},
		{"path": ITCH_DUNGEON_MODEL_PATHS[4], "name": "ItchEmberboundCauldron", "position": Vector3(7.0, 0.0, -20.0), "scale": 0.48},
		{"path": ITCH_DUNGEON_MODEL_PATHS[5], "name": "ItchEmbercrystalCitadel", "position": Vector3(-7.0, 0.0, -39.0), "scale": 0.42},
		{"path": ITCH_DUNGEON_MODEL_PATHS[6], "name": "ItchEmberstoneThrone", "position": Vector3(7.0, 0.0, -39.0), "scale": 0.48},
		{"path": ITCH_DUNGEON_MODEL_PATHS[7], "name": "ItchEmbervaultReliquary", "position": Vector3(-7.0, 0.0, -58.0), "scale": 0.46},
		{"path": ITCH_DUNGEON_MODEL_PATHS[8], "name": "ItchNethergateRuins", "position": Vector3(7.0, 0.0, -58.0), "scale": 0.42},
		{"path": ITCH_DUNGEON_MODEL_PATHS[9], "name": "ItchShatteredKnight", "position": Vector3(-4.0, 0.0, -27.0), "scale": 0.58},
		{"path": ITCH_DUNGEON_MODEL_PATHS[10], "name": "ItchSkullboundObelisk", "position": Vector3(4.0, 0.0, -27.0), "scale": 0.48},
		{"path": ITCH_DUNGEON_MODEL_PATHS[11], "name": "ItchSpiralStoneDragon", "position": Vector3(-4.0, 0.0, -46.0), "scale": 0.44},
		{"path": ITCH_DUNGEON_MODEL_PATHS[12], "name": "ItchTendrilsOfTheCrack", "position": Vector3(4.0, 0.0, -46.0), "scale": 0.50},
		{"path": ITCH_DUNGEON_MODEL_PATHS[13], "name": "ItchVerdantSpiralObelisk", "position": Vector3(0.0, 0.0, -63.0), "scale": 0.44}
	]
	var placed := 0
	var available_count := ready_paths.size()
	for placement in placements:
		# Never call load_threaded_get for a missing, failed or unfinished optional asset.
		if not ready_paths.has(placement.path):
			continue
		var packed := ResourceLoader.load_threaded_get(placement.path) as PackedScene
		if packed == null:
			continue
		var instance := packed.instantiate() as Node3D
		if instance == null:
			continue
		instance.name = placement.name
		instance.position = placement.position
		instance.scale = Vector3.ONE * float(placement.scale)
		dungeon.add_child(instance)
		placed += 1
		await get_tree().process_frame
	print("ITCH_DUNGEON_GAMEPLAY_ASSETS_LOADED: ", placed, "/", available_count, " available")
	if placed != available_count:
		push_warning("Nem todos os modelos da masmorra foram instanciados.")

func _build_ancient_dungeon() -> void:
	var dungeon := Node3D.new()
	dungeon.name = "MasmorraDasCinzas"
	dungeon.position = Vector3(226.0, 0.0, 94.0)
	add_child(dungeon)
	_box(dungeon, "DungeonApproach", Vector3(0.0, 0.03, 0.0), Vector3(34.0, 0.08, 24.0), Color("514d48"))
	_add_box_collision(dungeon, "DungeonApproachCollision", Vector3(0.0, 0.03, 0.0), Vector3(34.0, 0.12, 24.0))
	for x in [-6.0, 6.0]:
		_box(dungeon, "DungeonGatePillar", Vector3(x, 3.5, -5.0), Vector3(2.0, 7.0, 2.2), Color("5e625f"))
		_add_box_collision(dungeon, "DungeonGatePillarCollision_%d" % int(x), Vector3(x, 3.5, -5.0), Vector3(2.0, 7.0, 2.2))
	_box(dungeon, "DungeonGateLintel", Vector3(0.0, 7.0, -5.0), Vector3(15.0, 1.5, 2.4), Color("77746a"))
	_add_box_collision(dungeon, "DungeonGateLintelCollision", Vector3(0.0, 7.0, -5.0), Vector3(15.0, 1.5, 2.4))
	_box(dungeon, "DungeonDarkDoor", Vector3(0.0, 3.0, -5.0), Vector3(9.0, 6.0, 0.3), Color("1c2527"))
	# Three connected chambers are represented as a sunken hall, side crypt and sealed altar room.
	for chamber in range(3):
		var z := -20.0 - float(chamber) * 19.0
		_box(dungeon, "DungeonChamberFloor_%d" % chamber, Vector3(0.0, -0.25, z), Vector3(22.0 - float(chamber) * 2.0, 0.5, 18.0), Color("4c4d49"))
		_add_box_collision(dungeon, "DungeonChamberFloorCollision_%d" % chamber, Vector3(0.0, -0.25, z), Vector3(22.0 - float(chamber) * 2.0, 0.5, 18.0))
		for side in [-1.0, 1.0]:
			_box(dungeon, "DungeonWall_%d" % chamber, Vector3(side * (11.0 - float(chamber)), 3.0, z), Vector3(1.4, 6.0, 18.0), Color("5e5b53"))
			_add_box_collision(dungeon, "DungeonWallCollision_%d_%d" % [chamber, int(side)], Vector3(side * (11.0 - float(chamber)), 3.0, z), Vector3(1.4, 6.0, 18.0))
		for x in [-7.0, 7.0]:
			_box(dungeon, "DungeonPillar_%d" % chamber, Vector3(x, 2.6, z - 5.0), Vector3(1.3, 5.2, 1.3), Color("777164"))
			_add_box_collision(dungeon, "DungeonPillarCollision_%d_%d" % [chamber, int(x)], Vector3(x, 2.6, z - 5.0), Vector3(1.3, 5.2, 1.3))
	var altar := _box(dungeon, "AshenAltar", Vector3(0.0, 1.0, -60.0), Vector3(5.0, 2.0, 3.0), Color("71604f"))
	altar.material_override = _painter_mat(Color("71604f"), 5.0, 0.14)
	var rune_positions := [Vector3(-7.0, 1.0, -20.0), Vector3(7.0, 1.0, -39.0), Vector3(0.0, 1.0, -58.0)]
	for i in range(rune_positions.size()):
		var rune := _sphere(dungeon, "AshenRune_%d" % i, rune_positions[i], 0.82, Color("a27b61"), 1.5)
		rune.scale = Vector3(0.8, 1.2, 0.8)
		rune.material_override = _painter_mat(Color("a27b61"), 8.0, 0.2, 13, Color("463b3b"))
		rune.visible = not ashen_rune_ids.has(i)
	# Selo físico entre a segunda e a câmara final; a terceira runa fica além dele.
	var inner_gate := _box(dungeon, "AshenInnerSealDoor", Vector3(0.0, 2.8, -48.5), Vector3(8.0, 5.6, 0.42), Color("29272d"))
	inner_gate.material_override = _painter_mat(Color("59434d"), 7.0, 0.24, 13, Color("a27b61"))
	inner_gate.visible = not ashen_inner_gate_open
	var gate_body := StaticBody3D.new()
	gate_body.name = "AshenInnerSealBody"
	gate_body.position = Vector3(0.0, 2.8, -48.5)
	var gate_collision := CollisionShape3D.new()
	gate_collision.name = "AshenInnerSealCollision"
	var gate_shape := BoxShape3D.new()
	gate_shape.size = Vector3(8.0, 5.6, 0.42)
	gate_collision.shape = gate_shape
	gate_collision.disabled = ashen_inner_gate_open
	gate_body.add_child(gate_collision)
	dungeon.add_child(gate_body)
	var gate_rune := _sphere(dungeon, "AshenInnerSealRune", Vector3(0.0, 2.8, -48.22), 0.62, Color("bd8a9c"), 1.0)
	gate_rune.material_override = _painter_mat(Color("bd8a9c"), 9.0, 0.35, 13, Color("573d4a"))
	gate_rune.visible = not ashen_inner_gate_open
	_add_region_title("MASMORRA DAS CINZAS", Vector3(226.0, 12.0, 94.0), Color("d1b99c"))
	# O pacote do itch.io é carregado sob demanda quando o jogador chega à masmorra.

func _build_royal_castle() -> void:
	var castle := Node3D.new()
	castle.name = "CasteloDoSilencio"
	castle.position = Vector3(250.0, 0.0, -300.0)
	add_child(castle)
	_build_biome_patch("CastleCourtyard", Vector3(250.0, 0.0, -300.0), Vector2(66.0, 54.0), Color("49494b"))
	_box(castle, "CastleKeep", Vector3(0.0, 8.0, 0.0), Vector3(26.0, 16.0, 20.0), Color("65615d"))
	_box(castle, "KeepRoof", Vector3(0.0, 16.5, 0.0), Vector3(29.0, 1.0, 23.0), Color("423d40"))
	for x in [-16.0, 16.0]:
		for z in [-11.0, 11.0]:
			_box(castle, "CastleTower", Vector3(x, 9.0, z), Vector3(6.0, 18.0, 6.0), Color("77716b"))
			_add_box_collision(castle, "CastleTowerCollision_%d_%d" % [int(x), int(z)], Vector3(x, 9.0, z), Vector3(6.0, 18.0, 6.0))
			var roof := _sphere(castle, "CastleTowerCap", Vector3(x, 19.0, z), 3.5, Color("4c4143"), 5.0)
			roof.scale = Vector3(1.0, 1.3, 1.0)
	_box(castle, "CastleGate", Vector3(0.0, 4.0, 10.4), Vector3(8.0, 8.0, 0.5), Color("29292d"))
	_box(castle, "CastleBridge", Vector3(0.0, 0.3, 20.0), Vector3(12.0, 0.6, 15.0), Color("77746c"))
	_add_box_collision(castle, "CastleBridgeCollision", Vector3(0.0, 0.3, 20.0), Vector3(12.0, 0.6, 15.0))
	var sigil_positions := [Vector3(-12.0, 1.0, -12.0), Vector3(12.0, 1.0, -12.0), Vector3(0.0, 1.0, 17.0)]
	for i in range(sigil_positions.size()):
		var sigil := _sphere(castle, "SilenceSigil_%d" % i, sigil_positions[i], 0.82, Color("8b7f91"), 1.7)
		sigil.scale = Vector3(0.85, 1.1, 0.85)
		sigil.material_override = _painter_mat(Color("8b7f91"), 8.0, 0.18, 13, Color("39343f"))
		sigil.visible = not silence_sigil_ids.has(i)
	_add_region_title("CASTELO DO SILÊNCIO", Vector3(250.0, 25.0, -300.0), Color("d7b7b5"))

func _build_guild_relics() -> void:
	var relic_positions := [Vector3(-220.0, 0.0, -278.0), Vector3(226.0, 0.0, 34.0), Vector3(250.0, 0.0, -300.0)]
	var relic_names := ["Selo da Caverna", "Selo das Cinzas", "Selo do Castelo"]
	for i in range(3):
		var relic := Node3D.new()
		relic.name = "GuildRelic_%d" % i
		relic.position = relic_positions[i]
		relic.set_meta("relic_name", relic_names[i])
		relic.visible = not guild_relic_ids.has(i)
		add_child(relic)
		var stone := _sphere(relic, "GuildRelicStone", Vector3(0.0, 0.9, 0.0), 0.75, Color("9c7753"), 1.2)
		stone.material_override = _painter_mat(Color("b08b5e"), 7.0, 0.22)
		var glow := OmniLight3D.new()
		glow.position = Vector3(0.0, 1.5, 0.0)
		glow.light_color = Color("e0ae70")
		glow.light_energy = 0.65
		glow.omni_range = 5.0
		relic.add_child(glow)


func _build_biome_patch(region_name: String, center: Vector3, dimensions: Vector2, tint: Color) -> void:
	var patch := _box(self, region_name + "Ground", Vector3(center.x, -0.045, center.z), Vector3(dimensions.x, 0.09, dimensions.y), tint)
	var region_key := region_name.to_lower()
	var terrain_pattern := 1
	if "frozen" in region_key or "cloud" in region_key:
		terrain_pattern = 6
	elif "ruin" in region_key or "temple" in region_key or "castle" in region_key:
		terrain_pattern = 8
	elif "gorge" in region_key:
		terrain_pattern = 2
	patch.material_override = _painter_mat(tint, 2.5, 0.12, terrain_pattern, tint.darkened(0.28))
	var edge_material := _painter_mat(tint.darkened(0.25), 3.0, 0.1)
	for side in [-1.0, 1.0]:
		var ridge := _box(self, region_name + "BorderRidge", Vector3(center.x + side * dimensions.x * 0.5, 1.0, center.z), Vector3(2.0, 2.0, dimensions.y), tint.darkened(0.3))
		ridge.material_override = edge_material


func _add_region_title(text_value: String, world_pos: Vector3, tint: Color) -> void:
	var title := Label3D.new()
	title.name = "RegionTitle_" + text_value.replace(" ", "_")
	title.text = text_value
	title.position = world_pos
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size = 36
	title.modulate = tint
	add_child(title)

func _build_tree(pos: Vector3, scale_factor := 1.0) -> void:
	# Silhueta de árvore pintada: raízes expostas, tronco afunilado,
	# galhos visíveis e copa em camadas. Mantém poucos nós por árvore no Android.
	var tree := Node3D.new()
	tree.name = "PainterlyAncientTree"
	tree.position = pos
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)

	var bark := _painter_mat(Color("49372d"), 4.6, 0.16, 4, Color("2d2925"))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.48
	trunk_mesh.height = 4.8
	trunk_mesh.radial_segments = 9
	var trunk := MeshInstance3D.new()
	trunk.name = "TaperedBark"
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(0.0, 2.4, 0.0)
	trunk.material_override = bark
	tree.add_child(trunk)

	# Raízes largas quebram a aparência de cilindro plantado no chão.
	for i in range(4):
		var angle := TAU * float(i) / 4.0 + 0.35
		var root_mesh := CylinderMesh.new()
		root_mesh.top_radius = 0.08
		root_mesh.bottom_radius = 0.25
		root_mesh.height = 1.45
		root_mesh.radial_segments = 7
		var root := MeshInstance3D.new()
		root.name = "ExposedRoot_%02d" % i
		root.mesh = root_mesh
		root.position = Vector3(cos(angle) * 0.48, 0.48, sin(angle) * 0.48)
		root.rotation.z = cos(angle) * 0.52
		root.rotation.x = sin(angle) * 0.52
		root.material_override = bark
		tree.add_child(root)

	# Dois galhos principais aparecem por baixo da copa e dão leitura de árvore.
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.055
		branch_mesh.bottom_radius = 0.16
		branch_mesh.height = 2.0
		branch_mesh.radial_segments = 7
		var branch := MeshInstance3D.new()
		branch.name = "MainBranch_%d" % i
		branch.mesh = branch_mesh
		branch.position = Vector3(side * 0.58, 3.65, 0.0)
		branch.rotation.z = -side * 0.72
		branch.rotation.x = side * 0.16
		branch.material_override = bark
		tree.add_child(branch)

	# Copa irregular em camadas, com tons alternados para parecer pintada à mão.
	var leaf_colors := [
		Color("344d3d"), Color("405f48"), Color("526f50"),
		Color("3b5843"), Color("61784f"), Color("496447")
	]
	var crown_specs := [
		[Vector3(0.0, 5.35, 0.0), 2.05, Vector3(1.12, 0.88, 1.0)],
		[Vector3(-1.15, 4.75, 0.05), 1.48, Vector3(1.15, 0.88, 0.92)],
		[Vector3(1.12, 4.95, -0.12), 1.55, Vector3(1.08, 0.92, 1.0)],
		[Vector3(-0.62, 6.05, -0.1), 1.42, Vector3(1.0, 0.94, 0.92)],
		[Vector3(0.72, 6.25, 0.12), 1.38, Vector3(1.08, 0.9, 1.0)],
		[Vector3(0.0, 6.85, 0.0), 1.12, Vector3(1.0, 0.95, 0.9)]
	]
	for i in range(crown_specs.size()):
		var spec: Array = crown_specs[i]
		var crown := _sphere(tree, "LayeredCanopy_%02d" % i, spec[0], float(spec[1]), leaf_colors[i], float(spec[1]) * 1.42)
		crown.scale = spec[2]
		crown.material_override = _painter_mat(leaf_colors[i], 3.8, 0.15, 1, leaf_colors[i].darkened(0.28))

	# Pequenos planos de luz nas bordas da copa dão volume sem partículas.
	for i in range(3):
		var accent_pos := Vector3(-1.05 + float(i) * 1.05, 5.9 + float(i % 2) * 0.42, 0.92)
		var accent_color := Color("71875a") if i == 1 else Color("5d7952")
		var accent := _sphere(tree, "CanopyLightPatch_%d" % i, accent_pos, 0.48, accent_color, 0.72)
		accent.scale = Vector3(1.2, 0.58, 0.72)
		accent.material_override = _painter_mat(accent_color, 5.0, 0.12, 1, Color("3f5b43"))

func _build_ruins_and_props() -> void:
	for p in [Vector3(-16,0,-12),Vector3(17,0,-19),Vector3(-22,0,22),Vector3(23,0,28),Vector3(-34,0,2),Vector3(34,0,-2),Vector3(10,0,40),Vector3(-12,0,-42)]:
		_build_tree(p, randf_range(0.8,1.35))
	# broken stone gate, readable landmark
	for x in [-5.5,5.5]:
		_box(self,"GatePillar",Vector3(x,2.6,-27),Vector3(2.2,5.2,2.0),Color("77746a"))
	_box(self,"GateLintel",Vector3(0,5.0,-27),Vector3(13,1.6,2.4),Color("817c70"))
	_box(self,"BrokenLintel",Vector3(2.8,6.1,-27),Vector3(4.2,0.7,2.1),Color("6c6b63")).rotation.z = 0.22
	_build_gothic_gate_accents()
	# weathered trail lanterns help navigation in the dusk
	for z in [-15.0, 1.0, 18.0, 34.0]:
		var post := _box(self, "LanternPost", Vector3(5.6,1.25,z), Vector3(0.18,2.5,0.18), Color("49372d"))
		_box(self, "LanternHousing", Vector3(5.6,2.55,z), Vector3(0.62,0.72,0.62), Color("5a4939"))
		_sphere(self, "LanternGlow", Vector3(5.6,2.55,z), 0.22, Color("e5a45e"), 0.32)
	# village ruins and a warm camp
	_box(self,"RuinedWall",Vector3(-13,1.5,-4),Vector3(9,3,1),Color("777166"))
	_box(self,"RuinedWallSide",Vector3(-17,1.5,-8),Vector3(1,3,7),Color("777166"))
	_sphere(self,"CampFireGlow",Vector3(9,0.9,10),0.8,Color("ff9a46"),1.4)
	for i in range(4):
		var ember := _sphere(self, "FireEmber", Vector3(9 + randf_range(-0.35,0.35), 1.0 + i * 0.38, 10 + randf_range(-0.3,0.3)), 0.12, Color("ffc16c"), 0.24)
		ember.material_override = _painter_mat(Color("ffc16c"), 8.0, 0.05)
	var fire := OmniLight3D.new()
	fire.position = Vector3(9,2.0,10)
	fire.light_color = Color("ff8a45")
	fire.light_energy = 2.2
	fire.omni_range = 10
	add_child(fire)

func _build_gothic_gate_accents() -> void:
	# Carved caps, iron finials and crimson seals turn the entrance into a clear landmark.
	for side in [-1.0, 1.0]:
		var cap := _box(self, "GateCarvedCap", Vector3(side * 5.5, 5.35, -25.82), Vector3(2.55, 0.42, 2.28), Color("514d49"))
		PLUGIN_ASSET_LOADER.apply_aqueduct_stone(cap)
		cap.rotation.z = side * -0.035
		var footing := _box(self, "GateFooting", Vector3(side * 5.5, 0.32, -25.82), Vector3(2.55, 0.64, 2.28), Color("514d49"))
		PLUGIN_ASSET_LOADER.apply_aqueduct_stone(footing)
		footing.material_override = _material_for_surface("cut stone", Color("514d49"))
		for spike_index in range(2):
			var spike := _box(self, "GateIronFinial", Vector3(side * (4.65 + float(spike_index) * 1.25), 6.0, -26.0), Vector3(0.22, 1.25, 0.22), Color("343638"))
			spike.rotation.z = side * 0.18
	for i in range(3):
		var seal := _sphere(self, "GateCrimsonSeal", Vector3(-2.4 + float(i) * 2.4, 4.85, -25.55), 0.19, Color("a83d4b"), 0.42)
		seal.scale = Vector3(0.72, 1.0, 0.42)
		var seal_material := StandardMaterial3D.new()
		seal_material.albedo_color = Color("a83d4b")
		seal_material.emission_enabled = true
		seal_material.emission = Color("8f2638")
		seal_material.emission_energy_multiplier = 0.7
		seal.material_override = seal_material
	var gate_glow := OmniLight3D.new()
	gate_glow.name = "GateCrimsonGlow"
	gate_glow.position = Vector3(0.0, 5.0, -24.8)
	gate_glow.light_color = Color("a83d4b")
	gate_glow.light_energy = 0.42
	gate_glow.omni_range = 6.0
	add_child(gate_glow)


func _build_region_landmarks() -> void:
	# Broken watchtower and a red corruption scar give the clearing a memorable skyline.
	var tower := Node3D.new()
	tower.name = "OldWatchtower"
	tower.position = Vector3(-29.0, 0.0, -31.0)
	add_child(tower)
	_box(tower, "TowerBase", Vector3(0, 2.2, 0), Vector3(4.2, 4.4, 4.0), Color("625e55"))
	_box(tower, "TowerUpper", Vector3(0, 5.4, 0), Vector3(3.3, 2.0, 3.2), Color("777166"))
	_box(tower, "TowerRoof", Vector3(0, 6.7, 0), Vector3(4.5, 0.5, 4.3), Color("463c36"))
	for x in [-1.0, 1.0]:
		_box(tower, "WindowVoid", Vector3(x, 5.1, 1.64), Vector3(0.48, 1.0, 0.08), Color("20282a"))
	# Corrupted crystal cluster near the far edge, visible as a future objective.
	var crystal_root := Node3D.new()
	crystal_root.name = "CorruptionScar"
	crystal_root.position = Vector3(0, 0, -43)
	add_child(crystal_root)
	for i in range(5):
		var crystal := _sphere(crystal_root, "RubroShard", Vector3(-2.0 + i, 1.0 + (i % 3) * 0.45, randf_range(-0.7, 0.7)), 0.7, Color("8e303c"), 2.2)
		crystal.scale = Vector3(0.55, 1.8, 0.55)
		crystal.material_override = _painter_mat(Color("8e303c"), 7.0, 0.18)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.0, -43)
	glow.light_color = Color("c33b4b")
	glow.light_energy = 1.1
	glow.omni_range = 8.0
	crystal_root.add_child(glow)
	# Shrine is an optional side objective and a clear landmark.
	var shrine := Node3D.new()
	shrine.name = "OldShrine"
	shrine.position = Vector3(15, 0, 25)
	shrine.set_meta("interact_name", "Santuário Esquecido")
	shrine.set_meta("used", saved_shrine_used)
	add_child(shrine)
	_box(shrine, "ShrinePlinth", Vector3(0, 0.6, 0), Vector3(2.6, 1.2, 2.2), Color("68665f"))
	_box(shrine, "ShrineStone", Vector3(0, 2.1, 0), Vector3(1.3, 2.2, 0.8), Color("858075"))
	var rune := _sphere(shrine, "RuneLight", Vector3(0, 2.1, 0.48), 0.25, Color("dfb96b"), 0.3)
	rune.material_override = _painter_mat(Color("dfb96b"), 8.0, 0.12)
	var shrine_light := OmniLight3D.new()
	shrine_light.position = Vector3(0, 2.4, 1.0)
	shrine_light.light_color = Color("d5a85c")
	shrine_light.light_energy = 0.8
	shrine_light.omni_range = 5.0
	shrine.add_child(shrine_light)

func _build_plugin_world_expansion() -> void:
	# Conteudo extra inspirado nos assets Meshy/Aqueduct: observatorio lunar,
	# trilha de monolitos e ruinas de vigia. Tudo e procedural e leve para mobile.
	var expansion := Node3D.new()
	expansion.name = "PluginInspiredWorldExpansion"
	add_child(expansion)

	# Moonwell: um pequeno ponto de descanso e orientacao no caminho norte.
	var moonwell := Node3D.new()
	moonwell.name = "MoonwellSanctuary"
	moonwell.position = Vector3(27.0, 0.0, -55.0)
	expansion.add_child(moonwell)
	var foundation := _box(moonwell, "MoonwellFoundation", Vector3.ZERO, Vector3(9.0, 0.42, 8.0), Color("555950"))
	foundation.material_override = _material_for_surface("cut stone", Color("555950"))
	var inner_ring := _box(moonwell, "MoonwellInnerStone", Vector3(0.0, 0.26, 0.0), Vector3(5.5, 0.22, 5.5), Color("74766a"))
	inner_ring.material_override = _material_for_surface("cut stone", Color("74766a"))
	var pool := _sphere(moonwell, "MoonwellWater", Vector3(0.0, 0.44, 0.0), 2.1, Color("527f83"), 0.18)
	pool.scale = Vector3(1.0, 0.12, 1.0)
	var water_material := _mat(Color("527f83"), 0.18)
	water_material.metallic = 0.28
	water_material.emission_enabled = true
	water_material.emission = Color("2c6970")
	water_material.emission_energy_multiplier = 0.45
	pool.material_override = water_material
	for i in range(4):
		var angle := TAU * float(i) / 4.0
		var offset := Vector3(cos(angle) * 3.05, 0.0, sin(angle) * 3.05)
		var pillar := _box(moonwell, "MoonwellPillar_%d" % i, offset + Vector3(0.0, 1.45, 0.0), Vector3(0.62, 2.9, 0.62), Color("686b62"))
		pillar.material_override = _material_for_surface("ruined stone", Color("686b62"))
		_box(moonwell, "MoonwellPillarCap_%d" % i, offset + Vector3(0.0, 2.95, 0.0), Vector3(0.92, 0.24, 0.92), Color("8b8978"))
	var moon_crystal := _sphere(moonwell, "MoonwellCrystal", Vector3(0.0, 1.05, 0.0), 0.52, Color("72b6b2"), 1.5)
	moon_crystal.scale = Vector3(0.58, 1.65, 0.58)
	moon_crystal.material_override = _painter_mat(Color("72b6b2"), 7.0, 0.12, 8, Color("326e70"))
	var moon_light := OmniLight3D.new()
	moon_light.name = "MoonwellGlow"
	moon_light.position = Vector3(0.0, 2.4, 0.0)
	moon_light.light_color = Color("75c6c1")
	moon_light.light_energy = 0.8
	moon_light.omni_range = 10.0
	moonwell.add_child(moon_light)

	# Ruinas da vigia: pedras tombadas, brasas e um marco de pedra com runas.
	var outpost := Node3D.new()
	outpost.name = "FallenWatchOutpost"
	outpost.position = Vector3(-35.0, 0.0, -63.0)
	expansion.add_child(outpost)
	_box(outpost, "OutpostFoundation", Vector3(0.0, 0.12, 0.0), Vector3(11.0, 0.24, 8.0), Color("4e5049"))
	for i in range(5):
		var x := -4.0 + float(i) * 2.0
		var wall := _box(outpost, "BrokenWallSegment_%d" % i, Vector3(x, 1.05 + float(i % 2) * 0.18, -3.1), Vector3(1.7, 2.1, 0.55), Color("65645a"))
		wall.rotation.z = float(i % 2) * 0.08 - 0.04
	var fallen_column := _box(outpost, "FallenColumn", Vector3(2.2, 0.48, 1.2), Vector3(4.6, 0.52, 0.62), Color("777469"))
	fallen_column.rotation.z = -0.16
	var rune_stone := _box(outpost, "OutpostRuneStone", Vector3(-3.8, 1.6, 2.0), Vector3(1.0, 3.2, 0.72), Color("77776c"))
	var rune := _sphere(outpost, "OutpostRune", Vector3(-3.8, 1.85, 2.42), 0.24, Color("c18b5c"), 0.42)
	rune.scale = Vector3(0.65, 1.0, 0.28)
	rune.material_override = _painter_mat(Color("c18b5c"), 8.0, 0.12, 8, Color("704b3a"))
	var campfire := _sphere(outpost, "OutpostEmberBed", Vector3(2.7, 0.32, 2.8), 0.9, Color("392f2a"), 0.3)
	campfire.scale = Vector3(1.2, 0.28, 1.0)
	for i in range(4):
		var ember := _sphere(outpost, "OutpostEmber_%d" % i, Vector3(2.4 + randf_range(-0.38, 0.38), 0.55 + randf_range(0.0, 0.45), 2.8 + randf_range(-0.32, 0.32)), 0.12, Color("ff9b55"), 0.2)
		ember.material_override = _painter_mat(Color("ff9b55"), 8.0, 0.05)
	var firelight := OmniLight3D.new()
	firelight.position = Vector3(2.7, 1.5, 2.8)
	firelight.light_color = Color("ff9452")
	firelight.light_energy = 1.1
	firelight.omni_range = 7.0
	outpost.add_child(firelight)

	# Pedras de orientacao levam o jogador do caminho antigo ate o pântano.
	for i in range(7):
		var z := -61.0 - float(i) * 5.0
		var x := 7.5 + sin(float(i) * 0.72) * 2.2
		var marker := _box(expansion, "AncientTrailMarker_%d" % i, Vector3(x, 0.85, z), Vector3(0.72, 1.7, 0.62), Color("5f6259"))
		marker.rotation.z = randf_range(-0.1, 0.1)
		var marker_rune := _sphere(expansion, "AncientTrailRune_%d" % i, Vector3(x, 1.0, z + 0.34), 0.13, Color("9bb7a0"), 0.24)
		marker_rune.material_override = _painter_mat(Color("9bb7a0"), 8.0, 0.08, 8, Color("47685b"))

	# Pequenas luzes guiam sem poluir a tela nem criar muitos draw calls.
	for i in range(3):
		var torch_root := Node3D.new()
		torch_root.name = "AncientTrailTorch_%d" % i
		torch_root.position = Vector3(-8.0, 0.0, -49.0 - float(i) * 14.0)
		expansion.add_child(torch_root)
		_box(torch_root, "TorchPost", Vector3(0.0, 1.0, 0.0), Vector3(0.18, 2.0, 0.18), Color("49372d"))
		var flame := _sphere(torch_root, "TorchFlame", Vector3(0.0, 2.15, 0.0), 0.22, Color("e8a45c"), 0.42)
		flame.material_override = _painter_mat(Color("e8a45c"), 8.0, 0.05)
		var torch_light := OmniLight3D.new()
		torch_light.position = Vector3(0.0, 2.2, 0.0)
		torch_light.light_color = Color("e6a15e")
		torch_light.light_energy = 0.72
		torch_light.omni_range = 6.0
		torch_root.add_child(torch_light)

	# Three additional landmarks extend exploration beyond the first expansion.
	var cinder_root := Node3D.new()
	cinder_root.name = "CinderHollow"
	cinder_root.position = Vector3(48.0, 0.0, -101.0)
	add_child(cinder_root)
	_box(cinder_root, "CinderCaveLeftPillar", Vector3(-2.2, 1.7, 0.0), Vector3(0.9, 3.4, 1.1), Color("51463f"))
	_box(cinder_root, "CinderCaveRightPillar", Vector3(2.2, 1.7, 0.0), Vector3(0.9, 3.4, 1.1), Color("51463f"))
	_box(cinder_root, "CinderCaveLintel", Vector3(0.0, 3.35, 0.0), Vector3(5.3, 0.8, 1.2), Color("625044"))
	for crystal_index in range(3):
		var crystal := _sphere(cinder_root, "CinderCrystal_%02d" % crystal_index, Vector3(-1.0 + float(crystal_index) * 1.0, 0.55, -1.1), 0.42, Color("a75c54"), 1.25)
		crystal.rotation.z = deg_to_rad(float(crystal_index - 1) * 18.0)
		var crystal_light := OmniLight3D.new()
		crystal_light.position = crystal.position + Vector3(0.0, 0.7, 0.0)
		crystal_light.light_color = Color("c56b5b")
		crystal_light.light_energy = 0.38
		crystal_light.omni_range = 4.5
		cinder_root.add_child(crystal_light)

	var bridge_root := Node3D.new()
	bridge_root.name = "WardenStoneBridge"
	bridge_root.position = Vector3(-48.0, 0.0, -104.0)
	add_child(bridge_root)
	_box(bridge_root, "WardenBridgeDeck", Vector3(0.0, 0.22, 0.0), Vector3(10.0, 0.45, 3.4), Color("65645d"))
	for side in [-1.0, 1.0]:
		_box(bridge_root, "WardenBridgeParapet", Vector3(side * 4.35, 0.85, 0.0), Vector3(0.55, 1.25, 3.4), Color("77736a"))
		for pillar_index in range(3):
			_box(bridge_root, "WardenBridgePillar", Vector3(side * 4.35, 1.75, -1.15 + float(pillar_index) * 1.15), Vector3(0.8, 0.65, 0.65), Color("91806a"))
	for rune_index in range(5):
		var bridge_rune := _sphere(bridge_root, "WardenBridgeRune_%02d" % rune_index, Vector3(-3.2 + float(rune_index) * 1.6, 0.48, -1.42), 0.16, Color("8db5a0"), 0.12)
		bridge_rune.material_override = _painter_mat(Color("8db5a0"), 7.0, 0.04)

	var bell_root := Node3D.new()
	bell_root.name = "EchoingBellTower"
	bell_root.position = Vector3(0.0, 0.0, -121.0)
	add_child(bell_root)
	for corner in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(1.5, 1.5)]:
		_box(bell_root, "BellTowerPillar", Vector3(corner.x, 2.2, corner.y), Vector3(0.42, 4.4, 0.42), Color("625b51"))
	_box(bell_root, "BellTowerTopBeam", Vector3(0.0, 4.35, 0.0), Vector3(3.8, 0.45, 3.8), Color("76634e"))
	var bell := _sphere(bell_root, "EchoingBell", Vector3(0.0, 3.1, 0.0), 0.62, Color("b08b52"), 1.0)
	bell.scale = Vector3(0.85, 1.0, 0.85)
	var bell_light := OmniLight3D.new()
	bell_light.position = Vector3(0.0, 3.0, 0.0)
	bell_light.light_color = Color("e4c27e")
	bell_light.light_energy = 0.5
	bell_light.omni_range = 7.0
	bell_root.add_child(bell_light)

func _build_swamp_region() -> void:
	# A connected second biome: shallow poisonous pools, dead trees and three cleanseable totems.
	var swamp_ground := _box(self, "SwampMire", Vector3(0, -0.08, -91), Vector3(74, 0.16, 76), Color("354b43"))
	swamp_ground.material_override = _painter_mat(Color("354b43"), 2.8, 0.16, 3, Color("243a33"))
	for i in range(8):
		var x := randf_range(-29.0, 29.0)
		var z := randf_range(-119.0, -63.0)
		var pool := _sphere(self, "ToxicPool", Vector3(x, 0.025, z), randf_range(2.0, 4.2), Color("425f58"), 0.12)
		pool.scale = Vector3(1.5, 0.08, 1.0)
	for i in range(15):
		var x := randf_range(-33.0, 33.0)
		var z := randf_range(-125.0, -61.0)
		var trunk := _box(self, "DeadSwampTree", Vector3(x, 2.0, z), Vector3(0.45, 4.0, 0.45), Color("403b34"))
		trunk.rotation.z = randf_range(-0.18, 0.18)
		for branch in [-1.0, 1.0]:
			var limb := _box(self, "DeadBranch", Vector3(x + branch * 0.75, 3.2, z), Vector3(1.8, 0.22, 0.24), Color("4b4439"))
			limb.rotation.z = branch * -0.42
	for i in range(3):
		var x: float = [-13.0, 0.0, 13.0][i]
		var totem := Node3D.new()
		totem.name = "SwampTotem_%d" % i
		totem.position = Vector3(x, 0.0, -91.0 - (i % 2) * 9.0)
		totem.set_meta("used", swamp_totem_ids.has(i))
		add_child(totem)
		_box(totem, "TotemStone", Vector3(0, 1.25, 0), Vector3(1.0, 2.5, 0.9), Color("5c6254"))
		var purified := swamp_totem_ids.has(i)
		var rune_color := Color("91b69a") if purified else Color("a83d50")
		var rune := _sphere(totem, "TotemRune", Vector3(0, 1.45, 0.5), 0.28, rune_color, 0.34)
		rune.material_override = _painter_mat(rune_color, 8.0, 0.2)
	var boss_marker := _sphere(self, "WitchAltar", Vector3(0, 0.4, -119), 2.2, Color("40544d"), 0.7)
	boss_marker.scale = Vector3(1.5, 0.35, 1.5)
	var mist_light := OmniLight3D.new()
	mist_light.position = Vector3(0, 3.0, -92)
	mist_light.light_color = Color("76a18b")
	mist_light.light_energy = 0.65
	mist_light.omni_range = 24.0
	add_child(mist_light)

func _build_river_region() -> void:
	# Rio Prateado: a second major biome with a traversable bridge and strong navigation landmarks.
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(20.0, 58.0)
	var water := MeshInstance3D.new()
	water.name = "SilverRiverWater"
	water.mesh = water_mesh
	water.position = Vector3(55.0, 0.035, -127.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("477b88")
	water_material.metallic = 0.22
	water_material.roughness = 0.24
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.albedo_color.a = 0.88
	water_material.emission_enabled = true
	water_material.emission = Color("244b59")
	water_material.emission_energy_multiplier = 0.35
	var river_tint := Color("477b88", 0.88)
	water.material_override = _painter_mat(river_tint, 2.2, 0.08, 5, Color("244b59"))
	add_child(water)
	# Pale stone banks and a broad bridge connect both sides of the river.
	for side in [-1.0, 1.0]:
		for i in range(9):
			var z := -153.0 + float(i) * 6.4
			var bank := _sphere(self, "SilverBankStone", Vector3(55.0 + side * randf_range(10.5, 12.5), 0.35, z), randf_range(0.8, 1.6), Color("777d78"), 1.2)
			bank.scale = Vector3(1.4, 0.7, 1.0)
	var bridge := _box(self, "SilverRiverBridge", Vector3(55.0, 0.32, -127.0), Vector3(25.0, 0.58, 4.2), Color("8a8678"))
	bridge.material_override = _painter_mat(Color("8a8678"), 6.0, 0.12)
	for side in [-1.0, 1.0]:
		for x in [45.0, 65.0]:
			_box(self, "BridgePillar", Vector3(x, 1.0, -127.0 + side * 2.0), Vector3(0.65, 1.4, 0.65), Color("686e6b"))
	# Silver reeds and luminous stones give the river its own identity without heavy particle costs.
	for i in range(22):
		var side := -1.0 if i % 2 == 0 else 1.0
		var reed_x := 55.0 + side * randf_range(11.0, 15.0)
		var reed_z := randf_range(-153.0, -101.0)
		var reed := _box(self, "SilverReed", Vector3(reed_x, 0.85, reed_z), Vector3(0.12, randf_range(0.8, 1.8), 0.12), Color("819d8c"))
		reed.rotation.z = randf_range(-0.22, 0.22)
	var beacon := _sphere(self, "RiverBeacon", Vector3(73.0, 1.2, -127.0), 0.65, Color("8ac6c4"), 1.0)
	beacon.material_override = _painter_mat(Color("8ac6c4"), 7.0, 0.18)
	var beacon_light := OmniLight3D.new()
	beacon_light.position = Vector3(73.0, 2.2, -127.0)
	beacon_light.light_color = Color("74c6c2")
	beacon_light.light_energy = 1.0
	beacon_light.omni_range = 9.0
	add_child(beacon_light)
	# The drowned road now has a readable destination: a broken gate above the
	# river's source. Its silhouette guides exploration toward the Leviathan.
	var gate := Node3D.new()
	gate.name = "DrownedRiverGate"
	gate.position = Vector3(55.0, 0.0, -157.0)
	add_child(gate)
	for side in [-1.0, 1.0]:
		var pillar := _box(gate, "GatePillar", Vector3(side * 5.2, 3.0, 0.0), Vector3(1.5, 6.0, 1.7), Color("626c68"))
		pillar.rotation.z = side * -0.035
		_box(gate, "PillarFoot", Vector3(side * 5.2, 0.55, 0.0), Vector3(2.1, 1.1, 2.2), Color("777d75"))
	var lintel := _box(gate, "BrokenGateLintel", Vector3(0.0, 6.0, 0.0), Vector3(12.0, 1.25, 1.8), Color("77786d"))
	lintel.rotation.z = -0.045
	var keystone := _sphere(gate, "RiverKeystone", Vector3(0.0, 5.1, 0.98), 0.72, Color("83bdb8"), 1.15)
	keystone.material_override = _painter_mat(Color("83bdb8"), 8.0, 0.2)
	var keystone_light := OmniLight3D.new()
	keystone_light.position = Vector3(0.0, 5.1, 1.1)
	keystone_light.light_color = Color("65bdb5")
	keystone_light.light_energy = 0.8
	keystone_light.omni_range = 7.0
	gate.add_child(keystone_light)
	# Fallen masonry, half-buried on both banks, makes the route feel ancient.
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var rubble := _box(self, "RiverRuinRubble", Vector3(55.0 + side * randf_range(14.0, 20.0), 0.35, -112.0 - float(i) * 7.0), Vector3(randf_range(1.8, 3.2), 0.7, randf_range(1.2, 2.4)), Color("666e68"))
		rubble.rotation.y = randf_range(-0.5, 0.5)
	# Small upright markers distinguish the old crossing from ordinary shoreline.
	for i in range(4):
		var marker_x := 43.0 + float(i) * 8.0
		var marker := _box(self, "RiverWaystone", Vector3(marker_x, 1.0, -105.0), Vector3(0.55, 2.0, 0.55), Color("657d78"))
		marker.rotation.z = randf_range(-0.08, 0.08)
	_build_river_relics()
	_build_river_treasure_chests()
	_build_river_shrine_puzzle()


func _build_whisper_grove() -> void:
	# Optional side-area east of the Silver River, connected by a readable stepping-stone path.
	var island := _sphere(self, "WhisperGroveIsland", Vector3(96.0, -0.06, -145.0), 1.0, Color("405b4d"), 0.22)
	island.scale = Vector3(19.0, 0.18, 17.0)
	island.material_override = _painter_mat(Color("405b4d"), 2.4, 0.18)
	var moss_ring := _sphere(self, "WhisperGroveMossRing", Vector3(96.0, 0.025, -145.0), 1.0, Color("526b53"), 0.08)
	moss_ring.scale = Vector3(14.5, 0.10, 12.5)
	for i in range(5):
		var step := _sphere(self, "GroveSteppingStone", Vector3(70.0 + float(i) * 5.0, 0.16, -145.0 + sin(float(i) * 0.7) * 1.8), 1.0, Color("777d72"), 0.34)
		step.scale = Vector3(2.2, 0.28, 1.65)
		step.rotation.y = -0.16 + float(i) * 0.06
	# Pale trunks and low canopies frame the clearing without blocking the route.
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var tree_pos := Vector3(96.0 + cos(angle) * 14.0, 0.0, -145.0 + sin(angle) * 12.0)
		var trunk := _box(self, "GroveSilverBirch", tree_pos + Vector3(0.0, 2.0, 0.0), Vector3(0.55, 4.0, 0.55), Color("77766b"))
		trunk.rotation.z = cos(angle) * 0.07
		var canopy := _sphere(self, "GroveMutedCanopy", tree_pos + Vector3(0.0, 4.5, 0.0), 2.4, Color("536b59"), 2.9)
		canopy.scale = Vector3(1.2, 0.82, 1.0)
		canopy.material_override = _painter_mat(Color("536b59"), 3.2, 0.16)
	# Three small lantern altars make the side area a compact exploration objective.
	var lantern_positions := [Vector3(88.0, 0.0, -139.0), Vector3(103.0, 0.0, -137.0), Vector3(96.0, 0.0, -154.0)]
	for i in range(3):
		var lantern := Node3D.new()
		lantern.name = "WhisperLantern_%d" % i
		lantern.position = lantern_positions[i]
		lantern.set_meta("lit", whisper_lantern_ids.has(i))
		add_child(lantern)
		_box(lantern, "LanternStoneBase", Vector3(0.0, 0.42, 0.0), Vector3(1.6, 0.84, 1.5), Color("666d64"))
		_box(lantern, "LanternPillar", Vector3(0.0, 1.55, 0.0), Vector3(0.58, 1.55, 0.58), Color("777b70"))
		var glow_color := Color("8ac9bc") if whisper_lantern_ids.has(i) else Color("405c58")
		var flame := _sphere(lantern, "LanternFlame", Vector3(0.0, 2.55, 0.0), 0.42, glow_color, 0.78)
		flame.material_override = _painter_mat(glow_color, 7.0, 0.22)
		var light := OmniLight3D.new()
		light.name = "LanternLight"
		light.position = Vector3(0.0, 2.65, 0.0)
		light.light_color = Color("79cbbd")
		light.light_energy = 0.9 if whisper_lantern_ids.has(i) else 0.16
		light.omni_range = 7.0
		lantern.add_child(light)
	# A distant stone arch is the grove's skyline marker.
	var arch := Node3D.new()
	arch.name = "WhisperGroveArch"
	arch.position = Vector3(96.0, 0.0, -162.0)
	add_child(arch)
	_box(arch, "GroveArchLeft", Vector3(-3.0, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), Color("686f68"))
	_box(arch, "GroveArchRight", Vector3(3.0, 2.2, 0.0), Vector3(0.8, 4.4, 0.9), Color("686f68"))
	_box(arch, "GroveArchTop", Vector3(0.0, 4.25, 0.0), Vector3(6.8, 0.8, 1.0), Color("77796d"))

	_spawn_whisper_stag_guardian()


func _spawn_whisper_stag_guardian() -> void:
	# A low-cost procedural stone spirit keeps the side quest playable while
	# the separately generated Thrixel GLB awaits canonical asset vendoring.
	var guardian := Node3D.new()
	guardian.name = "WhisperStagGuardian"
	guardian.position = Vector3(96.0, 0.0, -145.0)
	add_child(guardian)

	_box(guardian, "StagPedestal", Vector3(0.0, 0.24, 0.0), Vector3(2.5, 0.48, 2.0), Color("4a554d"))
	_box(guardian, "StagPedestalTrim", Vector3(0.0, 0.51, 0.0), Vector3(2.18, 0.08, 1.72), Color("857453"))
	var torso := _sphere(guardian, "StagStoneTorso", Vector3(0.0, 1.58, 0.0), 0.62, Color("58645a"), 1.12)
	torso.scale = Vector3(1.48, 0.88, 0.92)
	var chest := _sphere(guardian, "StagStoneChest", Vector3(0.0, 1.73, 0.42), 0.42, Color("667267"), 0.86)
	chest.scale = Vector3(0.95, 1.12, 0.82)
	var neck := _sphere(guardian, "StagStoneNeck", Vector3(0.0, 2.05, 0.48), 0.34, Color("59675e"), 0.95)
	neck.scale = Vector3(0.88, 1.45, 0.86)
	var head := _sphere(guardian, "StagStoneHead", Vector3(0.0, 2.73, 0.72), 0.34, Color("6a7468"), 0.58)
	head.scale = Vector3(1.0, 1.1, 0.9)
	var muzzle := _sphere(guardian, "StagStoneMuzzle", Vector3(0.0, 2.59, 1.0), 0.17, Color("8a8977"), 0.3)
	muzzle.scale = Vector3(1.0, 0.8, 1.25)

	for leg_data in [
		[Vector3(-0.43, 0.94, -0.32), "FrontLeft"],
		[Vector3(0.43, 0.94, -0.32), "FrontRight"],
		[Vector3(-0.43, 0.94, 0.36), "BackLeft"],
		[Vector3(0.43, 0.94, 0.36), "BackRight"]
	]:
		var leg_position: Vector3 = leg_data[0]
		var leg_name: String = leg_data[1]
		var leg := _box(guardian, "StagLeg" + leg_name, leg_position, Vector3(0.17, 0.9, 0.18), Color("46534b"))
		leg.rotation.x = -0.035 if "Front" in leg_name else 0.035
		_box(guardian, "StagHoof" + leg_name, Vector3(leg_position.x, 0.43, leg_position.z + 0.025), Vector3(0.22, 0.16, 0.24), Color("343d39"))

	_add_stag_antler_segment(guardian, "StagAntlerLeftMain", Vector3(-0.17, 2.9, 0.72), Vector3(-0.43, 3.28, 0.72), 0.065, Color("b39a68"))
	_add_stag_antler_segment(guardian, "StagAntlerLeftOuter", Vector3(-0.43, 3.28, 0.72), Vector3(-0.72, 3.48, 0.72), 0.05, Color("b39a68"))
	_add_stag_antler_segment(guardian, "StagAntlerLeftTip", Vector3(-0.43, 3.28, 0.72), Vector3(-0.46, 3.68, 0.72), 0.045, Color("c4aa74"))
	_add_stag_antler_segment(guardian, "StagAntlerLeftInner", Vector3(-0.35, 3.16, 0.72), Vector3(-0.12, 3.43, 0.72), 0.045, Color("b39a68"))
	_add_stag_antler_segment(guardian, "StagAntlerRightMain", Vector3(0.17, 2.9, 0.72), Vector3(0.43, 3.28, 0.72), 0.065, Color("b39a68"))
	_add_stag_antler_segment(guardian, "StagAntlerRightOuter", Vector3(0.43, 3.28, 0.72), Vector3(0.72, 3.48, 0.72), 0.05, Color("b39a68"))
	_add_stag_antler_segment(guardian, "StagAntlerRightTip", Vector3(0.43, 3.28, 0.72), Vector3(0.46, 3.68, 0.72), 0.045, Color("c4aa74"))
	_add_stag_antler_segment(guardian, "StagAntlerRightInner", Vector3(0.35, 3.16, 0.72), Vector3(0.12, 3.43, 0.72), 0.045, Color("b39a68"))

	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color("9debd7")
	eye_material.emission_enabled = true
	eye_material.emission = Color("58d9c0")
	eye_material.emission_energy_multiplier = 2.0
	eye_material.roughness = 0.22
	for side in [-1.0, 1.0]:
		var eye := _sphere(guardian, "StagSpiritEye", Vector3(side * 0.16, 2.74, 1.005), 0.075, Color("9debd7"))
		eye.material_override = eye_material
	var rune := _sphere(guardian, "StagPedestalRune", Vector3(0.0, 0.67, 1.02), 0.12, Color("72cfc0"))
	rune.material_override = eye_material

	# Peitoral ritual, placas de musgo e veios luminosos esculpidos na pedra.
	var chest_medallion := _sphere(guardian, "StagChestMedallion", Vector3(0.0, 1.78, 0.79), 0.19, Color("b39a68"), 0.075)
	chest_medallion.scale = Vector3(1.0, 1.0, 0.42)
	chest_medallion.material_override = eye_material
	for side in [-1.0, 1.0]:
		var shoulder_plate := _sphere(guardian, "StagShoulderPlate", Vector3(side * 0.53, 1.91, 0.18), 0.25, Color("737b6b"), 0.32)
		shoulder_plate.scale = Vector3(1.0, 0.72, 0.82)
		var shoulder_moss := _sphere(guardian, "StagShoulderMoss", Vector3(side * 0.57, 2.08, 0.18), 0.16, Color("536f59"), 0.18)
		shoulder_moss.scale = Vector3(1.25, 0.45, 0.9)
		var antler_band := _sphere(guardian, "StagAntlerBand", Vector3(side * 0.31, 3.12, 0.72), 0.085, Color("7bcbbb"), 0.12)
		antler_band.scale = Vector3(1.0, 1.0, 0.65)
		antler_band.material_override = eye_material
	# Thin inlays read as old cracks filled with spirit light, not extra armor.
	for crack_index in range(3):
		var crack := _box(guardian, "StagStoneInlay_%d" % crack_index, Vector3(-0.22 + float(crack_index) * 0.22, 1.55 + float(crack_index % 2) * 0.16, 0.56), Vector3(0.035, 0.28, 0.035), Color("72cfc0"))
		crack.rotation.z = -0.35 if crack_index % 2 == 0 else 0.42
		crack.material_override = eye_material
	var neck_collar := _sphere(guardian, "StagAncientCollar", Vector3(0.0, 2.17, 0.58), 0.34, Color("887553"), 0.11)
	neck_collar.scale = Vector3(1.08, 0.48, 0.88)
	var collar_gem := _sphere(guardian, "StagCollarGem", Vector3(0.0, 2.18, 0.91), 0.09, Color("a1ead6"), 0.16)
	collar_gem.material_override = eye_material

	var eye_glow := OmniLight3D.new()
	eye_glow.name = "StagSpiritGlow"
	eye_glow.position = Vector3(0.0, 2.72, 1.12)
	eye_glow.light_color = Color("72cfc0")
	eye_glow.light_energy = 0.55
	eye_glow.omni_range = 6.5
	guardian.add_child(eye_glow)

	var idle := create_tween().set_loops()
	idle.tween_property(guardian, "rotation:y", 0.045, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle.tween_property(guardian, "rotation:y", -0.045, 5.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_request_whisper_stag_model(guardian)


func _request_whisper_stag_model(guardian: Node3D) -> void:
	# Prefere o GLB já versionado no jogo: funciona offline e não depende do serviço.
	const LOCAL_STAG_PATH := "res://assets/plugin_imports/thrixel/ancient_stag_guardian.glb"
	if ResourceLoader.exists(LOCAL_STAG_PATH):
		var local_scene := load(LOCAL_STAG_PATH) as PackedScene
		if local_scene != null:
			var local_instance := local_scene.instantiate() as Node3D
			if local_instance != null:
				local_instance.name = "ThrixelWhisperStag"
				local_instance.position = Vector3(0.0, 0.54, 0.0)
				local_instance.scale = Vector3.ONE * 0.72
				guardian.add_child(local_instance)
				PLUGIN_ASSET_LOADER.apply_biome_moss_filter(local_instance, 0.08)
				for child in guardian.get_children():
					if child is MeshInstance3D and child.name not in ["StagPedestal", "StagPedestalTrim"]:
						child.visible = false
				print("THRIXEL_STAG_LOCAL_MODEL_LOADED")
				return
	# Fallback online para instalações antigas que ainda não possuem o GLB local.
	const STAG_URL := "https://api.thrixel.com/api/v1/10f1f722-53d8-4ca0-b99b-e0e687bc8fec/download?format=glb&quality=full&texture_size=1024"
	const CACHE_PATH := "user://cache/whisper_stag.glb"
	if FileAccess.file_exists(CACHE_PATH):
		var cached := FileAccess.open(CACHE_PATH, FileAccess.READ)
		if cached and _apply_whisper_stag_model(cached.get_buffer(cached.get_length()), guardian):
			return
	var request := HTTPRequest.new()
	request.name = "WhisperStagModelRequest"
	request.timeout = 30.0
	guardian.add_child(request)
	request.request_completed.connect(_on_whisper_stag_model_downloaded.bind(guardian, request))
	var request_error := request.request(STAG_URL)
	if request_error != OK:
		push_warning("Não foi possível iniciar o download do Guardião Cervo: %s" % request_error)
		request.queue_free()

func _on_whisper_stag_model_downloaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, guardian: Node3D, request: HTTPRequest) -> void:
	if is_instance_valid(request):
		request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.is_empty():
		push_warning("O Guardião Cervo 3D não pôde ser baixado; mantendo o modelo local.")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://cache"))
	var cache_file := FileAccess.open("user://cache/whisper_stag.glb", FileAccess.WRITE)
	if cache_file:
		cache_file.store_buffer(body)
	_apply_whisper_stag_model(body, guardian)


func _apply_whisper_stag_model(data: PackedByteArray, guardian: Node3D) -> bool:
	if data.is_empty() or not is_instance_valid(guardian):
		return false
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var parse_error := gltf.append_from_buffer(data, "", state)
	if parse_error != OK:
		push_warning("O modelo GLB do Guardião Cervo não pôde ser interpretado.")
		return false
	var imported := gltf.generate_scene(state)
	if imported == null:
		return false
	imported.name = "ThrixelWhisperStag"
	imported.position = Vector3(0.0, 0.54, 0.0)
	guardian.add_child(imported)
	# Keep the stone pedestal and hide only the temporary procedural animal.
	for child in guardian.get_children():
		if child is MeshInstance3D and child.name not in ["StagPedestal", "StagPedestalTrim"]:
			child.visible = false
	return true


func _add_stag_antler_segment(parent: Node3D, segment_name: String, start: Vector3, finish: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var direction := finish - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.52
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 8
	var segment := MeshInstance3D.new()
	segment.name = segment_name
	segment.mesh = mesh
	segment.position = (start + finish) * 0.5
	segment.rotation.z = atan2(-direction.x, direction.y)
	segment.material_override = _material_for_surface("StagAntler", color)
	parent.add_child(segment)
	return segment

func _build_river_treasure_chests() -> void:
	# Three optional caches reward exploration on both banks and near the old gate.
	var positions := [Vector3(39.0, 0.0, -137.0), Vector3(91.0, 0.0, -115.0), Vector3(62.0, 0.0, -164.0)]
	var plugin_coffers_loaded := 0
	for i in range(positions.size()):
		var chest := Node3D.new()
		chest.name = "RiverTreasureChest_%d" % i
		chest.position = positions[i]
		chest.set_meta("opened", river_chest_ids.has(i))
		add_child(chest)
		# Prefer the real Thrixel Silver River coffer; retain the original handcrafted
		# chest as a safe fallback if the optional plugin model is unavailable.
		var coffer_scene := PLUGIN_ASSET_LOADER.load_optional_scene("thrixel_river_coffer")
		var coffer_instance: Node3D = null
		if coffer_scene != null:
			coffer_instance = coffer_scene.instantiate() as Node3D
		if coffer_instance != null:
			plugin_coffers_loaded += 1
			coffer_instance.name = "ThrixelSilverRiverCoffer"
			coffer_instance.scale = Vector3.ONE * 1.6
			chest.add_child(coffer_instance)
			PLUGIN_ASSET_LOADER.apply_biome_moss_filter(coffer_instance, 0.16)
			if river_chest_ids.has(i):
				var saved_lid := coffer_instance.find_child("hinged_lid", true, false) as Node3D
				if saved_lid != null:
					saved_lid.rotation.x = -1.05
				for clasp_name in ["left_clasp", "right_clasp"]:
					var saved_clasp := coffer_instance.find_child(clasp_name, true, false) as Node3D
					if saved_clasp != null:
						saved_clasp.visible = false
		else:
			_box(chest, "ChestBase", Vector3(0.0, 0.48, 0.0), Vector3(1.45, 0.86, 0.92), Color("465b5b"))
			_box(chest, "ChestFrontBand", Vector3(0.0, 0.5, 0.48), Vector3(1.52, 0.16, 0.12), Color("b49a63"))
			_box(chest, "ChestLeftBand", Vector3(-0.54, 0.52, 0.0), Vector3(0.12, 0.95, 0.98), Color("a78d5e"))
			_box(chest, "ChestRightBand", Vector3(0.54, 0.52, 0.0), Vector3(0.12, 0.95, 0.98), Color("a78d5e"))
			var lid_pivot := Node3D.new()
			lid_pivot.name = "ChestLidPivot"
			lid_pivot.position = Vector3(0.0, 0.88, -0.42)
			chest.add_child(lid_pivot)
			_box(lid_pivot, "ChestLid", Vector3(0.0, 0.18, 0.42), Vector3(1.48, 0.42, 0.92), Color("536d69"))
			_box(chest, "ChestClasp", Vector3(0.0, 0.63, 0.54), Vector3(0.22, 0.3, 0.12), Color("d1b36f"))
			if river_chest_ids.has(i):
				lid_pivot.rotation.x = -1.05
				var fallback_clasp := chest.get_node_or_null("ChestClasp") as Node3D
				if fallback_clasp != null:
					fallback_clasp.visible = false
		var glow := _sphere(chest, "ChestGlow", Vector3(0.0, 1.35, 0.0), 0.22, Color("8fd8ca"), 0.34)
		glow.material_override = _painter_mat(Color("8fd8ca"), 8.0, 0.28)
		glow.visible = not river_chest_ids.has(i)
		var light := OmniLight3D.new()
		light.name = "ChestGlowLight"
		light.position = Vector3(0.0, 1.45, 0.0)
		light.light_color = Color("72c9bd")
		light.light_energy = 0.65 if not river_chest_ids.has(i) else 0.0
		light.omni_range = 4.0
		chest.add_child(light)
	print("THRIXEL_SILVER_RIVER_COFFER_PLACED: ", plugin_coffers_loaded)
func _build_river_shrine_puzzle() -> void:
	# O modelo Thrixel vira a estrutura real do puzzle; os anéis e recompensas continuam ligados ao save antigo.
	var shrine := Node3D.new()
	shrine.name = "RiverShrinePuzzle"
	shrine.position = Vector3(82.0, 0.0, -143.0)
	shrine.set_meta("solved", river_shrine_solved)
	add_child(shrine)

	var shrine_scene := PLUGIN_ASSET_LOADER.load_optional_scene("thrixel_way_shrine")
	var shrine_model: Node3D = null
	if shrine_scene != null:
		shrine_model = shrine_scene.instantiate() as Node3D
	if shrine_model != null:
		shrine_model.name = "ThrixelRiverShrine"
		shrine.add_child(shrine_model)
		PLUGIN_ASSET_LOADER.apply_biome_moss_filter(shrine_model, 0.14)
		var shrine_body := shrine_model.find_child("Shrine_Static_Body", true, false) as MeshInstance3D
		if shrine_body != null:
			_add_imported_model_collisions(shrine_body)
		print("THRIXEL_SHRINE_PUZZLE_MODEL_ATTACHED: 1")
	else:
		_box(shrine, "PuzzlePlinth", Vector3(0.0, 0.48, 0.0), Vector3(3.2, 0.96, 2.0), Color("56666a"))
		_box(shrine, "PuzzleBackplate", Vector3(0.0, 2.25, -0.72), Vector3(2.65, 2.65, 0.32), Color("3d555b"))
		print("THRIXEL_SHRINE_PUZZLE_MODEL_ATTACHED: 0")

	for i in range(3):
		var ring_node := Node3D.new()
		ring_node.name = "PuzzleRing_%d" % i
		ring_node.position = Vector3(0.0, 1.12 if shrine_model != null else 2.25, -0.72 if shrine_model != null else -0.48 + float(i) * 0.025)
		ring_node.rotation_degrees.x = 90.0
		ring_node.rotation.z = float(river_puzzle_ring_steps[i]) * PI * 0.5
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.42 + float(i) * 0.24
		ring_mesh.outer_radius = ring_mesh.inner_radius + 0.09
		ring_mesh.rings = 32
		ring_mesh.ring_segments = 8
		var ring := MeshInstance3D.new()
		ring.name = "RingMesh"
		ring.mesh = ring_mesh
		ring.material_override = _painter_mat([Color("9bc7c0"), Color("7caaa7"), Color("c0b58d")][i], 7.0, 0.16)
		ring_node.add_child(ring)
		var marker := _sphere(ring_node, "RingMarker", Vector3(0.0, 0.0, -ring_mesh.outer_radius - 0.12), 0.105, Color("b9e9dd"), 0.16)
		marker.material_override = _painter_mat(Color("b9e9dd"), 8.0, 0.24)
		shrine.add_child(ring_node)

	if shrine_model == null:
		var lever := Node3D.new()
		lever.name = "PuzzleLever"
		lever.position = Vector3(1.48, 1.05, 0.0)
		shrine.add_child(lever)
		_box(lever, "LeverBase", Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.3, 0.42), Color("756b51"))
		var fallback_lever_arm := _box(lever, "lever_arm", Vector3(0.0, 0.48, 0.0), Vector3(0.16, 1.0, 0.18), Color("9a8058"))
		fallback_lever_arm.rotation.z = -0.35
		var drawer := Node3D.new()
		drawer.name = "PuzzleOfferingDrawer"
		drawer.position = Vector3(0.0, 1.0, 0.95)
		shrine.add_child(drawer)
		_box(drawer, "DrawerBody", Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.45, 0.55), Color("35464a"))
		var fallback_drawer_lid := _box(drawer, "drawer_lid", Vector3(0.0, 0.28, -0.2), Vector3(1.08, 0.12, 0.62), Color("788a83"))
		fallback_drawer_lid.rotation.x = -0.08

	var crystal_position := Vector3(0.0, 0.92, 0.82) if shrine_model != null else Vector3(0.0, 1.55, 1.05)
	var crystal := _sphere(shrine, "PuzzleRewardCrystal", crystal_position, 0.28, Color("9b4e62"), 0.5)
	crystal.material_override = _painter_mat(Color("9b4e62"), 8.0, 0.22)
	crystal.visible = river_shrine_solved
	var clue := Label3D.new()
	clue.name = "PuzzleSequenceClue"
	clue.text = "MARÉ: I  •  III  •  II"
	clue.position = Vector3(0.0, 2.5 if shrine_model != null else 3.95, 0.05)
	clue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	clue.font_size = 30
	clue.modulate = Color("b8dcd5")
	shrine.add_child(clue)
	var glow := OmniLight3D.new()
	glow.name = "PuzzleGlow"
	glow.position = Vector3(0.0, 1.2 if shrine_model != null else 2.3, 0.2)
	glow.light_color = Color("70c7c0")
	glow.light_energy = 0.85 if not river_shrine_solved else 1.35
	glow.omni_range = 8.0
	shrine.add_child(glow)
	if river_shrine_solved:
		var solved_lever_arm := shrine.find_child("lever_arm", true, false) as Node3D
		var solved_drawer_lid := shrine.find_child("drawer_lid", true, false) as Node3D
		if solved_lever_arm != null:
			solved_lever_arm.rotation.z = -0.85
		if solved_drawer_lid != null:
			solved_drawer_lid.rotation.x = -1.1


func _build_river_relics() -> void:
	# Optional discoveries reward exploration and persist independently of the main quest.
	var relic_positions := [Vector3(39.0, 0.0, -111.0), Vector3(70.0, 0.0, -151.0), Vector3(88.0, 0.0, -127.0)]
	for i in range(relic_positions.size()):
		var relic := Node3D.new()
		relic.name = "RiverMemoryRelic_%d" % i
		relic.position = relic_positions[i]
		relic.set_meta("relic_id", i)
		relic.set_meta("collected", river_relic_ids.has(i))
		add_child(relic)
		var plinth := _box(relic, "RelicPlinth", Vector3(0.0, 0.42, 0.0), Vector3(1.15, 0.84, 1.15), Color("626f6c"))
		plinth.rotation.y = 0.18 * float(i)
		var crystal := _sphere(relic, "RiverMemoryCrystal", Vector3(0.0, 1.35, 0.0), 0.38, Color("91d9d0"), 0.72)
		crystal.material_override = _painter_mat(Color("91d9d0"), 8.0, 0.22)
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, 1.55, 0.0)
		light.light_color = Color("65c9c0")
		light.light_energy = 0.65
		light.omni_range = 4.5
		relic.add_child(light)
		var sign := Label3D.new()
		sign.text = "ECO DO RIO"
		sign.position = Vector3(0.0, 2.05, 0.0)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.font_size = 28
		sign.modulate = Color("c3e8df")
		relic.add_child(sign)
		relic.visible = not river_relic_ids.has(i)

func _make_person(label: String, pos: Vector3, is_master := false) -> Node3D:
	var root := Node3D.new()
	root.name = label
	root.position = pos
	add_child(root)
	var tunic := Color("4e7180") if is_master else Color("a66a53")
	_sphere(root,"Body",Vector3(0,0.95,0),0.48,tunic,1.25)
	_sphere(root,"Head",Vector3(0,1.85,0),0.48,Color("d6a77c"),0.95)
	_sphere(root,"Hood",Vector3(0,2.25,-0.08),0.53,Color("34434a") if is_master else Color("5b493b"),0.55)
	_box(root,"Legs",Vector3(0,0.28,0),Vector3(0.55,0.55,0.42),Color("403a38"))
	return root

func _build_npcs() -> void:
	var npc := _make_person("Mestre Azulan",Vector3(2,0,-4),true)
	npc.set_meta("interact_name","Mestre Azulan")
	var marker := _sphere(npc,"QuestMarker",Vector3(0,3.0,0),0.16,Color("e8bd65"))
	marker.name = "QuestMarker"
	var sign := Label3D.new()
	sign.text = "MESTRE AZULAN"
	sign.position = Vector3(0,3.5,0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 48
	sign.modulate = Color("f4dfb3")
	npc.add_child(sign)
	var river_guardian := _make_person("Guardião do Rio", Vector3(74.0, 0.0, -127.0), true)
	river_guardian.set_meta("interact_name", "Guardião do Rio")
	var river_sign := Label3D.new()
	river_sign.text = "GUARDIÃO DO RIO"
	river_sign.position = Vector3(0.0, 3.5, 0.0)
	river_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	river_sign.font_size = 42
	river_sign.modulate = Color("b7e0d9")
	river_guardian.add_child(river_sign)
	# A herbalist gives the first settlement a useful, repeatable supply stop.
	var herbalist := _make_person("Nara Herbalista", Vector3(-112.0, 0.0, 78.0), false)
	var herbalist_body := herbalist.get_node_or_null("Body") as MeshInstance3D
	if herbalist_body:
		herbalist_body.material_override = _painter_mat(Color("718b65"), 0.0, 0.82)
	herbalist.set_meta("interact_name", "Nara Herbalista")
	_box(herbalist, "HerbSatchel", Vector3(0.42, 0.9, -0.12), Vector3(0.42, 0.58, 0.34), Color("8c7048"))
	var herbalist_sign := Label3D.new()
	herbalist_sign.text = "NARA • ERVAS E POÇÕES"
	herbalist_sign.position = Vector3(0.0, 3.5, 0.0)
	herbalist_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	herbalist_sign.font_size = 38
	herbalist_sign.modulate = Color("c7e0ad")
	herbalist.add_child(herbalist_sign)
	# A compact alchemy bench turns gathered swamp herbs into a useful field potion.
	var alchemy_bench := Node3D.new()
	alchemy_bench.name = "BancadaDeAlquimia"
	alchemy_bench.position = Vector3(-104.0, 0.0, 84.0)
	alchemy_bench.set_meta("interact_name", "Bancada de Alquimia")
	add_child(alchemy_bench)
	_box(alchemy_bench, "AlchemyBenchTop", Vector3(0.0, 1.0, 0.0), Vector3(2.8, 0.22, 1.5), Color("594b3e"))
	for leg_x in [-1.1, 1.1]:
		for leg_z in [-0.5, 0.5]:
			_box(alchemy_bench, "AlchemyBenchLeg", Vector3(leg_x, 0.48, leg_z), Vector3(0.18, 0.95, 0.18), Color("40372f"))
	var alchemy_flask := _sphere(alchemy_bench, "AlchemyFlask", Vector3(0.0, 1.48, 0.0), 0.38, Color("78b68c"), 1.8)
	alchemy_flask.scale = Vector3(0.72, 1.0, 0.72)
	alchemy_flask.material_override = _painter_mat(Color("78b68c"), 3.0, 0.18)
	var alchemy_sign := Label3D.new()
	alchemy_sign.text = "ALQUIMIA"
	alchemy_sign.position = Vector3(0.0, 2.35, 0.0)
	alchemy_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alchemy_sign.font_size = 34
	alchemy_sign.modulate = Color("b8dfc0")
	alchemy_bench.add_child(alchemy_sign)
	# Visual provisório procedural da Princesa de Azulan no pátio do castelo; o modelo definitivo da elfa ainda será integrado.
	var princess := _make_person("Princesa de Azulan", Vector3(247.0, 0.0, -286.0), false)
	var princess_body := princess.get_node_or_null("Body") as MeshInstance3D
	if princess_body:
		princess_body.material_override = _painter_mat(Color("7c4a63"), 0.0, 0.8)
	var princess_crown := _sphere(princess, "CoroaReal", Vector3(0.0, 2.35, 0.0), 0.2, Color("d8b355"), 2.2)
	princess_crown.scale = Vector3(1.0, 0.6, 1.0)
	princess_crown.material_override = _painter_mat(Color("d8b355"), 4.2, 0.08, 12, Color("6b5426"))
	princess.set_meta("interact_name", "Princesa de Azulan")
	var princess_sign := Label3D.new()
	princess_sign.text = "PRINCESA DE AZULAN"
	princess_sign.position = Vector3(0.0, 3.3, 0.0)
	princess_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	princess_sign.font_size = 40
	princess_sign.modulate = Color("e3c1d4")
	princess.add_child(princess_sign)
	# Mercado da Vila do Moinho: compra ervas e orelhas e vende poções, dando uso econômico ao que se coleta.
	var merchant := _make_person("Mercador Otílio", Vector3(-236.0, 0.0, 116.0), false)
	var merchant_body := merchant.get_node_or_null("Body") as MeshInstance3D
	if merchant_body:
		merchant_body.material_override = _painter_mat(Color("8a6d3f"), 0.0, 0.8)
	merchant.set_meta("interact_name", "Mercador Otílio")
	var merchant_crate := _box(merchant, "MerchantCrate", Vector3(0.55, 0.35, 0.4), Vector3(0.7, 0.7, 0.7), Color("6d5233"))
	merchant_crate.material_override = _painter_mat(Color("6d5233"), 4.0, 0.10, 4, Color("4a3524"))
	var merchant_awning := _box(merchant, "MerchantAwning", Vector3(0.0, 2.55, 0.55), Vector3(2.2, 0.14, 1.6), Color("7a4a38"))
	merchant_awning.material_override = _painter_mat(Color("7a4a38"), 3.4, 0.12, 7, Color("54352c"))
	var merchant_sign := Label3D.new()
	merchant_sign.text = "MERCADO DO MOINHO"
	merchant_sign.position = Vector3(0.0, 3.3, 0.0)
	merchant_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	merchant_sign.font_size = 40
	merchant_sign.modulate = Color("e8d5a3")
	merchant.add_child(merchant_sign)

func _build_enemies() -> void:
	for i in range(6):
		var e := CharacterBody3D.new()
		e.set_script(ENEMY_SCRIPT)
		e.name = "Goblin_%d" % i
		e.position = Vector3(randf_range(-18,18),0,randf_range(-24,-9))
		e.set("enemy_kind", i % 3)
		add_child(e)
		enemies.append(e)
	var boss := CharacterBody3D.new()
	boss.set_script(ENEMY_SCRIPT)
	boss.name = "Guardiao_da_Cicatriz"
	boss.position = Vector3(0, 0, -39)
	boss.set("enemy_kind", 3)
	add_child(boss)
	enemies.append(boss)
	if quest_stage >= 4: boss.visible = false; boss.set_physics_process(false)
	for i in range(5):
		var mireling := CharacterBody3D.new()
		mireling.set_script(ENEMY_SCRIPT)
		mireling.name = "Mireling_%d" % i
		mireling.position = Vector3(randf_range(-24.0, 24.0), 0.0, randf_range(-110.0, -72.0))
		mireling.set("enemy_kind", 2 if i % 2 == 0 else 1)
		add_child(mireling)
		enemies.append(mireling)
	var witch := CharacterBody3D.new()
	witch.set_script(ENEMY_SCRIPT)
	witch.name = "Bruxa_do_Pantano"
	witch.position = Vector3(0.0, 0.0, -119.0)
	witch.set("enemy_kind", 4)
	add_child(witch)
	enemies.append(witch)
	if quest_stage >= 7: witch.visible = false; witch.set_physics_process(false)
	var leviathan := CharacterBody3D.new()
	leviathan.set_script(ENEMY_SCRIPT)
	leviathan.name = "Leviata_do_Lodo"
	leviathan.position = Vector3(55.0, 0.0, -143.0)
	leviathan.set("enemy_kind", 6)
	add_child(leviathan)
	leviathan.set("hp", river_boss_hp)
	leviathan.call("sync_boss_phase")
	enemies.append(leviathan)
	if quest_stage < 12 or quest_stage >= 13:
		leviathan.visible = false
		leviathan.set_physics_process(false)
	for i in range(4):
		var river_knight := CharacterBody3D.new()
		river_knight.set_script(ENEMY_SCRIPT)
		river_knight.name = "Cavaleiro_Afogado_%d" % i
		river_knight.position = Vector3(48.0 + float(i % 2) * 13.0, 0.0, -116.0 - float(i / 2) * 17.0)
		river_knight.set("enemy_kind", 5)
		add_child(river_knight)
		enemies.append(river_knight)
		if quest_stage >= 11:
			river_knight.visible = false
			river_knight.set_physics_process(false)
	# Vigia opcional da Floresta Ancestral: criatura original, sem alterar as missões principais.
	var root_warden := CharacterBody3D.new()
	root_warden.set_script(ENEMY_SCRIPT)
	root_warden.name = "Vigia_das_Raizes"
	root_warden.position = Vector3(-169.0, 0.0, -137.0)
	root_warden.set("enemy_kind", 9)
	add_child(root_warden)
	enemies.append(root_warden)
	if frontier_hunt_ids.has(0):
		root_warden.visible = false
		root_warden.set_physics_process(false)
	# Corvos Glaciais rondam os cristais da Montanha Gelada; encontro opcional.
	for i in range(2):
		var ice_raven := CharacterBody3D.new()
		ice_raven.set_script(ENEMY_SCRIPT)
		ice_raven.name = "Corvo_Glacial_%d" % i
		ice_raven.position = Vector3(-179.0 + float(i) * 26.0, 0.0, -267.0 - float(i) * 12.0)
		ice_raven.set("enemy_kind", 10)
		add_child(ice_raven)
		enemies.append(ice_raven)
		if frontier_hunt_ids.has(i + 1):
			ice_raven.visible = false
			ice_raven.set_physics_process(false)
	var final_boss := CharacterBody3D.new()
	final_boss.set_script(ENEMY_SCRIPT)
	final_boss.name = "Silencio_Cinzento"
	final_boss.position = Vector3(112.0, 0.0, -382.0)
	final_boss.set("enemy_kind", 11)
	add_child(final_boss)
	final_boss.set("hp", final_boss_hp)
	final_boss.call("sync_boss_phase")
	enemies.append(final_boss)
	if quest_stage != 21:
		final_boss.visible = false
		final_boss.set_physics_process(false)
	# Espectros opcionais guardam as margens do Rio Prateado; não contam para a missão dos cavaleiros.
	for i in range(2):
		var wraith := CharacterBody3D.new()
		wraith.set_script(ENEMY_SCRIPT)
		wraith.name = "Espectro_Afogado_%d" % i
		wraith.position = Vector3(69.0 + float(i) * 11.0, 0.0, -127.0 - float(i) * 9.0)
		wraith.set("enemy_kind", 7)
		add_child(wraith)
		enemies.append(wraith)
		if quest_stage < 9:
			wraith.visible = false
			wraith.set_physics_process(false)
	# Caranguejos de Prata patrulham as águas rasas; encontros opcionais do Capítulo II.
	for i in range(2):
		var crab := CharacterBody3D.new()
		crab.set_script(ENEMY_SCRIPT)
		crab.name = "Caranguejo_de_Prata_%d" % i
		crab.position = Vector3(38.0 + float(i) * 27.0, 0.0, -103.0 - float(i) * 13.0)
		crab.set("enemy_kind", 8)
		add_child(crab)
		enemies.append(crab)
		if quest_stage < 9:
			crab.visible = false
			crab.set_physics_process(false)

func _get_player_level() -> int:
	return 1 + int(maxi(0, xp) / 100)

func _xp_needed_for_next_level() -> int:
	return _get_player_level() * 100

func _attribute_points_available() -> int:
	return maxi(0, _get_player_level() - 1 - attr_strength - attr_vigor - attr_stamina)

func _spend_attribute(which: String) -> void:
	if _attribute_points_available() <= 0:
		menu_feedback.text = "SEM PONTOS DE ATRIBUTO. SUBA DE NÍVEL."
		return
	match which:
		"forca":
			if attr_strength >= ATTRIBUTE_MAX: return
			attr_strength += 1
		"vigor":
			if attr_vigor >= ATTRIBUTE_MAX: return
			attr_vigor += 1
		"folego":
			if attr_stamina >= ATTRIBUTE_MAX: return
			attr_stamina += 1
		_:
			return
	_refresh_player_stats()
	_save_game()
	_show_menu_page("skills")
	menu_feedback.text = "ATRIBUTO AUMENTADO."

func _refresh_player_stats(levels_gained: int = 0) -> void:
	if not is_instance_valid(player): return
	var level := _get_player_level()
	player.max_hp = 100 + (level - 1) * 12 + armor_level * 20 + attr_vigor * 6
	player.armor_level = armor_level
	player.attack_damage = 35 + weapon_level * 10 + (level - 1) * 3 + attr_strength * 2
	player.stamina_regen_bonus = float(attr_stamina) * 1.5
	if levels_gained > 0:
		player.hp = mini(player.max_hp, player.hp + 25 * levels_gained)
		player_health_changed(player.hp, player.max_hp)

func _grant_xp(amount: int) -> void:
	if amount <= 0: return
	var previous_level := _get_player_level()
	xp = maxi(0, xp + amount)
	var current_level := _get_player_level()
	var levels_gained := current_level - previous_level
	_refresh_player_stats(levels_gained)
	if levels_gained > 0 and is_instance_valid(toast_label):
		toast_label.text = "NÍVEL %d! +%d vida máxima • +%d dano • +%d cura • +%d ponto(s) de atributo" % [current_level, 12 * levels_gained, 3 * levels_gained, 25 * levels_gained, levels_gained]
	_update_inventory()

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Tobi"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0,0,15)
	player.set("world", self)
	var level := _get_player_level()
	player.max_hp = 100 + (level - 1) * 12 + armor_level * 20 + attr_vigor * 6
	player.armor_level = armor_level
	player.attack_damage = 35 + weapon_level * 10 + (level - 1) * 3 + attr_strength * 2
	player.stamina_regen_bonus = float(attr_stamina) * 1.5
	add_child(player)


func _build_hud() -> void:
	var level: int = _get_player_level()
	var current_level_xp: int = xp - ((level - 1) * 100)
	var xp_needed: int = _xp_needed_for_next_level()
	hud = CanvasLayer.new()
	hud.name = "GameHUD"
	hud.layer = 90
	hud.visible = true
	add_child(hud)

	# A consistent dark-fantasy UI skin: warm parchment text, muted stone panels
	# and restrained amber/teal accents. All controls remain native Godot UI.
	var ui_theme := Theme.new()
	ui_theme.set_color("font_color", "Label", Color("e8e0cf"))
	ui_theme.set_color("font_shadow_color", "Label", Color(0.02, 0.025, 0.025, 0.9))
	ui_theme.set_constant("shadow_offset_x", "Label", 1)
	ui_theme.set_constant("shadow_offset_y", "Label", 1)
	ui_theme.set_color("font_color", "Button", Color("f0e7d4"))
	ui_theme.set_color("font_hover_color", "Button", Color("fff2cf"))
	ui_theme.set_color("font_pressed_color", "Button", Color("d8bd8b"))
	ui_theme.set_font_size("font_size", "Button", 12)
	var ui_root := Control.new()
	ui_root.name = "HUDRoot"
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.theme = ui_theme
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.z_index = 1
	hud.add_child(ui_root)

	# Interface limpa e arredondada: vidro escuro, borda dourada fina e cantos
	# suaves. Sem molduras de madeira/pedra nos botões nem nos painéis.
	var quest_panel_style := HUD_STYLE.panel_box(0.88, 14, 1)
	var status_panel_style := HUD_STYLE.panel_box(0.88, 14, 1)
	var progress_panel_style := HUD_STYLE.panel_box(0.84, 12, 1)
	progress_panel_style.content_margin_top = 4.0
	progress_panel_style.content_margin_bottom = 4.0
	var button_normal := HUD_STYLE.round_button_box(Color(0.055, 0.075, 0.085, 0.80), HUD_STYLE.GOLD, 18)
	var button_hover := HUD_STYLE.round_button_box(Color(0.10, 0.14, 0.15, 0.92), HUD_STYLE.GOLD_BRIGHT, 18)
	var button_pressed := HUD_STYLE.round_button_box(Color(0.16, 0.13, 0.09, 0.96), HUD_STYLE.GOLD_BRIGHT, 18)
	ui_theme.set_stylebox("normal", "Button", button_normal)
	ui_theme.set_stylebox("hover", "Button", button_hover)
	ui_theme.set_stylebox("pressed", "Button", button_pressed)
	ui_theme.set_stylebox("disabled", "Button", button_normal)

	# Quest card — compact hierarchy instead of a large block of plain text.
	var quest_panel := PanelContainer.new()
	quest_panel.name = "QuestCard"
	quest_panel.position = Vector2(18, 16)
	var hud_viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var hud_compact := hud_viewport_size.x < 700.0
	quest_panel.custom_minimum_size = Vector2(minf(330.0, maxf(248.0, hud_viewport_size.x * 0.78)), 112 if not hud_compact else 104)
	quest_panel.size = quest_panel.custom_minimum_size
	quest_panel.add_theme_stylebox_override("panel", quest_panel_style)
	ui_root.add_child(quest_panel)
	var quest_box := VBoxContainer.new()
	quest_box.add_theme_constant_override("separation", 5)
	quest_panel.add_child(quest_box)
	var title := Label.new()
	title.text = "TOBI  &  BREU"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_constant_override("outline_size", 2)
	title.add_theme_color_override("font_outline_color", Color(0.015, 0.012, 0.008, 0.95))
	title.add_theme_color_override("font_color", Color("d8b77c"))
	quest_box.add_child(title)
	var quest_kicker := Label.new()
	quest_kicker.text = "DARK FANTASY   •   JORNADA ATUAL"
	quest_kicker.add_theme_font_size_override("font_size", 9)
	quest_kicker.add_theme_color_override("font_color", Color("8e9a8d"))
	quest_box.add_child(quest_kicker)
	quest_label = Label.new()
	quest_label.text = quest_text
	quest_label.add_theme_font_size_override("font_size", 15)
	quest_label.add_theme_color_override("font_color", Color("eee5d3"))
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_box.add_child(quest_label)
	objective_label = Label.new()
	objective_label.text = "Objetivo: encontre Mestre Azulan"
	objective_label.add_theme_font_size_override("font_size", 12)
	objective_label.add_theme_color_override("font_color", Color("c6b18b"))
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_box.add_child(objective_label)

	# Player status card with distinct health and stamina tracks.
	var status_panel := PanelContainer.new()
	status_panel.name = "PlayerStatusCard"
	status_panel.position = Vector2(18, 138)
	status_panel.custom_minimum_size = Vector2(minf(260.0, maxf(224.0, hud_viewport_size.x * 0.72)), 78 if not hud_compact else 72)
	status_panel.size = status_panel.custom_minimum_size
	status_panel.add_theme_stylebox_override("panel", status_panel_style)
	ui_root.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 3)
	status_panel.add_child(status_box)
	var status_head := HBoxContainer.new()
	status_box.add_child(status_head)
	health_label = Label.new()
	health_label.text = "TOBI  •  VIDA"
	health_label.add_theme_font_size_override("font_size", 11)
	health_label.add_theme_color_override("font_color", Color("e6c9a0"))
	status_head.add_child(health_label)
	var status_spacer := Control.new()
	status_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_head.add_child(status_spacer)
	health_value_label = Label.new()
	health_value_label.text = "%d / %d" % [player.hp, player.max_hp]
	health_value_label.add_theme_font_size_override("font_size", 10)
	health_value_label.add_theme_color_override("font_color", Color("e8e0cf"))
	health_value_label.name = "HealthValue"
	status_head.add_child(health_value_label)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(minf(230.0, maxf(194.0, hud_viewport_size.x * 0.64)), 16)
	health_bar.max_value = player.max_hp
	health_bar.value = player.hp
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", _hud_bar_frame_style())
	health_bar.add_theme_stylebox_override("fill", _hud_bar_fill_style(HUD_HEALTH_TEXTURE))
	status_box.add_child(health_bar)
	stamina_bar = ProgressBar.new()
	stamina_bar.custom_minimum_size = Vector2(minf(230.0, maxf(194.0, hud_viewport_size.x * 0.64)), 9)
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.add_theme_stylebox_override("background", _hud_bar_frame_style())
	stamina_bar.add_theme_stylebox_override("fill", _hud_bar_fill_style(HUD_STAMINA_TEXTURE))
	status_box.add_child(stamina_bar)

	# Level and resources are grouped into one small readable strip.
	var progress_panel := PanelContainer.new()
	progress_panel.name = "ProgressCard"
	progress_panel.position = Vector2(18, 224)
	progress_panel.custom_minimum_size = Vector2(minf(260.0, maxf(224.0, hud_viewport_size.x * 0.72)), 58)
	progress_panel.size = progress_panel.custom_minimum_size
	progress_panel.add_theme_stylebox_override("panel", progress_panel_style)
	ui_root.add_child(progress_panel)
	var progress_box := VBoxContainer.new()
	progress_box.add_theme_constant_override("separation", 3)
	progress_panel.add_child(progress_box)
	xp_label = Label.new()
	xp_label.text = "NÍVEL %d   •   %d / %d XP" % [level, current_level_xp, xp_needed - ((level - 1) * 100)]
	xp_label.add_theme_font_size_override("font_size", 11)
	xp_label.add_theme_color_override("font_color", Color("d8b77c"))
	progress_box.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.max_value = maxi(1, xp_needed - ((level - 1) * 100))
	xp_bar.value = current_level_xp
	xp_bar.custom_minimum_size = Vector2(minf(230.0, maxf(194.0, hud_viewport_size.x * 0.64)), 10)
	xp_bar.show_percentage = false
	xp_bar.add_theme_stylebox_override("background", _hud_bar_frame_style())
	xp_bar.add_theme_stylebox_override("fill", _hud_bar_fill_style(HUD_XP_TEXTURE))
	progress_box.add_child(xp_bar)
	inventory_label = Label.new()
	inventory_label.text = "POÇÕES %d  •  FRAG. %d  •  ESPADA +%d" % [potions, shards, weapon_level]
	inventory_label.add_theme_font_size_override("font_size", 9)
	inventory_label.add_theme_color_override("font_color", Color("b9c1b5"))
	progress_box.add_child(inventory_label)

	# Boss encounter bar stays centered and only appears during the boss quest.
	boss_hud_panel = PanelContainer.new()
	boss_hud_panel.name = "BossHealthCard"
	boss_hud_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_hud_panel.position = Vector2(-180, 14)
	boss_hud_panel.custom_minimum_size = Vector2(360, 54)
	boss_hud_panel.visible = false
	boss_hud_panel.add_theme_stylebox_override("panel", progress_panel_style)
	ui_root.add_child(boss_hud_panel)
	var boss_box := VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 3)
	boss_hud_panel.add_child(boss_box)
	boss_health_label = Label.new()
	boss_health_label.text = "LEVIATÃ DO LODO"
	boss_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_health_label.add_theme_font_size_override("font_size", 12)
	boss_health_label.add_theme_color_override("font_color", Color("d99a83"))
	boss_box.add_child(boss_health_label)
	boss_health_bar = ProgressBar.new()
	boss_health_bar.max_value = 680
	boss_health_bar.value = 680
	boss_health_bar.custom_minimum_size = Vector2(330, 10)
	boss_health_bar.show_percentage = false
	boss_health_bar.add_theme_stylebox_override("background", _hud_bar_frame_style())
	boss_health_bar.add_theme_stylebox_override("fill", _hud_bar_fill_style(HUD_BOSS_TEXTURE))
	boss_box.add_child(boss_health_bar)

	combo_label = Label.new()
	combo_label.name = "ComboLabel"
	combo_label.position = Vector2(18, 302)
	combo_label.text = "COMBO  •  pronto"
	combo_label.add_theme_font_size_override("font_size", 10)
	combo_label.add_theme_color_override("font_color", Color("d8b77c"))
	ui_root.add_child(combo_label)
	whisper_grove_label = Label.new()
	whisper_grove_label.name = "WhisperGroveLabel"
	whisper_grove_label.position = Vector2(18, 310)
	whisper_grove_label.text = "BOSQUE DOS SUSSURROS  •  0/3"
	whisper_grove_label.add_theme_font_size_override("font_size", 10)
	whisper_grove_label.add_theme_color_override("font_color", Color("9acfc2"))
	whisper_grove_label.visible = false
	ui_root.add_child(whisper_grove_label)
	shadow_skill_label = Label.new()
	shadow_skill_label.name = "ShadowSkillLabel"
	shadow_skill_label.position = Vector2(18, 328)
	shadow_skill_label.text = "BREU  •  Pulso [K]  •  Aparar [F]"
	shadow_skill_label.add_theme_font_size_override("font_size", 10)
	shadow_skill_label.add_theme_color_override("font_color", Color("b6a1d6"))
	ui_root.add_child(shadow_skill_label)
	sniff_skill_label = Label.new()
	sniff_skill_label.name = "SniffSkillLabel"
	sniff_skill_label.position = Vector2(18, 346)
	sniff_skill_label.text = "BREU  •  Faro pronto [G]"
	sniff_skill_label.add_theme_font_size_override("font_size", 10)
	sniff_skill_label.add_theme_color_override("font_color", Color("b6a1d6"))
	ui_root.add_child(sniff_skill_label)

	# Backpack is centered, padded and safe to use on touch screens.
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "BackpackPanel"
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-190, -145)
	inventory_panel.custom_minimum_size = Vector2(380, 290)
	inventory_panel.visible = false
	inventory_panel.add_theme_stylebox_override("panel", quest_panel_style)
	ui_root.add_child(inventory_panel)
	var inventory_box := VBoxContainer.new()
	inventory_box.add_theme_constant_override("separation", 12)
	inventory_panel.add_child(inventory_box)
	var inventory_title := Label.new()
	inventory_title.text = "MOCHILA"
	inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_title.add_theme_font_size_override("font_size", 22)
	inventory_title.add_theme_color_override("font_color", Color("d8b77c"))
	inventory_box.add_child(inventory_title)
	inventory_details = Label.new()
	inventory_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_details.add_theme_font_size_override("font_size", 12)
	inventory_box.add_child(inventory_details)
	var inventory_close := Button.new()
	inventory_close.text = "FECHAR MOCHILA"
	inventory_close.custom_minimum_size = Vector2(0, 50)
	inventory_close.pressed.connect(_toggle_inventory)
	inventory_box.add_child(inventory_close)

	prompt_label = Label.new()
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 0.78
	prompt_label.position = Vector2(-160, 0)
	prompt_label.size = Vector2(320, 42)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.add_theme_font_size_override("font_size", 12)
	prompt_label.add_theme_color_override("font_color", Color("f0d39a"))
	ui_root.add_child(prompt_label)
	toast_label = Label.new()
	toast_label.position = Vector2(18, 350)
	toast_label.size = Vector2(440, 42)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 11)
	toast_label.add_theme_color_override("font_color", Color("f1d5a5"))
	ui_root.add_child(toast_label)

	# Joystick analógico do HUD criado por Claude; usa as mesmas ações de movimento.
	# O D-pad anterior é substituído pelo analógico, sem alterar os controles de teclado/controle.
	var joystick := Control.new()
	joystick.name = "VirtualJoystick"
	joystick.set_script(load("res://scripts/virtual_joystick.gd"))
	joystick.process_mode = Node.PROCESS_MODE_ALWAYS
	HUD_STYLE.place_corner(joystick, Vector2(0, 1), Vector2(150, -120), Vector2(156, 156))
	joystick.z_index = 20
	joystick.visible = OS.has_feature("mobile") or hud_viewport_size.x < 900.0
	ui_root.add_child(joystick)

	# Combat and utility controls: compact labels, consistent size and clear hierarchy.
	for data in [{"t":"⚔","a":"attack","p":Vector2(0.86,0.84)},{"t":"↟","a":"jump","p":Vector2(0.95,0.69)},{"t":"E","a":"interact","p":Vector2(0.72,0.87)},{"t":"◇","a":"dodge","p":Vector2(0.76,0.96)},{"t":"✚","a":"potion","p":Vector2(0.94,0.94)},{"t":"⚒","a":"upgrade","p":Vector2(0.64,0.73)},{"t":"▣","a":"inventory","p":Vector2(0.64,0.62)},{"t":"✦","a":"shadow","p":Vector2(0.86,0.70)},{"t":"◉","a":"guard","p":Vector2(0.76,0.86)},{"t":"≈","a":"sniff","p":Vector2(0.56,0.80)}]:
		var action_btn := TouchActionControl.new()
		action_btn.name = "TouchAction_" + data.a
		action_btn.action_name = data.a
		action_btn.display_text = data.t
		# Ícones do conjunto ilustrado recebido para dar acabamento aos controles.
		if data.a == "potion":
			action_btn.icon_texture = HUD_POTION_ICON
		elif data.a == "upgrade":
			action_btn.icon_texture = HUD_FORGE_ICON
		if data.a == "inventory":
			var bag_icon_path := "res://assets/art/ui/google_drive/FreeUIdemo/Icon_UI_Bag.png"
			if ResourceLoader.exists(bag_icon_path):
				var bag_icon := load(bag_icon_path) as Texture2D
				if bag_icon:
					action_btn.icon_texture = bag_icon
		action_btn.anchor_left = data.p.x
		action_btn.anchor_right = data.p.x
		action_btn.anchor_top = data.p.y
		action_btn.anchor_bottom = data.p.y
		action_btn.position = Vector2(-25, -25)
		action_btn.size = Vector2(50, 50)
		action_btn.add_theme_font_size_override("font_size", 19)
		action_btn.tooltip_text = {"attack":"Ataque","jump":"Pular","interact":"Interagir","dodge":"Esquivar","potion":"Poção","upgrade":"Forjar","inventory":"Mochila","shadow":"Pulso sombrio","guard":"Aparar (janela de 0,38 s)","sniff":"Faro de Breu"}[data.a]
		var action_accent := Color("9a8058")
		if data.a == "attack":
			action_accent = Color("d39b5e")
			action_btn.size = Vector2(62, 62)
			action_btn.position = Vector2(-31, -31)
			action_btn.add_theme_font_size_override("font_size", 22)
		elif data.a == "shadow":
			action_accent = Color("a68bcf")
		elif data.a == "potion":
			action_accent = Color("7fbaa0")
		elif data.a == "upgrade":
			action_accent = Color("d0ad6e")
		action_btn.normal_style = HUD_STYLE.round_button_box(Color(0.045, 0.055, 0.06, 0.94), action_accent, 999)
		action_btn.pressed_style = HUD_STYLE.round_button_box(Color("4a3929"), Color("f0d49b"), 999)
		action_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		action_btn.action_pressed.connect(_touch_action)
		ui_root.add_child(action_btn)

	# Dedicated pause/menu access remains reachable on touch screens.
	var pause_btn := Button.new()
	pause_btn.name = "PauseMenuButton"
	pause_btn.text = "Ⅱ"
	pause_btn.anchor_left = 0.965
	pause_btn.anchor_right = 0.965
	pause_btn.anchor_top = 0.045
	pause_btn.anchor_bottom = 0.045
	pause_btn.position = Vector2(-34, -4)
	pause_btn.size = Vector2(48, 48)
	pause_btn.add_theme_font_size_override("font_size", 19)
	pause_btn.add_theme_stylebox_override("normal", HUD_STYLE.round_button_box(Color(0.055, 0.075, 0.085, 0.82), HUD_STYLE.GOLD, 999))
	pause_btn.add_theme_stylebox_override("hover", HUD_STYLE.round_button_box(Color(0.10, 0.14, 0.15, 0.92), HUD_STYLE.GOLD_BRIGHT, 999))
	pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_btn.pressed.connect(_open_menu.bind("pause"))
	ui_root.add_child(pause_btn)

	_update_inventory()
	_apply_mobile_hud_layout(ui_root)
	# Recalcula as zonas de toque sempre que o Android muda entre retrato e paisagem.
	var hud_viewport := get_viewport()
	if not hud_viewport.size_changed.is_connected(_on_hud_viewport_resized):
		hud_viewport.size_changed.connect(_on_hud_viewport_resized)
	call_deferred("_on_hud_viewport_resized")


func _on_hud_viewport_resized() -> void:
	if not is_instance_valid(hud):
		return
	var ui_root := hud.get_node_or_null("HUDRoot") as Control
	if is_instance_valid(ui_root):
		_apply_mobile_hud_layout(ui_root)


func _apply_mobile_hud_layout(ui_root: Control) -> void:
	# Posicionamento por offsets ancorados aos cantos: evita os controles saltarem
	# para (0,0) quando o Android muda resolução/orientação.
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var mobile := OS.has_feature("mobile") or viewport_size.x < 900.0
	var joystick := ui_root.get_node_or_null("VirtualJoystick") as Control
	var touch_actions := ["attack", "jump", "interact", "dodge", "potion", "upgrade", "inventory", "shadow", "guard", "sniff"]
	if not mobile:
		if joystick:
			joystick.visible = false
		var desktop_shadow_label := ui_root.get_node_or_null("ShadowSkillLabel") as Label
		var desktop_sniff_label := ui_root.get_node_or_null("SniffSkillLabel") as Label
		if desktop_shadow_label: desktop_shadow_label.visible = true
		if desktop_sniff_label: desktop_sniff_label.visible = true
		for action in touch_actions:
			var desktop_hidden_button := ui_root.get_node_or_null("TouchAction_" + action) as TouchActionControl
			if desktop_hidden_button:
				desktop_hidden_button.visible = false
		var desktop_pause := ui_root.get_node_or_null("PauseMenuButton") as Button
		if desktop_pause:
			desktop_pause.visible = false
		return
	if joystick:
		joystick.visible = true
	# Os botões já identificam Pulso e Faro no toque; os atalhos de teclado
	# ficam ocultos no celular para não ocupar a zona do analógico.
	var mobile_shadow_label := ui_root.get_node_or_null("ShadowSkillLabel") as Label
	var mobile_sniff_label := ui_root.get_node_or_null("SniffSkillLabel") as Label
	if mobile_shadow_label: mobile_shadow_label.visible = false
	if mobile_sniff_label: mobile_sniff_label.visible = false
	for action in touch_actions:
		var touch_button := ui_root.get_node_or_null("TouchAction_" + action) as TouchActionControl
		if touch_button:
			touch_button.visible = true
	var portrait := viewport_size.y > viewport_size.x
	var compact_scale := 0.90 if portrait else 1.0
	if joystick:
		var center_x := minf(132.0, viewport_size.x * 0.28) if portrait else 150.0
		var joystick_size := Vector2.ONE * (140.0 if portrait else 156.0)
		HUD_STYLE.place_corner(joystick, Vector2(0, 1), Vector2(center_x, -120.0), joystick_size)
		joystick.visible = true
	var action_layout: Dictionary
	if portrait:
		action_layout = {
			"attack": [Vector2(0.88, 0.72), 76.0],
			"jump": [Vector2(0.68, 0.59), 56.0],
			"interact": [Vector2(0.68, 0.72), 56.0],
			"dodge": [Vector2(0.68, 0.85), 56.0],
			"potion": [Vector2(0.88, 0.85), 54.0],
			"shadow": [Vector2(0.88, 0.59), 54.0],
			"upgrade": [Vector2(0.68, 0.96), 50.0],
			"inventory": [Vector2(0.88, 0.96), 50.0],
			"guard": [Vector2(0.78, 0.48), 52.0],
			"sniff": [Vector2(0.48, 0.86), 48.0]
		}
	else:
		action_layout = {
		# Dois pequenos arcos em torno de Ataque deixam uma coluna de ações legível.
		"attack": [Vector2(0.91, 0.855), 76.0],
		"jump": [Vector2(0.96, 0.70), 54.0],
		"interact": [Vector2(0.81, 0.77), 52.0],
		"dodge": [Vector2(0.81, 0.93), 52.0],
		"potion": [Vector2(0.96, 0.94), 54.0],
		"shadow": [Vector2(0.82, 0.62), 50.0],
		"upgrade": [Vector2(0.68, 0.68), 48.0],
		"inventory": [Vector2(0.68, 0.82), 48.0],
		"guard": [Vector2(0.76, 0.48), 48.0],
		"sniff": [Vector2(0.57, 0.90), 46.0]
		}
	for action in action_layout:
		var button := ui_root.get_node_or_null("TouchAction_" + action) as TouchActionControl
		if not is_instance_valid(button):
			continue
		var data: Array = action_layout[action]
		var action_size := Vector2.ONE * maxf(48.0, float(data[1]) * compact_scale)
		var anchor: Vector2 = data[0]
		var center_offset := Vector2((anchor.x - 1.0) * viewport_size.x, (anchor.y - 1.0) * viewport_size.y)
		HUD_STYLE.place_corner(button, Vector2(1.0, 1.0), center_offset, action_size)
		button.add_theme_font_size_override("font_size", 12 if action != "attack" else 14)
		var touch_labels := {
			"attack":"⚔\nATACAR", "jump":"↟\nPULAR", "interact":"E\nUSAR",
			"dodge":"◇\nROLAR", "potion":"CURA", "shadow":"✦\nBREU",
			"upgrade":"FORJAR", "inventory":"MOCHILA", "guard":"◉\nDEF", "sniff":"≈\nFARO"
		}
		button.set_display_text(touch_labels[action])
		button.mouse_filter = Control.MOUSE_FILTER_STOP
	var pause := ui_root.get_node_or_null("PauseMenuButton") as Button
	if pause:
		HUD_STYLE.place_corner(pause, Vector2(1.0, 0.0), Vector2(-42.0, 42.0), Vector2(48.0, 48.0))
		pause.add_theme_font_size_override("font_size", 21)
	var quest := ui_root.get_node_or_null("QuestCard") as PanelContainer
	if quest:
		quest.position = Vector2(12, 12)
		quest.custom_minimum_size.x = minf(300.0, viewport_size.x * (0.43 if not portrait else 0.78))
		quest.size.x = quest.custom_minimum_size.x
	var status := ui_root.get_node_or_null("PlayerStatusCard") as PanelContainer
	if status:
		status.position = Vector2(12, 132)
		status.custom_minimum_size.x = minf(250.0, viewport_size.x * (0.36 if not portrait else 0.74))
		status.size.x = status.custom_minimum_size.x
	var progress := ui_root.get_node_or_null("ProgressCard") as PanelContainer
	if progress:
		progress.position = Vector2(12, 216)
		progress.custom_minimum_size.x = minf(250.0, viewport_size.x * (0.36 if not portrait else 0.74))
		progress.size.x = progress.custom_minimum_size.x
	var combo := ui_root.get_node_or_null("ComboLabel") as Label
	if combo:
		combo.position = Vector2(14, 302)
	var grove := ui_root.get_node_or_null("WhisperGroveLabel") as Label
	if grove:
		grove.position = Vector2(14, 302)
	var shadow := ui_root.get_node_or_null("ShadowSkillLabel") as Label
	if shadow:
		shadow.position = Vector2(14, 322)


func _build_menus() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.name = "GameMenus"
	menu_layer.layer = 100
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	var dimmer := ColorRect.new()
	dimmer.name = "MenuBackdrop"
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.006, 0.009, 0.012, 0.94)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(dimmer)
	menu_panel = PanelContainer.new()
	menu_panel.name = "MenuFrame"
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var is_mobile_ui := OS.has_feature("mobile") or viewport_size.x < 900.0
	var panel_size := Vector2(minf(680.0, viewport_size.x * (0.96 if is_mobile_ui else 0.92)), minf(600.0, viewport_size.y * (0.94 if is_mobile_ui else 0.86)))
	menu_panel.position = -panel_size * 0.5
	menu_panel.size = panel_size
	menu_panel.custom_minimum_size = panel_size
	menu_panel.clip_contents = true
	var menu_frame_style := _hud_button_style(Color("111916"), Color("a98752"), 18)
	menu_frame_style.set_border_width_all(2)
	menu_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	menu_frame_style.shadow_size = 8
	menu_frame_style.shadow_offset = Vector2(0, 3)
	menu_frame_style.content_margin_left = 14.0 if is_mobile_ui else 22.0
	menu_frame_style.content_margin_right = 14.0 if is_mobile_ui else 22.0
	menu_frame_style.content_margin_top = 12.0 if is_mobile_ui else 18.0
	menu_frame_style.content_margin_bottom = 12.0 if is_mobile_ui else 18.0
	menu_panel.add_theme_stylebox_override("panel", menu_frame_style)
	menu_layer.add_child(menu_panel)
	var shell := VBoxContainer.new()
	shell.name = "MenuShell"
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 10)
	menu_panel.add_child(shell)
	var top_rule := HBoxContainer.new()
	shell.add_child(top_rule)
	var brand_icon := TextureRect.new()
	brand_icon.name = "BrandSigil"
	brand_icon.texture = load("res://assets/icons/tobi_breu_icon.svg")
	brand_icon.custom_minimum_size = Vector2(34, 34)
	brand_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	brand_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_rule.add_child(brand_icon)
	var brand := Label.new()
	brand.text = "Tobi & Breu"
	brand.add_theme_font_size_override("font_size", 17)
	brand.add_theme_color_override("font_color", Color("e3c38b"))
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_rule.add_child(brand)
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_rule.add_child(top_spacer)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(44, 44)
	close_btn.add_theme_font_size_override("font_size", 24)
	close_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	close_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(_menu_back)
	top_rule.add_child(close_btn)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("806342")
	shell.add_child(rule)
	menu_body = VBoxContainer.new()
	menu_body.name = "MenuPageContent"
	menu_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_body.add_theme_constant_override("separation", 14)
	shell.add_child(menu_body)
	menu_feedback = Label.new()
	menu_feedback.name = "MenuFeedback"
	menu_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_feedback.add_theme_font_size_override("font_size", 11)
	menu_feedback.add_theme_color_override("font_color", Color("9acfc2"))
	shell.add_child(menu_feedback)
	menu_layer.visible = true
	_show_menu_page("main")
	var menu_viewport := get_viewport()
	if not menu_viewport.size_changed.is_connected(_on_game_menu_viewport_resized):
		menu_viewport.size_changed.connect(_on_game_menu_viewport_resized)
	get_tree().paused = true


func _on_game_menu_viewport_resized() -> void:
	if not is_instance_valid(menu_panel):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var mobile_ui := OS.has_feature("mobile") or viewport_size.x < 900.0
	var panel_size := Vector2(minf(680.0, viewport_size.x * (0.96 if mobile_ui else 0.92)), minf(600.0, viewport_size.y * (0.94 if mobile_ui else 0.86)))
	menu_panel.position = -panel_size * 0.5
	menu_panel.size = panel_size
	menu_panel.custom_minimum_size = panel_size


func _show_menu_page(page: String) -> void:
	if not is_instance_valid(menu_body): return
	menu_page = page
	for child in menu_body.get_children():
		menu_body.remove_child(child)
		child.queue_free()
	menu_feedback.text = ""
	var header := PanelContainer.new()
	header.name = "MenuPageHeader"
	var header_style := _hud_button_style(Color("17211c"), Color("66563c"), 10)
	header_style.set_border_width_all(1)
	header_style.content_margin_left = 16.0
	header_style.content_margin_right = 16.0
	header_style.content_margin_top = 12.0
	header_style.content_margin_bottom = 12.0
	header.add_theme_stylebox_override("panel", header_style)
	menu_body.add_child(header)
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 5)
	header.add_child(header_box)
	var eyebrow := Label.new()
	eyebrow.text = "CRÔNICAS DO REINO   /   " + ("MENU PRINCIPAL" if page == "main" else "JORNADA")
	eyebrow.add_theme_font_size_override("font_size", 9)
	eyebrow.add_theme_color_override("font_color", Color("91aa9b"))
	header_box.add_child(eyebrow)
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("f0d8a7"))
	title.add_theme_color_override("font_outline_color", Color("090d0b"))
	title.add_theme_constant_override("outline_size", 2)
	header_box.add_child(title)
	var subtitle := Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("c0c7b9"))
	header_box.add_child(subtitle)
	var header_rule := ColorRect.new()
	header_rule.custom_minimum_size = Vector2(0, 2)
	header_rule.color = Color("806342")
	header_box.add_child(header_rule)
	var scroll := ScrollContainer.new()
	scroll.name = "MenuPageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	menu_body.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	if page in ["hub", "character"]:
		_menu_add_stat_strip(content)
	match page:
		"main":
			title.text = "A lenda desperta"
			subtitle.text = "Sua aventura começa agora."
			_menu_add_button(content, "JOGAR", _start_game, true)
			_menu_add_button(content, "CONFIGURAÇÕES", _show_menu_page.bind("settings"))
		"pause":
			title.text = "JORNADA PAUSADA"
			subtitle.text = "O mundo espera. Retome quando estiver pronto."
			_menu_add_button(content, "RETOMAR A AVENTURA", _close_menu, true)
			_menu_add_button(content, "ABRIR MENU DA JORNADA", _show_menu_page.bind("hub"))
			_menu_add_button(content, "SALVAR PROGRESSO", _save_from_menu)
		"hub":
			title.text = "MENU DA JORNADA"
			subtitle.text = "Escolha uma parte da sua aventura."
			_menu_add_button(content, "PERSONAGEM  •  ITENS E TÉCNICAS", _show_menu_page.bind("character"), true)
			_menu_add_button(content, "MUNDO  •  DIÁRIO E ATLAS", _show_menu_page.bind("world"))
			_menu_add_button(content, "GUILDA  •  MINHA COMPANHIA", _show_menu_page.bind("guild"))
			_menu_add_button(content, "RETOMAR A AVENTURA", _close_menu)
		"guild":
			title.text = "GUILDA DOS VIGIAS"
			subtitle.text = "Você é um aventureiro da guilda. Organize sua própria companhia de expedição."
			_menu_add_section_label(content, "SUA COMPANHIA", "Lidere um grupo de até quatro aventureiros")
			if not expedition_group_created:
				_menu_add_card(content, "AINDA SEM COMPANHIA", "A guilda reconhece seu trabalho, mas você ainda não registrou um grupo próprio. Crie uma companhia para liderar expedições.")
				_menu_add_button(content, "CRIAR MINHA COMPANHIA", _create_expedition_group, true)
			else:
				_menu_add_card(content, "GRUPO REGISTRADO", expedition_group_name + "\nLíder: Tobi  •  Integrantes: %d/4\nBreu acompanha a jornada." % expedition_group_members.size())
				var roster := ""
				for member in expedition_group_members:
					roster += "%s  •  %s\n" % [str(member.get("name", "Aventureiro")), str(member.get("role", "Aventureiro"))]
				_menu_add_card(content, "INTEGRANTES", roster.strip_edges() if not roster.is_empty() else "Nenhum integrante registrado.")
				_menu_add_section_label(content, "RECRUTAMENTO NO MUNDO", "Converse com aventureiros do mundo para ganhar afinidade antes de recrutá-los")
				for candidate in RECRUITABLE_NPCS:
					var candidate_name := str(candidate.get("name", ""))
					var required_affinity := int(candidate.get("affinity_required", 3))
					var current_affinity := int(npc_affinity.get(candidate_name, 0))
					var candidate_in_group := false
					for member in expedition_group_members:
						if str(member.get("name", "")).to_lower() == candidate_name.to_lower():
							candidate_in_group = true
							break
					if candidate_in_group:
						_menu_add_card(content, "%s  •  NA COMPANHIA" % candidate_name.to_upper(), "%s  •  Afinidade: %d" % [str(candidate.get("role", "Aventureiro")), current_affinity])
					else:
						var candidate_hint := "Fale com esse aventureiro no mundo para ganhar afinidade."
						if current_affinity >= required_affinity:
							candidate_hint = "Pronto para se juntar à companhia."
						_menu_add_card(content, candidate_name.to_upper(), "%s  •  Afinidade: %d/%d\n%s" % [str(candidate.get("role", "Aventureiro")), current_affinity, required_affinity, candidate_hint])
						if expedition_group_members.size() < 4:
							var npc_recruit_button := _menu_add_button(content, "RECRUTAR  •  %s" % candidate_name.to_upper(), _recruit_world_npc.bind(candidate_name), false)
							npc_recruit_button.disabled = current_affinity < required_affinity
						for gift_data in NPC_AFFINITY_GIFTS:
							if str(gift_data.get("name", "")) == candidate_name and not candidate_in_group:
								_menu_add_button(content, "OFERECER  •  %s" % str(gift_data.get("label", "Presente")).to_upper(), _offer_npc_affinity_gift.bind(candidate_name, str(gift_data.get("item", ""))), false)
								break
				var group_name_input := LineEdit.new()
				group_name_input.name = "ExpeditionGroupNameInput"
				group_name_input.placeholder_text = "Nome da sua companhia"
				group_name_input.text = expedition_group_name
				group_name_input.custom_minimum_size = Vector2(0, 48)
				content.add_child(group_name_input)
				_menu_add_button(content, "SALVAR NOME DA COMPANHIA", _save_expedition_group_name.bind(group_name_input), false)
				if expedition_group_members.size() < 4:
					var recruit_name := LineEdit.new()
					recruit_name.name = "ExpeditionRecruitNameInput"
					recruit_name.placeholder_text = "Nome do aventureiro recrutado"
					recruit_name.custom_minimum_size = Vector2(0, 48)
					content.add_child(recruit_name)
					var role_select := OptionButton.new()
					role_select.add_item("Guerreiro")
					role_select.add_item("Batedor")
					role_select.add_item("Curandeiro")
					role_select.add_item("Arcanista")
					role_select.custom_minimum_size = Vector2(0, 44)
					content.add_child(role_select)
					var recruit_button := _menu_add_button(content, "REGISTRAR INTEGRANTE", func(): _add_expedition_member(recruit_name.text, role_select.get_item_text(role_select.selected)))
					if expedition_group_members.size() >= 4:
						recruit_button.disabled = true
				_menu_add_card(content, "ORDENS DA GUILDA", "Expedições de exploração, contratos de caça, recuperação de relíquias e proteção de povoados serão organizados por esta companhia.")
				_menu_add_card(content, "PROGRESSO DA COMPANHIA", "Patente: %s  •  Reputação: %d\nContratos concluídos: %d/%d (além do contrato dos selos)\nVínculo de batalha: Nível %d  •  %d/60 XP\nMarcos do vínculo: %d/3 resgatados" % [_guild_rank_name(), guild_reputation, guild_contracts_claimed.size(), GUILD_CONTRACTS.size(), _company_bond_level(), company_battle_xp, _company_bond_rewards_claimed()])
				_menu_add_section_label(content, "CONTRATOS DA GUILDA", "Aceite um contrato por vez e conclua no quadro da Guilda")
				for contract in GUILD_CONTRACTS:
					var contract_id := int(contract.get("id", -1))
					var contract_title := str(contract.get("title", "Contrato"))
					var contract_status := "DISPONÍVEL"
					if guild_contracts_claimed.has(contract_id):
						contract_status = "CONCLUÍDO"
					elif guild_active_contract == contract_id:
						contract_status = "ATIVA  •  %s" % _guild_contract_progress_text(contract_id)
					_menu_add_card(content, "%s  •  %s" % [contract_title.to_upper(), contract_status], "%s\nRecompensa: +%d reputação  •  Fragmentos +%d  •  Essências +%d  •  Poções +%d" % [str(contract.get("desc", "")), int(contract.get("reputation", 0)), int(contract.get("reward_shards", 0)), int(contract.get("reward_essence", 0)), int(contract.get("reward_potions", 0))])
					if guild_contracts_claimed.has(contract_id) or guild_active_contract == contract_id:
						continue
					var accept_button := _menu_add_button(content, "ACEITAR  •  %s" % contract_title.to_upper(), _accept_guild_contract.bind(contract_id), false)
					accept_button.disabled = guild_active_contract >= 0
				if guild_active_contract >= 0:
					_menu_add_button(content, "ABANDONAR CONTRATO ATIVO", _abandon_guild_contract, false)
					if princess_married:
						_menu_add_card(content, "ANEL DE FAMÍLIA", "O anel do casamento entre Tobi e a Princesa de Azulan — herdado pelas gerações da família.")
						if princess_path == "":
							_menu_add_section_label(content, "DESTINO DO CASAL", "Casados: agora Tobi e a princesa decidem o futuro dos dois.")
							_menu_add_button(content, "FUGIR JUNTOS DO REINO", _princess_choose_path.bind("fuga"), false)
							_menu_add_button(content, "PERMANECER EM AZULAN", _princess_choose_path.bind("azulan"), false)
						elif princess_path == "fuga":
							_menu_add_card(content, "FUGA CONJUNTA", "O casal deixou o reino sob o véu da noite e caminha junto para onde o Silêncio não alcança. Vida máxima aumentada.")
						elif princess_path == "azulan":
							_menu_add_card(content, "PERMANÊNCIA EM AZULAN", "A princesa governa como herdeira do trono e abençoa a jornada de Tobi com Fragmentos e Reputação.")
					_menu_add_section_label(content, "MODO DE BATALHA DA COMPANHIA", "Agressivo: aliados golpeiam mais longe, mais forte e mais rápido. Proteção: cuidado padrão do Curandeiro.")
					var aggressive_stance_button := _menu_add_button(content, "MODO AGRESSIVO", _set_companion_stance.bind("agressivo"), false)
					aggressive_stance_button.disabled = companion_stance == "agressivo"
					var protecting_stance_button := _menu_add_button(content, "MODO PROTEÇÃO", _set_companion_stance.bind("protegendo"), false)
					protecting_stance_button.disabled = companion_stance == "protegendo"
					_menu_add_section_label(content, "COMANDO TÁTICO", "Ordene um ataque coordenado: o Curandeiro cura, o Batedor marca à distância, o Arcanista atinge a área e os guerreiros desferem o golpe pesado. Recarga de 45 s.")
					_menu_add_button(content, "ORDENAR COMANDO TÁTICO", _trigger_tactical_command, false)
		"character":
			title.text = "PERSONAGEM"
			subtitle.text = "Recursos, equipamento e técnicas de Tobi e Breu."
			_menu_add_button(content, "MOCHILA", _show_menu_page.bind("inventory"), true)
			_menu_add_button(content, "EQUIPAMENTO & FORJA", _show_menu_page.bind("equipment"))
			_menu_add_button(content, "HABILIDADES", _show_menu_page.bind("skills"))
		"world":
			title.text = "MUNDO & MISSÕES"
			subtitle.text = "Acompanhe a história e explore as regiões."
			_menu_add_button(content, "DIÁRIO DE MISSÕES", _show_menu_page.bind("quests"), true)
			_menu_add_button(content, "ATLAS DO MUNDO", _show_menu_page.bind("map"))
			_menu_add_button(content, "CONFIGURAÇÕES", _show_menu_page.bind("settings"))
		"inventory":
			title.text = "MOCHILA DE TOBI"
			subtitle.text = "Poções, materiais e arma de Tobi."
			_update_inventory()
			_menu_add_section_label(content, "CONSUMÍVEIS", "Poções para recuperar vida")
			_menu_add_item_grid(content, [
				{"symbol": "✚", "name": "Poção de vida", "count": potions, "detail": "Recupera 45 de vida", "accent": Color("c77d72")}
			])
			_menu_add_section_label(content, "MATERIAIS", "Materiais coletados")
			_menu_add_item_grid(content, [
				{"symbol": "◆", "name": "Fragmentos Rubros", "count": shards, "detail": "Aprimoram a espada", "accent": Color("bd7a78")},
				{"symbol": "⌁", "name": "Orelhas de Goblin", "count": goblin_ears, "detail": "Troféus de goblins", "accent": Color("b5a078")},
				{"symbol": "❋", "name": "Ervas do Pântano", "count": swamp_herbs, "detail": "Coleta do pântano", "accent": Color("88a77c")},
				{"symbol": "◈", "name": "Essência Sombria", "count": dark_essence, "detail": "Saque de criaturas", "accent": Color("a88bc4")}
			])
			_menu_add_section_label(content, "EQUIPAMENTO", "Arma atual")
			_menu_add_card(content, "ESPADA DE TOBI  •  NÍVEL +%d" % weapon_level, "Dano: %d   •   Vida máxima: %d   •   Nível: %d" % [35 + weapon_level * 10 + (_get_player_level() - 1) * 3, player.max_hp, _get_player_level()])
			_menu_add_button(content, "EQUIPAMENTO", _show_menu_page.bind("equipment"))
		"equipment":
			title.text = "EQUIPAMENTO & FORJA"
			subtitle.text = "Prepare Tobi antes de enfrentar as criaturas do mundo."
			var level := _get_player_level()
			var damage := 35 + weapon_level * 10 + (level - 1) * 3
			_menu_add_card(content, "ESPADA DE TOBI  •  NÍVEL +%d" % weapon_level, "Dano atual: %d\nVida máxima: %d\nNível do aventureiro: %d\nFragmentos Rubros: %d" % [damage, player.max_hp, level, shards])
			if weapon_level < WEAPON_UPGRADE_COSTS.size():
				var cost: int = WEAPON_UPGRADE_COSTS[weapon_level]
				var master := get_node_or_null("Mestre Azulan")
				var near_forge := is_instance_valid(master) and player.global_position.distance_to(master.global_position) <= 5.0
				var forge_caption := "APRIMORAR ESPADA  •  %d FRAGMENTOS" % cost if near_forge else "FORJA  •  VISITE MESTRE AZULAN"
				var forge := _menu_add_button(content, forge_caption, _upgrade_from_menu, true)
				forge.disabled = not near_forge or shards < cost
				if not near_forge:
					_menu_add_card(content, "FORJA DISTANTE", "Aprimoramentos só podem ser feitos ao lado de Mestre Azulan, na Clareira Inicial.")
				elif shards < cost:
					_menu_add_card(content, "FALTAM FRAGMENTOS", "Você precisa de mais %d Fragmentos Rubros." % (cost - shards))
			else:
				_menu_add_card(content, "FORJA", "Sua espada já alcançou o nível máximo disponível nesta versão.")
			_menu_add_section_label(content, "ARMADURA DO GUARDIÃO", "Proteção permanente para Tobi")
			_menu_add_card(content, "ARMADURA  •  NÍVEL %d/3" % armor_level, "Vida máxima: %d  •  Bônus da armadura: +%d\nEssência Sombria: %d  •  Fragmentos Rubros: %d" % [player.max_hp, armor_level * 20, dark_essence, shards])
			if armor_level < ARMOR_SHARD_COSTS.size():
				var armor_shards: int = ARMOR_SHARD_COSTS[armor_level]
				var armor_essence: int = ARMOR_ESSENCE_COSTS[armor_level]
				var master_for_armor := get_node_or_null("Mestre Azulan")
				var near_armor_forge := is_instance_valid(master_for_armor) and player.global_position.distance_to(master_for_armor.global_position) <= 5.0
				var armor_caption := "FORJAR ARMADURA  •  %d FRAGMENTOS + %d ESSÊNCIA" % [armor_shards, armor_essence] if near_armor_forge else "ARMADURA  •  VISITE MESTRE AZULAN"
				var armor_button := _menu_add_button(content, armor_caption, _upgrade_armor_from_menu, true)
				armor_button.disabled = not near_armor_forge or shards < armor_shards or dark_essence < armor_essence
				if near_armor_forge and (shards < armor_shards or dark_essence < armor_essence):
					_menu_add_card(content, "MATERIAIS INSUFICIENTES", "Faltam %d Fragmentos Rubros e %d Essências Sombrias." % [maxi(0, armor_shards - shards), maxi(0, armor_essence - dark_essence)])
			else:
				_menu_add_card(content, "ARMADURA MÁXIMA", "A armadura do Guardião alcançou o nível máximo.")
			_menu_add_card(content, "PROTEÇÃO", "Poções disponíveis: %d." % potions)
		"skills":
			title.text = "TÉCNICAS & VÍNCULO"
			subtitle.text = "As habilidades reais disponíveis para Tobi e Breu."
			_menu_add_card(content, "COMBATE • SEQUÊNCIA DE GOLPES", "Encadeie até três ataques. O terceiro golpe causa dano ampliado e consome vigor.")
			_menu_add_card(content, "ESQUIVA", "Deslocamento rápido para escapar de ataques. Usa vigor, que se recupera com o tempo. Vigor atual: %d%%." % int(player.stamina))
			_menu_add_card(content, "BREU • PULSO SOMBRIO", "A habilidade do companheiro revela presenças ocultas e atinge inimigos próximos. Recarga: %.1f s." % player.shadow_pulse_cooldown)
			_menu_add_card(content, "SALTO", "Pule para atravessar desníveis e explorar o terreno.")
			_menu_add_section_label(content, "ATRIBUTOS DE TOBI", "Pontos disponíveis: %d  •  1 ponto por nível, máximo %d em cada atributo" % [_attribute_points_available(), ATTRIBUTE_MAX])
			var strength_button := _menu_add_button(content, "FORÇA %d/%d  •  +2 de dano por ponto" % [attr_strength, ATTRIBUTE_MAX], _spend_attribute.bind("forca"), false)
			strength_button.disabled = _attribute_points_available() <= 0 or attr_strength >= ATTRIBUTE_MAX
			var vigor_button := _menu_add_button(content, "VIGOR %d/%d  •  +6 de vida máxima por ponto" % [attr_vigor, ATTRIBUTE_MAX], _spend_attribute.bind("vigor"), false)
			vigor_button.disabled = _attribute_points_available() <= 0 or attr_vigor >= ATTRIBUTE_MAX
			var stamina_attr_button := _menu_add_button(content, "FÔLEGO %d/%d  •  +1,5 de vigor/s por ponto" % [attr_stamina, ATTRIBUTE_MAX], _spend_attribute.bind("folego"), false)
			stamina_attr_button.disabled = _attribute_points_available() <= 0 or attr_stamina >= ATTRIBUTE_MAX
		"quests":
			title.text = "DIÁRIO DA JORNADA"
			subtitle.text = "A história, os objetivos e os contratos registrados."
			_menu_add_section_label(content, "CAPÍTULO ATUAL", "A missão que guia seus passos")
			_menu_add_card(content, "OBJETIVO PRINCIPAL", quest_text + "\n" + (objective_label.text if is_instance_valid(objective_label) else "Sem objetivo ativo."))
			_menu_add_section_label(content, "REGISTRO DE EXPLORAÇÃO", "Atividades opcionais e descobertas")
			_menu_add_progress_row(content, "Cavaleiros Afogados", "Derrote os guardiões do Rio Prateado", river_knights_defeated, 3, Color("7da9ad"))
			_menu_add_progress_row(content, "Totens Purificados", "Quebre os selos corrompidos do pântano", swamp_totems, 3, Color("c49a62"))
			_menu_add_progress_row(content, "Lanternas do Bosque", "Acenda as três lanternas dos sussurros", whisper_lantern_ids.size(), 3, Color("83b9a7"))
			_menu_add_progress_row(content, "Caçada das Fronteiras", "Derrote o Vigia das Raízes e os dois Corvos Glaciais", frontier_hunt_ids.size(), 3, Color("9bb58a"))
			var blessing_text := "Bênção recebida" if whisper_guardian_reward_claimed else "Converse com o Cervo Guardião após acender as lanternas"
			_menu_add_card(content, "RECOMPENSA DO BOSQUE", blessing_text)
			if guild_contract_started:
				_menu_add_progress_row(content, "Contrato da Guilda", "Recupere os selos antigos", guild_relic_ids.size(), 3, Color("c49a62"))
				_menu_add_card(content, "ESTADO DO CONTRATO", "Concluído" if guild_contract_claimed else "Em andamento")
		"map":
			title.text = "ATLAS DO MUNDO"
			subtitle.text = "Uma visão das terras conhecidas de Tobi e Breu."
			_menu_add_section_label(content, "CARTOGRAFIA", "Mapa-múndi ilustrado • versão de exploração")
			var atlas_frame := PanelContainer.new()
			atlas_frame.name = "DarkWorldAtlasFrame"
			atlas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var atlas_style := _hud_button_style(Color("101814"), Color("806342"), 8)
			atlas_style.set_border_width_all(1)
			atlas_style.content_margin_left = 5.0
			atlas_style.content_margin_right = 5.0
			atlas_style.content_margin_top = 5.0
			atlas_style.content_margin_bottom = 5.0
			atlas_frame.add_theme_stylebox_override("panel", atlas_style)
			content.add_child(atlas_frame)
			var atlas_image := TextureRect.new()
			atlas_image.name = "DarkWorldAtlasImage"
			atlas_image.texture = WORLD_ATLAS_TEXTURE
			atlas_image.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			atlas_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			atlas_image.custom_minimum_size = Vector2(0, 210)
			atlas_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			atlas_image.mouse_filter = Control.MOUSE_FILTER_PASS
			atlas_frame.add_child(atlas_image)
			_menu_add_card(content, "REGIÕES NATURAIS", "CLAREIRA INICIAL  •  (0, 0)\nPÂNTANO DOS RATOS  •  (0, -91)\nRIO PRATEADO  •  (55, -127)\nBOSQUE DOS SUSSURROS  •  (96, -145)\nFLORESTA ANCESTRAL  •  (-158, -104)\nMONTANHA GELADA  •  (-166, -260)\nDESFILADEIRO RUBRO  •  (166, -260)\nRUÍNAS ANTIGAS  •  (164, -65)\nPLANÍCIE DOURADA  •  (0, 246)\nCUME DAS NUVENS  •  (0, -325)\nTEMPLO DO CORAÇÃO  •  (165, -330)")
			_menu_add_card(content, "CIVILIZAÇÃO & EXPLORAÇÃO", "VILA DO CARVALHO  •  CIDADE DE PEDRA\nGUILDA DOS VIGIAS  •  CAVERNA DO ECO\nMASMORRA DAS CINZAS  •  CASTELO DO SILÊNCIO")
			_menu_add_card(content, "LEGENDA", "Arte cartográfica conceitual. Os nomes e coordenadas abaixo preservam os marcos já registrados no jogo. O atlas não teletransporta o personagem.")
		"settings":
			title.text = "CONFIGURAÇÕES"
			subtitle.text = "Ajuste a câmera e consulte os controles."
			_menu_add_card(content, "GRÁFICOS • 4K ADAPTATIVO", "PC com tela 4K: renderização 3840×2160 automática. Outras telas de PC: 1920×1080. Android: resolução nativa do aparelho para preservar desempenho.")
			var renderer_method := str(ProjectSettings.get_setting(
				"rendering/renderer/rendering_method.mobile",
				ProjectSettings.get_setting("rendering/renderer/rendering_method", "gl_compatibility")
			))
			if OS.get_name() != "Android":
				renderer_method = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", renderer_method))
			var driver_info := OS.get_video_adapter_driver_info()
			var gpu_name := str(driver_info[1]) if driver_info.size() >= 2 else "desconhecida"
			var gpu_version := str(driver_info[2]) if driver_info.size() >= 3 else "desconhecida"
			_menu_add_card(content, "SISTEMA DE RENDERIZAÇÃO", "%s\nPlaca: %s\nDriver: %s" % [
				renderer_method,
				gpu_name,
				gpu_version,
			])
			_menu_add_card(content, "SENSIBILIDADE DA CÂMERA", "Arraste na metade direita da tela para girar a câmera. Ajuste a velocidade abaixo.")
			var sensitivity := HSlider.new()
			sensitivity.min_value = 0.003
			sensitivity.max_value = 0.012
			sensitivity.step = 0.001
			sensitivity.value = camera_sensitivity_setting
			sensitivity.custom_minimum_size = Vector2(0, 42)
			sensitivity.value_changed.connect(_set_camera_sensitivity)
			sensitivity.drag_ended.connect(func(_changed: bool): _save_settings())
			content.add_child(sensitivity)
			var sensitivity_value := Label.new()
			sensitivity_value.text = "Sensibilidade: %.3f" % camera_sensitivity_setting
			sensitivity_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sensitivity_value.add_theme_color_override("font_color", Color("d8b77c"))
			sensitivity.value_changed.connect(func(value: float): sensitivity_value.text = "Sensibilidade: %.3f" % value)
			content.add_child(sensitivity_value)
			_menu_add_card(content, "CONTROLES", "Mover: direcional esquerdo\nCâmera: arraste no lado direito\nAtacar: ATACAR  •  Pular: PULAR\nEsquivar: ESQUIVAR  •  Interagir: INTERAGIR\nPoção: POÇÃO  •  Breu: BREU")
			_menu_add_button(content, "SALVAR CONFIGURAÇÕES", _save_settings, true)


func _menu_add_item_grid(parent: Control, items: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(grid)
	for item in items:
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := _hud_button_style(Color("18211d"), Color("596a5c"), 9)
		style.set_border_width_all(1)
		style.content_margin_left = 11.0
		style.content_margin_right = 11.0
		style.content_margin_top = 10.0
		style.content_margin_bottom = 10.0
		slot.add_theme_stylebox_override("panel", style)
		grid.add_child(slot)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 4)
		slot.add_child(stack)
		var top := HBoxContainer.new()
		stack.add_child(top)
		var symbol := Label.new()
		symbol.text = str(item.get("symbol", "◇"))
		symbol.add_theme_font_size_override("font_size", 18)
		symbol.add_theme_color_override("font_color", item.get("accent", Color("d8b77c")))
		top.add_child(symbol)
		var amount := Label.new()
		amount.text = "× %d" % int(item.get("count", 0))
		amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.add_theme_font_size_override("font_size", 15)
		amount.add_theme_color_override("font_color", Color("f0dfbf"))
		top.add_child(amount)
		var item_name := Label.new()
		item_name.text = str(item.get("name", "Item"))
		item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_name.add_theme_font_size_override("font_size", 11)
		item_name.add_theme_color_override("font_color", Color("dfc18e"))
		stack.add_child(item_name)
		var detail := Label.new()
		detail.text = str(item.get("detail", ""))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_font_size_override("font_size", 9)
		detail.add_theme_color_override("font_color", Color("9eaa9f"))
		stack.add_child(detail)


func _menu_add_stat_strip(parent: Control) -> void:
	var strip := HBoxContainer.new()
	strip.name = "JourneyStatStrip"
	strip.add_theme_constant_override("separation", 8)
	parent.add_child(strip)
	var level := _get_player_level()
	_menu_add_stat_tile(strip, "NÍVEL", "%02d" % level, Color("d8b77c"))
	_menu_add_stat_tile(strip, "VIDA", "%d/%d" % [player.hp, player.max_hp], Color("c77d72"))
	_menu_add_stat_tile(strip, "POÇÕES", "%02d" % potions, Color("83b9a7"))
	_menu_add_stat_tile(strip, "FRAGMENTOS", "%02d" % shards, Color("b58bcb"))


func _menu_add_stat_tile(parent: Control, caption: String, value: String, accent: Color) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tile_style := _hud_button_style(Color("202a24"), Color("596c5d"), 9)
	tile_style.set_border_width_all(1)
	tile_style.content_margin_left = 8.0
	tile_style.content_margin_right = 8.0
	tile_style.content_margin_top = 8.0
	tile_style.content_margin_bottom = 8.0
	tile.add_theme_stylebox_override("panel", tile_style)
	parent.add_child(tile)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	tile.add_child(stack)
	var number := Label.new()
	number.text = value
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 18)
	number.add_theme_color_override("font_color", accent)
	stack.add_child(number)
	var name := Label.new()
	name.text = caption
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", 8)
	name.add_theme_color_override("font_color", Color("aeb9ad"))
	stack.add_child(name)


func _menu_add_section_label(parent: Control, kicker: String, caption: String) -> void:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 2)
	parent.add_child(group)
	var label := Label.new()
	label.text = kicker
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color("c49a62"))
	group.add_child(label)
	var detail := Label.new()
	detail.text = caption
	detail.add_theme_font_size_override("font_size", 11)
	detail.add_theme_color_override("font_color", Color("b9c4b8"))
	group.add_child(detail)


func _menu_add_progress_row(parent: Control, heading: String, detail: String, current: int, target: int, accent: Color) -> void:
	var card := PanelContainer.new()
	var style := _hud_button_style(Color("19231e"), Color("526457"), 10)
	style.set_border_width_all(1)
	style.content_margin_left = 13.0
	style.content_margin_right = 13.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	card.add_child(stack)
	var heading_row := HBoxContainer.new()
	stack.add_child(heading_row)
	var title := Label.new()
	title.text = heading
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("e5d7bd"))
	heading_row.add_child(title)
	var count := Label.new()
	count.text = "%d / %d" % [mini(current, target), target]
	count.add_theme_font_size_override("font_size", 11)
	count.add_theme_color_override("font_color", accent)
	heading_row.add_child(count)
	var note := Label.new()
	note.text = detail
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_color_override("font_color", Color("9eaa9f"))
	stack.add_child(note)
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 9)
	progress.max_value = maxi(1, target)
	progress.value = clampi(current, 0, target)
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", _hud_bar_style(Color("303a33")))
	progress.add_theme_stylebox_override("fill", _hud_bar_style(accent))
	stack.add_child(progress)


func _menu_add_hero(parent: Control) -> void:
	var hero := PanelContainer.new()
	hero.name = "MainMenuHero"
	var hero_style := _hud_button_style(Color("1b2822"), Color("a98752"), 16)
	hero_style.set_border_width_all(1)
	hero_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	hero_style.shadow_size = 12
	hero_style.shadow_offset = Vector2(0, 5)
	hero_style.content_margin_left = 14.0
	hero_style.content_margin_right = 14.0
	hero_style.content_margin_top = 14.0
	hero_style.content_margin_bottom = 14.0
	hero.add_theme_stylebox_override("panel", hero_style)
	parent.add_child(hero)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	hero.add_child(row)
	var sigil := TextureRect.new()
	sigil.name = "TobiBreuEmblem"
	sigil.texture = load("res://assets/icons/tobi_breu_icon.svg")
	sigil.custom_minimum_size = Vector2(112, 112)
	sigil.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(sigil)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 7)
	row.add_child(copy)
	var names := Label.new()
	names.text = "TOBI  &  BREU"
	names.add_theme_font_size_override("font_size", 22)
	names.add_theme_color_override("font_color", Color("f0d8a7"))
	copy.add_child(names)
	var descriptor := Label.new()
	descriptor.text = "Fantasia sombria  •  Aventura 3D"
	descriptor.add_theme_font_size_override("font_size", 10)
	descriptor.add_theme_color_override("font_color", Color("a9b9a9"))
	copy.add_child(descriptor)
	var story := Label.new()
	story.text = "Dois companheiros. Um mundo consumido pelas sombras."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 13)
	story.add_theme_color_override("font_color", Color("e2e0d3"))
	copy.add_child(story)


func _menu_add_button(parent: Control, caption: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = ("✦  " if primary else "◇  ") + caption + "     ›"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 78 if primary else 72)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16 if primary else 14)
	button.add_theme_color_override("font_color", Color("f0dfbf") if primary else Color("c5cfc2"))
	button.add_theme_color_override("font_hover_color", Color("fff0cf"))
	var fill := Color(0.10, 0.085, 0.065, 0.88) if primary else Color(0.045, 0.065, 0.07, 0.84)
	var edge := HUD_STYLE.GOLD if primary else Color("6f8a88")
	var normal_style := HUD_STYLE.round_button_box(fill, edge, 16)
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", HUD_STYLE.round_button_box(fill.lightened(0.10), edge.lightened(0.22), 16))
	button.add_theme_stylebox_override("pressed", HUD_STYLE.round_button_box(Color(0.16, 0.13, 0.09, 0.96), HUD_STYLE.GOLD_BRIGHT, 16))
	button.add_theme_stylebox_override("focus", HUD_STYLE.round_button_box(fill, edge, 16))
	button.add_theme_stylebox_override("disabled", HUD_STYLE.round_button_box(Color(0.05, 0.06, 0.065, 0.6), Color(0.35, 0.38, 0.36, 0.5), 16))
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _menu_add_card(parent: Control, heading: String, body: String) -> void:
	var card := PanelContainer.new()
	var card_style := _hud_button_style(Color("1a241f"), Color("786443"), 12)
	card_style.set_border_width_all(1)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	card_style.shadow_size = 2
	card_style.shadow_offset = Vector2(0, 1)
	card_style.content_margin_left = 15.0
	card_style.content_margin_right = 15.0
	card_style.content_margin_top = 12.0
	card_style.content_margin_bottom = 12.0
	card.add_theme_stylebox_override("panel", card_style)
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var heading_row := HBoxContainer.new()
	box.add_child(heading_row)
	var marker := Label.new()
	marker.text = "◆"
	marker.add_theme_font_size_override("font_size", 10)
	marker.add_theme_color_override("font_color", Color("b18a52"))
	heading_row.add_child(marker)
	var title := Label.new()
	title.text = heading
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("dfc18e"))
	heading_row.add_child(title)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.48, 0.39, 0.25, 0.55)
	box.add_child(rule)
	var detail := Label.new()
	detail.text = body
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 13)
	detail.add_theme_color_override("font_color", Color("e5dfd0"))
	detail.add_theme_constant_override("line_spacing", 3)
	box.add_child(detail)


func _open_menu(page: String = "pause") -> void:
	if not is_instance_valid(menu_layer): return
	menu_layer.visible = true
	get_tree().paused = true
	_show_menu_page(page)


func _start_game() -> void:
	if is_instance_valid(hud):
		hud.visible = true
	if game_started:
		_close_menu()
		return
	if is_instance_valid(menu_layer):
		menu_layer.visible = false
	# O mundo já foi preparado na inicialização; não exibir uma segunda tela
	# de carregamento artificial nem manter a árvore pausada após tocar em Jogar.
	game_started = true
	get_tree().paused = false
	print("TOBI_BREU_GAME_STARTED")


func _close_menu() -> void:
	if is_instance_valid(menu_layer): menu_layer.visible = false
	get_tree().paused = false


func _menu_back() -> void:
	if menu_page == "main":
		if game_started: _close_menu()
		return
	if menu_page == "pause":
		_close_menu()
		return
	if menu_page == "hub":
		_show_menu_page("pause")
	elif menu_page == "character" or menu_page == "world" or menu_page == "guild":
		_show_menu_page("hub")
	elif menu_page == "inventory" or menu_page == "equipment" or menu_page == "skills":
		_show_menu_page("character")
	elif menu_page == "quests" or menu_page == "map" or menu_page == "settings":
		_show_menu_page("world" if game_started else "main")
	else:
		_show_menu_page("pause" if game_started else "main")


func _create_expedition_group() -> void:
	if expedition_group_created:
		menu_feedback.text = "SUA COMPANHIA JÁ ESTÁ REGISTRADA."
		return
	expedition_group_created = true
	expedition_group_name = "Companhia dos Errantes"
	expedition_group_members = [
		{"name": "Tobi", "role": "Líder"},
		{"name": "Breu", "role": "Companheiro"}
	]
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "COMPANHIA REGISTRADA NA GUILDA DOS VIGIAS."


func _save_expedition_group_name(name_input: LineEdit) -> void:
	var candidate := name_input.text.strip_edges()
	if candidate.is_empty() or candidate.length() > 32:
		menu_feedback.text = "ESCOLHA UM NOME DE 1 A 32 CARACTERES."
		return
	expedition_group_name = candidate
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "NOME DA COMPANHIA ATUALIZADO."


func _add_expedition_member(member_name: String, member_role: String) -> void:
	var candidate := member_name.strip_edges()
	if not expedition_group_created:
		menu_feedback.text = "CRIE SUA COMPANHIA PRIMEIRO."
		return
	if candidate.is_empty() or candidate.length() > 24:
		menu_feedback.text = "O NOME DO INTEGRANTE DEVE TER DE 1 A 24 CARACTERES."
		return
	if expedition_group_members.size() >= 4:
		menu_feedback.text = "A COMPANHIA JÁ TEM QUATRO INTEGRANTES."
		return
	for member in expedition_group_members:
		if str(member.get("name", "")).to_lower() == candidate.to_lower():
			menu_feedback.text = "ESSE AVENTUREIRO JÁ ESTÁ NA COMPANHIA."
			return
	expedition_group_members.append({"name": candidate, "role": member_role})
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "INTEGRANTE REGISTRADO. A COMPANHIA AGORA TEM %d/4 MEMBROS." % expedition_group_members.size()


func _sync_guild_companion_followers() -> void:
	if not is_instance_valid(player):
		return
	for member in expedition_group_members:
		if str(member.get("origin", "")) != "npc":
			continue
		var member_name := str(member.get("name", ""))
		if member_name.is_empty():
			continue
		var companion_name := "GuildCompanion_" + member_name.replace(" ", "_")
		if get_node_or_null(companion_name) != null:
			continue
		var companion := _make_person(companion_name, player.global_position + Vector3(2.0, 0.0, 2.0), false)
		companion.name = companion_name
		companion.set_meta("interact_name", member_name)
		companion.set_meta("guild_companion", true)
		var companion_role := str(member.get("role", ""))
		var companion_body := companion.get_node_or_null("Body") as MeshInstance3D
		if companion_body:
			companion_body.material_override = _painter_mat(_guild_role_tint(companion_role), 2.4, 0.1, 0, _guild_role_accent(companion_role))
		var companion_sign := Label3D.new()
		companion_sign.text = "%s  •  COMPANHIA" % member_name.to_upper()
		companion_sign.position = Vector3(0.0, 3.2, 0.0)
		companion_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		companion_sign.font_size = 34
		companion_sign.modulate = Color("d9c9a8")
		companion.add_child(companion_sign)


func _guild_role_tint(role: String) -> Color:
	match role:
		"Curandeiro":
			return Color("718b65")
		"Batedor":
			return Color("4e7180")
		"Arcanista":
			return Color("397e82")
		"Guerreira Real":
			return Color("7c4a63")
		"Guerreiro":
			return Color("8a4a3f")
		_:
			return Color("a66a53")


func _guild_role_accent(role: String) -> Color:
	match role:
		"Curandeiro":
			return Color("42593a")
		"Batedor":
			return Color("2d4753")
		"Arcanista":
			return Color("1f4a4d")
		"Guerreira Real":
			return Color("d8b355")
		"Guerreiro":
			return Color("4a2721")
		_:
			return Color("6b4433")


func _update_guild_companion_followers(delta: float) -> void:
	if not game_started:
		return
	var follower_slot := 0
	for member in expedition_group_members:
		if str(member.get("origin", "")) != "npc":
			continue
		var companion := get_node_or_null("GuildCompanion_" + str(member.get("name", "")).replace(" ", "_"))
		if companion:
			var side := 1.0 if follower_slot % 2 == 0 else -1.0
			var follow_target := player.global_position + Vector3(1.8 * side, 0.0, 2.2)
			companion.global_position = companion.global_position.lerp(follow_target, clampf(delta * 3.0, 0.0, 1.0))
		follower_slot += 1


func _guild_contract_by_id(contract_id: int) -> Dictionary:
	for contract in GUILD_CONTRACTS:
		if int(contract.get("id", -1)) == contract_id:
			return contract
	return {}


func _guild_rank_name() -> String:
	var rank_name := str(GUILD_RANKS[0].get("name", "Batedor de Novato"))
	for rank in GUILD_RANKS:
		if guild_reputation >= int(rank.get("min_reputation", 0)):
			rank_name = str(rank.get("name", rank_name))
	return rank_name


func _guild_contract_progress_text(contract_id: int) -> String:
	var contract := _guild_contract_by_id(contract_id)
	if contract.is_empty():
		return ""
	match str(contract.get("kind", "")):
		"CACA":
			return "Abates %d/%d" % [guild_contract_hunt_count, int(contract.get("goal", 0))]
		"COLETA":
			return "Ervas %d/%d" % [swamp_herbs, int(contract.get("goal", 0))]
		"EXPLORACAO":
			return "Pedras-Âncora %d/%d" % [ancient_waystone_ids.size(), int(contract.get("goal", 0))]
		"FRONTEIRA":
			return "Alvos de fronteira %d/%d" % [frontier_hunt_ids.size(), int(contract.get("goal", 0))]
	return ""


func _guild_contract_ready(contract_id: int) -> bool:
	var contract := _guild_contract_by_id(contract_id)
	if contract.is_empty():
		return false
	match str(contract.get("kind", "")):
		"CACA":
			return guild_contract_hunt_count >= int(contract.get("goal", 0))
		"COLETA":
			return swamp_herbs >= int(contract.get("goal", 0))
		"EXPLORACAO":
			return ancient_waystone_ids.size() >= int(contract.get("goal", 0))
		"FRONTEIRA":
			return frontier_hunt_ids.size() >= int(contract.get("goal", 0))
	return false


func _accept_guild_contract(contract_id: int) -> void:
	if guild_active_contract >= 0:
		menu_feedback.text = "CONCLUA OU ABANDONE O CONTRATO ATIVO PRIMEIRO."
		return
	if _guild_contract_by_id(contract_id).is_empty():
		menu_feedback.text = "CONTRATO DESCONHECIDO."
		return
	if guild_contracts_claimed.has(contract_id):
		menu_feedback.text = "ESSE CONTRATO JÁ FOI CONCLUÍDO."
		return
	guild_active_contract = contract_id
	guild_contract_hunt_count = 0
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "CONTRATO ACEITO. CONCLUA NO QUADRO DA GUILDA PARA RECEBER A RECOMPENSA."


func _abandon_guild_contract() -> void:
	if guild_active_contract < 0:
		menu_feedback.text = "NENHUM CONTRATO ATIVO."
		return
	guild_active_contract = -1
	guild_contract_hunt_count = 0
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "CONTRATO ABANDONADO. A GUILDA NÃO COBRA A MULTA DESTA VEZ."


func _nearest_live_enemy_to(from_position: Vector3, radius: float) -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := radius
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.get("dead") == true:
			continue
		var enemy_distance := from_position.distance_to(enemy.global_position)
		if enemy_distance < nearest_distance:
			nearest_distance = enemy_distance
			nearest = enemy
	return nearest


func _spawn_companion_flash(fx_position: Vector3, fx_color: Color) -> void:
	var flash := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.22
	flash_mesh.height = 0.44
	flash.mesh = flash_mesh
	var flash_material := StandardMaterial3D.new()
	flash_material.albedo_color = fx_color
	flash_material.emission_enabled = true
	flash_material.emission = fx_color
	flash_material.emission_energy_multiplier = 2.0
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.material_override = flash_material
	add_child(flash)
	flash.global_position = fx_position
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "scale", Vector3.ONE * 0.15, 0.3)
	flash_tween.tween_callback(flash.queue_free)


func _update_camera_culling(delta: float) -> void:
	if not camera_cull_enabled or not game_started:
		return
	camera_cull_accum += delta
	if camera_cull_accum < CAMERA_CULL_INTERVAL:
		return
	camera_cull_accum = 0.0
	if not is_instance_valid(player):
		return
	var active_camera := get_viewport().get_camera_3d()
	if active_camera == null:
		return
	for enemy in enemies:
		_apply_camera_cull_to_node(enemy, active_camera)
	for cull_npc_name in CAMERA_CULL_NPC_NAMES:
		_apply_camera_cull_to_node(get_node_or_null(cull_npc_name), active_camera)


func _apply_camera_cull_to_node(cull_node: Node3D, active_camera: Camera3D) -> void:
	if cull_node == null or not is_instance_valid(cull_node):
		return
	# NPCs não têm a propriedade "dead": get() devolve null e bool(null) falha
	# no GDScript de Android. Comparar com true é seguro para os dois casos.
	if cull_node.get("dead") == true:
		return
	var should_show := true
	if cull_node.global_position.distance_to(active_camera.global_position) > CAMERA_CULL_MAX_DISTANCE:
		should_show = false
	elif not active_camera.is_position_in_frustum(cull_node.global_position + Vector3(0.0, 1.0, 0.0)) and not active_camera.is_position_in_frustum(cull_node.global_position + Vector3(0.0, 2.6, 0.0)):
		should_show = false
	if should_show:
		if cull_node.has_meta("camera_cull_hidden"):
			cull_node.remove_meta("camera_cull_hidden")
			cull_node.visible = true
	else:
		if not cull_node.has_meta("camera_cull_hidden") and cull_node.visible:
			cull_node.set_meta("camera_cull_hidden", true)
			cull_node.visible = false


func _update_guild_companion_combat(delta: float) -> void:
	if not game_started or not is_instance_valid(player):
		return
	tactical_command_cooldown = maxf(0.0, tactical_command_cooldown - delta)
	for member in expedition_group_members:
		if str(member.get("origin", "")) != "npc":
			continue
		var member_name := str(member.get("name", ""))
		var companion := get_node_or_null("GuildCompanion_" + member_name.replace(" ", "_"))
		if companion == null:
			continue
		var companion_role := str(member.get("role", ""))
		var action_cooldown := maxf(0.0, float(companion_action_cooldowns.get(member_name, 0.0)) - delta)
		companion_action_cooldowns[member_name] = action_cooldown
		if action_cooldown > 0.0:
			continue
		var bond_level := _company_bond_level()
		if companion_role == "Curandeiro" and player.hp < player.max_hp:
			if companion_stance == "agressivo":
				if bond_level >= 3:
					player.hp = mini(player.max_hp, player.hp + 24)
				elif bond_level == 2:
					player.hp = mini(player.max_hp, player.hp + 20)
				else:
					player.hp = mini(player.max_hp, player.hp + 16)
				companion_action_cooldowns[member_name] = 4.5
			else:
				if bond_level >= 3:
					player.hp = mini(player.max_hp, player.hp + 20)
				elif bond_level == 2:
					player.hp = mini(player.max_hp, player.hp + 16)
				else:
					player.hp = mini(player.max_hp, player.hp + 12)
				companion_action_cooldowns[member_name] = 6.0
			player_health_changed(player.hp, player.max_hp)
			_spawn_companion_flash(companion.global_position + Vector3(0.0, 2.2, 0.0), Color("9fd8a8"))
		elif companion_role != "Curandeiro":
			var stance_radius := 10.0 if companion_stance == "agressivo" else 7.0
			var combat_target := _nearest_live_enemy_to(companion.global_position, stance_radius)
			if combat_target:
				if companion_stance == "agressivo":
					if bond_level >= 3:
						combat_target.take_damage(16)
					elif bond_level == 2:
						combat_target.take_damage(14)
					else:
						combat_target.take_damage(12)
					companion_action_cooldowns[member_name] = 2.0
				else:
					if bond_level >= 3:
						combat_target.take_damage(14)
					elif bond_level == 2:
						combat_target.take_damage(12)
					else:
						combat_target.take_damage(10)
					companion_action_cooldowns[member_name] = 2.5
				_spawn_companion_flash(combat_target.global_position + Vector3(0.0, 1.5, 0.0), Color("d8b77c"))


func _trigger_tactical_command() -> void:
	if not game_started or not is_instance_valid(player):
		return
	if tactical_command_cooldown > 0.0:
		toast_label.text = "A companhia ainda se recompõe: comando tático pronto em %d s." % int(ceil(tactical_command_cooldown))
		return
	var acting_members: Array = []
	for member in expedition_group_members:
		if str(member.get("origin", "")) == "npc":
			acting_members.append(member)
	if acting_members.is_empty():
		toast_label.text = "Tobi não tem companheiros para comandar. Recrute aliados na Guilda ou converse com aventureiros do mundo."
		return
	var bond_level := _company_bond_level()
	var healer_count := 0
	var scout_count := 0
	var arcanist_count := 0
	var warrior_count := 0
	var healed_amount := 0
	for member in acting_members:
		var member_name := str(member.get("name", ""))
		var companion_role := str(member.get("role", ""))
		var companion := get_node_or_null("GuildCompanion_" + member_name.replace(" ", "_"))
		if companion_role == "Curandeiro":
			healer_count += 1
			var heal_amount := 0
			if bond_level >= 3:
				heal_amount = 40
			elif bond_level == 2:
				heal_amount = 32
			else:
				heal_amount = 25
			if player.hp < player.max_hp:
				player.hp = mini(player.max_hp, player.hp + heal_amount)
				healed_amount += heal_amount
			if companion != null:
				_spawn_companion_flash(companion.global_position + Vector3(0.0, 2.2, 0.0), Color("9fd8a8"))
		elif companion_role == "Batedor":
			scout_count += 1
			var scout_target := _nearest_live_enemy_to(player.global_position, 16.0)
			if scout_target:
				if bond_level >= 3:
					scout_target.take_damage(26)
				elif bond_level == 2:
					scout_target.take_damage(22)
				else:
					scout_target.take_damage(18)
				_spawn_companion_flash(scout_target.global_position + Vector3(0.0, 1.5, 0.0), Color("8fd0c9"))
		elif companion_role == "Arcanista":
			arcanist_count += 1
			var focus_target := _nearest_live_enemy_to(player.global_position, 16.0)
			if focus_target:
				var strike_damage := 14
				if bond_level >= 3:
					strike_damage = 22
				elif bond_level == 2:
					strike_damage = 18
				for enemy in get_tree().get_nodes_in_group("enemies"):
					if enemy == null or not is_instance_valid(enemy) or enemy.get("dead") == true:
						continue
					if enemy.global_position.distance_to(focus_target.global_position) <= 6.0:
						enemy.take_damage(strike_damage)
				_spawn_companion_flash(focus_target.global_position + Vector3(0.0, 1.5, 0.0), Color("9fb8e8"))
		else:
			warrior_count += 1
			var warrior_target := _nearest_live_enemy_to(player.global_position, 12.0)
			if warrior_target:
				if bond_level >= 3:
					warrior_target.take_damage(42)
				elif bond_level == 2:
					warrior_target.take_damage(36)
				else:
					warrior_target.take_damage(30)
				_spawn_companion_flash(warrior_target.global_position + Vector3(0.0, 1.5, 0.0), Color("d8b77c"))
	tactical_command_cooldown = 45.0
	if healed_amount > 0:
		player_health_changed(player.hp, player.max_hp)
	toast_label.text = "COMANDO TÁTICO! A companhia obedeceu: %d golpe(s), %d cura(s) e %d investida(s) arcana(s). Recarga: 45 s." % [warrior_count + scout_count, healer_count, arcanist_count]


func _princess_in_company() -> bool:
	for member in expedition_group_members:
		if str(member.get("name", "")).to_lower() == "princesa de azulan":
			return true
	return false


func _princess_interact() -> void:
	if princess_married:
		toast_label.text = "Princesa de Azulan: Tobi, meu coração é seu — hoje e em todas as eras deste reino."
		return
	if princess_pending_proposal:
		princess_pending_proposal = false
		princess_married = true
		_grant_xp(120)
		shards += 5
		potions += 3
		_update_inventory()
		toast_label.text = "CASAMENTO REAL! Tobi e a Princesa de Azulan uniram seus destinos. +120 XP • 5 Fragmentos • 3 Poções • Anel de Família forjado"
		_save_game()
		return
	if princess_affinity < 5:
		princess_affinity = mini(princess_affinity + 1, 5)
		toast_label.text = "Princesa de Azulan: sua voz traz cor ao Silêncio, Tobi. Volte a me buscar. (Afinidade %d/5)" % princess_affinity
		_save_game()
		return
	if not _princess_in_company():
		if expedition_group_members.size() >= 4:
			toast_label.text = "Princesa de Azulan: sua companhia está completa. Quando houver um lugar, eu marcharei com vocês."
			return
		expedition_group_members.append({"name": "Princesa de Azulan", "role": "Guerreira Real", "origin": "npc"})
		_sync_guild_companion_followers()
		_save_game()
		toast_label.text = "A PRINCESA DE AZULAN ENTROU NA COMPANHIA! Ela luta ao lado de Tobi como Guerreira Real."
		return
	if princess_affinity < 8:
		princess_affinity = mini(princess_affinity + 1, 8)
		if princess_affinity >= 8:
			princess_proposal_from = "princesa"
			princess_pending_proposal = true
			toast_label.text = "Princesa de Azulan: Tobi... antes que você fale qualquer coisa: eu é quem pede. Aceita casar comigo? Fale novamente para responder."
		else:
			toast_label.text = "Princesa de Azulan: cada batalha ao seu lado me faz acreditar num mundo além do Silêncio. (Afinidade %d/8)" % princess_affinity
		_save_game()
		return
	princess_proposal_from = "tobi"
	princess_pending_proposal = true
	toast_label.text = "Princesa de Azulan: Tobi... fale novamente para confirmar o pedido de casamento."
	_save_game()


func _princess_choose_path(chosen_path: String) -> void:
	if not princess_married or princess_path != "":
		return
	if chosen_path == "fuga":
		princess_path = "fuga"
		if is_instance_valid(player):
			player.max_hp += 20
			player.hp = player.max_hp
			player_health_changed(player.hp, player.max_hp)
		toast_label.text = "FUGA CONJUNTA! Tobi e a Princesa de Azulan deixaram o reino sob o véu da noite, de mãos dadas. Vida máxima +20 — nada neste mundo os separa."
	else:
		princess_path = "azulan"
		shards += 10
		guild_reputation += 15
		for member_index in range(expedition_group_members.size()):
			if str(expedition_group_members[member_index].get("name", "")).to_lower() == "princesa de azulan":
				expedition_group_members.remove_at(member_index)
				break
		_sync_guild_companion_followers()
		toast_label.text = "PERMANÊNCIA EM AZULAN! A princesa fica como herdeira do trono e abençoa a jornada de Tobi. +10 Fragmentos Rubros • +15 Reputação da Guilda"
	_save_game()
	_update_inventory()
	_show_menu_page("guild")


func _merchant_interact() -> void:
	var herbs_sold := swamp_herbs
	var ears_sold := goblin_ears
	if herbs_sold > 0 or ears_sold > 0:
		var earnings := herbs_sold * 1 + ears_sold * 2
		swamp_herbs = 0
		goblin_ears = 0
		shards += earnings
		_update_inventory()
		_save_game()
		toast_label.text = "Otílio: negócio justo é negócio feliz! Vendi %d ervas e %d orelhas. +%d Fragmentos Rubros" % [herbs_sold, ears_sold, earnings]
		return
	if shards >= 3:
		shards -= 3
		potions += 1
		_update_inventory()
		_save_game()
		toast_label.text = "Otílio: poção fresca, feita com ervas da vila do moinho. Poção +1 • Fragmentos -3"
		return
	toast_label.text = "Otílio: traga Ervas do Pântano (1 fragmento cada) ou Orelhas de Goblin (2 cada) — ou volte com 3 Fragmentos por uma poção."


func _check_company_bond_rewards() -> void:
	if not expedition_group_created:
		return
	var reward_parts: Array[String] = []
	if company_battle_xp >= 10 and not company_bond_reward_ten:
		company_bond_reward_ten = true
		potions += 1
		reward_parts.append("Vínculo nível 2: +1 Poção")
	if company_battle_xp >= 25 and not company_bond_reward_twentyfive:
		company_bond_reward_twentyfive = true
		potions += 2
		shards += 2
		reward_parts.append("Vínculo nível 3: +2 Poções, +2 Fragmentos")
	if company_battle_xp >= 60 and not company_bond_reward_sixty:
		company_bond_reward_sixty = true
		potions += 3
		shards += 5
		reward_parts.append("Vínculo máximo: +3 Poções, +5 Fragmentos")
	if reward_parts.is_empty():
		return
	_update_inventory()
	_save_game()
	toast_label.text = "VÍNCULO DE BATALHA FORTALECIDO! %s" % " • ".join(reward_parts)


func _company_bond_rewards_claimed() -> int:
	var claimed := 0
	for bond_flag in [company_bond_reward_ten, company_bond_reward_twentyfive, company_bond_reward_sixty]:
		if bond_flag:
			claimed += 1
	return claimed


func _company_bond_level() -> int:
	if company_battle_xp >= 25:
		return 3
	if company_battle_xp >= 10:
		return 2
	return 1


func _set_companion_stance(new_stance: String) -> void:
	if new_stance != "agressivo" and new_stance != "protegendo":
		return
	companion_stance = new_stance
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "MODO DE BATALHA DA COMPANHIA: %s" % new_stance.to_upper()


func _offer_npc_affinity_gift(npc_name: String, gift_item: String) -> void:
	var gift_label := ""
	var gift_available := false
	if gift_item == "erva":
		gift_label = "Erva do Pântano"
		gift_available = swamp_herbs > 0
	elif gift_item == "orelha":
		gift_label = "Orelha de Goblin"
		gift_available = goblin_ears > 0
	if not gift_available:
		menu_feedback.text = "VOCÊ NÃO TEM %s PARA OFERECER A %s." % [gift_label.to_upper(), npc_name.to_upper()]
		return
	var affinity_before_gift := maxi(0, int(npc_affinity.get(npc_name, 0)))
	if gift_item == "erva":
		swamp_herbs = maxi(0, swamp_herbs - 1)
	else:
		goblin_ears = maxi(0, goblin_ears - 1)
	npc_affinity[npc_name] = mini(affinity_before_gift + 2, 9)
	_update_inventory()
	_save_game()
	menu_feedback.text = "%s ACEITOU O PRESENTE (%s)! Afinidade %d/9 (+2)." % [npc_name, gift_label, int(npc_affinity.get(npc_name, 0))]
	_show_menu_page("guild")


func _register_npc_dialogue(npc_name: String) -> void:
	var current := maxi(0, int(npc_affinity.get(npc_name, 0)))
	if current < 9:
		npc_affinity[npc_name] = current + 1
		_save_game()


func _recruit_world_npc(npc_name: String) -> void:
	if not expedition_group_created:
		menu_feedback.text = "CRIE SUA COMPANHIA PRIMEIRO."
		return
	if expedition_group_members.size() >= 4:
		menu_feedback.text = "A COMPANHIA JÁ TEM QUATRO INTEGRANTES."
		return
	var candidate_data := {}
	for candidate in RECRUITABLE_NPCS:
		if str(candidate.get("name", "")) == npc_name:
			candidate_data = candidate
			break
	if candidate_data.is_empty():
		menu_feedback.text = "ESSE AVENTUREIRO NÃO ESTÁ DISPONÍVEL PARA RECRUTAMENTO."
		return
	for member in expedition_group_members:
		if str(member.get("name", "")).to_lower() == npc_name.to_lower():
			menu_feedback.text = "ESSE AVENTUREIRO JÁ ESTÁ NA COMPANHIA."
			return
	var required_affinity := int(candidate_data.get("affinity_required", 3))
	if int(npc_affinity.get(npc_name, 0)) < required_affinity:
		menu_feedback.text = "%s AINDA NÃO CONFIAMA O SUFICIENTE NA COMPANHIA (%d/%d)." % [npc_name.to_upper(), int(npc_affinity.get(npc_name, 0)), required_affinity]
		return
	expedition_group_members.append({"name": npc_name, "role": str(candidate_data.get("role", "Aventureiro")), "origin": "npc"})
	_sync_guild_companion_followers()
	_save_game()
	_show_menu_page("guild")
	menu_feedback.text = "%s ENTROU NA COMPANHIA. A GUILDA REGISTROU O RECRUTAMENTO." % npc_name.to_upper()



func _save_from_menu() -> void:
	_save_game()
	menu_feedback.text = "PROGRESSO SALVO COM SUCESSO"


func _upgrade_from_menu() -> void:
	var previous_level := weapon_level
	_upgrade_weapon()
	_show_menu_page("equipment")
	if weapon_level > previous_level:
		menu_feedback.text = "ESPADA APRIMORADA • NÍVEL +%d" % weapon_level
	elif is_instance_valid(toast_label):
		menu_feedback.text = toast_label.text


func _upgrade_armor_from_menu() -> void:
	var previous_level := armor_level
	_upgrade_armor()
	_show_menu_page("equipment")
	if armor_level > previous_level:
		menu_feedback.text = "ARMADURA APRIMORADA • NÍVEL %d/3" % armor_level
	elif is_instance_valid(toast_label):
		menu_feedback.text = toast_label.text


func _set_camera_sensitivity(value: float) -> void:
	camera_sensitivity_setting = value
	if is_instance_valid(player): player.camera_sensitivity = value


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		camera_sensitivity_setting = clampf(float(cfg.get_value("controls", "camera_sensitivity", 0.006)), 0.003, 0.012)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "camera_sensitivity", camera_sensitivity_setting)
	var result := cfg.save(settings_path)
	if is_instance_valid(menu_feedback):
		menu_feedback.text = "CONFIGURAÇÕES SALVAS" if result == OK else "NÃO FOI POSSÍVEL SALVAR"


func _hud_bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = color.lightened(0.22)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.anti_aliasing = true
	return style


func _hud_panel_texture_style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = HUD_PANEL_TEXTURE
	style.texture_margin_left = 18.0
	style.texture_margin_right = 18.0
	style.texture_margin_top = 16.0
	style.texture_margin_bottom = 16.0
	style.modulate_color = tint
	style.draw_center = true
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style


func _hud_bar_frame_style() -> StyleBox:
	# Moldura lisa (sem textura de pedra/madeira) para combinar com os botões
	# arredondados e os painéis translúcidos do HUD.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.045, 0.05, 0.92)
	style.border_color = Color(HUD_STYLE.GOLD.r, HUD_STYLE.GOLD.g, HUD_STYLE.GOLD.b, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


func _hud_bar_fill_style(texture: Texture2D) -> StyleBox:
	# As texturas antigas de madeira/pedra continuam no projeto, mas o preenchimento
	# agora é uma cor limpa com brilho superior para leitura rápida no celular.
	var fill: Color = HUD_STYLE.HEALTH
	if texture == HUD_STAMINA_TEXTURE:
		fill = Color("6fbf5b")
	elif texture == HUD_XP_TEXTURE:
		fill = HUD_STYLE.XP
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = fill.lightened(0.35)
	style.border_width_top = 1
	style.set_corner_radius_all(6)
	return style


func _ui_button_texture_style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = HUD_PANEL_TEXTURE
	style.texture_margin_left = 18.0
	style.texture_margin_right = 18.0
	style.texture_margin_top = 16.0
	style.texture_margin_bottom = 16.0
	style.modulate_color = tint
	style.draw_center = true
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _hud_button_style(fill: Color, accent: Color, radius: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = accent
	style.set_border_width_all(2)
	# Sombras menores reduzem o custo de renderização em telas móveis.
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 1)
	style.set_corner_radius_all(radius)
	style.corner_detail = 4
	style.anti_aliasing = false
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _touch_action(action: String) -> void:
	if action == "attack": player.do_attack()
	elif action == "jump": player.do_jump()
	elif action == "interact": _interact()
	elif action == "dodge": player.do_dodge()
	elif action == "potion": _use_potion()
	elif action == "upgrade": _upgrade_weapon()
	elif action == "inventory": _toggle_inventory()
	elif action == "shadow": player.do_shadow_pulse()
	elif action == "guard": player.do_guard()
	elif action == "sniff": _breu_sniff()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if is_instance_valid(menu_layer) and menu_layer.visible:
				_menu_back()
			elif game_started:
				_open_menu("pause")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_I:
			if is_instance_valid(menu_layer) and menu_layer.visible:
				_show_menu_page("inventory")
			else:
				_open_menu("inventory")
			get_viewport().set_input_as_handled()

func _toggle_inventory() -> void:
	if is_instance_valid(menu_layer) and menu_layer.visible:
		if menu_page == "inventory": _menu_back()
		else: _show_menu_page("inventory")
	else:
		_open_menu("inventory")

func _process(delta: float) -> void:
	day_clock = fposmod(day_clock + delta * 0.0022, TAU)
	weather_clock = fposmod(weather_clock + delta, 240.0)
	_update_weather()
	if is_instance_valid(sun_light):
		var daylight := 0.52 + 0.48 * maxf(0.0, sin(day_clock))
		sun_light.light_energy = 0.28 + daylight * 0.95
		sun_light.rotation_degrees.x = -18.0 - daylight * 48.0
		if world_environment and world_environment.environment:
			world_environment.environment.ambient_light_energy = 0.28 + daylight * 0.42
	if save_toast_timer > 0.0:
		save_toast_timer = maxf(0.0, save_toast_timer - delta)
		if save_toast_timer == 0.0 and toast_label and toast_label.text == "Progresso salvo": toast_label.text = ""
	if boss_hud_panel:
		boss_hud_panel.visible = quest_stage == 12 or quest_stage == 21
		if quest_stage == 12:
			var river_boss := get_node_or_null("Leviata_do_Lodo")
			if river_boss and boss_health_bar:
				boss_health_bar.value = maxf(0.0, float(river_boss.get("hp")))
		elif quest_stage == 21:
			var final_boss := get_node_or_null("Silencio_Cinzento")
			if final_boss and boss_health_bar:
				boss_health_bar.value = maxf(0.0, float(final_boss.get("hp")))
	if not is_instance_valid(player): return
	_update_guild_companion_followers(delta)
	_update_guild_companion_combat(delta)
	_update_camera_culling(delta)
	# Modelos opcionais entram somente quando o jogador alcança a área correspondente.
	# A carga em thread mantém a exploração jogável enquanto GLBs e texturas são preparados.
	if not low_memory_android and not nature_models_stream_requested and player.global_position.distance_to(Vector3(-145.0, 0.0, -145.0)) < 90.0:
		nature_models_stream_requested = true
		_build_downloaded_nature_models()
	if not low_memory_android and not itch_dungeon_stream_requested and player.global_position.distance_to(Vector3(226.0, 0.0, 89.0)) < 82.0:
		_start_itch_dungeon_streaming()
	if not low_memory_android and itch_dungeon_stream_requested and not itch_dungeon_assets_loaded:
		_poll_itch_dungeon_streaming()
	var nearest := 999.0
	var npc := get_node_or_null("Mestre Azulan")
	if npc:
		nearest = player.global_position.distance_to(npc.global_position)
	var shrine := get_node_or_null("OldShrine")
	var shrine_distance := player.global_position.distance_to(shrine.global_position) if shrine else 999.0
	var river_npc := get_node_or_null("Guardião do Rio")
	var river_distance := player.global_position.distance_to(river_npc.global_position) if river_npc else 999.0
	var herbalist_npc := get_node_or_null("Nara Herbalista")
	var herbalist_distance := player.global_position.distance_to(herbalist_npc.global_position) if herbalist_npc else 999.0
	var princess_npc := get_node_or_null("Princesa de Azulan")
	var princess_distance := player.global_position.distance_to(princess_npc.global_position) if princess_npc else 999.0
	var merchant_npc := get_node_or_null("Mercador Otílio")
	var merchant_distance := player.global_position.distance_to(merchant_npc.global_position) if merchant_npc else 999.0
	var alchemy_bench := get_node_or_null("BancadaDeAlquimia")
	var alchemy_distance := player.global_position.distance_to(alchemy_bench.global_position) if alchemy_bench else 999.0
	var river_puzzle := get_node_or_null("RiverShrinePuzzle")
	var river_puzzle_distance := player.global_position.distance_to(river_puzzle.global_position) if river_puzzle else 999.0
	var nearest_chest_id := _nearest_river_chest()
	var nearest_lantern_id := _nearest_whisper_lantern()
	var grove_distance := Vector2(player.global_position.x - 96.0, player.global_position.z + 145.0).length()
	if whisper_grove_label:
		whisper_grove_label.visible = grove_distance < 24.0
		whisper_grove_label.text = "BOSQUE DOS SUSSURROS  •  %d/3 LANTERNAS" % whisper_lantern_ids.size()
	var lantern_distance := player.global_position.distance_to(get_node_or_null("WhisperLantern_%d" % nearest_lantern_id).global_position) if nearest_lantern_id >= 0 and get_node_or_null("WhisperLantern_%d" % nearest_lantern_id) else 999.0
	var stag_guardian := get_node_or_null("WhisperStagGuardian")
	var stag_guardian_distance := player.global_position.distance_to(stag_guardian.global_position) if stag_guardian else 999.0
	var chest_distance := player.global_position.distance_to(get_node_or_null("RiverTreasureChest_%d" % nearest_chest_id).global_position) if nearest_chest_id >= 0 and get_node_or_null("RiverTreasureChest_%d" % nearest_chest_id) else 999.0
	var guild_board := get_node_or_null("GuildaDosVigias/GuildContractBoard")
	var guild_distance := player.global_position.distance_to(guild_board.global_position) if guild_board else 999.0
	var bell_tower := get_node_or_null("EchoingBellTower")
	var bell_tower_distance := player.global_position.distance_to(bell_tower.global_position) if bell_tower else 999.0
	var final_altar := get_node_or_null("TronoObsidiano/FinalCheckpointAltar")
	var final_altar_distance := player.global_position.distance_to(final_altar.global_position) if final_altar else 999.0
	var nearest_waystone_id := _nearest_ancient_waystone()
	var waystone_node := get_node_or_null("AncientWaystone_%d" % nearest_waystone_id) if nearest_waystone_id >= 0 else null
	var waystone_distance := player.global_position.distance_to(waystone_node.global_position) if waystone_node else 999.0
	var nearest_ashen_relic_id := _nearest_ashen_relic()
	var ashen_relic_distance := 999.0
	if nearest_ashen_relic_id >= 0:
		var ashen_relic := get_node_or_null("AldeiaDasCinzas/AshenRelic_%d" % nearest_ashen_relic_id)
		if ashen_relic: ashen_relic_distance = player.global_position.distance_to(ashen_relic.global_position)
	var ashen_altar := get_node_or_null("AldeiaDasCinzas/AshenRewardAltar")
	var ashen_altar_distance := player.global_position.distance_to(ashen_altar.global_position) if ashen_altar else 999.0
	var nearest_guild_relic_distance := 999.0
	for relic_id in range(3):
		var relic := get_node_or_null("GuildRelic_%d" % relic_id)
		if relic and relic.visible:
			nearest_guild_relic_distance = minf(nearest_guild_relic_distance, player.global_position.distance_to(relic.global_position))
	var echo_crystal_distance := _nearest_expedition_relic_distance("CavernaDoEco", "EchoCrystal", 3)
	var ashen_rune_distance := _nearest_expedition_relic_distance("MasmorraDasCinzas", "AshenRune", 3)
	var ashen_gate := get_node_or_null("MasmorraDasCinzas/AshenInnerSealDoor")
	var ashen_gate_distance := player.global_position.distance_to(ashen_gate.global_position) if ashen_gate and ashen_gate.visible else 999.0
	var silence_sigil_distance := _nearest_expedition_relic_distance("CasteloDoSilencio", "SilenceSigil", 3)
	var nearest_mill_gear_id := _nearest_mill_gear()
	var mill_gear_distance := 999.0
	if nearest_mill_gear_id >= 0:
		var mill_gear := get_node_or_null("VilaDoMoinho/MillGear_%d" % nearest_mill_gear_id)
		if mill_gear: mill_gear_distance = player.global_position.distance_to(mill_gear.global_position)
	var mill_lever := get_node_or_null("VilaDoMoinho/MillWheelLever")
	var mill_lever_distance := player.global_position.distance_to(mill_lever.global_position) if mill_lever else 999.0
	if mill_wheel_repaired and mill_lever_distance < 90.0:
		var active_wheel := get_node_or_null("VilaDoMoinho/WaterMill/WaterWheelAssembly") as Node3D
		if active_wheel: active_wheel.rotate_object_local(Vector3(0.0, 0.0, 1.0), delta * 0.7)
	if mill_gear_distance < 3.5: prompt_label.text = "E: RECOLHER ENGRENAGEM DO MOINHO  •  (%d/3)" % mill_gear_ids.size()
	elif mill_lever_distance < 4.0 and mill_gear_ids.size() < 3: prompt_label.text = "RODA PARADA — REÚNA AS 3 ENGRENAGENS (%d/3)" % mill_gear_ids.size()
	elif mill_lever_distance < 4.0 and not mill_wheel_repaired: prompt_label.text = "E: ACIONAR A RODA D'ÁGUA REPARADA"
	elif mill_lever_distance < 4.0: prompt_label.text = "RODA D'ÁGUA RESTAURADA"
	elif guild_distance < 4.5: prompt_label.text = "E: QUADRO DA GUILDA DOS VIGIAS"
	elif nearest_guild_relic_distance < 3.8: prompt_label.text = "E: RECUPERAR SELO ANTIGO"
	elif echo_crystal_distance < 4.0: prompt_label.text = "E: RECUPERAR CRISTAL DO ECO  •  (%d/3)" % echo_crystal_ids.size()
	elif ashen_gate_distance < 5.2 and not ashen_inner_gate_open and ashen_rune_ids.size() < 2: prompt_label.text = "SELO INTERNO — DECIFRE 2 RUNAS (%d/2)" % ashen_rune_ids.size()
	elif ashen_gate_distance < 5.2 and not ashen_inner_gate_open: prompt_label.text = "E: ABRIR O SELO DA CÂMARA FINAL"
	elif ashen_rune_distance < 4.0: prompt_label.text = "E: DECIFRAR RUNA DAS CINZAS  •  (%d/3)" % ashen_rune_ids.size()
	elif silence_sigil_distance < 4.0: prompt_label.text = "E: RECUPERAR SELO DO SILÊNCIO  •  (%d/3)" % silence_sigil_ids.size()
	elif nearest < 4.0: prompt_label.text = "E: FALAR COM AZULAN  •  U: FORJAR ESPADA"
	elif alchemy_distance < 4.0: prompt_label.text = "E: PREPARAR POÇÃO  •  2 ERVAS + 1 ESSÊNCIA"
	elif herbalist_distance < 4.5: prompt_label.text = "E: FALAR COM NARA  •  POÇÃO: 2 FRAGMENTOS"
	elif princess_distance < 4.5: prompt_label.text = "E: CONFIRMAR O PEDIDO À PRINCESA" if princess_pending_proposal else "E: FALAR COM A PRINCESA DE AZULAN"
	elif merchant_distance < 4.5: prompt_label.text = "E: NEGOCIAR COM O MERCADOR OTÍLIO"
	elif river_distance < 4.5: prompt_label.text = "E: FALAR COM O GUARDIÃO DO RIO"
	elif chest_distance < 3.2: prompt_label.text = "E: ABRIR BAÚ DO RIO PRATEADO"
	elif lantern_distance < 3.5: prompt_label.text = "E: ACENDER LANTERNA DO BOSQUE (%d/3)" % whisper_lantern_ids.size()
	elif stag_guardian_distance < 4.5 and whisper_lantern_ids.size() < 3: prompt_label.text = "O GUARDIÃO AGUARDA AS 3 LANTERNAS"
	elif stag_guardian_distance < 4.5 and whisper_guardian_reward_claimed: prompt_label.text = "O GUARDIÃO JÁ CONCEDEU SUA BÊNÇÃO"
	elif stag_guardian_distance < 4.5: prompt_label.text = "E: RECEBER A BÊNÇÃO DO GUARDIÃO"
	elif ashen_relic_distance < 3.6: prompt_label.text = "E: RECUPERAR RELÍQUIA DAS CINZAS  •  (%d/3)" % ashen_relic_ids.size()
	elif ashen_altar_distance < 4.0 and ashen_relic_ids.size() >= 3 and not ashen_reward_claimed: prompt_label.text = "E: REIVINDICAR TESOURO DA CRIPTA"
	elif ashen_altar_distance < 4.0 and ashen_reward_claimed: prompt_label.text = "ALTAR DAS CINZAS — DESPERTO"
	elif waystone_distance < 4.0: prompt_label.text = "E: ATIVAR PEDRA-ÂNCORA ANTIGA  •  (%d/3)" % ancient_waystone_ids.size()
	elif bell_tower_distance < 5.0 and bell_tower_ring_count < 3: prompt_label.text = "E: TOCAR O SINO ANTIGO  •  (%d/3)" % bell_tower_ring_count
	elif bell_tower_distance < 5.0: prompt_label.text = "SINO DO ÚLTIMO VIGIA — CONCLUÍDO"
	elif final_altar_distance < 5.0 and quest_stage >= 21: prompt_label.text = "E: ATIVAR ALTAR DA ÚLTIMA VIGÍLIA"
	elif river_puzzle_distance < 4.8 and not river_shrine_solved: prompt_label.text = "E: GIRAR O ANEL DO ASTROLÁBIO  •  (%d/3)" % (mini(_river_puzzle_current_ring() + 1, 3))
	elif river_puzzle_distance < 4.8 and river_shrine_solved: prompt_label.text = "ASTROLÁBIO RESTAURADO — RECOMPENSA COLETADA"
	elif shrine_distance < 3.8: prompt_label.text = "INTERAGIR — Santuário Esquecido"
	elif quest_stage == 5 and _nearest_swamp_totem_distance() < 3.5: prompt_label.text = "INTERAGIR — Purificar Totem"
	else: prompt_label.text = "Arraste o lado direito para mover a câmera"
	if stamina_bar and player.has_method("get_stamina"):
		stamina_bar.value = player.get_stamina()
	if shadow_skill_label and player.shadow_pulse_cooldown > 0.0:
		shadow_skill_label.text = "BREU  •  Pulso Sombrio: %.1fs" % player.shadow_pulse_cooldown
	elif shadow_skill_label:
		shadow_skill_label.text = "BREU  •  Pulso Sombrio pronto [K]"
	if Input.is_action_just_pressed("interact"):
		_interact()
	if Input.is_action_just_pressed("attack"):
		player.do_attack()
	if Input.is_action_just_pressed("potion"):
		_use_potion()
	if Input.is_action_just_pressed("upgrade"):
		_upgrade_weapon()
	if Input.is_action_just_pressed("sniff"):
		_breu_sniff()
	breu_sniff_cooldown = maxf(0.0, breu_sniff_cooldown - delta)
	if sniff_skill_label:
		sniff_skill_label.text = ("BREU  •  Faro: %.0fs" % breu_sniff_cooldown) if breu_sniff_cooldown > 0.0 else "BREU  •  Faro pronto [G]"

func _river_puzzle_current_ring() -> int:
	for i in range(3):
		if river_puzzle_ring_steps[i] != RIVER_PUZZLE_TARGETS[i]:
			return i
	return 2

func _nearest_swamp_totem_distance() -> float:
	var nearest := 999.0
	for i in range(3):
		var totem := get_node_or_null("SwampTotem_%d" % i)
		if totem and not totem.get_meta("used", false) and is_instance_valid(player):
			nearest = minf(nearest, player.global_position.distance_to(totem.global_position))
	return nearest

func _nearest_whisper_lantern() -> int:
	if not is_instance_valid(player): return -1
	var best_id := -1
	var best_distance := 3.5
	for i in range(3):
		if whisper_lantern_ids.has(i): continue
		var lantern := get_node_or_null("WhisperLantern_%d" % i)
		if lantern:
			var distance := player.global_position.distance_to(lantern.global_position)
			if distance < best_distance:
				best_distance = distance
				best_id = i
	return best_id

func _activate_whisper_lantern(lantern_id: int) -> void:
	if lantern_id < 0 or lantern_id >= 3 or whisper_lantern_ids.has(lantern_id): return
	var lantern := get_node_or_null("WhisperLantern_%d" % lantern_id)
	if not lantern: return
	whisper_lantern_ids.append(lantern_id)
	whisper_lantern_ids.sort()
	lantern.set_meta("lit", true)
	var flame := lantern.get_node_or_null("LanternFlame")
	if flame:
		flame.material_override = _painter_mat(Color("8ac9bc"), 7.0, 0.22)
	var light := lantern.get_node_or_null("LanternLight")
	if light: light.light_energy = 0.9
	_grant_xp(22)
	dark_essence += 1
	if whisper_lantern_ids.size() == 3:
		shards += 1
		if quest_stage == 15:
			quest_stage = 16
			quest_text = "Acorde o Cervo Guardião"
			objective_label.text = "Objetivo: receba a bênção do Cervo Guardião no bosque"
			toast_label.text = "AS TRÊS LUZES RETORNARAM! O Cervo Guardião despertou. Vá até o altar central."
			_update_quest()
		else:
			toast_label.text = "BOSQUE DESPERTOU! +22 XP • Essência +1 • Fragmento Rubro +1"
	else:
		toast_label.text = "LANTERNA ACESA (%d/3) • +22 XP • Essência Sombria +1" % whisper_lantern_ids.size()
	_update_inventory()
	_save_game()

func _nearest_river_chest() -> int:
	if not is_instance_valid(player): return -1
	var best_id := -1
	var best_distance := 3.2
	for i in range(3):
		if river_chest_ids.has(i): continue
		var chest := get_node_or_null("RiverTreasureChest_%d" % i)
		if chest:
			var distance := player.global_position.distance_to(chest.global_position)
			if distance < best_distance:
				best_distance = distance
				best_id = i
	return best_id

func _nearest_ashen_relic() -> int:
	if not is_instance_valid(player): return -1
	var best_id := -1
	var best_distance := 3.6
	for i in range(3):
		if ashen_relic_ids.has(i): continue
		var relic := get_node_or_null("AldeiaDasCinzas/AshenRelic_%d" % i)
		if relic:
			var distance := player.global_position.distance_to(relic.global_position)
			if distance < best_distance:
				best_distance = distance
				best_id = i
	return best_id

func _nearest_ancient_waystone() -> int:
	if not is_instance_valid(player): return -1
	var best_id := -1
	var best_distance := 4.0
	for i in range(3):
		if ancient_waystone_ids.has(i): continue
		var stone := get_node_or_null("AncientWaystone_%d" % i)
		if stone:
			var distance := player.global_position.distance_to(stone.global_position)
			if distance < best_distance:
				best_distance = distance
				best_id = i
	return best_id

func _build_final_region() -> void:
	var region := Node3D.new()
	region.name = "TronoObsidiano"
	region.position = Vector3(112.0, 0.0, -382.0)
	add_child(region)
	_build_biome_patch("AshenThroneGround", region.position, Vector2(112.0, 94.0), Color("373c40"))
	var approach := _box(self, "AshenThroneRoad", Vector3(112.0, 0.025, -320.0), Vector3(8.0, 0.05, 118.0), Color("4e4948"))
	approach.material_override = _painter_mat(Color("4e4948"), 4.0, 0.18, 2, Color("292d32"))
	# A broken gate frames the last ascent from the Red Gorge.
	for side in [-1.0, 1.0]:
		var gate_pillar := _box(region, "ThroneGatePillar", Vector3(side * 16.0, 5.0, 37.0), Vector3(3.0, 10.0, 3.0), Color("55565a"))
		gate_pillar.rotation.z = side * -0.06
		_box(region, "ThroneGateRune", Vector3(side * 16.0, 6.0, 35.35), Vector3(0.55, 3.4, 0.16), Color("9b777f"))
	_box(region, "ThroneGateLintel", Vector3(0.0, 10.2, 37.0), Vector3(36.0, 2.0, 3.0), Color("66636a"))
	# Wide arena dais, fractured black pillars and restrained ash-violet light.
	var dais := _sphere(region, "ThroneArenaDais", Vector3(0.0, 0.12, 0.0), 1.0, Color("292d33"), 0.25)
	dais.scale = Vector3(31.0, 0.22, 25.0)
	for i in range(10):
		var angle := TAU * float(i) / 10.0
		var pillar_pos := Vector3(cos(angle) * 25.0, 0.0, sin(angle) * 20.0)
		var pillar := _box(region, "AshenPillar_%02d" % i, pillar_pos + Vector3(0.0, 3.0, 0.0), Vector3(2.1, 6.0 + float(i % 3), 2.1), Color("4c5054"))
		pillar.rotation.z = randf_range(-0.08, 0.08)
		var rune := _box(region, "AshenPillarRune_%02d" % i, pillar_pos + Vector3(0.0, 3.0, 1.08), Vector3(0.18, 1.9, 0.08), Color("8e657a"))
		rune.material_override = _painter_mat(Color("8e657a"), 7.0, 0.16, 8, Color("56384f"))
	var throne := _box(region, "ObsidianThroneBack", Vector3(0.0, 4.0, -17.0), Vector3(8.0, 8.0, 2.2), Color("33383f"))
	_box(region, "ObsidianThroneSeat", Vector3(0.0, 1.3, -14.5), Vector3(9.0, 1.2, 6.0), Color("45414a"))
	for side in [-1.0, 1.0]:
		var spire := _box(region, "ThroneSpire", Vector3(side * 5.0, 7.0, -17.0), Vector3(1.0, 14.0, 1.0), Color("57505b"))
		spire.rotation.z = side * 0.13
	var heart := _sphere(region, "AshenHeart", Vector3(0.0, 5.0, -18.0), 1.1, Color("8b526f"), 1.5)
	heart.material_override = _painter_mat(Color("8b526f"), 8.0, 0.22, 8, Color("4b314d"))
	var heart_light := OmniLight3D.new()
	heart_light.name = "AshenHeartGlow"
	heart_light.position = Vector3(0.0, 5.0, -18.0)
	heart_light.light_color = Color("9a6c91")
	heart_light.light_energy = 1.25
	heart_light.omni_range = 18.0
	region.add_child(heart_light)
	# A rest altar before the arena becomes a persistent checkpoint.
	var altar := Node3D.new()
	altar.name = "FinalCheckpointAltar"
	altar.position = Vector3(0.0, 0.0, 29.0)
	altar.set_meta("interact_name", "Altar da Última Vigília")
	region.add_child(altar)
	_box(altar, "AltarBase", Vector3(0.0, 0.45, 0.0), Vector3(4.2, 0.9, 3.2), Color("55504a"))
	var altar_rune := _sphere(altar, "AltarRune", Vector3(0.0, 1.25, 0.25), 0.42, Color("c5a77a"), 1.2)
	altar_rune.material_override = _painter_mat(Color("c5a77a"), 8.0, 0.15)
	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(0.0, 2.0, 0.0)
	altar_light.light_color = Color("d4b17b")
	altar_light.light_energy = 0.75
	altar_light.omni_range = 9.0
	altar.add_child(altar_light)
	_add_region_title("TRONO OBSIDIANO", region.position + Vector3(0.0, 17.0, 0.0), Color("c5a4b6"))

func _build_ancient_waystones() -> void:
	var positions := [Vector3(-158.0, 0.0, -91.0), Vector3(-166.0, 0.0, -247.0), Vector3(158.0, 0.0, -91.0)]
	var labels := ["Raiz", "Geada", "Brasa"]
	for i in range(positions.size()):
		var stone := Node3D.new()
		stone.name = "AncientWaystone_%d" % i
		stone.position = positions[i]
		add_child(stone)
		var pillar := _box(stone, "WaystonePillar", Vector3(0.0, 1.7, 0.0), Vector3(1.35, 3.4, 0.8), Color("59665d"))
		pillar.rotation.z = -0.08 if i % 2 == 0 else 0.08
		_box(stone, "WaystoneBase", Vector3(0.0, 0.25, 0.0), Vector3(2.2, 0.5, 1.5), Color("454e49"))
		var rune := _sphere(stone, "WaystoneRune", Vector3(0.0, 1.8, 0.46), 0.28, Color("779b8a"), 1.6)
		rune.scale = Vector3(0.7, 1.4, 0.35)

		# Escultura modular: pedestal, molduras talhadas e fragmentos flutuantes.
		var theme_colors := [Color("739b78"), Color("8fc4d1"), Color("c66b53")]
		var accent_color: Color = theme_colors[i]
		var dais := _sphere(stone, "WaystoneDais", Vector3(0.0, 0.12, 0.0), 1.0, Color("343d38"), 0.28)
		dais.scale = Vector3(1.55, 0.42, 1.18)
		var crown := _box(stone, "WaystoneCrown", Vector3(0.0, 3.42, 0.0), Vector3(1.72, 0.34, 1.08), Color("777b70"))
		crown.rotation.y = 0.12 if i == 1 else -0.08
		_box(stone, "WaystoneLowerCarving", Vector3(0.0, 0.72, 0.43), Vector3(1.52, 0.16, 0.12), Color("303b36"))
		_box(stone, "WaystoneUpperCarving", Vector3(0.0, 2.92, 0.43), Vector3(1.42, 0.13, 0.12), Color("303b36"))
		for glyph_index in range(3):
			var glyph := _box(stone, "WaystoneGlyph_%d" % glyph_index, Vector3(-0.34 + float(glyph_index) * 0.34, 1.25 + float(glyph_index) * 0.34, 0.49), Vector3(0.10, 0.24, 0.07), accent_color)
			glyph.rotation.z = -0.42 if glyph_index == 1 else 0.38
			glyph.material_override = _painter_mat(accent_color, 8.0, 0.22)
		for shard_index in range(2):
			var shard := _sphere(stone, "WaystoneShard_%d" % shard_index, Vector3(-0.92 + float(shard_index) * 1.84, 1.0 + float(shard_index % 2) * 0.38, 0.0), 0.22, accent_color, 0.72)
			shard.scale = Vector3(0.48, 1.55, 0.48)
			shard.rotation.z = -0.24 if shard_index == 0 else 0.24
			shard.material_override = _painter_mat(accent_color, 7.0, 0.18)
		for corner in [-1.0, 1.0]:
			var brace := _box(stone, "WaystoneBrace", Vector3(corner * 0.78, 0.52, 0.0), Vector3(0.34, 0.9, 0.92), Color("4a514b"))
			brace.rotation.z = corner * -0.12
		var rune_light := OmniLight3D.new()
		rune_light.name = "WaystoneAccentLight"
		rune_light.position = Vector3(0.0, 2.0, 1.1)
		rune_light.light_color = accent_color
		rune_light.light_energy = 0.32 if not ancient_waystone_ids.has(i) else 0.85
		rune_light.omni_range = 4.0
		stone.add_child(rune_light)
		_add_region_title("PEDRA-ÂNCORA: " + labels[i].to_upper(), stone.position + Vector3(0.0, 4.2, 0.0), Color("b9d8c1"))
		if ancient_waystone_ids.has(i):
			rune.material_override = _painter_mat(Color("b9e6c9"), 8.0, 0.45)

func _open_river_chest(chest_id: int) -> void:
	if chest_id < 0 or chest_id >= 3 or river_chest_ids.has(chest_id): return
	var chest := get_node_or_null("RiverTreasureChest_%d" % chest_id)
	if not chest: return
	river_chest_ids.append(chest_id)
	river_chest_ids.sort()
	chest.set_meta("opened", true)
	var plugin_lid := chest.find_child("hinged_lid", true, false) as Node3D
	if plugin_lid != null:
		plugin_lid.rotation.x = -1.05
	else:
		var lid_pivot := chest.get_node_or_null("ChestLidPivot")
		if lid_pivot: lid_pivot.rotation.x = -1.05
	for clasp_name in ["left_clasp", "right_clasp"]:
		var plugin_clasp := chest.find_child(clasp_name, true, false) as Node3D
		if plugin_clasp != null:
			plugin_clasp.visible = false
	var clasp := chest.get_node_or_null("ChestClasp")
	if clasp: clasp.visible = false
	var glow := chest.get_node_or_null("ChestGlow")
	if glow: glow.visible = false
	var light := chest.get_node_or_null("ChestGlowLight")
	if light: light.light_energy = 0.0
	var xp_reward: int = [35, 45, 55][chest_id]
	var essence_reward := 1 if chest_id < 2 else 2
	var shard_reward := 1 if chest_id == 2 else 0
	_grant_xp(xp_reward)
	dark_essence += essence_reward
	shards += shard_reward
	toast_label.text = "BAÚ ABERTO! +%d XP • Essência Sombria +%d%s" % [xp_reward, essence_reward, " • Fragmento Rubro +1" if shard_reward > 0 else ""]
	_update_inventory()
	_save_game()

func _nearest_expedition_relic_distance(region_path: String, prefix: String, count: int) -> float:
	if not is_instance_valid(player): return 999.0
	var nearest_distance := 999.0
	for relic_id in range(count):
		var relic := get_node_or_null("%s/%s_%d" % [region_path, prefix, relic_id])
		if relic and relic.visible:
			nearest_distance = minf(nearest_distance, player.global_position.distance_to(relic.global_position))
	return nearest_distance


func _interact_expedition_relics(region_path: String, prefix: String, ids_property: String, claimed_property: String, display_name: String, reward_xp: int, reward_shards: int, reward_essence: int, reward_potions: int) -> bool:
	if not is_instance_valid(player): return false
	var collected_ids: Array = get(ids_property)
	for relic_id in range(3):
		var relic := get_node_or_null("%s/%s_%d" % [region_path, prefix, relic_id])
		if relic == null or not relic.visible or player.global_position.distance_to(relic.global_position) >= 4.0:
			continue
		if not collected_ids.has(relic_id):
			collected_ids.append(relic_id)
			collected_ids.sort()
		relic.visible = false
		_grant_xp(30)
		dark_essence += 1
		if collected_ids.size() >= 3 and not bool(get(claimed_property)):
			set(claimed_property, true)
			_grant_xp(reward_xp)
			shards += reward_shards
			dark_essence += reward_essence
			potions += reward_potions
			toast_label.text = "%s CONCLUÍDA! +%d XP • %d Fragmentos • %d Essências • %d Poções" % [display_name.to_upper(), reward_xp + 90, reward_shards, reward_essence + 3, reward_potions]
		else:
			toast_label.text = "%s RECUPERADO (%d/3) • +30 XP • Essência Sombria +1" % [display_name, collected_ids.size()]
		_update_inventory()
		_save_game()
		return true
	return false


func _nearest_mill_gear() -> int:
	if not is_instance_valid(player): return -1
	var best_id := -1
	var best_distance := 3.5
	for gear_id in range(3):
		if mill_gear_ids.has(gear_id): continue
		var gear := get_node_or_null("VilaDoMoinho/MillGear_%d" % gear_id)
		if gear == null: continue
		var distance := player.global_position.distance_to(gear.global_position)
		if distance < best_distance:
			best_distance = distance
			best_id = gear_id
	return best_id


func _interact_mill_repair() -> bool:
	var gear_id := _nearest_mill_gear()
	if gear_id >= 0:
		var gear := get_node_or_null("VilaDoMoinho/MillGear_%d" % gear_id)
		if gear == null: return false
		if not mill_gear_ids.has(gear_id):
			mill_gear_ids.append(gear_id)
			mill_gear_ids.sort()
		gear.visible = false
		gear.set_meta("collected", true)
		_grant_xp(20)
		if mill_gear_ids.size() >= 3:
			toast_label.text = "AS 3 ENGRENAGENS FORAM RECUPERADAS! Leve-as à alavanca junto ao moinho."
		else:
			toast_label.text = "ENGRENAGEM RECUPERADA (%d/3) • +20 XP" % mill_gear_ids.size()
		_update_inventory()
		_save_game()
		return true
	var lever := get_node_or_null("VilaDoMoinho/MillWheelLever")
	if lever == null or not is_instance_valid(player) or player.global_position.distance_to(lever.global_position) >= 4.0:
		return false
	if mill_gear_ids.size() < 3:
		toast_label.text = "A roda precisa de três engrenagens. Você recuperou %d/3." % mill_gear_ids.size()
		return true
	if mill_wheel_repaired:
		toast_label.text = "A roda d'água já está funcionando. O moinho voltou a produzir."
		return true
	mill_wheel_repaired = true
	var lever_arm := lever.get_node_or_null("LeverArm") as Node3D
	if lever_arm: lever_arm.rotation.z = -0.28
	var canal := get_node_or_null("VilaDoMoinho/MillVillageCanal") as MeshInstance3D
	if canal:
		var canal_material := canal.material_override as StandardMaterial3D
		if canal_material: canal_material.emission_energy_multiplier = 0.42
	if not mill_wheel_reward_claimed:
		mill_wheel_reward_claimed = true
		_grant_xp(100)
		shards += 3
		potions += 1
		toast_label.text = "MOINHO RESTAURADO! A roda voltou a girar. +100 XP • 3 Fragmentos • 1 Poção"
	else:
		toast_label.text = "MOINHO RESTAURADO! A água voltou a mover a roda."
	_update_inventory()
	_save_game()
	return true


func _interact() -> void:
	if _interact_mill_repair():
		return
	if not is_instance_valid(player): return
	if _interact_expedition_relics("CavernaDoEco", "EchoCrystal", "echo_crystal_ids", "echo_crystal_reward_claimed", "Ecos da Caverna", 120, 4, 2, 1):
		return
	var ashen_gate := get_node_or_null("MasmorraDasCinzas/AshenInnerSealDoor")
	if ashen_gate and ashen_gate.visible and player.global_position.distance_to(ashen_gate.global_position) < 5.2:
		if ashen_rune_ids.size() < 2:
			toast_label.text = "O selo resiste. Decifre duas das três runas da Masmorra das Cinzas (%d/2)." % ashen_rune_ids.size()
		else:
			ashen_inner_gate_open = true
			ashen_gate.visible = false
			var gate_body := get_node_or_null("MasmorraDasCinzas/AshenInnerSealBody") as StaticBody3D
			if gate_body:
				var gate_collision := gate_body.get_node_or_null("AshenInnerSealCollision") as CollisionShape3D
				if gate_collision: gate_collision.set_deferred("disabled", true)
			var gate_rune := get_node_or_null("MasmorraDasCinzas/AshenInnerSealRune")
			if gate_rune: gate_rune.visible = false
			_grant_xp(80)
			shards += 2
			dark_essence += 2
			toast_label.text = "SELO DA CÂMARA FINAL ABERTO! A passagem para a última runa está livre. +80 XP • 2 Fragmentos • 2 Essências"
			_update_inventory()
			_save_game()
		return
	if _interact_expedition_relics("MasmorraDasCinzas", "AshenRune", "ashen_rune_ids", "ashen_rune_reward_claimed", "Runas das Cinzas", 150, 5, 3, 2):
		return
	if _interact_expedition_relics("CasteloDoSilencio", "SilenceSigil", "silence_sigil_ids", "silence_sigil_reward_claimed", "Selos do Silêncio", 180, 6, 4, 2):
		return
	var final_altar := get_node_or_null("TronoObsidiano/FinalCheckpointAltar")
	if final_altar and player.global_position.distance_to(final_altar.global_position) < 5.0:
		if quest_stage < 21:
			toast_label.text = "O altar ainda está adormecido. Fale com Azulan para abrir a última jornada."
			return
		checkpoint_position = final_altar.global_position + Vector3(0.0, 0.0, 5.0)
		player.hp = player.max_hp
		player_health_changed(player.hp, player.max_hp)
		toast_label.text = "ALTAR DA ÚLTIMA VIGÍLIA ATIVADO • Vida restaurada • Ponto de retorno salvo"
		_save_game()
		return
	var ashen_relic_id := _nearest_ashen_relic()
	if ashen_relic_id >= 0:
		var ashen_relic := get_node_or_null("AldeiaDasCinzas/AshenRelic_%d" % ashen_relic_id)
		if ashen_relic and ashen_relic.visible:
			ashen_relic_ids.append(ashen_relic_id)
			ashen_relic_ids.sort()
			ashen_relic.visible = false
			_grant_xp(35)
			dark_essence += 1
			if ashen_relic_ids.size() >= 3:
				toast_label.text = "AS TRÊS RELÍQUIAS DAS CINZAS RECUPERADAS! O altar da cripta despertou."
				var reward_crystal := get_node_or_null("AldeiaDasCinzas/AshenRewardAltar/AshenRewardCrystal")
				if reward_crystal:
					reward_crystal.material_override = _painter_mat(Color("d7a5df"), 7.0, 0.18, 13, Color("734d83"))
				var altar_light := OmniLight3D.new()
				altar_light.name = "AshenRewardLight"
				altar_light.position = Vector3(-15.0, 2.0, 17.0)
				altar_light.light_color = Color("c78bd9")
				altar_light.light_energy = 0.65
				altar_light.omni_range = 7.0
				get_node("AldeiaDasCinzas").add_child(altar_light)
			else:
				toast_label.text = "RELÍQUIA DAS CINZAS RECUPERADA (%d/3) • +35 XP • Essência +1" % ashen_relic_ids.size()
			_update_inventory()
			_save_game()
		return
	var ashen_altar := get_node_or_null("AldeiaDasCinzas/AshenRewardAltar")
	if ashen_altar and player.global_position.distance_to(ashen_altar.global_position) < 4.0:
		if ashen_relic_ids.size() < 3:
			toast_label.text = "O altar está selado. Recupere as três relíquias espalhadas pela aldeia (%d/3)." % ashen_relic_ids.size()
		elif not ashen_reward_claimed:
			ashen_reward_claimed = true
			_grant_xp(150)
			shards += 5
			dark_essence += 4
			potions += 2
			toast_label.text = "TESOURO DA CRIPTA REIVINDICADO! +150 XP • 5 Fragmentos • 4 Essências • 2 Poções"
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "O altar já entregou seu tesouro."
		return
	var waystone_id := _nearest_ancient_waystone()
	if waystone_id >= 0:
		var waystone := get_node_or_null("AncientWaystone_%d" % waystone_id)
		if waystone and player.global_position.distance_to(waystone.global_position) < 4.0:
			if not ancient_waystone_ids.has(waystone_id):
				ancient_waystone_ids.append(waystone_id)
				ancient_waystone_ids.sort()
				var waystone_rune := waystone.get_node_or_null("WaystoneRune")
				if waystone_rune: waystone_rune.material_override = _painter_mat(Color("b9e6c9"), 8.0, 0.45)
				_grant_xp(30)
				dark_essence += 1
				if ancient_waystone_ids.size() >= 3:
					_grant_xp(120)
					shards += 4
					potions += 2
					if quest_stage == 18:
						quest_stage = 19 if bell_tower_ring_count < 3 else 20
						quest_text = "O Sino do Último Vigia" if quest_stage == 19 else "Capítulo IV concluído"
						objective_label.text = "Objetivo: toque o Sino do Último Vigia 3 vezes (%d/3)" % bell_tower_ring_count if quest_stage == 19 else "CAPÍTULO IV CONCLUÍDO — o chamado dos antigos vigias foi atendido"
						toast_label.text = "AS TRÊS PEDRAS-ÂNCORA DESPERTARAM! O Sino do Último Vigia respondeu ao chamado. Siga para a torre." if quest_stage == 19 else "CAPÍTULO IV CONCLUÍDO! As antigas pedras e o sino já estão despertos."
						_update_quest()
					else:
						toast_label.text = "AS TRÊS PEDRAS-ÂNCORA DESPERTARAM! +120 XP • 4 Fragmentos • 2 Poções"
				else:
					toast_label.text = "PEDRA-ÂNCORA DESPERTADA • +30 XP • Essência +1 (%d/3)" % ancient_waystone_ids.size()
				_update_inventory()
				_save_game()
			else:
				toast_label.text = "Esta Pedra-Âncora já foi despertada."
			return
	var bell_tower := get_node_or_null("EchoingBellTower")
	if bell_tower and player.global_position.distance_to(bell_tower.global_position) < 5.0:
		if bell_tower_ring_count < 3:
			bell_tower_ring_count += 1
			var bell_mesh := bell_tower.get_node_or_null("EchoingBell")
			if bell_mesh:
				bell_mesh.rotation.z = -0.22 if bell_tower_ring_count % 2 == 1 else 0.22
			if bell_tower_ring_count >= 3:
				_grant_xp(75)
				shards += 4
				dark_essence += 2
				potions += 1
				if quest_stage == 19:
					quest_stage = 20
					quest_text = "Capítulo IV concluído"
					objective_label.text = "CAPÍTULO IV CONCLUÍDO — o chamado dos antigos vigias foi atendido"
					toast_label.text = "CAPÍTULO IV CONCLUÍDO! O Sino do Último Vigia rompeu o silêncio entre as regiões. +75 XP • 4 Fragmentos • 2 Essências • 1 Poção"
					_update_quest()
				else:
					toast_label.text = "SINO DO ÚLTIMO VIGIA! +75 XP • 4 Fragmentos • 2 Essências • 1 Poção"
				_update_inventory()
			else:
				toast_label.text = "O sino antigo ecoa pela névoa... (%d/3)" % bell_tower_ring_count
			_save_game()
		else:
			toast_label.text = "O sino repousa. A última vigília foi concluída."
		return
	var guild_board := get_node_or_null("GuildaDosVigias/GuildContractBoard")
	if guild_board and player.global_position.distance_to(guild_board.global_position) < 4.5:
		if not guild_contract_started:
			guild_contract_started = true
			toast_label.text = "Guilda: recupere os três selos perdidos na Caverna, na Masmorra e no Castelo."
		elif guild_relic_ids.size() >= 3 and not guild_contract_claimed:
			guild_contract_claimed = true
			_grant_xp(240)
			shards += 8
			dark_essence += 5
			potions += 3
			toast_label.text = "CONTRATO DA GUILDA CONCLUÍDO! +240 XP • 8 Fragmentos • 5 Essências • 3 Poções"
			if not guild_relic_reputation_granted:
				guild_relic_reputation_granted = true
				guild_reputation += 12
			_update_inventory()
		else:
			toast_label.text = "Guilda: selos recuperados %d/3. Explore as regiões marcadas no mapa." % guild_relic_ids.size()
		_save_game()
		return
	if guild_active_contract >= 0:
		var active_contract := _guild_contract_by_id(guild_active_contract)
		if _guild_contract_ready(guild_active_contract):
			var reputation_reward := int(active_contract.get("reputation", 0))
			shards += int(active_contract.get("reward_shards", 0))
			dark_essence += int(active_contract.get("reward_essence", 0))
			potions += int(active_contract.get("reward_potions", 0))
			guild_reputation += reputation_reward
			guild_contracts_claimed.append(guild_active_contract)
			if str(active_contract.get("kind", "")) == "COLETA":
				swamp_herbs = maxi(0, swamp_herbs - int(active_contract.get("herb_cost", 0)))
			_grant_xp(60)
			guild_active_contract = -1
			guild_contract_hunt_count = 0
			toast_label.text = "CONTRATO CONCLUÍDO! +%d reputação  •  Patente: %s  •  +60 XP" % [reputation_reward, _guild_rank_name()]
			_update_inventory()
		else:
			toast_label.text = "Guilda: %s em andamento  •  %s" % [str(active_contract.get("title", "Contrato")), _guild_contract_progress_text(guild_active_contract)]
		_save_game()
		return
	for relic_id in range(3):
		var guild_relic := get_node_or_null("GuildRelic_%d" % relic_id)
		if guild_relic and guild_relic.visible and player.global_position.distance_to(guild_relic.global_position) < 3.8:
			if not guild_contract_started:
				toast_label.text = "Um selo antigo. A Guilda dos Vigias pode saber o que fazer com ele."
				return
			guild_relic_ids.append(relic_id)
			guild_relic_ids.sort()
			guild_relic.visible = false
			_grant_xp(45)
			toast_label.text = "%s recuperado! (%d/3) • Leve os selos ao quadro da Guilda." % [str(guild_relic.get_meta("relic_name")), guild_relic_ids.size()]
			_save_game()
			return
	var chest_id := _nearest_river_chest()
	if chest_id >= 0:
		_open_river_chest(chest_id)
		return
	var lantern_id := _nearest_whisper_lantern()
	if lantern_id >= 0:
		_activate_whisper_lantern(lantern_id)
		return
	var stag_guardian := get_node_or_null("WhisperStagGuardian")
	if stag_guardian and player.global_position.distance_to(stag_guardian.global_position) < 4.5:
		if whisper_lantern_ids.size() < 3:
			toast_label.text = "O Guardião Cervo permanece adormecido. Acenda as três lanternas do bosque."
		elif whisper_guardian_reward_claimed:
			if quest_stage == 16:
				quest_stage = 17
				quest_text = "Capítulo III concluído"
				objective_label.text = "CAPÍTULO III CONCLUÍDO — a memória da floresta foi restaurada"
				toast_label.text = "O Cervo reconhece sua coragem. A memória da floresta está restaurada!"
				_update_quest()
				_save_game()
			else:
				toast_label.text = "O Guardião inclina a cabeça. A bênção antiga já vive em você."
		else:
			whisper_guardian_reward_claimed = true
			_grant_xp(90)
			shards += 3
			dark_essence += 2
			potions += 1
			if quest_stage == 16:
				quest_stage = 17
				quest_text = "Capítulo III concluído"
				objective_label.text = "CAPÍTULO III CONCLUÍDO — a memória da floresta foi restaurada"
				toast_label.text = "CAPÍTULO III CONCLUÍDO! O Cervo devolveu as lembranças à floresta. +90 XP • 3 Fragmentos • 2 Essências • 1 Poção"
				_update_quest()
			else:
				toast_label.text = "Bênção do Cervo Ancião • +90 XP • 3 Fragmentos • 2 Essências • 1 Poção"
			_update_inventory()
			_save_game()
		return
	for i in range(3):
		var relic := get_node_or_null("RiverMemoryRelic_%d" % i)
		if relic and relic.visible and player.global_position.distance_to(relic.global_position) < 3.2:
			if not river_relic_ids.has(i):
				river_relic_ids.append(i)
				river_relic_ids.sort()
				relic.visible = false
				_grant_xp(25)
				dark_essence += 1
				toast_label.text = "ECO DO RIO RECUPERADO • +25 XP • Essência Sombria +1 (%d/3)" % river_relic_ids.size()
				_update_inventory()
				_save_game()
			else:
				toast_label.text = "Este eco já foi recuperado."
			return
	var river_puzzle := get_node_or_null("RiverShrinePuzzle")
	if river_puzzle and player.global_position.distance_to(river_puzzle.global_position) < 4.8:
		if river_shrine_solved:
			toast_label.text = "O Astrolábio da Corrente Prateada já foi restaurado."
		else:
			var ring_index := _river_puzzle_current_ring()
			river_puzzle_ring_steps[ring_index] = (river_puzzle_ring_steps[ring_index] + 1) % 4
			var ring_node := river_puzzle.get_node_or_null("PuzzleRing_%d" % ring_index)
			if ring_node:
				ring_node.rotation.z = float(river_puzzle_ring_steps[ring_index]) * PI * 0.5
			if river_puzzle_ring_steps[ring_index] == RIVER_PUZZLE_TARGETS[ring_index]:
				if ring_index < 2:
					toast_label.text = "Anel %d alinhado! O próximo mecanismo despertou." % (ring_index + 1)
				else:
					river_shrine_solved = true
					river_puzzle.set_meta("solved", true)
					var lever_arm := river_puzzle.find_child("lever_arm", true, false) as Node3D
					var drawer_lid := river_puzzle.find_child("drawer_lid", true, false) as Node3D
					var reward_crystal := river_puzzle.get_node_or_null("PuzzleRewardCrystal")
					if lever_arm != null: lever_arm.rotation.z = -0.85
					if drawer_lid != null: drawer_lid.rotation.x = -1.1
					if reward_crystal: reward_crystal.visible = true
					_grant_xp(60)
					dark_essence += 3
					shards += 2
					toast_label.text = "ASTROLÁBIO RESTAURADO! +60 XP • 3 Essências • 2 Fragmentos Rubros"
					_update_inventory()
			else:
				toast_label.text = "O anel girou. Continue alinhando a marca luminosa."
			_save_game()
		return
	if quest_stage == 5:
		for i in range(3):
			var totem := get_node_or_null("SwampTotem_%d" % i)
			if totem and player.global_position.distance_to(totem.global_position) < 3.5:
				if not totem.get_meta("used", false):
					totem.set_meta("used", true)
					swamp_totem_ids.append(i)
					swamp_totems = swamp_totem_ids.size()
					var rune := totem.get_node_or_null("TotemRune")
					if rune: rune.material_override = _painter_mat(Color("91b69a"), 8.0, 0.12)
					toast_label.text = "Totem purificado (%d/3)" % swamp_totems
					objective_label.text = "Objetivo: purifique os 3 totens do Pântano dos Ratos (%d/3)" % swamp_totems
					if swamp_totems >= 3:
						quest_stage = 6
						quest_text = "A Bruxa do Pântano despertou"
						objective_label.text = "Objetivo: derrote a Bruxa do Pântano no altar ao norte"
						toast_label.text = "Os três selos se romperam. A Bruxa despertou no altar!"
					_update_quest()
					_save_game()
				else:
					toast_label.text = "Este totem já foi purificado."
				return
	var shrine := get_node_or_null("OldShrine")
	if shrine and player.global_position.distance_to(shrine.global_position) < 3.8:
		if not shrine.get_meta("used", false):
			shrine.set_meta("used", true)
			checkpoint_position = shrine.global_position + Vector3(0, 0, 4)
			shards += 1
			_grant_xp(25)
			toast_label.text = "Santuário ativado: novo ponto de retorno! +25 XP • Fragmento Rubro +1"
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "O santuário está em silêncio."
		return
	var alchemy_bench := get_node_or_null("BancadaDeAlquimia")
	if alchemy_bench and player.global_position.distance_to(alchemy_bench.global_position) < 4.0:
		if swamp_herbs >= 2 and dark_essence >= 1:
			swamp_herbs -= 2
			dark_essence -= 1
			potions += 1
			_grant_xp(15)
			toast_label.text = "ALQUIMIA CONCLUÍDA • Poção +1 • 2 Ervas e 1 Essência usados • +15 XP"
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "A receita exige 2 Ervas do Pântano e 1 Essência Sombria. Você tem %d ervas e %d essências." % [swamp_herbs, dark_essence]
		return
	var herbalist_npc := get_node_or_null("Nara Herbalista")
	if herbalist_npc and player.global_position.distance_to(herbalist_npc.global_position) < 4.5:
		_register_npc_dialogue("Nara Herbalista")
		if shards >= 2:
			shards -= 2
			potions += 1
			toast_label.text = "Nara: ervas frescas para sua jornada. Poção +1 • Fragmentos -2  •  Afinidade %d/3" % mini(int(npc_affinity.get("Nara Herbalista", 0)), 3)
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "Nara: preciso de 2 Fragmentos Rubros por uma poção. Você tem %d. (Afinidade %d/3)" % [shards, mini(int(npc_affinity.get("Nara Herbalista", 0)), 3)]
		return
	var river_npc := get_node_or_null("Guardião do Rio")
	if river_npc and player.global_position.distance_to(river_npc.global_position) < 4.5:
		_register_npc_dialogue("Guardião do Rio")
		if quest_stage == 9:
			quest_stage = 10
			river_knights_defeated = 0
			quest_text = "Cavaleiros Afogados (0/3)"
			objective_label.text = "Objetivo: derrote 3 Cavaleiros Afogados (%d/3)" % river_knights_defeated
			toast_label.text = "Guardião: os cavaleiros presos sob a água protegem a passagem. Liberte o rio!"
			_save_game()
		elif quest_stage == 11:
			quest_stage = 12
			_activate_river_boss()
			quest_text = "O Leviatã do Lodo despertou"
			objective_label.text = "Objetivo: derrote o Leviatã do Lodo no coração do rio"
			toast_label.text = "Guardião: a correnteza escondia uma criatura antiga. Ela despertou!"
			_save_game()
		elif quest_stage == 13:
			quest_stage = 14
			quest_text = "O Rio Prateado foi libertado"
			_grant_xp(180)
			shards += 6
			potions += 2
			dark_essence += 4
			objective_label.text = "CAPÍTULO II CONCLUÍDO — O rio voltou a cantar"
			toast_label.text = "O rio está livre! +180 XP • 6 Fragmentos Rubros • 2 Poções"
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "Guardião: escute a água. O Silêncio Cinzento ainda está se espalhando. (Afinidade %d/3)" % mini(int(npc_affinity.get("Guardião do Rio", 0)), 3)
		_update_quest()
		return
	var princess_npc := get_node_or_null("Princesa de Azulan")
	if princess_npc and player.global_position.distance_to(princess_npc.global_position) < 4.5:
		_princess_interact()
		return
	var merchant_npc := get_node_or_null("Mercador Otílio")
	if merchant_npc and player.global_position.distance_to(merchant_npc.global_position) < 4.5:
		_merchant_interact()
		return
	var npc := get_node_or_null("Mestre Azulan")
	if npc and player.global_position.distance_to(npc.global_position) < 4.5:
		if quest_stage == 0:
			quest_stage = 1
			quest_text = "Derrote os goblins corrompidos (0/3)"
			_save_game()
			objective_label.text = "Objetivo: derrote 3 goblins corrompidos"
			toast_label.text = "Azulan: O Coração Rubro foi roubado. A floresta está perdendo suas cores!"
		elif quest_stage == 1:
			toast_label.text = "Azulan: Afaste os goblins da trilha e volte quando terminar."
		elif quest_stage == 2:
			quest_stage = 3
			_grant_xp(40)
			quest_text = "Investigue a Cicatriz Rubra"
			objective_label.text = "Objetivo: derrote o Guardião do Silêncio ao norte"
			_save_game()
			_update_inventory()
			toast_label.text = "Azulan: A corrupção tem um coração. Vá até a cicatriz ao norte e destrua seu guardião!"
		elif quest_stage == 4:
			quest_stage = 5
			quest_text = "Os selos do Pântano"
			objective_label.text = "Objetivo: purifique os 3 totens do Pântano dos Ratos"
			_save_game()
			toast_label.text = "Azulan: Siga ao norte. Purifique os três totens antes que a Bruxa desperte!"
		elif quest_stage == 7:
			quest_stage = 8
			quest_text = "O primeiro fragmento do Coração Rubro"
			_grant_xp(150)
			shards += 5
			potions += 2
			objective_label.text = "CAPÍTULO I CONCLUÍDO — fale com Azulan para seguir ao Rio Prateado"
			toast_label.text = "Azulan: A Bruxa caiu. A trilha do Coração Rubro segue pelo Rio Prateado. +150 XP, 5 fragmentos e 2 poções."
			_update_inventory()
			_save_game()
		elif quest_stage == 20:
			quest_stage = 21
			quest_text = "O Trono Obsidiano"
			final_boss_hp = 1200
			final_boss_saved_band = 10
			var final_boss := get_node_or_null("Silencio_Cinzento")
			if final_boss:
				final_boss.set("hp", final_boss_hp)
				final_boss.visible = true
				final_boss.set_physics_process(true)
			boss_hud_panel.visible = true
			final_boss_health_changed(final_boss_hp, 1200)
			objective_label.text = "Objetivo: siga ao norte do Desfiladeiro Rubro, ative o altar e derrote o Silêncio Cinzento"
			toast_label.text = "Azulan: as pedras e o sino abriram a última passagem. O Silêncio Cinzento espera no Trono Obsidiano. Esta batalha decidirá o destino de todas as lembranças."
			_save_game()
		elif quest_stage == 22:
			quest_stage = 23
			quest_text = "A Lenda de Tobi e Breu"
			_grant_xp(500)
			shards += 15
			dark_essence += 10
			potions += 5
			boss_hud_panel.visible = false
			objective_label.text = "Lenda concluída — Azulan foi salvo"
			toast_label.text = "A Lenda de Tobi e Breu chegou ao fim. O Coração Rubro voltou a brilhar, e Azulan jamais esquecerá os dois heróis."
			_update_inventory()
			_update_quest()
			_save_game()
			_play_final_ending()
			return
		elif quest_stage == 17:
			quest_stage = 18
			if ancient_waystone_ids.size() >= 3:
				quest_stage = 19 if bell_tower_ring_count < 3 else 20
			quest_text = "As três Pedras-Âncora" if quest_stage == 18 else ("O Sino do Último Vigia" if quest_stage == 19 else "Capítulo IV concluído")
			objective_label.text = "Objetivo: desperte as 3 Pedras-Âncora antigas (%d/3)" % ancient_waystone_ids.size() if quest_stage == 18 else ("Objetivo: toque o Sino do Último Vigia 3 vezes (%d/3)" % bell_tower_ring_count if quest_stage == 19 else "CAPÍTULO IV CONCLUÍDO — o chamado dos antigos vigias foi atendido")
			toast_label.text = "Azulan: as lembranças da floresta retornaram, mas as antigas pedras ainda dormem. Desperte as três Pedras-Âncora — Raiz, Geada e Brasa — e faça o Sino do Último Vigia ecoar."
			_update_quest()
			_save_game()
		elif quest_stage == 14:
			quest_stage = 15
			quest_text = "As três luzes esquecidas"
			if whisper_lantern_ids.size() >= 3:
				quest_stage = 16 if not whisper_guardian_reward_claimed else 17
			objective_label.text = "Objetivo: acenda as 3 lanternas do Bosque dos Sussurros (%d/3)" % whisper_lantern_ids.size() if quest_stage == 15 else ("Objetivo: receba a bênção do Cervo Guardião no bosque" if quest_stage == 16 else "CAPÍTULO III CONCLUÍDO — a memória da floresta foi restaurada")
			toast_label.text = "Azulan: o rio voltou a cantar, mas a floresta ainda esquece os próprios nomes. Siga para o Bosque dos Sussurros, acenda suas três lanternas e peça ao Cervo Ancião que devolva as memórias perdidas."
			_save_game()
		elif quest_stage == 8:
			quest_stage = 9
			_reveal_river_wraiths()
			quest_text = "Encontre o Guardião do Rio Prateado"
			_grant_xp(30)
			objective_label.text = "Objetivo: encontre o Guardião do Rio Prateado a leste"
			toast_label.text = "Azulan: atravesse a trilha de pedra para leste. O Guardião conhece a passagem submersa."
			_update_inventory()
			_save_game()
		else:
			toast_label.text = "Azulan: Breu percebe coisas que os olhos não veem. Confie nele."
		_update_quest()

func _reveal_river_wraiths() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and int(enemy.get("enemy_kind")) == 7:
			enemy.visible = true
			enemy.set_physics_process(true)

func _upgrade_weapon() -> void:
	var npc := get_node_or_null("Mestre Azulan")
	if not is_instance_valid(player) or not npc or player.global_position.distance_to(npc.global_position) > 5.0:
		toast_label.text = "A forja de Azulan só funciona perto do mestre."
		return
	if weapon_level >= WEAPON_UPGRADE_COSTS.size():
		toast_label.text = "A espada já alcançou seu poder máximo."
		return
	var cost: int = WEAPON_UPGRADE_COSTS[weapon_level]
	if shards < cost:
		toast_label.text = "Faltam %d Fragmentos Rubros para melhorar a espada." % (cost - shards)
		return
	shards -= cost
	weapon_level += 1
	_refresh_player_stats(false)
	toast_label.text = "ESPADA APRIMORADA • Nível %d • Dano %d" % [weapon_level, player.attack_damage]
	_update_inventory()
	_save_game()

func _upgrade_armor() -> void:
	var master := get_node_or_null("Mestre Azulan")
	if not is_instance_valid(player) or not is_instance_valid(master) or player.global_position.distance_to(master.global_position) > 5.0:
		toast_label.text = "A armadura só pode ser forjada perto de Mestre Azulan."
		return
	if armor_level >= ARMOR_SHARD_COSTS.size():
		toast_label.text = "A armadura já alcançou o nível máximo."
		return
	var shard_cost: int = ARMOR_SHARD_COSTS[armor_level]
	var essence_cost: int = ARMOR_ESSENCE_COSTS[armor_level]
	if shards < shard_cost or dark_essence < essence_cost:
		toast_label.text = "Faltam %d Fragmentos e %d Essências Sombrias." % [maxi(0, shard_cost - shards), maxi(0, essence_cost - dark_essence)]
		return
	shards -= shard_cost
	dark_essence -= essence_cost
	armor_level += 1
	_refresh_player_stats(0)
	player.hp = mini(player.max_hp, player.hp + 20)
	player_health_changed(player.hp, player.max_hp)
	toast_label.text = "ARMADURA APRIMORADA • Nível %d • +%d vida máxima" % [armor_level, armor_level * 20]
	_update_inventory()
	_save_game()


func enemy_defeated(kind: int = 0, defeated_enemy: Node3D = null) -> void:
	var frontier_target_id := -1
	if kind == 9 and is_instance_valid(defeated_enemy) and defeated_enemy.name == "Vigia_das_Raizes":
		frontier_target_id = 0
	elif kind == 10 and is_instance_valid(defeated_enemy):
		if defeated_enemy.name == "Corvo_Glacial_0": frontier_target_id = 1
		elif defeated_enemy.name == "Corvo_Glacial_1": frontier_target_id = 2
	if frontier_target_id >= 0 and not frontier_hunt_ids.has(frontier_target_id):
		frontier_hunt_ids.append(frontier_target_id)
		frontier_hunt_ids.sort()
	if guild_active_contract == 0:
		guild_contract_hunt_count = mini(guild_contract_hunt_count + 1, int(_guild_contract_by_id(0).get("goal", 8)))
	if expedition_group_created:
		company_battle_xp = mini(company_battle_xp + 1, 60)
		_check_company_bond_rewards()
	if quest_stage == 21 and kind == 11:
		quest_stage = 22
		final_boss_hp = 0
		boss_hud_panel.visible = false
		quest_text = "O Silêncio Cinzento foi vencido — volte a Azulan"
		_grant_xp(350)
		shards += 10
		dark_essence += 8
		potions += 3
		objective_label.text = "Objetivo: retorne a Mestre Azulan para encerrar a lenda"
		toast_label.text = "SILÊNCIO CINZENTO DERROTADO! O Coração Rubro voltou a pulsar. +350 XP • 10 Fragmentos • 8 Essências • 3 Poções"
		_update_inventory()
		_update_quest()
		_save_game()
		return
	if quest_stage == 12 and kind == 6:
		quest_stage = 13
		quest_text = "O Leviatã caiu — volte ao Guardião do Rio"
		_grant_xp(160)
		shards += 5
		dark_essence += 5
		potions += 2
		objective_label.text = "Objetivo: retorne ao Guardião do Rio"
		toast_label.text = "LEVIATÃ DERROTADO • +160 XP • 5 Fragmentos Rubros"
		_update_inventory()
		_update_quest()
		_save_game()
		return
	if kind == 6:
		return
	if quest_stage == 10 and kind == 5:
		river_knights_defeated += 1
		_grant_xp(22)
		shards += 1
		quest_text = "Cavaleiros Afogados (%d/3)" % mini(river_knights_defeated, 3)
		if river_knights_defeated >= 3:
			quest_stage = 11
			quest_text = "Retorne ao Guardião do Rio"
			objective_label.text = "Objetivo: retorne ao Guardião do Rio"
			toast_label.text = "Os três cavaleiros foram libertados. O caminho está aberto!"
		else:
			objective_label.text = "Objetivo: derrote 3 Cavaleiros Afogados (%d/3)" % river_knights_defeated
			toast_label.text = "Cavaleiro Afogado derrotado (%d/3) • +22 XP" % river_knights_defeated
		_update_inventory()
		_update_quest()
		_save_game()
		return
	if kind == 5:
		return
	if kind == 7:
		_grant_xp(18)
		dark_essence += 1
		toast_label.text = "ESPECTRO AFOGADO DERROTADO • +18 XP • Essência Sombria +1"
		_update_inventory()
		_save_game()
		return
	if kind == 8:
		_grant_xp(22)
		dark_essence += 1
		shards += 1
		toast_label.text = "CARANGUEJO DE PRATA DERROTADO • +22 XP • Fragmento Rubro +1"
		_update_inventory()
		_save_game()
		return
	if kind == 9:
		_grant_xp(35)
		dark_essence += 2
		swamp_herbs += 1
		if randf() < 0.35: shards += 1
		toast_label.text = "VIGIA DAS RAÍZES DERROTADO • +35 XP • 2 Essências Sombrias" + (" • Fronteiras %d/3" % frontier_hunt_ids.size() if frontier_target_id >= 0 else "")
		_update_inventory()
		_save_game()
		return
	if kind == 10:
		_grant_xp(25)
		shards += 1
		dark_essence += 1
		toast_label.text = "CORVO GLACIAL DERROTADO • +25 XP • Fragmento Rubro +1" + (" • Fronteiras %d/3" % frontier_hunt_ids.size() if frontier_target_id >= 0 else "")
		_update_inventory()
		_save_game()
		return
	# Every enemy grants basic rewards, but the first contract specifically
	# requires three corrupted goblins (kind 0), not any enemy archetype.
	if kind == 4:
		if quest_stage == 6:
			quest_stage = 7
			swamp_boss_defeated = true
			quest_text = "A Bruxa foi derrotada — volte a Azulan"
			_grant_xp(130)
			shards += 4
			potions += 1
			dark_essence += 3
			swamp_herbs += 2
			objective_label.text = "Objetivo: volte ao Mestre Azulan"
			toast_label.text = "BRUXA DERROTADA • +130 XP • 4 Fragmentos Rubros"
			_update_inventory()
			_update_quest()
			_save_game()
		return
	if kind == 3:
		if quest_stage == 3:
			quest_stage = 4
			quest_text = "A Cicatriz Rubra foi silenciada"
			objective_label.text = "Objetivo: volte ao Mestre Azulan"
			_grant_xp(100)
			shards += 3
			dark_essence += 2
			toast_label.text = "GUARDIÃO DERROTADO • +100 XP • 3 Fragmentos Rubros"
			_update_inventory()
			_update_quest()
			_save_game()
		return
	_grant_xp(10)
	# Common enemies now have distinct material drops in addition to XP.
	if kind == 0:
		goblin_ears += 1
		if randf() < 0.20: potions += 1
	elif kind == 1:
		goblin_ears += 2
		if randf() < 0.30: shards += 1
	elif kind == 2:
		if randf() < 0.55: swamp_herbs += 1
	if randf() < 0.18: shards += 1
	if quest_stage == 1 and kind == 0:
		defeated_count += 1
	_update_inventory()
	_save_game()
	if toast_label:
		if kind == 0: toast_label.text = "Loot: +1 Orelha de Goblin"
		elif kind == 1: toast_label.text = "Loot: +2 Orelhas de Goblin"
		elif kind == 2: toast_label.text = "O inimigo deixou materiais para coletar."
	if quest_stage == 1 and kind == 0:
		quest_text = "Derrote os goblins corrompidos (%d/3)" % mini(defeated_count, 3)
		_save_game()
		_update_quest()
		if defeated_count >= 3:
			quest_stage = 2
			_grant_xp(40)
			quest_text = "Volte ao Mestre Azulan"
			_save_game()
			_update_inventory()
			objective_label.text = "Objetivo: retorne ao Mestre Azulan"
			toast_label.text = "Missão concluída! +40 XP  •  O caminho para o Pântano foi revelado."
			_update_quest()


func combat_combo_changed(step: int) -> void:
	if not is_instance_valid(combo_label): return
	if step <= 0:
		combo_label.text = "COMBO  •  pronto"
	else:
		combo_label.text = "COMBO %d/3  •  %s" % [step, ["Corte", "Corte duplo", "Golpe final"][step - 1]]

func player_parry_success() -> void:
	if is_instance_valid(toast_label):
		toast_label.text = "APARO PERFEITO! Contra-ataque • +22 de vigor"


func player_perfect_dodge() -> void:
	if is_instance_valid(toast_label):
		toast_label.text = "ESQUIVA PERFEITA! +10 FÔLEGO"

func shadow_pulse_used(cooldown: float) -> void:
	if is_instance_valid(shadow_skill_label):
		shadow_skill_label.text = "BREU  •  Pulso Sombrio: recarregando"
	if is_instance_valid(toast_label):
		toast_label.text = "BREU LIBEROU O PULSO SOMBRIO! Dano em área aplicado."

func _activate_river_boss() -> void:
	var river_boss := get_node_or_null("Leviata_do_Lodo")
	if river_boss:
		river_boss.visible = true
		river_boss.set_physics_process(true)
		river_boss.set("hp", river_boss_hp)
		river_boss.call("sync_boss_phase")
	if boss_hud_panel:
		boss_hud_panel.visible = true
	if boss_health_bar:
		boss_health_bar.value = river_boss_hp

func river_boss_phase_changed() -> void:
	if is_instance_valid(toast_label):
		toast_label.text = "O LEVIATÃ ENTROU EM FÚRIA! Cuidado com os golpes ampliados."
	if is_instance_valid(boss_health_label):
		boss_health_label.text = "LEVIATÃ DO LODO  •  FÚRIA"

func boss_health_changed(current: int, maximum: int) -> void:
	river_boss_hp = clampi(current, 0, maximum)
	if boss_health_bar:
		boss_health_bar.max_value = maximum
		boss_health_bar.value = current
	if boss_health_label:
		boss_health_label.text = ("LEVIATÃ DO LODO  •  FÚRIA  •  %d/%d" % [current, maximum]) if river_boss_hp <= 340 else ("LEVIATÃ DO LODO  •  %d/%d" % [current, maximum])
	# Evita gravar o arquivo de save em todo golpe: registra cada faixa de 10% e a derrota.
	var health_band := floori(float(river_boss_hp) / maxf(1.0, float(maximum)) * 10.0)
	if health_band != river_boss_saved_band or river_boss_hp <= 0:
		river_boss_saved_band = health_band
		_save_game()

func player_health_changed(current: int, maximum: int) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label: health_label.text = "TOBI  •  VIDA"
	if health_value_label: health_value_label.text = "%d / %d" % [current, maximum]

func player_defeated() -> void:
	toast_label.text = "Tobi caiu! Retornando ao acampamento..."
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(player):
		player.global_position = checkpoint_position
		player.velocity = Vector3.ZERO
		player.hp = player.max_hp
		player.invulnerable = 1.5
		player_health_changed(player.hp, player.max_hp)
		toast_label.text = "Breu protegeu Tobi. Continue a missão!"

func final_boss_phase_changed() -> void:
	if is_instance_valid(boss_health_label):
		boss_health_label.text = "SILÊNCIO CINZENTO • FÚRIA"

func final_boss_health_changed(current: int, maximum: int) -> void:
	final_boss_hp = clampi(current, 0, maximum)
	if boss_health_bar:
		boss_health_bar.max_value = maximum
		boss_health_bar.value = current
	if boss_health_label:
		boss_health_label.text = ("SILÊNCIO CINZENTO • FÚRIA • %d/%d" % [current, maximum]) if final_boss_hp <= 600 else ("SILÊNCIO CINZENTO • %d/%d" % [current, maximum])
	var health_band := floori(float(final_boss_hp) / 120.0)
	if health_band != final_boss_saved_band or final_boss_hp <= 0:
		final_boss_saved_band = health_band
		_save_game()

func _play_final_ending() -> void:
	var ending := CanvasLayer.new()
	ending.name = "FinalEndingSequence"
	ending.layer = 125
	add_child(ending)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.012, 0.018, 0.026, 0.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.add_child(backdrop)
	var panel := CenterContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.add_child(panel)
	var copy := VBoxContainer.new()
	copy.custom_minimum_size = Vector2(0.0, 250.0)
	copy.add_theme_constant_override("separation", 18)
	panel.add_child(copy)
	var title := Label.new()
	title.text = "A LENDA DE TOBI E BREU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("e7c99a"))
	copy.add_child(title)
	var story := Label.new()
	story.text = "O Coração Rubro voltou a brilhar.\nAs cores regressaram às terras de Azulan.\n\nTobi e Breu caminharam juntos para casa.\nA coragem deles tornou-se uma lenda."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 17)
	story.add_theme_color_override("font_color", Color("e5e4dc"))
	copy.add_child(story)
	var continue_button := Button.new()
	continue_button.text = "CONTINUAR EXPLORANDO"
	continue_button.custom_minimum_size = Vector2(240.0, 52.0)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.pressed.connect(func() -> void:
		ending.queue_free()
		if is_instance_valid(player):
			player.set_physics_process(true)
	)
	copy.add_child(continue_button)
	if is_instance_valid(player):
		player.set_physics_process(false)
	var fade := create_tween()
	fade.tween_property(backdrop, "color", Color(0.012, 0.018, 0.026, 0.88), 1.6)
func _update_quest() -> void:
	if quest_label: quest_label.text = "MISSÃO: " + quest_text


func _update_inventory() -> void:
	var level := _get_player_level()
	var xp_needed := _xp_needed_for_next_level()
	var current_level_xp := xp - ((level - 1) * 100)
	if xp_label:
		xp_label.text = "NÍVEL %d  •  EXP %d/%d" % [level, current_level_xp, xp_needed - ((level - 1) * 100)]
	if xp_bar:
		xp_bar.max_value = xp_needed - ((level - 1) * 100)
		xp_bar.value = current_level_xp
	if inventory_label:
		inventory_label.text = "POÇÕES %d  •  FRAG. %d  •  ESPADA +%d" % [potions, shards, weapon_level]
	if inventory_details:
		inventory_details.text = "CONSUMÍVEIS\nPoções de vida: %d\n\nMATERIAIS\nFragmentos Rubros: %d\nOrelhas de Goblin: %d\nErvas do Pântano: %d\nEssência Sombria: %d\n\nEQUIPAMENTO\nEspada de Tobi: nível %d — dano %d\nArmadura do Guardião: nível %d — bônus +%d vida\nVida máxima: %d\n\nNÍVEL %d  •  %d/%d XP" % [potions, shards, goblin_ears, swamp_herbs, dark_essence, weapon_level, 35 + weapon_level * 10 + (level - 1) * 3 + attr_strength * 2, armor_level, armor_level * 20, 100 + (level - 1) * 12 + armor_level * 20 + attr_vigor * 6, level, current_level_xp, xp_needed - ((level - 1) * 100)]

func _use_potion() -> void:
	if not is_instance_valid(player) or potions <= 0:
		toast_label.text = "Sem poções disponíveis."
		return
	if player.hp >= player.max_hp:
		toast_label.text = "Sua vida já está cheia."
		return
	potions -= 1
	player.hp = mini(player.max_hp, player.hp + 45)
	player_health_changed(player.hp, player.max_hp)
	_update_inventory()
	_save_game()
	toast_label.text = "Poção usada: +45 de vida."

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "save_version", 23)
	cfg.set_value("guild", "expedition_group_created", expedition_group_created)
	cfg.set_value("guild", "expedition_group_name", expedition_group_name)
	cfg.set_value("guild", "expedition_group_members", expedition_group_members)
	cfg.set_value("guild", "npc_affinity", npc_affinity)
	cfg.set_value("guild", "guild_reputation", guild_reputation)
	cfg.set_value("guild", "guild_active_contract", guild_active_contract)
	cfg.set_value("guild", "guild_contract_hunt_count", guild_contract_hunt_count)
	cfg.set_value("guild", "guild_contracts_claimed", guild_contracts_claimed)
	cfg.set_value("guild", "guild_relic_reputation_granted", guild_relic_reputation_granted)
	cfg.set_value("guild", "princess_affinity", princess_affinity)
	cfg.set_value("guild", "princess_pending_proposal", princess_pending_proposal)
	cfg.set_value("guild", "princess_married", princess_married)
	cfg.set_value("guild", "companion_stance", companion_stance)
	cfg.set_value("guild", "company_battle_xp", company_battle_xp)
	cfg.set_value("guild", "company_bond_reward_ten", company_bond_reward_ten)
	cfg.set_value("guild", "company_bond_reward_twentyfive", company_bond_reward_twentyfive)
	cfg.set_value("guild", "company_bond_reward_sixty", company_bond_reward_sixty)
	cfg.set_value("guild", "princess_proposal_from", princess_proposal_from)
	cfg.set_value("guild", "princess_path", princess_path)
	cfg.set_value("progress", "quest_stage", quest_stage)
	cfg.set_value("progress", "day_clock", day_clock)
	cfg.set_value("progress", "weather_clock", weather_clock)
	cfg.set_value("progress", "quest_text", quest_text)
	cfg.set_value("progress", "defeated_count", defeated_count)
	cfg.set_value("progress", "xp", xp)
	cfg.set_value("progress", "shards", shards)
	cfg.set_value("progress", "potions", potions)
	cfg.set_value("progress", "weapon_level", weapon_level)
	cfg.set_value("progress", "armor_level", armor_level)
	cfg.set_value("progress", "attr_strength", attr_strength)
	cfg.set_value("progress", "attr_vigor", attr_vigor)
	cfg.set_value("progress", "attr_stamina", attr_stamina)
	cfg.set_value("inventory", "goblin_ears", goblin_ears)
	cfg.set_value("inventory", "swamp_herbs", swamp_herbs)
	cfg.set_value("inventory", "dark_essence", dark_essence)
	cfg.set_value("progress", "player_hp", player.hp if is_instance_valid(player) else 100)
	cfg.set_value("progress", "checkpoint_x", checkpoint_position.x)
	cfg.set_value("progress", "checkpoint_z", checkpoint_position.z)
	cfg.set_value("progress", "swamp_totems", swamp_totems)
	cfg.set_value("progress", "swamp_totem_ids", swamp_totem_ids)
	cfg.set_value("progress", "swamp_boss_defeated", swamp_boss_defeated)
	cfg.set_value("progress", "river_knights_defeated", river_knights_defeated)
	cfg.set_value("progress", "river_relic_ids", river_relic_ids)
	cfg.set_value("progress", "river_chest_ids", river_chest_ids)
	cfg.set_value("progress", "whisper_lantern_ids", whisper_lantern_ids)
	cfg.set_value("progress", "whisper_guardian_reward_claimed", whisper_guardian_reward_claimed)
	cfg.set_value("progress", "river_shrine_solved", river_shrine_solved)
	cfg.set_value("progress", "river_puzzle_ring_steps", river_puzzle_ring_steps)
	cfg.set_value("progress", "river_boss_hp", river_boss_hp)
	cfg.set_value("progress", "final_boss_hp", final_boss_hp)
	cfg.set_value("progress", "guild_relic_ids", guild_relic_ids)
	cfg.set_value("progress", "guild_contract_started", guild_contract_started)
	cfg.set_value("progress", "guild_contract_claimed", guild_contract_claimed)
	cfg.set_value("progress", "broken_prop_ids", broken_prop_ids)
	cfg.set_value("progress", "bell_tower_ring_count", bell_tower_ring_count)
	cfg.set_value("progress", "ancient_waystone_ids", ancient_waystone_ids)
	cfg.set_value("progress", "ashen_relic_ids", ashen_relic_ids)
	cfg.set_value("progress", "ashen_reward_claimed", ashen_reward_claimed)
	cfg.set_value("progress", "echo_crystal_ids", echo_crystal_ids)
	cfg.set_value("progress", "echo_crystal_reward_claimed", echo_crystal_reward_claimed)
	cfg.set_value("progress", "ashen_rune_ids", ashen_rune_ids)
	cfg.set_value("progress", "ashen_rune_reward_claimed", ashen_rune_reward_claimed)
	cfg.set_value("progress", "ashen_inner_gate_open", ashen_inner_gate_open)
	cfg.set_value("progress", "silence_sigil_ids", silence_sigil_ids)
	cfg.set_value("progress", "silence_sigil_reward_claimed", silence_sigil_reward_claimed)
	cfg.set_value("progress", "mill_gear_ids", mill_gear_ids)
	cfg.set_value("progress", "mill_wheel_repaired", mill_wheel_repaired)
	cfg.set_value("progress", "mill_wheel_reward_claimed", mill_wheel_reward_claimed)
	cfg.set_value("progress", "frontier_hunt_ids", frontier_hunt_ids)
	cfg.set_value("progress", "shrine_used", get_node_or_null("OldShrine").get_meta("used", false) if get_node_or_null("OldShrine") else false)
	# Grava em arquivo temporário e valida antes de substituir o progresso atual.
	var temp_path := save_path + ".tmp"
	var backup_path := save_path + ".bak"
	var temp_error := cfg.save(temp_path)
	if temp_error != OK:
		push_error("Falha ao gravar save temporário: %s" % error_string(temp_error))
		return
	var verification := ConfigFile.new()
	if verification.load(temp_path) != OK:
		push_error("Save temporário inválido; o progresso anterior foi preservado.")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return
	var current_save := ConfigFile.new()
	if FileAccess.file_exists(save_path) and current_save.load(save_path) == OK:
		var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(backup_path))
		if backup_error != OK:
			push_warning("Não foi possível atualizar o backup do save: %s" % error_string(backup_error))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
			return
	if FileAccess.file_exists(save_path):
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		if remove_error != OK:
			push_error("Não foi possível substituir o save atual: %s" % error_string(remove_error))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
			return
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(save_path))
	if rename_error != OK:
		push_error("Falha ao finalizar save: %s" % error_string(rename_error))
		if not FileAccess.file_exists(save_path) and FileAccess.file_exists(backup_path):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(save_path))
		return
	if toast_label and toast_label.text.is_empty():
		toast_label.text = "Progresso salvo"
		save_toast_timer = 1.6

func _sanitize_saved_ids(raw_value: Variant, upper_bound: int) -> Array[int]:
	var sanitized: Array[int] = []
	if upper_bound <= 0 or typeof(raw_value) != TYPE_ARRAY:
		return sanitized
	for saved_id in raw_value:
		var id_type := typeof(saved_id)
		if id_type != TYPE_INT and id_type != TYPE_FLOAT:
			continue
		var numeric_id := float(saved_id)
		if not is_finite(numeric_id) or numeric_id < 0.0 or numeric_id >= float(upper_bound):
			continue
		if floorf(numeric_id) != numeric_id:
			continue
		var integer_id := int(numeric_id)
		if not sanitized.has(integer_id):
			sanitized.append(integer_id)
	sanitized.sort()
	return sanitized


func _load_save() -> void:
	var cfg := ConfigFile.new()
	var load_error := cfg.load(save_path)
	if load_error != OK:
		var backup_path := save_path + ".bak"
		if not FileAccess.file_exists(backup_path):
			return
		var backup_cfg := ConfigFile.new()
		if backup_cfg.load(backup_path) != OK:
			push_warning("Save principal e backup estão inválidos; nenhum progresso foi sobrescrito.")
			return
		cfg = backup_cfg
		push_warning("Save principal inválido; progresso recuperado do backup.")
		DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(save_path))
	var save_version := int(cfg.get_value("meta", "save_version", 1))
	# Version 1 saves remain compatible; unknown future versions are not loaded.
	if save_version > 23:
		return
	day_clock = fposmod(float(cfg.get_value("progress", "day_clock", 0.0)), TAU)
	weather_clock = fposmod(float(cfg.get_value("progress", "weather_clock", 0.0)), 240.0)
	quest_stage = clampi(int(cfg.get_value("progress", "quest_stage", 0)), 0, 23)
	defeated_count = int(cfg.get_value("progress", "defeated_count", 0))
	xp = int(cfg.get_value("progress", "xp", 0))
	shards = int(cfg.get_value("progress", "shards", 0))
	potions = int(cfg.get_value("progress", "potions", 3))
	weapon_level = clampi(int(cfg.get_value("progress", "weapon_level", 0)), 0, 3)
	armor_level = clampi(int(cfg.get_value("progress", "armor_level", 0)), 0, 3)
	attr_strength = clampi(int(cfg.get_value("progress", "attr_strength", 0)), 0, ATTRIBUTE_MAX)
	attr_vigor = clampi(int(cfg.get_value("progress", "attr_vigor", 0)), 0, ATTRIBUTE_MAX)
	attr_stamina = clampi(int(cfg.get_value("progress", "attr_stamina", 0)), 0, ATTRIBUTE_MAX)
	goblin_ears = maxi(0, int(cfg.get_value("inventory", "goblin_ears", 0)))
	swamp_herbs = maxi(0, int(cfg.get_value("inventory", "swamp_herbs", 0)))
	dark_essence = maxi(0, int(cfg.get_value("inventory", "dark_essence", 0)))
	quest_text = str(cfg.get_value("progress", "quest_text", "Fale com Mestre Azulan"))
	saved_shrine_used = bool(cfg.get_value("progress", "shrine_used", false))
	swamp_totems = clampi(int(cfg.get_value("progress", "swamp_totems", 0)), 0, 3)
	swamp_totem_ids.clear()
	var saved_totem_ids: Array = cfg.get_value("progress", "swamp_totem_ids", [])
	for saved_id in saved_totem_ids:
		var totem_id := int(saved_id)
		if totem_id >= 0 and totem_id < 3 and not swamp_totem_ids.has(totem_id):
			swamp_totem_ids.append(totem_id)
	# Migration for v3 saves, which stored only a count and not individual totem IDs.
	if swamp_totem_ids.is_empty() and swamp_totems > 0:
		for old_id in range(swamp_totems):
			swamp_totem_ids.append(old_id)
	swamp_totems = swamp_totem_ids.size()
	swamp_boss_defeated = bool(cfg.get_value("progress", "swamp_boss_defeated", false))
	river_knights_defeated = clampi(int(cfg.get_value("progress", "river_knights_defeated", 0)), 0, 3)
	river_relic_ids.clear()
	var saved_relic_ids: Array = cfg.get_value("progress", "river_relic_ids", [])
	for saved_relic_id in saved_relic_ids:
		var relic_id := int(saved_relic_id)
		if relic_id >= 0 and relic_id < 3 and not river_relic_ids.has(relic_id):
			river_relic_ids.append(relic_id)
	river_relic_ids.sort()
	river_chest_ids.clear()
	var saved_chest_ids: Array = cfg.get_value("progress", "river_chest_ids", [])
	for saved_chest_id in saved_chest_ids:
		var chest_id := int(saved_chest_id)
		if chest_id >= 0 and chest_id < 3 and not river_chest_ids.has(chest_id):
			river_chest_ids.append(chest_id)
	river_chest_ids.sort()
	whisper_lantern_ids.clear()
	var saved_lantern_ids: Array = cfg.get_value("progress", "whisper_lantern_ids", [])
	for saved_lantern_id in saved_lantern_ids:
		var lantern_id := int(saved_lantern_id)
		if lantern_id >= 0 and lantern_id < 3 and not whisper_lantern_ids.has(lantern_id):
			whisper_lantern_ids.append(lantern_id)
	whisper_lantern_ids.sort()
	whisper_guardian_reward_claimed = bool(cfg.get_value("progress", "whisper_guardian_reward_claimed", false))
	river_shrine_solved = bool(cfg.get_value("progress", "river_shrine_solved", false))
	river_puzzle_ring_steps = [0, 0, 0]
	var saved_ring_steps: Array = cfg.get_value("progress", "river_puzzle_ring_steps", [0, 0, 0])
	for ring_id in range(mini(3, saved_ring_steps.size())):
		river_puzzle_ring_steps[ring_id] = posmod(int(saved_ring_steps[ring_id]), 4)
	river_boss_hp = clampi(int(cfg.get_value("progress", "river_boss_hp", 680)), 0, 680)
	final_boss_hp = clampi(int(cfg.get_value("progress", "final_boss_hp", 1200)), 0, 1200)
	guild_relic_ids.clear()
	var saved_guild_relic_ids: Array = cfg.get_value("progress", "guild_relic_ids", [])
	for saved_guild_id in saved_guild_relic_ids:
		var guild_id := int(saved_guild_id)
		if guild_id >= 0 and guild_id < 3 and not guild_relic_ids.has(guild_id):
			guild_relic_ids.append(guild_id)
	guild_relic_ids.sort()
	guild_contract_started = bool(cfg.get_value("progress", "guild_contract_started", false))
	guild_contract_claimed = bool(cfg.get_value("progress", "guild_contract_claimed", false))
	expedition_group_created = bool(cfg.get_value("guild", "expedition_group_created", false))
	expedition_group_name = str(cfg.get_value("guild", "expedition_group_name", "Companhia dos Errantes")).strip_edges()
	if expedition_group_name.is_empty():
		expedition_group_name = "Companhia dos Errantes"
	expedition_group_members.clear()
	var saved_group_members: Array = cfg.get_value("guild", "expedition_group_members", [])
	for saved_member in saved_group_members:
		if expedition_group_members.size() >= 4 or not (saved_member is Dictionary):
			continue
		var member_name := str(saved_member.get("name", "")).strip_edges()
		var member_role := str(saved_member.get("role", "Aventureiro")).strip_edges()
		if not member_name.is_empty() and member_name.length() <= 24:
			expedition_group_members.append({"name": member_name, "role": member_role if not member_role.is_empty() else "Aventureiro"})
	if expedition_group_created and expedition_group_members.is_empty():
		expedition_group_members = [{"name":"Tobi", "role":"Líder"}, {"name":"Breu", "role":"Companheiro"}]
	npc_affinity.clear()
	var saved_npc_affinity: Variant = cfg.get_value("guild", "npc_affinity", {})
	if saved_npc_affinity is Dictionary:
		for affinity_name in saved_npc_affinity.keys():
			var affinity_key := str(affinity_name).strip_edges()
			var affinity_value := clampi(int(saved_npc_affinity[affinity_name]), 0, 9)
			if not affinity_key.is_empty() and affinity_value > 0:
				npc_affinity[affinity_key] = affinity_value
	guild_reputation = maxi(0, int(cfg.get_value("guild", "guild_reputation", 0)))
	guild_active_contract = int(cfg.get_value("guild", "guild_active_contract", -1))
	if _guild_contract_by_id(guild_active_contract).is_empty():
		guild_active_contract = -1
	guild_contract_hunt_count = clampi(int(cfg.get_value("guild", "guild_contract_hunt_count", 0)), 0, 8)
	guild_contracts_claimed.clear()
	var saved_claimed_contracts: Array = cfg.get_value("guild", "guild_contracts_claimed", [])
	for saved_claimed_contract in saved_claimed_contracts:
		var claimed_contract_id := int(saved_claimed_contract)
		if not guild_contracts_claimed.has(claimed_contract_id) and not _guild_contract_by_id(claimed_contract_id).is_empty():
			guild_contracts_claimed.append(claimed_contract_id)
	guild_relic_reputation_granted = bool(cfg.get_value("guild", "guild_relic_reputation_granted", false))
	princess_affinity = clampi(int(cfg.get_value("guild", "princess_affinity", 0)), 0, 8)
	princess_pending_proposal = bool(cfg.get_value("guild", "princess_pending_proposal", false))
	princess_married = bool(cfg.get_value("guild", "princess_married", false))
	var saved_companion_stance := str(cfg.get_value("guild", "companion_stance", "protegendo"))
	companion_stance = saved_companion_stance if saved_companion_stance == "agressivo" else "protegendo"
	company_battle_xp = clampi(int(cfg.get_value("guild", "company_battle_xp", 0)), 0, 60)
	company_bond_reward_ten = bool(cfg.get_value("guild", "company_bond_reward_ten", false))
	company_bond_reward_twentyfive = bool(cfg.get_value("guild", "company_bond_reward_twentyfive", false))
	company_bond_reward_sixty = bool(cfg.get_value("guild", "company_bond_reward_sixty", false))
	var saved_proposal_from := str(cfg.get_value("guild", "princess_proposal_from", ""))
	princess_proposal_from = saved_proposal_from if saved_proposal_from == "princesa" else ""
	var saved_princess_path := str(cfg.get_value("guild", "princess_path", ""))
	princess_path = saved_princess_path if saved_princess_path == "fuga" or saved_princess_path == "azulan" else ""
	broken_prop_ids.clear()
	for saved_prop_id in cfg.get_value("progress", "broken_prop_ids", []):
		var prop_id := int(saved_prop_id)
		if prop_id >= 0 and prop_id < BREAKABLE_POSITIONS.size() and not broken_prop_ids.has(prop_id):
			broken_prop_ids.append(prop_id)
	broken_prop_ids.sort()
	bell_tower_ring_count = clampi(int(cfg.get_value("progress", "bell_tower_ring_count", 0)), 0, 3)
	ancient_waystone_ids.clear()
	var saved_waystone_ids: Array = cfg.get_value("progress", "ancient_waystone_ids", [])
	for saved_waystone_id in saved_waystone_ids:
		var waystone_id := int(saved_waystone_id)
		if waystone_id >= 0 and waystone_id < 3 and not ancient_waystone_ids.has(waystone_id):
			ancient_waystone_ids.append(waystone_id)
	ancient_waystone_ids.sort()
	ashen_relic_ids.clear()
	var saved_ashen_relic_ids: Array = cfg.get_value("progress", "ashen_relic_ids", [])
	for saved_ashen_id in saved_ashen_relic_ids:
		var ashen_id := int(saved_ashen_id)
		if ashen_id >= 0 and ashen_id < 3 and not ashen_relic_ids.has(ashen_id):
			ashen_relic_ids.append(ashen_id)
	ashen_relic_ids.sort()
	ashen_reward_claimed = bool(cfg.get_value("progress", "ashen_reward_claimed", false))
	echo_crystal_ids.clear()
	for saved_echo_id in cfg.get_value("progress", "echo_crystal_ids", []):
		var echo_id := int(saved_echo_id)
		if echo_id >= 0 and echo_id < 3 and not echo_crystal_ids.has(echo_id):
			echo_crystal_ids.append(echo_id)
	echo_crystal_ids.sort()
	echo_crystal_reward_claimed = bool(cfg.get_value("progress", "echo_crystal_reward_claimed", false))
	ashen_rune_ids = _sanitize_saved_ids(cfg.get_value("progress", "ashen_rune_ids", []), 3)
	ashen_rune_reward_claimed = bool(cfg.get_value("progress", "ashen_rune_reward_claimed", false))
	# A corrupted/stale flag must not bypass the two-rune progression requirement.
	ashen_inner_gate_open = bool(cfg.get_value("progress", "ashen_inner_gate_open", false)) and ashen_rune_ids.size() >= 2
	silence_sigil_ids.clear()
	for saved_sigil_id in cfg.get_value("progress", "silence_sigil_ids", []):
		var sigil_id := int(saved_sigil_id)
		if sigil_id >= 0 and sigil_id < 3 and not silence_sigil_ids.has(sigil_id):
			silence_sigil_ids.append(sigil_id)
	silence_sigil_ids.sort()
	silence_sigil_reward_claimed = bool(cfg.get_value("progress", "silence_sigil_reward_claimed", false))
	mill_gear_ids.clear()
	var saved_mill_gear_ids: Array = cfg.get_value("progress", "mill_gear_ids", [])
	for saved_gear_id in saved_mill_gear_ids:
		var gear_id := int(saved_gear_id)
		if gear_id >= 0 and gear_id < 3 and not mill_gear_ids.has(gear_id):
			mill_gear_ids.append(gear_id)
	mill_gear_ids.sort()
	mill_wheel_repaired = bool(cfg.get_value("progress", "mill_wheel_repaired", false)) and mill_gear_ids.size() >= 3
	mill_wheel_reward_claimed = bool(cfg.get_value("progress", "mill_wheel_reward_claimed", false)) and mill_wheel_repaired
	frontier_hunt_ids.clear()
	for saved_frontier_id in cfg.get_value("progress", "frontier_hunt_ids", []):
		var frontier_id := int(saved_frontier_id)
		if frontier_id >= 0 and frontier_id < 3 and not frontier_hunt_ids.has(frontier_id):
			frontier_hunt_ids.append(frontier_id)
	frontier_hunt_ids.sort()
	saved_player_hp = int(cfg.get_value("progress", "player_hp", 100))
	var checkpoint_x := float(cfg.get_value("progress", "checkpoint_x", 0.0))
	var checkpoint_z := float(cfg.get_value("progress", "checkpoint_z", 15.0))
	# Migrate old saves that had activated the shrine before checkpoints existed.
	if saved_shrine_used and not cfg.has_section_key("progress", "checkpoint_x"):
		checkpoint_x = 15.0
		checkpoint_z = 29.0
	# Reject corrupted or out-of-world checkpoint coordinates before using them.
	if absf(checkpoint_x) <= 520.0 and absf(checkpoint_z) <= 520.0:
		checkpoint_position = Vector3(checkpoint_x, 0.0, checkpoint_z)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()


func _build_wandering_lighthouse() -> void:
	# Novo ponto opcional no extremo sudoeste, construído com geometria leve.
	var root := Node3D.new()
	root.name = "FarolDosErrantes"
	root.position = Vector3(-245.0, 0.0, 220.0)
	add_child(root)
	var ground := _box(root, "WanderingLighthouseGround", Vector3(0.0, -0.08, 0.0), Vector3(66.0, 0.16, 56.0), Color("4b514c"))
	ground.material_override = _painter_mat(Color("4b514c"), 3.0, 0.16, 3, Color("313d39"))
	var access_road := _box(self, "WanderingLighthouseRoad", Vector3(-210.0, 0.025, 187.0), Vector3(7.0, 0.05, 94.0), Color("655744"))
	access_road.rotation.y = -0.72
	_box(root, "LighthouseFoundation", Vector3(0.0, 0.35, -3.0), Vector3(10.0, 0.7, 10.0), Color("5e625c"))
	_box(root, "LighthouseLowerShaft", Vector3(0.0, 4.0, -3.0), Vector3(6.2, 7.0, 6.2), Color("77786e"))
	_box(root, "LighthouseUpperShaft", Vector3(0.0, 9.2, -3.0), Vector3(4.7, 3.4, 4.7), Color("898779"))
	_box(root, "LighthouseLanternRoom", Vector3(0.0, 11.6, -3.0), Vector3(5.5, 1.3, 5.5), Color("39464a"))
	_box(root, "LighthouseRoof", Vector3(0.0, 12.45, -3.0), Vector3(6.5, 0.45, 6.5), Color("4a3f3c"))
	var beacon := _sphere(root, "WanderingBeacon", Vector3(0.0, 14.0, -3.0), 0.72, Color("e5bd78"), 1.1)
	beacon.material_override = _painter_mat(Color("e5bd78"), 8.0, 0.22)
	var beacon_light := OmniLight3D.new()
	beacon_light.name = "WanderingBeaconLight"
	beacon_light.position = Vector3(0.0, 14.0, -3.0)
	beacon_light.light_color = Color("e7c58b")
	beacon_light.light_energy = 1.15
	beacon_light.omni_range = 24.0
	root.add_child(beacon_light)
	for side in [-1.0, 1.0]:
		_box(root, "LanternArchPillar", Vector3(side * 8.0, 2.7, 15.0), Vector3(1.6, 5.4, 1.6), Color("696c64"))
	_box(root, "LanternArchLintel", Vector3(0.0, 5.5, 15.0), Vector3(18.0, 1.4, 1.8), Color("77776d"))
	var grave_positions := [
		Vector3(-22.0, 0.0, -16.0), Vector3(-14.0, 0.0, -22.0),
		Vector3(14.0, 0.0, -21.0), Vector3(23.0, 0.0, -12.0),
		Vector3(-24.0, 0.0, 8.0), Vector3(-15.0, 0.0, 21.0),
		Vector3(16.0, 0.0, 20.0), Vector3(25.0, 0.0, 7.0)
	]
	for i in range(grave_positions.size()):
		var marker := Node3D.new()
		marker.name = "WanderingGrave_%02d" % i
		marker.position = grave_positions[i]
		root.add_child(marker)
		_box(marker, "GraveStone", Vector3(0.0, 0.85, 0.0), Vector3(1.2, 1.7, 0.38), Color("77786f"))
		_box(marker, "GraveCap", Vector3(0.0, 1.72, 0.0), Vector3(1.45, 0.22, 0.48), Color("89897c"))
		if i % 2 == 0:
			_box(marker, "CarvedCross", Vector3(0.0, 1.05, 0.22), Vector3(0.16, 0.72, 0.08), Color("b6a98d"))
	for i in range(5):
		var lamp := Node3D.new()
		lamp.name = "WanderingPathLamp_%d" % i
		lamp.position = Vector3(-16.0 + float(i) * 8.0, 0.0, 11.0)
		root.add_child(lamp)
		_box(lamp, "LampPost", Vector3(0.0, 1.5, 0.0), Vector3(0.18, 3.0, 0.18), Color("493c32"))
		var flame := _sphere(lamp, "LampFlame", Vector3(0.0, 3.15, 0.0), 0.2, Color("e6b36e"), 0.4)
		flame.material_override = _painter_mat(Color("e6b36e"), 8.0, 0.12)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var rock := _sphere(root, "WeatheredBoundaryRock", Vector3(cos(angle) * 29.0, 0.8, sin(angle) * 24.0), 1.0, Color("5d625d"), 1.8 + float(i % 3) * 0.35)
		rock.scale = Vector3(1.4, 0.8, 1.1)
	_add_region_title("FAROL DOS ERRANTES", root.position + Vector3(0.0, 17.0, 0.0), Color("e3c99b"))

# --- Novas mecânicas: quebráveis, Faro de Breu e feedback de combate ---

func _build_breakables() -> void:
	for i in range(BREAKABLE_POSITIONS.size()):
		if broken_prop_ids.has(i): continue
		var is_barrel := i % 2 == 0
		var prop := StaticBody3D.new()
		prop.name = "BreakableProp_%d" % i
		prop.position = BREAKABLE_POSITIONS[i]
		prop.set_meta("prop_id", i)
		prop.set_meta("hits_left", 2)
		prop.add_to_group("breakables")
		var collision := CollisionShape3D.new()
		var mi := MeshInstance3D.new()
		if is_barrel:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.42
			cylinder.bottom_radius = 0.48
			cylinder.height = 0.95
			mi.mesh = cylinder
			var cyl_shape := CylinderShape3D.new()
			cyl_shape.radius = 0.46
			cyl_shape.height = 0.95
			collision.shape = cyl_shape
			mi.material_override = _mat(Color("7a5636"))
		else:
			var crate := BoxMesh.new()
			crate.size = Vector3(0.9, 0.9, 0.9)
			mi.mesh = crate
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(0.9, 0.9, 0.9)
			collision.shape = box_shape
			mi.material_override = _mat(Color("8c6a42"))
		mi.position.y = 0.48
		collision.position.y = 0.48
		prop.add_child(mi)
		prop.add_child(collision)
		if is_barrel:
			var band := MeshInstance3D.new()
			var band_mesh := TorusMesh.new()
			band_mesh.inner_radius = 0.40
			band_mesh.outer_radius = 0.50
			band.mesh = band_mesh
			band.position.y = 0.48
			band.material_override = _mat(Color("3c3a38"))
			prop.add_child(band)
		add_child(prop)

func hit_breakable(prop: Node) -> void:
	if not is_instance_valid(prop) or bool(prop.get_meta("breaking", false)): return
	var hits_left := int(prop.get_meta("hits_left", 2)) - 1
	prop.set_meta("hits_left", hits_left)
	if hits_left > 0:
		var wobble := prop.create_tween()
		wobble.tween_property(prop, "rotation:z", 0.14, 0.05)
		wobble.tween_property(prop, "rotation:z", 0.0, 0.09)
		return
	_break_prop(prop)

func _break_prop(prop: Node3D) -> void:
	var prop_id := int(prop.get_meta("prop_id", -1))
	prop.set_meta("breaking", true)
	prop.remove_from_group("breakables")
	for child in prop.get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	if prop_id >= 0 and not broken_prop_ids.has(prop_id):
		broken_prop_ids.append(prop_id)
	var tween := prop.create_tween()
	tween.tween_property(prop, "scale", Vector3(1.3, 0.05, 1.3), 0.2)
	tween.tween_callback(prop.queue_free)
	_grant_breakable_reward(prop_id)
	_save_game()

func _grant_breakable_reward(prop_id: int) -> void:
	# Recompensa determinística por ID: nada de sorteio, então o save continua previsível.
	var message := ""
	match posmod(prop_id, 5):
		0:
			potions += 1
			message = "+1 Poção"
		1:
			shards += 1
			message = "+1 Fragmento Rubro"
		2:
			swamp_herbs += 2
			message = "+2 Ervas do Pântano"
		3:
			goblin_ears += 1
			message = "+1 Orelha de Goblin"
		_:
			_grant_xp(8)
			message = "+8 XP"
	if toast_label: toast_label.text = "Quebrado! " + message
	_update_inventory()

func _breu_sniff() -> void:
	if not is_instance_valid(player) or player.hp <= 0: return
	if breu_sniff_cooldown > 0.0:
		if toast_label: toast_label.text = "Breu ainda recupera o faro (%.0fs)" % breu_sniff_cooldown
		return
	breu_sniff_cooldown = BREU_SNIFF_COOLDOWN
	var targets: Array[Node3D] = []
	for i in range(3):
		var chest := get_node_or_null("RiverTreasureChest_%d" % i) as Node3D
		if chest and not river_chest_ids.has(i): targets.append(chest)
		var lantern := get_node_or_null("WhisperLantern_%d" % i) as Node3D
		if lantern and not whisper_lantern_ids.has(i): targets.append(lantern)
		var echo := get_node_or_null("RiverMemoryRelic_%d" % i) as Node3D
		if echo and echo.visible and not river_relic_ids.has(i): targets.append(echo)
		var seal := get_node_or_null("GuildRelic_%d" % i) as Node3D
		if seal and seal.visible and not guild_relic_ids.has(i): targets.append(seal)
	for gear_id in range(3):
		if not mill_gear_ids.has(gear_id):
			var mill_gear := get_node_or_null("VilaDoMoinho/MillGear_%d" % gear_id) as Node3D
			if mill_gear: targets.append(mill_gear)
	for prop in get_tree().get_nodes_in_group("breakables"):
		if prop is Node3D: targets.append(prop as Node3D)
	var marked := 0
	for target_node in targets:
		if player.global_position.distance_to(target_node.global_position) <= BREU_SNIFF_RADIUS:
			_spawn_sniff_marker(target_node)
			marked += 1
	if toast_label:
		toast_label.text = ("FARO DE BREU • %d segredo(s) por perto" % marked) if marked > 0 else "Breu não farejou nada por perto."

func _spawn_sniff_marker(target_node: Node3D) -> void:
	var old_marker := target_node.get_node_or_null("FaroMarker")
	if old_marker: old_marker.queue_free()
	var marker := MeshInstance3D.new()
	marker.name = "FaroMarker"
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.22
	marker_mesh.height = 0.44
	marker.mesh = marker_mesh
	var marker_material := StandardMaterial3D.new()
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_material.albedo_color = Color(0.74, 0.46, 1.0, 0.85)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.55, 0.25, 0.95)
	marker_material.no_depth_test = true
	marker.material_override = marker_material
	marker.position = Vector3(0.0, 3.0, 0.0)
	target_node.add_child(marker)
	var bob := marker.create_tween()
	bob.set_loops()
	bob.tween_property(marker, "position:y", 3.35, 0.6)
	bob.tween_property(marker, "position:y", 2.85, 0.6)
	get_tree().create_timer(BREU_SNIFF_MARKER_TIME).timeout.connect(_free_if_valid.bind(marker))

func _free_if_valid(node: Node) -> void:
	if is_instance_valid(node): node.queue_free()

func enemy_staggered(kind: int = 0) -> void:
	if toast_label and (kind >= 3 or toast_label.text.is_empty()):
		toast_label.text = "POSTURA QUEBRADA — golpeie agora! (+50% de dano)"
