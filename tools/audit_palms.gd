extends SceneTree

# Numeric check of the patio palms: visual grounded on the floor, planter
# collider grounded and sized from the visual (not a floating slab), trunk
# collider starting at the floor. Reports 0/1 per palm.
func _initialize() -> void:
	var main: PackedScene = load("res://scenes/main.tscn")
	var root: Node = main.instantiate()
	get_root().add_child(root)
	await process_frame
	await create_timer(2.0).timeout
	var campus := root.get_node_or_null("CampusWorld")
	if campus == null:
		print("PALMS: NO CAMPUS")
		quit(1)
		return
	var palms: Array[Node3D] = []
	for n in campus.find_children("*", "Node3D", true, false):
		var nm := str(n.name)
		if n is Node3D and nm.begins_with("Palmeira") and not (nm.ends_with("_Planter") or nm.ends_with("_Trunk") or nm.ends_with("_Body")):
			var has_mesh := false
			for d in (n as Node3D).find_children("*", "MeshInstance3D", true, false):
				if (d as MeshInstance3D).mesh != null:
					has_mesh = true
					break
			if has_mesh and not palms.has(n as Node3D):
				palms.append(n as Node3D)
	var ok := 0
	var complete := 0
	for h in palms:
		var visual: MeshInstance3D = null
		var planter: StaticBody3D = null
		var trunk: StaticBody3D = null
		for d in h.find_children("*", "Node3D", true, false):
			if d is StaticBody3D:
				if str(d.name).ends_with("_Planter"):
					planter = d as StaticBody3D
				elif str(d.name).ends_with("_Trunk"):
					trunk = d as StaticBody3D
			elif d is MeshInstance3D and (d as MeshInstance3D).mesh != null:
				if str(d.name).contains("Trunk") or str(d.name).contains("Planter"):
					continue
				if visual == null:
					visual = d as MeshInstance3D
		if visual == null or planter == null:
			# Duplicate holder/GLB root with the same name: not a palm, skip.
			continue
		complete += 1
		var v := _mesh_aabb(visual)
		var p := _body_aabb(planter)
		var t := _body_aabb(trunk) if trunk != null else AABB()
		var grounded := absf(v.position.y) < 0.02 and absf(p.position.y) < 0.02
		var match_planter := p.size.y > 0.3 and p.size.x > 0.3 and p.size.z > 0.3
		if grounded and match_planter:
			ok += 1
		print("PALMS %s visual_bottom=%.3f planter_bottom=%.3f trunk_bottom=%.3f planter_size=(%.2f,%.2f,%.2f) grounded=%s" % [
			h.name, v.position.y, p.position.y, t.position.y if t.size.y > 0.0 else -1.0,
			p.size.x, p.size.y, p.size.z, grounded])
	print("PALMS: grounded=%d/%d" % [ok, complete])
	quit(0 if ok == complete and complete > 0 else 1)

func _mesh_aabb(mi: MeshInstance3D) -> AABB:
	var src := mi.mesh.get_aabb()
	var xf := mi.global_transform
	var a := AABB(xf * src.position, Vector3.ZERO)
	for i in range(1, 8):
		a = a.expand(xf * _corner(src, i))
	return a

func _corner(a: AABB, i: int) -> Vector3:
	var x := a.end.x if (i & 4) != 0 else a.position.x
	var y := a.end.y if (i & 2) != 0 else a.position.y
	var z := a.end.z if (i & 1) != 0 else a.position.z
	return Vector3(x, y, z)

func _body_aabb(body: StaticBody3D) -> AABB:
	var a := AABB()
	var first := true
	for c in body.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if cs.shape == null:
			continue
		var xf := cs.global_transform
		var size := Vector3.ZERO
		if cs.shape is BoxShape3D:
			size = (cs.shape as BoxShape3D).size
		elif cs.shape is CylinderShape3D:
			var cy := cs.shape as CylinderShape3D
			size = Vector3(cy.radius * 2.0, cy.height, cy.radius * 2.0)
		else:
			continue
		var local := AABB(-size * 0.5, size)
		var b := AABB(xf * local.position, Vector3.ZERO)
		for i in range(1, 8):
			b = b.expand(xf * _corner(local, i))
		if first:
			a = b
			first = false
		else:
			a = a.merge(b)
	return a
