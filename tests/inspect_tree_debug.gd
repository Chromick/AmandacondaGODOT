extends Node

func _ready() -> void:
	await get_tree().process_frame
	var p: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await get_tree().create_timer(0.5).timeout
	_dump("PLAYER", p)
	var ap: Node = p.get_node_or_null("Model/Visual/PlayerModel/AnimationPlayer")
	var at: Node = p.get_node_or_null("Model/Visual/PlayerModel/AnimationTree")
	if ap != null and at != null:
		print("SIGNALS AP=", ap.get_signal_list().map(func(s: Dictionary) -> String: return String(s.get("name", ""))))
		print("SIGNALS AT=", at.get_signal_list().map(func(s: Dictionary) -> String: return String(s.get("name", ""))))
		print("SIGNALS AP_ARGS=", ap.get_signal_list().filter(func(s: Dictionary) -> bool: return String(s.get("name", "")) == "animation_finished").map(func(s: Dictionary) -> String: return str(s.get("args", []))))
		print("SIGNALS AT_ARGS=", at.get_signal_list().filter(func(s: Dictionary) -> bool: return String(s.get("name", "")) == "animation_finished").map(func(s: Dictionary) -> String: return str(s.get("args", []))))
		var pb = at.get("parameters/playback")
		print("SIGNALS PB=", pb.get_signal_list().map(func(s: Dictionary) -> String: return String(s.get("name", ""))))
	var e: Node = load("res://scenes/enemies/test_target.tscn").instantiate()
	add_child(e)
	await get_tree().create_timer(0.5).timeout
	_dump("TEST_TARGET", e)
	get_tree().quit()

func _dump(label: String, root: Node) -> void:
	print("==== ", label, " root=", root.get_path(), " class=", root.get_class())
	_walk(root, String(root.name))

func _walk(n: Node, path: String) -> void:
	var flags := ""
	if n is Skeleton3D:
		flags += " SKELETON"
	if n is MeshInstance3D:
		flags += " MESH"
		if n.get_surface_override_material_count() >= 0 and n.mesh != null:
			pass
	if n is AnimationPlayer:
		flags += " ANIM_PLAYER"
	if n is AnimationTree:
		flags += " ANIM_TREE"
	print("NODE ", path, " | name=", n.name, " | class=", n.get_class(), " | parent=", (n.get_parent().name if n.get_parent() != null else "null"), flags)
	for c in n.get_children():
		_walk(c, path + "/" + String(c.name))
