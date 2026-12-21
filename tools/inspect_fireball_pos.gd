extends SceneTree

# Samples the Fireball skeleton to find the frame with the right hand farthest
# forward relative to the hips (the projectile spawn frame).

const FILE := "res://assets/characters/player_mixamo/Player_Fireball.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	var root: Node = packed.instantiate()
	root.name = "FireballProbe"
	get_root().add_child(root)
	await process_frame
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null:
		print("NO ANIMPLAYER")
		quit()
		return
	var anim_name: StringName = ap.get_animation_list()[0]
	ap.play(anim_name)
	await process_frame
	var skel := _find_skel(root)
	print("SKEL=", skel, " bones=", skel.get_bone_count() if skel else -1)
	var hand := skel.find_bone("mixamorig_RightHand")
	var hip := skel.find_bone("mixamorig_Hips")
	var best_t := 0.0
	var best_score := -1e9
	var rows: Array[String] = []
	for i in range(0, 68):
		var t := i * 0.05
		ap.seek(t, true)
		await process_frame
		var hp: Vector3 = skel.get_bone_global_pose(hand).origin
		var hip_pos: Vector3 = skel.get_bone_global_pose(hip).origin
		var d := hp - hip_pos
		var horiz := Vector2(d.x, d.z).length()
		rows.append("t=%.2f hand=(%.2f,%.2f,%.2f) hips=(%.2f,%.2f,%.2f) horiz=%.2f" % [t, hp.x, hp.y, hp.z, hip_pos.x, hip_pos.y, hip_pos.z, horiz])
		if horiz > best_score:
			best_score = horiz
			best_t = t
	print("BEST horiz=", snappedf(best_score, 0.01), " at t=", snappedf(best_t, 0.01))
	for r in rows:
		print(r)
	root.queue_free()
	quit()

func _find_skel(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null