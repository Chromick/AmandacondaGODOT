extends SceneTree
func _initialize() -> void:
	for f in ["res://assets/models/PalmeiraVaso_raw.glb", "res://assets/models/Guarita_raw.glb"]:
		var packed: PackedScene = load(f)
		var root: Node = packed.instantiate()
		print("FILE ", f, " root scale=", root.scale, " pos=", root.position, " rot=", root.rotation)
		var mi := _find(root)
		if mi != null:
			print("  mesh local aabb=", mi.mesh.get_aabb(), " mesh xf scale=", mi.global_transform.basis.get_scale())
		root.queue_free()
	quit()
func _find(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n as MeshInstance3D
	for c in n.get_children():
		var m := _find(c)
		if m != null: return m
	return null
