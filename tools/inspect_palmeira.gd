extends SceneTree
func _initialize() -> void:
	var packed: PackedScene = load("res://assets/models/PalmeiraVaso_raw.glb")
	var root: Node = packed.instantiate()
	_print(root, 0)
	root.queue_free()
	quit()
func _print(n: Node, d: int) -> void:
	var pad := ""
	for i in range(d): pad += "  "
	var extra := ""
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		extra = " aabb=" + str((n as MeshInstance3D).mesh.get_aabb())
	print(pad + n.name + " [" + n.get_class() + "]" + extra)
	for c in n.get_children(): _print(c, d + 1)
