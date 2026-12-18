extends Node

func _ready() -> void:
	var p: Node = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await get_tree().process_frame
	var mr: Node3D = p.get_node("Model/Visual/Player_hoodie_old")
	print("MR=", mr, " path=", mr.get_path(), " children=", mr.get_children().map(func(n: Node) -> String: return String(n.name)))
	print("VIS=", p.get_node("Model/Visual").get_children().map(func(n: Node) -> String: return String(n.name)))
	print("MR PARENT=", mr.get_parent(), " parent_children=", mr.get_parent().get_children().map(func(n: Node) -> String: return String(n.name)))
	get_tree().quit()
