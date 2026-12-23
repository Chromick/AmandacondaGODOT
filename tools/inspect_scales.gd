extends SceneTree

# Compare root/skeleton scales and hand poses for the TPose and Idle FBX.
# Usage: godot --headless --path . --script res://tools/inspect_scales.gd

func _initialize() -> void:
	for path in ["res://assets/characters/balarrals_kit/Balarrals_TPose.fbx", "res://assets/characters/balarrals_kit/Balarrals_Idle.fbx"]:
		print("=== ", path)
		var packed := load(path)
		if packed == null:
			print("LOAD_FAILED")
			continue
		var root: Node3D = packed.instantiate()
		print("root scale=", root.scale, " pos=", root.position)
		var skels := root.find_children("*", "Skeleton3D", true, false)
		if skels.is_empty():
			print("NO_SKELETON")
			root.free()
			continue
		var sk := skels[0] as Skeleton3D
		print("skeleton scale=", sk.scale, " pos=", sk.position)
		var idx := sk.find_bone("mixamorig_LeftHand")
		if idx >= 0:
			var pose := sk.get_bone_global_pose(idx)
			print("left hand local pose pos=", pose.origin, " basis_y=", pose.basis.y.normalized())
		root.free()
	quit()