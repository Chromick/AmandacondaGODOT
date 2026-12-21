extends SceneTree

# Temporary probe 2: full node tree + real mesh vertex bounds + skin/anim info.
# Usage: godot --headless --path . --script res://tools/probe_balarrals_new2.gd

const MODEL := "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx"


func _initialize() -> void:
	var packed := load(MODEL)
	if packed == null:
		print("P2 LOAD_FAILED")
		quit(1)
		return
	var root: Node = packed.instantiate()
	_dump(root, 0)
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		var a := ap as AnimationPlayer
		for name in a.get_animation_list():
			var anim := a.get_animation(name)
			print("P2 anim=", name, " len=", anim.length, " tracks=", anim.get_track_count())
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		print("P2 mesh=", mi.name, " surfaces=", mi.mesh.get_surface_count())
		for s in range(mi.mesh.get_surface_count()):
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[0] if arr.size() > 0 else PackedVector3Array()
			if verts.size() > 0:
				var mn := Vector3(INF, INF, INF)
				var mx := Vector3(-INF, -INF, -INF)
				for v in verts:
					mn = mn.min(v)
					mx = mx.max(v)
				print("P2  surf=", s, " verts=", verts.size(), " min=", mn, " max=", mx)
			else:
				print("P2  surf=", s, " arrays=", arr.size())
		var skin: Skin = mi.get("skin")
		print("P2  skin=", skin != null, " joints=", (skin.get_joints().size() if skin != null else -1))
	var skels := root.find_children("*", "Skeleton3D", true, false)
	for s in skels:
		var sk := s as Skeleton3D
		print("P2 skeleton=", sk.name, " bones=", sk.get_bone_count())
		for i in range(mini(3, sk.get_bone_count())):
			print("P2   bone=", sk.get_bone_name(i), " pose=", sk.get_bone_pose_rotation(i))
	root.free()
	quit()


func _dump(n: Node, depth: int) -> void:
	var pad := ""
	for i in range(depth):
		pad += "  "
	print("P2 ", pad, n.name, " (", n.get_class(), ") pos=", n.position if n is Node3D else "-")
	for c in n.get_children():
		_dump(c, depth + 1)