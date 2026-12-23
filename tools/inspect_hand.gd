extends SceneTree

# Report the Balarrals TPose skeleton: left/right hand bone world poses at the
# boss root scale (100) and the mesh AABB. Used to place the chair prop.
# Usage: godot --headless --path . --script res://tools/inspect_hand.gd

const MODEL := "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx"
const ROOT_SCALE := 100.0

func _initialize() -> void:
	var packed := load(MODEL)
	if packed == null:
		print("LOAD_FAILED")
		quit(1)
		return
	var root: Node3D = packed.instantiate()
	var skels := root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		print("NO_SKELETON")
		root.free()
		quit(1)
		return
	var sk := skels[0] as Skeleton3D
	print("bones=", sk.get_bone_count())
	for i in range(sk.get_bone_count()):
		var n := String(sk.get_bone_name(i))
		if n.contains("LeftHand") or n.contains("RightHand") or n.contains("Head") or n.contains("Hips"):
			print(" bone=", i, " ", n)
	# Root transform as the boss applies it: scale 100, yaw PI, at origin.
	var root_xform := Transform3D(Basis().scaled(Vector3.ONE * ROOT_SCALE).rotated(Vector3.UP, PI), Vector3.ZERO)
	var skel_xform := sk.global_transform
	for target in ["mixamorig_LeftHand", "mixamorig_RightHand", "mixamorig_Hips", "mixamorig_Neck"]:
		var idx := sk.find_bone(target)
		if idx < 0:
			print("MISSING ", target)
			continue
		var pose := sk.get_bone_global_pose(idx)
		var world := root_xform * skel_xform * pose
		print("WORLD ", target, " pos=", origin_of(world), " basis_y=", world.basis.y.normalized())
	# Mesh AABB at root scale.
	var lo := Vector3.INF
	var hi := Vector3(-INF, -INF, -INF)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var box := m.mesh.get_aabb()
		for corner in [box.position, box.position + Vector3(box.size.x, 0, 0), box.position + Vector3(0, box.size.y, 0), box.position + Vector3(0, 0, box.size.z), box.position + Vector3(box.size.x, box.size.y, 0), box.position + Vector3(box.size.x, 0, box.size.z), box.position + Vector3(0, box.size.y, box.size.z), box.position + box.size]:
			var p: Vector3 = root_xform * m.global_transform * corner
			lo = lo.min(p)
			hi = hi.max(p)
	print("MESH_AABB min=", lo, " max=", hi, " size=", hi - lo)
	root.free()
	quit()

func origin_of(t: Transform3D) -> Vector3:
	return t.origin