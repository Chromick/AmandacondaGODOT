extends SceneTree

# Print the left/right hand bone poses from an Balarrals animation clip at the
# boss root scale (100), so the chair grip can be placed in idle.
# Usage: godot --headless --path . --script res://tools/inspect_pose.gd -- res://assets/characters/balarrals_kit/Balarrals_Idle.fbx

const ROOT_SCALE := 100.0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://assets/characters/balarrals_kit/Balarrals_Idle.fbx"
	for a in args:
		if not a.begins_with("--"):
			path = a
	var packed := load(path)
	if packed == null:
		print("LOAD_FAILED ", path)
		quit(1)
		return
	var root: Node3D = packed.instantiate()
	root.name = "PoseRoot"
	root.scale = Vector3.ONE * ROOT_SCALE
	root.rotation.y = PI
	get_root().add_child(root)
	await process_frame
	var skels := root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		print("NO_SKELETON")
		root.free()
		quit(1)
		return
	var sk := skels[0] as Skeleton3D
	var aps := root.find_children("*", "AnimationPlayer", true, false)
	print("anims=", aps.size())
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		print("anim_list=", ap.get_animation_list())
		if ap.get_animation_list().size() > 0:
			ap.play(ap.get_animation_list()[0])
			await create_timer(0.4).timeout
	var root_xform := root.global_transform
	for target in ["mixamorig_LeftHand", "mixamorig_RightHand", "mixamorig_Hips", "mixamorig_Neck"]:
		var idx := sk.find_bone(target)
		if idx < 0:
			print("MISSING ", target)
			continue
		var pose := sk.get_bone_global_pose(idx)
		var world := root_xform * sk.global_transform * pose
		print("POSE ", target, " pos=", world.origin, " basis_y=", world.basis.y.normalized())
	root.free()
	quit()