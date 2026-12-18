extends Node

func _props(node: Object, label: String) -> void:
	print("=== ", label, " class=", node.get_class())
	for p in node.get_property_list():
		var pn := String(p.name)
		var pl := pn.to_lower()
		if pl.contains("bone") or pl.contains("profile") or pl.contains("retarget") or pl.contains("map") or pl == "root_node" or pl == "anim_player":
			print("  prop=", pn, " type=", p.type, " hint=", p.hint, " value=", node.get(pn))

func _ready() -> void:
	var packed := load("res://assets/models/Player_hoodie_old.glb")
	var scene: Node = packed.instantiate()
	var skels := scene.find_children("*", "Skeleton3D", true, false)
	for skel in skels:
		var s := skel as Skeleton3D
		if s == null:
			continue
		_props(s, "TARGET Skeleton3D")
		print("  bones=", s.get_bone_count())
	scene.queue_free()

	var tree := AnimationTree.new()
	_props(tree, "ANIMATION TREE")

	var anim_node := AnimationNodeAnimation.new()
	_props(anim_node, "ANIMATION NODE ANIMATION")

	var fbx := load("res://assets/animations/idle.fbx")
	var fscene: Node = fbx.instantiate()
	var aps := fscene.find_children("*", "AnimationPlayer", true, false)
	for ap in aps:
		var player := ap as AnimationPlayer
		if player == null:
			continue
		_props(player, "SOURCE ANIMATION PLAYER")
		for anim_name in player.get_animation_list():
			var anim := player.get_animation(anim_name)
			if anim == null:
				continue
			print("  anim=", anim_name, " length=", anim.length, " tracks=", anim.get_track_count())
			for i in range(anim.get_track_count()):
				print("    track=", i, " type=", anim.track_get_type(i), " path=", anim.track_get_path(i))
	fscene.queue_free()
	get_tree().quit()
