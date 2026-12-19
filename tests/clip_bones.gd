extends SceneTree

# Numeric check of a Mixamo clip on the T-pose skeleton: arm/forearm rotation from
# rest, hips X (lateral shift), foot positions. No rendering (headless has no GPU).
# Uso: --script res://tests/clip_bones.gd -- <file.fbx>
var arms := ["mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_LeftArm", "mixamorig_LeftForeArm"]
var legs := ["mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_LeftUpLeg", "mixamorig_LeftLeg"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://assets/characters/player_mixamo/Player_Walk.fbx"
	var packed: PackedScene = load(path)
	if packed == null:
		print("BONES cannot load ", path)
		quit(1)
		return
	var src: Node = packed.instantiate()
	var ap0 := src.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = null
	if ap0 != null and ap0.get_animation_list().size() > 0:
		anim = ap0.get_animation(ap0.get_animation_list()[0])
	src.queue_free()
	if anim == null:
		print("BONES no animation")
		quit(1)
		return

	var model: Node3D = load("res://assets/characters/player_mixamo/Player_TPose.fbx").instantiate()
	model.scale = Vector3.ONE * 1.7568
	model.rotation.y = PI
	var ap := AnimationPlayer.new()
	ap.root_node = NodePath("..")
	model.add_child(ap)
	for child in model.get_children():
		if child != ap and (child is AnimationPlayer or child is AnimationTree):
			model.remove_child(child)
			child.queue_free()
	if not ap.has_animation_library(&""):
		ap.add_animation_library(&"", AnimationLibrary.new())
	ap.get_animation_library(&"").add_animation(&"clip", anim.duplicate())
	ap.play(&"clip")
	root.add_child(model)
	await process_frame
	await process_frame
	var skel := _find_skeleton(model)
	print("BONES file=", path.get_file(), " len=%.3f" % anim.length, " bones=", skel.get_bone_count() if skel else -1)
	if skel == null:
		quit(1)
		return
	var idx := {}
	for b in arms + legs + ["mixamorig_Hips", "mixamorig_LeftFoot", "mixamorig_RightFoot", "mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]:
		idx[b] = skel.find_bone(b)
	var samples := 9
	var first := {}
	var last := {}
	for i in range(samples):
		var t: float = anim.length * float(i) / float(samples - 1)
		ap.seek(t, true)
		await process_frame
		await process_frame
		var parts := []
		for b in arms:
			if idx.has(b) and idx[b] >= 0:
				var q: Quaternion = skel.get_bone_pose(idx[b]).basis.get_rotation_quaternion()
				parts.append("%s=%.0f" % [b.get_slice("_", 1), rad_to_deg(q.angle_to(Quaternion.IDENTITY))])
		var hx: float = skel.get_bone_global_pose(idx["mixamorig_Hips"]).origin.x if idx["mixamorig_Hips"] >= 0 else 0.0
		var lx: float = skel.get_bone_global_pose(idx["mixamorig_LeftFoot"]).origin.x if idx["mixamorig_LeftFoot"] >= 0 else 0.0
		var rx: float = skel.get_bone_global_pose(idx["mixamorig_RightFoot"]).origin.x if idx["mixamorig_RightFoot"] >= 0 else 0.0
		var lz: float = skel.get_bone_global_pose(idx["mixamorig_LeftFoot"]).origin.z if idx["mixamorig_LeftFoot"] >= 0 else 0.0
		var rz: float = skel.get_bone_global_pose(idx["mixamorig_RightFoot"]).origin.z if idx["mixamorig_RightFoot"] >= 0 else 0.0
		print("   t=%5.2f hipsX=%6.3f footL(x=%6.3f z=%6.3f) footR(x=%6.3f z=%6.3f) %s" % [t, hx, lx, lz, rx, rz, " ".join(parts)])
	quit()

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var f := _find_skeleton(c)
		if f != null:
			return f
	return null

func _process(_delta: float) -> bool:
	return false