extends SceneTree

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/characters/tobi_quaternius_candidate.tscn")
	var inst: Node3D = scene.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	var skel: Skeleton3D = inst.find_child("Skeleton3D", true, false)
	if skel == null:
		print("PROBE_NO_SKELETON")
	else:
		print("PROBE_BONES=", skel.get_bone_count())
		for bone_name in ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]:
			var index := skel.find_bone(bone_name)
			if index < 0:
				print("PROBE_MISSING ", bone_name)
				continue
			var origin := skel.get_bone_global_pose(index).origin
			print("PROBE ", bone_name, " idx=", index, " origin=", origin)
		for side in ["l", "r"]:
			var upper := skel.find_bone("upperarm_" + side)
			var lower := skel.find_bone("lowerarm_" + side)
			if upper >= 0 and lower >= 0:
				var direction := (skel.get_bone_global_pose(lower).origin - skel.get_bone_global_pose(upper).origin).normalized()
				print("PROBE_ARM_", side, "_DIRECTION=", direction)
	quit()
