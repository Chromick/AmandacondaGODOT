extends SceneTree

# Audits the built campus for:
#  - collision shapes with no visible mesh anywhere near them (invisible walls),
#  - mesh props whose bottom floats above the floor in the entrance/patio.

func _initialize() -> void:
	var main: PackedScene = load("res://scenes/main.tscn")
	var root: Node = main.instantiate()
	get_root().add_child(root)
	await process_frame
	await create_timer(2.0).timeout
	var campus := root.get_node_or_null("CampusWorld")
	if campus == null:
		print("NO CAMPUS")
		quit(1)
		return
	var meshes: Array[MeshInstance3D] = []
	for n in campus.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			meshes.append(mi)
	print("AUDIT colliders without a nearby visible mesh (entrance/patio volume):")
	var invis := 0
	for b in campus.find_children("*", "StaticBody3D", true, false):
		if _body_invisible(b, meshes):
			print("  INVIS ", b.get_path(), " pos=", b.global_position, " shapes=", _shape_desc(b))
			invis += 1
	print("AUDIT invisible bodies=", invis)
	print("AUDIT floating props in entrance+patio (x -15..15, z -40..15):")
	var floats := 0
	for mi in meshes:
		var aabb := _world_aabb(mi)
		if aabb.size.y <= 0.01:
			continue
		if aabb.position.x < -15.0 or aabb.position.x > 15.0 or aabb.position.z < -40.0 or aabb.position.z > 15.0:
			continue
		if aabb.size.y > 4.0:
			continue
		if aabb.size.y < 0.12 and aabb.size.x > 3.0 and aabb.size.z > 3.0:
			continue
		var floor := _floor_at(aabb)
		if aabb.position.y > floor + 0.08:
			print("  FLOAT ", mi.get_path(), " bottom=", snappedf(aabb.position.y, 0.001),
				" floor=", snappedf(floor, 0.001), " size=", aabb.size, " top=", snappedf(aabb.end.y, 0.001))
			floats += 1
	print("AUDIT floating props=", floats)
	root.queue_free()
	quit()

func _shape_desc(b: Node) -> String:
	var parts: Array[String] = []
	for c in b.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if cs.shape == null:
			continue
		var box := cs.shape as BoxShape3D
		if box != null:
			parts.append("box(%.2f,%.2f,%.2f)" % [box.size.x, box.size.y, box.size.z])
		else:
			var cyl := cs.shape as CylinderShape3D
			if cyl != null:
				parts.append("cyl(r%.2f h%.2f)" % [cyl.radius, cyl.height])
			else:
				parts.append(cs.shape.get_class())
	return ",".join(parts)

func _body_invisible(b: Node, meshes: Array[MeshInstance3D]) -> bool:
	var any_shape := false
	var shape_aabb := AABB()
	var first := true
	for c in b.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if cs.shape == null:
			continue
		any_shape = true
		var a := _shape_aabb(cs)
		if first:
			shape_aabb = a
			first = false
		else:
			shape_aabb = shape_aabb.merge(a)
	if not any_shape:
		return false
	# A body is supported if any visible mesh in the whole campus overlaps its
	# shape volume (the usual box/cylinder pairing lives as siblings).
	for mi in meshes:
		if _world_aabb(mi).intersects(shape_aabb):
			return false
	return true

func _shape_aabb(cs: CollisionShape3D) -> AABB:
	var xf: Transform3D = cs.global_transform
	var box := cs.shape as BoxShape3D
	if box != null:
		var corners := PackedVector3Array([
			xf * Vector3(-box.size.x * 0.5, -box.size.y * 0.5, -box.size.z * 0.5),
			xf * Vector3(box.size.x * 0.5, -box.size.y * 0.5, -box.size.z * 0.5),
			xf * Vector3(-box.size.x * 0.5, box.size.y * 0.5, -box.size.z * 0.5),
			xf * Vector3(box.size.x * 0.5, box.size.y * 0.5, -box.size.z * 0.5),
			xf * Vector3(-box.size.x * 0.5, -box.size.y * 0.5, box.size.z * 0.5),
			xf * Vector3(box.size.x * 0.5, -box.size.y * 0.5, box.size.z * 0.5),
			xf * Vector3(-box.size.x * 0.5, box.size.y * 0.5, box.size.z * 0.5),
			xf * Vector3(box.size.x * 0.5, box.size.y * 0.5, box.size.z * 0.5),
		])
		var aabb := AABB(corners[0], Vector3.ZERO)
		for i in range(1, corners.size()):
			aabb = aabb.expand(corners[i])
		return aabb
	var cyl := cs.shape as CylinderShape3D
	if cyl != null:
		var h := cyl.height
		var r := cyl.radius
		var base := xf * Vector3(0, -h * 0.5, 0)
		var top := xf * Vector3(0, h * 0.5, 0)
		return AABB(base, Vector3(r * 2.0, h, r * 2.0)).merge(AABB(top, Vector3.ZERO))
	return AABB()

func _floor_at(aabb: AABB) -> float:
	return 0.0

func _world_aabb(mi: MeshInstance3D) -> AABB:
	var src := mi.mesh.get_aabb()
	var xf := mi.global_transform
	var pts := PackedVector3Array([
		src.position, Vector3(src.end.x, src.position.y, src.position.z),
		Vector3(src.position.x, src.end.y, src.position.z), Vector3(src.end.x, src.end.y, src.position.z),
		Vector3(src.position.x, src.position.y, src.end.z), Vector3(src.end.x, src.position.y, src.end.z),
		Vector3(src.position.x, src.end.y, src.end.z), Vector3(src.end.x, src.end.y, src.end.z),
	])
	var aabb := AABB(xf * pts[0], Vector3.ZERO)
	for i in range(1, pts.size()):
		aabb = aabb.expand(xf * pts[i])
	return aabb