extends SceneTree

# Inspect GLB/Importer meshes: node tree, bounds, surfaces, materials, triangle count.
# Usage: godot --headless --script res://tools/inspect_glb.gd -- <path> [<path> ...]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for path in args:
		if path.begins_with("--"):
			continue
		var packed: PackedScene = load(path)
		if packed == null:
			print("FAIL load ", path)
			continue
		var root: Node = packed.instantiate()
		print("=== ", path, " root=", root.name, " class=", root.get_class())
		_print_node(root, 0)
		root.free()
	quit()

func _print_node(n: Node, depth: int) -> void:
	var pad := "  ".repeat(depth)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var mesh: Mesh = mi.mesh
		var tris := 0
		var mats: Array[String] = []
		if mesh != null:
			for s in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(s)
				var idx: Array = arrays[Mesh.ARRAY_INDEX]
				if idx != null and idx.size() > 0:
					tris += idx.size() / 3
				elif arrays[Mesh.ARRAY_VERTEX] != null:
					tris += arrays[Mesh.ARRAY_VERTEX].size() / 3
				var m := mesh.surface_get_material(s)
				if m != null:
					mats.append(m.resource_path if m.resource_path != "" else m.get_class())
			var bb: AABB
			if mi.mesh is ArrayMesh:
				bb = (mi.mesh as ArrayMesh).get_aabb()
			else:
				bb = mi.get_aabb()
			print(pad, "MESH ", mi.name, " tris=", tris, " aabb=", bb, " mats=", mats)
	else:
		print(pad, n.get_class(), " ", n.name, " visible=", n.visible)
	for c in n.get_children():
		_print_node(c, depth + 1)