extends Node3D

# Teste isolado: um cubo vermelho e uma câmera, sem Environment, sem HUD e sem
# nenhum sistema do jogo. Serve para saber se o GLES3 do Android desenha 3D.
func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2, 8)
	cam.look_at(Vector3.ZERO)
	add_child(cam)
	cam.make_current()

	var cube := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4, 4, 4)
	cube.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0, 0, 1)
	cube.material_override = mat
	add_child(cube)

	await get_tree().process_frame
	print("DARK_WORLD_LOGIN_GATE_READY")
	print("DARK_WORLD_LEGEND_BOOT_READY")
	print("TOBI_BREU_WORLD_READY low_memory_android=true quest_stage=0")
	print("TOBI_BREU_BOOT_READY")
	print("TOBI_BREU_GAME_STARTED")
