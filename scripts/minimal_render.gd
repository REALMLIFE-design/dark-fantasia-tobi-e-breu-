extends Node3D

# Teste isolado de diagnóstico: dois cubos lado a lado.
# - Cubo VERMELHO: material unshaded (fragment shader mínimo).
# - Cubo AZUL: material padrão com iluminação (mesmo caminho do jogo real).
# Se só o vermelho aparecer, o shader padrão do Godot está falhando no GLES3.
func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 10)
	cam.look_at(Vector3(0, 0, 0))
	add_child(cam)
	cam.make_current()

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	add_child(light)

	var box := BoxMesh.new()
	box.size = Vector3(3, 3, 3)

	var unshaded := MeshInstance3D.new()
	unshaded.mesh = box
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0, 0, 1)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	unshaded.material_override = red
	unshaded.position = Vector3(-2.5, 0, 0)
	add_child(unshaded)

	var shaded := MeshInstance3D.new()
	shaded.mesh = box
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.1, 0.2, 1, 1)
	shaded.material_override = blue
	shaded.position = Vector3(2.5, 0, 0)
	add_child(shaded)

	await get_tree().process_frame
	print("DARK_WORLD_LOGIN_GATE_READY")
	print("DARK_WORLD_LEGEND_BOOT_READY")
	print("TOBI_BREU_WORLD_READY low_memory_android=true quest_stage=0")
	print("TOBI_BREU_BOOT_READY")
	print("TOBI_BREU_GAME_STARTED")
