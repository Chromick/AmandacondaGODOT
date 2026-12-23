extends SceneTree

# Inspect a prop FBX/GLB: node tree, meshes, surfaces, world AABB (meters).
# Usage: godot --headless --path . --script res://tools/inspect_props.gd -- res://assets/models/Balarrals_Cadeira.fbx

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://assets/models/Balarrals_Cadeira.fbx"
	for a in args:
		if not a.begins_with("--"):
			path = a
	var packed := load(path)
	if packed == null:
		print("LOAD_FAILED ", path)
		quit(1)
		return
	var root: Node = packed.instantiate()
	print("ROOT=", root.get_class(), " name=", root.name, " scale=", root.scale, " pos=", root.position)
	_print_tree(root, 0)
	_aabb(root)
	root.free()
	quit()

func _print_tree(n: Node, depth: int) -> void:
	var extra := ""
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var surf := 0
		if mi.mesh != null:
			surf = mi.mesh.get_surface_count()
		extra = " mesh=%s tris=%d surf=%d" % [mi.mesh != null, _tris(mi.mesh), surf]
	if n is Skeleton3D:
		extra = " bones=%d" % (n as Skeleton3D).get_bone_count()
	print("  ".repeat(depth), n.get_class(), " ", n.name, " pos=", n.position, " scale=", n.scale, extra)
	if depth < 6:
		for c in n.get_children():
			_print_tree(c, depth + 1)

func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(s)
		var idx: Array = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			total += idx.size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] != null:
			total += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return total

func _aabb(root: Node) -> void:
	var lo := Vector3.INF
	var hi := Vector3(-INF, -INF, -INF)
	var count := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		count += 1
		var xform := m.global_transform
		var box := m.mesh.get_aabb()
		for corner in [box.position, box.position + Vector3(box.size.x, 0, 0), box.position + Vector3(0, box.size.y, 0), box.position + Vector3(0, 0, box.size.z), box.position + Vector3(box.size.x, box.size.y, 0), box.position + Vector3(box.size.x, 0, box.size.z), box.position + Vector3(0, box.size.y, box.size.z), box.position + box.size]:
			var p: Vector3 = xform * corner
			lo = lo.min(p)
			hi = hi.max(p)
	print("MESHES=", count)
	if count > 0:
		print("WORLD_AABB min=", lo, " max=", hi, " size=", hi - lo, " height=", hi.y - lo.y)