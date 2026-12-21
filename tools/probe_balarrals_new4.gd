extends SceneTree

# Temporary probe 4: skeleton bone extents in world space vs mesh bounds.
# Usage: godot --headless --path . --script res://tools/probe_balarrals_new4.gd

const MODEL := "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx"


func _initialize() -> void:
	var packed := load(MODEL)
	if packed == null:
		print("P4 LOAD_FAILED")
		quit(1)
		return
	var model: Node = packed.instantiate()
	root.add_child(model)
	model.position = Vector3.ZERO
	await process_frame
	await process_frame
	var skel := _find_skel(model)
	if skel == null:
		print("P4 NO SKELETON")
		model.free()
		quit(1)
		return
	print("P4 skeleton bones=", skel.get_bone_count())
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for i in range(skel.get_bone_count()):
		var p: Vector3 = skel.get_bone_global_pose(i).origin
		mn = mn.min(p)
		mx = mx.max(p)
	print("P4 bone world min=", mn, " max=", mx, " height=", mx.y - mn.y)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		print("P4 mesh=", mi.name, " xf=", mi.global_transform, " skin=", mi.get("skin") != null)
		var a := mi.global_transform * mi.get_aabb()
		print("P4 mesh world min=", a.position, " max=", a.end, " height=", a.size.y)
	model.free()
	quit()


func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null