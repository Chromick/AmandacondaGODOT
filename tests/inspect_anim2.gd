extends Node

func _ready() -> void:
	for model_name in ["Player_hoodie_old", "Chatana"]:
		print("=== TARGET ", model_name)
		var packed := load("res://assets/models/%s.glb" % model_name)
		if packed == null:
			print("LOAD_FAILED")
			continue
		var scene: Node = packed.instantiate()
		var skels := scene.find_children("*", "Skeleton3D", true, false)
		print("  skeletons=", skels.size())
		for skel in skels:
			var s := skel as Skeleton3D
			if s == null:
				continue
			print("  Skeleton3D=", skel.name, " bones=", s.get_bone_count(), " global_transform=", s.global_transform)
			for i in range(s.get_bone_count()):
				print("    bone ", i, "=", s.get_bone_name(i))
		scene.queue_free()

	print("=== FBX idle tracks")
	var packed := load("res://assets/animations/idle.fbx")
	var scene: Node = packed.instantiate()
	var aps := scene.find_children("*", "AnimationPlayer", true, false)
	for ap in aps:
		var player := ap as AnimationPlayer
		if player == null:
			continue
		print("  AnimationPlayer=", ap.name, " root_node=", player.root_node)
		for anim_name in player.get_animation_list():
			var anim := player.get_animation(anim_name)
			if anim == null:
				continue
			print("  anim=", anim_name, " length=", anim.length, " tracks=", anim.get_track_count())
			for i in range(anim.get_track_count()):
				print("    track=", i, " type=", anim.track_get_type(i), " path=", anim.track_get_path(i))
	var skels := scene.find_children("*", "Skeleton3D", true, false)
	for skel in skels:
		var s := skel as Skeleton3D
		if s == null:
			continue
		print("  SOURCE Skeleton3D=", skel.name, " bones=", s.get_bone_count(), " transform=", s.transform, " global=", s.global_transform)
	scene.queue_free()

	print("=== ANIMATION TREE bone_map prop")
	var tree := AnimationTree.new()
	for p in tree.get_property_list():
		var pn := String(p.name)
		if pn.to_lower().contains("bone") or pn.to_lower().contains("map") or pn == "root_node" or pn == "anim_player":
			print("  prop=", pn, " type=", p.type, " hint=", p.hint, " value=", tree.get(pn))
	tree.queue_free()
	get_tree().quit()
