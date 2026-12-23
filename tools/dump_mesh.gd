extends SceneTree

# Dump the first mesh of a prop to a text file for offline silhouette checks.
# Usage: godot --headless --path . --script res://tools/dump_mesh.gd -- res://assets/models/Balarrals_Cadeira.fbx /c/.../mesh.txt

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://assets/models/Balarrals_Cadeira.fbx"
	var out_path := ""
	for a in args:
		if not a.begins_with("--"):
			if out_path == "" and a.ends_with(".txt"):
				out_path = a
			elif out_path == "":
				path = a
	if out_path == "":
		out_path = OS.get_environment("USERPROFILE") + "/AppData/Local/hermes/cache/scratch/mesh.txt"
	var packed := load(path)
	if packed == null:
		print("LOAD_FAILED ", path)
		quit(1)
		return
	var root: Node = packed.instantiate()
	var mi := root.find_child("*", true, false) as MeshInstance3D
	while mi == null:
		mi = root.find_child("*", true, false) as MeshInstance3D
		if mi == null:
			break
	var mesh := mi.mesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_line("verts=%d idx=%d" % [verts.size(), idx.size()])
	for v in verts:
		f.store_line("V %.6f %.6f %.6f" % [v.x, v.y, v.z])
	for i in range(idx.size()):
		f.store_line("I %d" % idx[i])
	f.close()
	print("DUMP ", out_path, " verts=", verts.size(), " idx=", idx.size())
	root.free()
	quit()