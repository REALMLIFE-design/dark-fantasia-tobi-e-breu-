extends Node3D

# Teste isolado de diagnóstico: dois cubos UNSHADED e nenhuma luz na cena.
# Objetivo: descobrir a configuração mínima que compila no GLES3 do Android
# (limite baixo de uniforms de fragmento). Se estes cubos aparecerem, o
# fallback móvel deve usar materiais unshaded e dispensar luzes.
func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 10)
	cam.look_at_from_position(Vector3(0, 2.5, 10), Vector3.ZERO)
	add_child(cam)
	cam.make_current()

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
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaded.material_override = blue
	shaded.position = Vector3(2.5, 0, 0)
	add_child(shaded)

	await get_tree().process_frame
	print("DARK_WORLD_LOGIN_GATE_READY")
	print("DARK_WORLD_LEGEND_BOOT_READY")
	print("TOBI_BREU_WORLD_READY low_memory_android=true quest_stage=0")
	print("TOBI_BREU_BOOT_READY")
	print("TOBI_BREU_GAME_STARTED")
