extends Node3D
class_name TobiQuaterniusCandidate

## Personagem candidato montado com peças Quaternius CC0.
## Não substitui o personagem ativo: esta cena é isolada para revisão visual e retarget.

const BASE_HEAD := "res://assets/models/tobi_quaternius/base/Regular_Male_OnlyHead.gltf"
const ANIMATION_LIBRARY_PATH := "res://assets/models/tobi_quaternius/animations/UAL1_Standard.glb"

const REQUIRED_ANIMATIONS := {
	"idle": "Sword_Idle",
	"walk": "Walk_Loop",
	"run": "Jog_Fwd_Loop",
	"jump": "Jump_Loop",
	"attack": "Sword_Attack",
	"dodge": "Roll",
	"hit": "Hit_Chest",
	"death": "Death01"
}

const PIECES := [
	{
		"path": "res://assets/models/tobi_quaternius/ranger/Male_Ranger_Body.gltf",
		"name": "RangerBody",
		"tint": Color(0.66, 0.78, 1.0)
	},
	{
		"path": "res://assets/models/tobi_quaternius/ranger/Male_Ranger_Arms.gltf",
		"name": "RangerArms",
		"tint": Color(0.82, 0.88, 1.0)
	},
	{
		"path": "res://assets/models/tobi_quaternius/ranger/Male_Ranger_Legs.gltf",
		"name": "RangerLegs",
		"tint": Color(0.58, 0.68, 0.92)
	},
	{
		"path": "res://assets/models/tobi_quaternius/ranger/Male_Ranger_Feet_Boots.gltf",
		"name": "RangerBoots",
		"tint": Color(0.78, 0.72, 0.66)
	},
	{
		"path": "res://assets/models/tobi_quaternius/ranger/Male_Ranger_Head_Hood.gltf",
		"name": "RangerHood",
		"tint": Color(0.52, 0.54, 0.62)
	}
]

var _base_skeleton: Skeleton3D
var _body_animation_player: AnimationPlayer
var _current_motion := ""
var _outfit_tint := Color.WHITE
var _load_animations := true
var _idle_animation_only := false


func _ready() -> void:
	_outfit_tint = get_meta("outfit_tint", Color.WHITE)
	_load_animations = bool(get_meta("enable_animations", true))
	_idle_animation_only = bool(get_meta("idle_animation_only", false))
	_build_candidate()


func _build_candidate() -> void:
	var base_packed := load(BASE_HEAD) as PackedScene
	if base_packed == null:
		push_error("Tobi Quaternius: cabeça base não importada: " + BASE_HEAD)
		return

	var base_instance := base_packed.instantiate()
	base_instance.name = "TobiHeadAndSkeleton"
	add_child(base_instance)

	_base_skeleton = _find_skeleton(base_instance)
	if _base_skeleton == null:
		push_error("Tobi Quaternius: o arquivo base não contém Skeleton3D.")
		return

	var attached_piece_count := 0
	for piece_data: Dictionary in PIECES:
		if _attach_piece(piece_data):
			attached_piece_count += 1

	if attached_piece_count != PIECES.size():
		push_error("Tobi Quaternius: montagem incompleta (%d/%d peças); usando o personagem de segurança." % [attached_piece_count, PIECES.size()])
		return

	if (_load_animations or _idle_animation_only) and not _attach_retargeted_animations(_idle_animation_only):
		push_error("Tobi Quaternius: não foi possível ligar as animações ao rig do personagem.")
		return
	set_meta("tobi_quaternius_ready", true)
	print("TOBI_QUATERNIUS_SCENE_READY: %d/%d peças" % [attached_piece_count, PIECES.size()])
	if _load_animations or _idle_animation_only:
		set_motion("idle")


func _attach_piece(piece_data: Dictionary) -> bool:
	var path: String = piece_data["path"]
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Tobi Quaternius: peça não importada: " + path)
		return false

	var instance := packed.instantiate()
	instance.name = String(piece_data["name"])
	add_child(instance)

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(instance, meshes)
	if meshes.is_empty():
		push_warning("Tobi Quaternius: nenhuma malha encontrada em " + path)
		return false

	for mesh_instance: MeshInstance3D in meshes:
		# Todas as peças Quaternius do kit usam o mesmo rig humanoide.
		# Cada malha passa a seguir o esqueleto único da cabeça/base.
		mesh_instance.skeleton = mesh_instance.get_path_to(_base_skeleton)
		var piece_tint: Color = piece_data["tint"] * _outfit_tint
		_tint_ranger_surfaces(mesh_instance, piece_tint)

	return true


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		output.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child, output)


func _tint_ranger_surfaces(mesh_instance: MeshInstance3D, tint: Color) -> void:
	if mesh_instance.mesh == null:
		return
	for surface_index in range(mesh_instance.mesh.get_surface_count()):
		var source_material := mesh_instance.get_active_material(surface_index)
		if source_material is StandardMaterial3D:
			var source_texture := (source_material as StandardMaterial3D).albedo_texture
			if source_texture != null and source_texture.resource_path.contains("T_Ranger_BaseColor"):
				var tinted := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
				tinted.albedo_color = tinted.albedo_color * tint
				mesh_instance.set_surface_override_material(surface_index, tinted)


func _attach_retargeted_animations(idle_only := false) -> bool:
	var animation_scene := load(ANIMATION_LIBRARY_PATH) as PackedScene
	if animation_scene == null:
		push_warning("Biblioteca de animações Quaternius não importada: " + ANIMATION_LIBRARY_PATH)
		return false
	var animation_source := animation_scene.instantiate()
	var source_player := _find_animation_player(animation_source)
	if source_player == null:
		animation_source.free()
		push_warning("Biblioteca de animações Quaternius não contém AnimationPlayer.")
		return false

	var library := AnimationLibrary.new()
	var motion_names := REQUIRED_ANIMATIONS.keys()
	if idle_only:
		motion_names = ["idle"]
	for motion: String in motion_names:
		var source_name: String = REQUIRED_ANIMATIONS[motion]
		if not source_player.has_animation(source_name):
			animation_source.free()
			push_warning("Animação Quaternius ausente: " + source_name)
			return false
		var animation := source_player.get_animation(source_name).duplicate(true) as Animation
		if animation == null or not _retarget_animation_tracks(animation):
			animation_source.free()
			push_warning("Não foi possível retargetear a animação Quaternius: " + source_name)
			return false
		if motion in ["idle", "walk", "run", "jump"]:
			animation.loop_mode = Animation.LOOP_LINEAR
		else:
			animation.loop_mode = Animation.LOOP_NONE
		if library.add_animation(motion, animation) != OK:
			animation_source.free()
			return false
	animation_source.free()

	_body_animation_player = AnimationPlayer.new()
	_body_animation_player.name = "TobiBodyAnimationPlayer"
	_body_animation_player.root_node = NodePath("..")
	if _body_animation_player.add_animation_library("", library) != OK:
		_body_animation_player.free()
		_body_animation_player = null
		return false
	add_child(_body_animation_player)
	return true


func _retarget_animation_tracks(animation: Animation) -> bool:
	if _base_skeleton == null or _base_skeleton.get_bone_count() == 0:
		return false
	for track_index in range(animation.get_track_count()):
		var original_path := String(animation.track_get_path(track_index))
		var separator := original_path.find(":")
		if separator < 0:
			return false
		var bone_name := original_path.substr(separator + 1)
		if _base_skeleton.find_bone(bone_name) < 0:
			return false
		animation.track_set_path(
			track_index,
			NodePath("TobiHeadAndSkeleton/Armature:" + bone_name)
		)
	return animation.get_track_count() > 0


func set_motion(motion: String) -> void:
	if _body_animation_player == null or not REQUIRED_ANIMATIONS.has(motion):
		return
	# Finish short combat/reaction clips even if the gameplay timer ends first.
	if motion == "idle" and _current_motion in ["attack", "dodge", "hit"] and _body_animation_player.is_playing():
		return
	if motion == _current_motion:
		if motion in ["attack", "dodge", "hit"] and not _body_animation_player.is_playing():
			_body_animation_player.play(motion, 0.08)
		return
	_current_motion = motion
	_body_animation_player.play(motion, 0.12)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
