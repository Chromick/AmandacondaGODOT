extends SceneTree

# Temporary probe: what the new boss FBX imports to (children, skeleton, mesh
# height/minY at scale 1, materials). Deleted after use.
# Usage: godot --headless --path . --script res://tools/probe_balarrals_new.gd

const MODEL := "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx"


func _initialize() -> void:
	var packed := load(MODEL)
	if packed == null:
		print("PROBE LOAD_FAILED ", MODEL)
		quit(1)
		return
	var root: Node = packed.instantiate()
	print("PROBE root=", root.name, " class=", root.get_class(), " children=", _kids(root))
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		var a := ap as AnimationPlayer
		print("PROBE AnimationPlayer=", a.name, " anims=", a.get_animation_list())
	for tree in root.find_children("*", "AnimationTree", true, false):
		print("PROBE AnimationTree=", (tree as Node).name)
	var skels := root.find_children("*", "Skeleton3D", true, false)
	print("PROBE skeleton_nodes=", skels.size())
	for s in skels:
		var sk := s as Skeleton3D
		print("PROBE bones=", sk.get_bone_count(), " first=", _names(sk, 6))
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	print("PROBE meshes=", meshes.size())
	var aabb := AABB()
	var first := true
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if first:
			aabb = a
			first = false
		else:
			aabb = aabb.merge(a)
		print("PROBE mesh=", mi.name, " tris=", _tris(mi.mesh), " skin=", mi.get("skin") != null, " aabb=", a)
	print("PROBE combined min=", aabb.position, " max=", aabb.end, " height=", aabb.size.y)
	root.free()
	quit()


func _kids(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c.name + ":" + c.get_class())
	return out


func _names(sk: Skeleton3D, n: int) -> Array:
	var out: Array = []
	for i in range(mini(n, sk.get_bone_count())):
		out.append(sk.get_bone_name(i))
	return out


func _tris(m: Mesh) -> int:
	var total := 0
	for s in range(m.get_surface_count()):
		total += m.surface_get_arrays(s).size() / 3
	return total