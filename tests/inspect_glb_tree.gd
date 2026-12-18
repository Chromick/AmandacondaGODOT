extends Node

func _ready() -> void:
	await get_tree().process_frame
	for path in ["res://assets/models/Player_hoodie_old.glb", "res://assets/models/Chatana.glb"]:
		print("==== GLB ", path)
		var packed: PackedScene = load(path)
		if packed == null:
			print("LOAD_FAILED")
			continue
		var root: Node = packed.instantiate()
		print("ROOT name=", root.name, " class=", root.get_class(), " children=", root.get_children().map(func(n: Node) -> String: return String(n.name)))
		_walk(root, String(root.name))
		root.queue_free()
	get_tree().quit()

func _walk(n: Node, path: String) -> void:
	var flags := ""
	if n is Skeleton3D:
		flags += " SKELETON bones=" + str(n.get_bone_count())
	if n is MeshInstance3D:
		flags += " MESH skin=" + str(n.get("skin"))
	print("NODE ", path, " | name=", n.name, " | class=", n.get_class(), " | parent=", (n.get_parent().name if n.get_parent() != null else "null"), flags)
	for c in n.get_children():
		_walk(c, path + "/" + String(c.name))
