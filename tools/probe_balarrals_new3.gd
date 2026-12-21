extends SceneTree

# Temporary probe 3: skeleton bone extents vs mesh bounds, to get the real scale.
# Usage: godot --headless --path . --script res://tools/probe_balarrals_new3.gd

const MODEL := "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx"


func _initialize() -> void:
	var packed := load(MODEL)
	if packed == null:
		print("P3 LOAD_FAILED")
		quit(1)
		return
	var root: Node = packed.instantiate()
	var skel := _find_skel(root)
	if skel == null:
		print("P3 NO SKELETON")
		root.free()
		quit(1)
		return
	print("P3 skeleton=", skel.name, " bones=", skel.get_bone_count(), " xf=", skel.global_transform)
	for i in range(skel.get_bone_count()):
		var n := String(skel.get_bone_name(i))
		if n in ["mixamorig_Hips", "mixamorig_Spine", "mixamorig_Head", "mixamorig_LeftFoot", "mixamorig_RightFoot", "mixamorig_LeftHand", "mixamorig_RightHand"]:
			print("P3  bone=", n, " rest_pos=", skel.get_bone_rest_position(i), " pose_pos=", skel.get_bone_pose_position(i))
	# skeleton rest bbox via bones
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for i in range(skel.get_bone_count()):
		var p: Vector3 = skel.get_bone_rest_position(i)
		mn = mn.min(p)
		mx = mx.max(p)
	print("P3 skeleton rest min=", mn, " max=", mx, " height=", mx.y - mn.y)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		print("P3 mesh xf=", mi.global_transform, " skin=", mi.get("skin") != null)
	root.free()
	quit()


func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null