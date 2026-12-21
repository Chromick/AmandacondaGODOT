extends SceneTree

# Inspects the keyboard GLB: dimensions, meshes, materials and textures.

const FILE := "res://assets/models/Keyboard_Gamer_RGB.glb"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	if packed == null:
		print("LOAD FAILED")
		quit()
		return
	var root: Node = packed.instantiate()
	_print_node(root, 0)
	_quick_meshes(root)
	root.queue_free()
	quit()

func _print_node(node: Node, depth: int) -> void:
	var pad := ""
	for i in range(depth):
		pad += "  "
	var extra := ""
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		extra = " mesh=%s tris=%d" % [mi.mesh.get_class() if mi.mesh != null else "none", _tris(mi)]
		if mi.mesh != null:
			extra += " aabb=" + str(mi.mesh.get_aabb())
	print(pad + node.name + " [" + node.get_class() + "]" + extra)
	for c in node.get_children():
		_print_node(c, depth + 1)

func _tris(mi: MeshInstance3D) -> int:
	var total := 0
	if mi.mesh == null:
		return 0
	for s in mi.mesh.get_surface_count():
		var arrays: Array = mi.mesh.surface_get_arrays(s)
		var idx = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			total += idx.size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] != null:
			total += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return total


func _find_meshes(node: Node) -> Array:
	var out: Array = []
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		out.append_array(_find_meshes(c))
	return out

func _quick_meshes(root: Node) -> void:
	for mi in _find_meshes(root):
		print("MESH ", mi.name, " aabb=", mi.mesh.get_aabb(), " surfaces=", mi.mesh.get_surface_count())
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(s)
			print("  SURF ", s, " mat=", mat)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				print("    albedo=", bm.albedo_color, " tex=", bm.albedo_texture, " emission=", bm.emission, " emit_on=", bm.emission_enabled, " transp=", bm.transparency)
				if bm.albedo_texture != null:
					print("    tex_size=", bm.albedo_texture.get_size())