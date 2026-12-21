extends SceneTree

# Print the GLB root tree (depth 3) so the animation track paths can be matched.
# Usage: godot --headless --script res://tools/inspect_glb_tree.gd -- res://assets/models/Balarrals.glb

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://assets/models/Balarrals.glb"
	for a in args:
		if not a.begins_with("--"):
			path = a
	var packed := load(path)
	if packed == null:
		print("LOAD_FAILED ", path)
		quit()
		return
	var root: Node = packed.instantiate()
	_print(root, 0)
	root.free()
	quit()

func _print(n: Node, depth: int) -> void:
	if depth > 3:
		return
	print("  ".repeat(depth), n.get_class(), " ", n.name, " path=", n.get_path())
	if n is Skeleton3D:
		var sk := n as Skeleton3D
		print("  ".repeat(depth + 1), "bones=", sk.get_bone_count(), " first=", sk.get_bone_name(0))
	for c in n.get_children():
		_print(c, depth + 1)