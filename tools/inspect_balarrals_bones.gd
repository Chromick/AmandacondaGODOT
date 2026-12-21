extends SceneTree

# Focused inspection: full bone lists + world bounds of the boss models and the
# uploaded FBX, to pick the model that matches the clip rig (33/52/65 bones).
# Usage: godot --headless --script res://tools/inspect_balarrals_bones.gd

const PATHS := [
	"res://assets/models/Balarrals.glb",
	"res://assets/characters/balarrals_kit/Balarrals_TPose.fbx",
	"res://assets/characters/balarrals_kit/Balarrals_mixamo_upload.fbx",
]

func _initialize() -> void:
	for path in PATHS:
		if not ResourceLoader.exists(path):
			print("MISSING ", path)
			continue
		var packed := load(path)
		var root: Node = packed.instantiate()
		print("=== ", path)
		var skels := root.find_children("*", "Skeleton3D", true, false)
		for s in skels:
			var sk := s as Skeleton3D
			print(" bones=", sk.get_bone_count())
			var names: Array[String] = []
			for i in range(sk.get_bone_count()):
				names.append(String(sk.get_bone_name(i)))
			print(" ", " ".join(names))
		var meshes := root.find_children("*", "MeshInstance3D", true, false)
		for m in meshes:
			var mi := m as MeshInstance3D
			print(" mesh=", mi.name, " tris=", _tris(mi.mesh), " skin=", mi.get("skin") != null)
			if mi.mesh != null:
				print(" local_aabb=", mi.mesh.get_aabb())
			# world bounds after root transform
			var xf := mi.global_transform
			var corners := PackedVector3Array()
			if mi.mesh != null:
				var bb := mi.mesh.get_aabb()
				for x in [bb.position.x, bb.end.x]:
					for y in [bb.position.y, bb.end.y]:
						for z in [bb.position.z, bb.end.z]:
							corners.append(xf * Vector3(x, y, z))
				if corners.size() > 0:
					var mn := corners[0]
					var mx := corners[0]
					for p in corners:
						mn = mn.min(p)
						mx = mx.max(p)
					print(" world_min=", mn, " world_max=", mx, " height=", mx.y - mn.y)
		root.free()
	quit()

func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var idx: Array = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			total += idx.size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] != null:
			total += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return total