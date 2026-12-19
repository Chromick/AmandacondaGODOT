extends Node

# Campus validation: scene load, player/target, route connectivity (A*), the
# closed lab door, an in-engine walk of the ground route, the stair climb and
# the upper route. Runs with: --headless -- --campus-test

var failures: Array[String] = []
var lines: Array[String] = []
var campus: Node
var player: Node
var enemy: Node


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--campus-test"):
		return
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	campus = get_tree().current_scene
	player = campus.get_node_or_null("Player")
	enemy = campus.get_node_or_null("Balarrals")
	_run()


func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		lines.append("PASS | " + label + " | " + detail)
		print("PASS | ", label, " | ", detail)
	else:
		failures.append(label)
		lines.append("FAIL | " + label + " | " + detail)
		print("FAIL | ", label, " | ", detail)



func _floor_node(name: String) -> Node:
	return campus.get_node_or_null("CampusWorld/" + name)

func _mesh_top(node: Node) -> float:
	if node == null:
		return NAN
	for c in node.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var aabb := mi.mesh.get_aabb()
			return (mi.global_transform * Vector3(0.0, aabb.end.y, 0.0)).y
	return NAN

func _mesh_aabb(node: Node) -> AABB:
	if node == null:
		return AABB()
	for c in node.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var src := mi.mesh.get_aabb()
			var xf := mi.global_transform
			var corners := PackedVector3Array([
				src.position,
				Vector3(src.end.x, src.position.y, src.position.z),
				Vector3(src.position.x, src.end.y, src.position.z),
				Vector3(src.end.x, src.end.y, src.position.z),
				Vector3(src.position.x, src.position.y, src.end.z),
				Vector3(src.end.x, src.position.y, src.end.z),
				Vector3(src.position.x, src.end.y, src.end.z),
				Vector3(src.end.x, src.end.y, src.end.z),
			])
			var aabb := AABB(xf * corners[0], Vector3.ZERO)
			for i in range(1, corners.size()):
				aabb = aabb.expand(xf * corners[i])
			return aabb
	return AABB()

func _xz_overlap(a: Node, b: Node) -> bool:
	var ab := _mesh_aabb(a)
	var bb := _mesh_aabb(b)
	if ab.size.x <= 0.0 or bb.size.x <= 0.0:
		return false
	var eps := 0.001
	return ab.position.x < bb.end.x - eps and bb.position.x < ab.end.x - eps \
		and ab.position.z < bb.end.z - eps and bb.position.z < ab.end.z - eps

func _run() -> void:
	if campus == null or player == null or enemy == null:
		_check("Campus nodes found", false, "campus=%s player=%s enemy=%s" % [campus, player, enemy])
		_finish()
		return
	_check("Campus world builds", campus.get_node_or_null("CampusWorld") != null, "")
	var stats: Dictionary = campus.stats()
	_check("Performance budget", int(stats.omni_lights) <= 10 and int(stats.bodies) <= 500 and int(stats.triangles) <= 700000,
		"omni=%d bodies=%d tris=%d" % [stats.omni_lights, stats.bodies, stats.triangles])
	_check("Player in group", player.is_in_group("player"), "")
	_check("Target in group", enemy.is_in_group("enemy"), "")
	_check("Player on floor at spawn", player.is_on_floor(), "y=%.2f" % player.global_position.y)
	_check("Target on floor at spawn", enemy.is_on_floor(), "y=%.2f" % enemy.global_position.y)

	# Floor layers must not share a plane: the ground is 20 mm below the deck/
	# patio/walkway, and the decorative borders/tiles sit another 20 mm above.
	var ground_top := _mesh_top(_floor_node("Ground"))
	var deck_top := _mesh_top(_floor_node("Deck"))
	var patio_top := _mesh_top(_floor_node("Patio"))
	var walk_top := _mesh_top(_floor_node("Walkway"))
	var tile_top := _mesh_top(_floor_node("PatioTileX00"))
	var border_top := _mesh_top(_floor_node("PatioBorderS"))
	_check("Ground top is -0.02", is_equal_approx(ground_top, -0.02), "y=%.3f" % ground_top)
	_check("Deck is 20 mm above ground", deck_top > ground_top + 0.01, "deck=%.3f ground=%.3f" % [deck_top, ground_top])
	_check("Patio is 20 mm above ground", patio_top > ground_top + 0.01, "patio=%.3f ground=%.3f" % [patio_top, ground_top])
	_check("Walkway is 20 mm above ground", walk_top > ground_top + 0.01, "walk=%.3f ground=%.3f" % [walk_top, ground_top])
	_check("Patio tiles are 20 mm above patio", tile_top > patio_top + 0.01, "tile=%.3f patio=%.3f" % [tile_top, patio_top])
	_check("Patio border is above walkway", border_top > walk_top + 0.01, "border=%.3f walk=%.3f" % [border_top, walk_top])
	_check("No duplicate patio cross tile", _floor_node("PatioTileN") == null, "")
	_check("Walkway does not overlap patio", not _xz_overlap(_floor_node("Patio"), _floor_node("Walkway")), "")

	# The test target must chase the player around the real campus floor.
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	enemy.spawn_position = player.global_position + Vector3(2.0, 0.0, 2.0)
	enemy.global_position = enemy.spawn_position
	enemy.reset_combat()
	enemy.set_physics_process(true)
	enemy.set_process(true)
	enemy.ai_enabled = true
	var enemy_spawn: Vector3 = enemy.global_position
	var d0: float = enemy.global_position.distance_to(player.global_position)
	await get_tree().create_timer(2.0).timeout
	var d1: float = enemy.global_position.distance_to(player.global_position)
	_check("Target engages player", d1 < 3.0 and not enemy.dead and (enemy.state == 1 or enemy.state == 2 or enemy.state == 3),
		"d0=%.2f d1=%.2f moved=%.2f state=%d" % [d0, d1, enemy.global_position.distance_to(enemy_spawn), enemy.state])
	# World audit: keep the boss dormant and out of the route corridor.
	enemy.global_position = Vector3(200.0, 0.0, 200.0)
	enemy.spawn_position = enemy.global_position
	enemy.set_physics_process(false)
	enemy.set_process(false)
	enemy.ai_enabled = false

	# Route connectivity on the ground and upper floors.
	print("DEBUG grid=", campus.grid_ground.size(), " start=", campus.grid_ground.has(Vector2i(50, 128)), " goal=", campus.grid_ground.has(Vector2i(19, 51)))
	var ground_path: Array = campus.find_path(Vector3(0, 0, 2), campus.stair_bottom, false)
	_check("Ground route A* spawn -> stairs", ground_path.size() > 10, "points=%d" % ground_path.size())
	var ground_ok := true
	for p in ground_path:
		if not campus.is_walkable(p.x, p.z, false):
			ground_ok = false
			break
	_check("Ground route cells walkable", ground_ok, "")
	var upper_path: Array = campus.find_path(campus.stair_landing, campus.lab_door, true)
	_check("Upper route A* stairs -> lab door", upper_path.size() > 10, "points=%d" % upper_path.size())
	var upper_ok := true
	for p in upper_path:
		if not campus.is_walkable(p.x, p.z, true):
			upper_ok = false
			break
	_check("Upper route cells walkable", upper_ok, "")

	# The lab door is closed: a probe inside the door frame must hit static geometry.
	_check("Lab door closed", _blocked(Vector3(4.05, 3.2 + 0.9, -53.0)), "")

	# Walk the real ground route with the player capsule.
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	await _drive_route(ground_path, 0.0)
	_check("Ground route walked in engine", player.global_position.distance_to(campus.stair_bottom) < 1.5,
		"pos=%s" % player.global_position)

	# Climb the stair flight (ramp collider) and walk the upper route.
	# Start just above the ramp and drive along its slope (0.8 rise / run).
	player.global_position = campus.stair_bottom + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	var climbed := false
	var t := 0.0
	while t < 8.0:
		player.velocity = Vector3(0.0, 1.6, -2.0)
		player.move_and_slide()
		await get_tree().physics_frame
		t += get_process_delta_time()
		if player.global_position.y > 3.0 and player.global_position.distance_to(campus.stair_top) < 4.0:
			climbed = true
			break
	if not climbed:
		var space3: PhysicsDirectSpaceState3D = get_tree().current_scene.get_world_3d().direct_space_state
		var probe3 := BoxShape3D.new()
		probe3.size = Vector3(1.0, 1.0, 1.0)
		var q3 := PhysicsShapeQueryParameters3D.new()
		q3.shape = probe3
		q3.transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3(0, 0.5, 0))
		q3.collision_mask = 4
		var hits3: Array = space3.intersect_shape(q3, 8)
		for h3 in hits3:
			var c3: Node = h3.collider
			print("STAIRBLOCK ", c3.name, " at ", c3.global_position)
	_check("Stairs climb to upper floor", climbed, "y=%.2f" % player.global_position.y)
	player.global_position = campus.stair_top
	player.velocity = Vector3.ZERO
	await _drive_route(upper_path, 3.2)
	_check("Upper route walked in engine", player.global_position.distance_to(campus.lab_door) < 1.8,
		"pos=%s" % player.global_position)

	# The closed door must stop the player at the threshold.
	var before_x: float = player.global_position.x
	player.velocity = Vector3(3.0, 0.0, 0.0)
	for i in range(40):
		player.move_and_slide()
		await get_tree().physics_frame
	_check("Lab door blocks entry", player.global_position.x < before_x + 0.9,
		"x %.2f -> %.2f" % [before_x, player.global_position.x])

	player.set_physics_process(true)
	_finish()


func _blocked(pos: Vector3) -> bool:
	var probe := BoxShape3D.new()
	probe.size = Vector3(0.4, 1.0, 0.4)
	var xf := Transform3D(Basis.IDENTITY, pos)
	var scene: Node3D = get_tree().current_scene
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.transform = xf
	q.collision_mask = 4
	var hits: Array = space.intersect_shape(q, 4)
	return not hits.is_empty()


func _drive_route(path: Array, floor_y: float) -> void:
	if path.is_empty():
		return
	player.set_physics_process(false)
	player.global_position = path[0] + Vector3(0.0, floor_y + 0.2, 0.0)
	player.velocity = Vector3.ZERO
	var speed := 2.6
	for i in range(1, path.size()):
		var target: Vector3 = path[i]
		var flat_target := Vector3(target.x, player.global_position.y + 0.2, target.z)
		var guard := 0
		while player.global_position.distance_to(flat_target) > 0.45 and guard < 1500:
			guard += 1
			var dir: Vector3 = flat_target - player.global_position
			dir.y = 0.0
			dir = dir.normalized()
			player.velocity = Vector3(dir.x, -2.0, dir.z) * speed
			player.move_and_slide()
			await get_tree().physics_frame
		if guard == 600:
			print("CUR i=%d target=%s pos=%s vel=%s floor=%s" % [i, flat_target, player.global_position, player.velocity, player.is_on_floor()])
		if player.global_position.distance_to(flat_target) > 1.5:
			_check("Route segment reached", false, "i=%d target=%s pos=%s" % [i, flat_target, player.global_position])
			var space2: PhysicsDirectSpaceState3D = get_tree().current_scene.get_world_3d().direct_space_state
			var probe2 := BoxShape3D.new()
			probe2.size = Vector3(1.0, 1.0, 1.0)
			var q2 := PhysicsShapeQueryParameters3D.new()
			q2.shape = probe2
			q2.transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3(0, 0.5, 0))
			q2.collision_mask = 4
			var hits2: Array = space2.intersect_shape(q2, 8)
			for h2 in hits2:
				var c2: Node = h2.collider
				print("BLOCK ", c2.name, " at ", c2.global_position, " shape=", c2.get_child(0).shape if c2.get_child_count() > 0 else "none")
			print("LASTPATH ", path.slice(max(0, path.size() - 8)))
			var qr := PhysicsRayQueryParameters3D.create(player.global_position, flat_target, 4)
			var hr = space2.intersect_ray(qr)
			if hr:
				print("RAY ", hr.collider, " at ", hr.position, " normal=", hr.normal)
			player.set_physics_process(true)
			return
	player.set_physics_process(true)


func _finish() -> void:
	if failures.is_empty():
		print("CAMPUS_TEST: ALL PASS")
		print("CAMPUS_RESULTS:")
		for line in lines:
			print(line)
		get_tree().quit(0)
	else:
		print("CAMPUS_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)