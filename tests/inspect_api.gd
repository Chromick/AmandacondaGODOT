extends Node

func _ready() -> void:
	var a := Animation.new()
	for m in a.get_method_list():
		if String(m.name) == "add_track":
			print("add_track args=", m.args)
	var p: Node = load("res://assets/models/Player_hoodie_old.glb").instantiate()
	print("root=", p.name)
	for c in p.get_children():
		print("child=", c.name, " class=", c.get_class())
	var sk := p.find_child("Skeleton3D", true, false)
	print("skeleton=", sk, " path=", sk.get_path() if sk else "null")
	if sk:
		print("bones=", sk.get_bone_count())
	get_tree().quit()
