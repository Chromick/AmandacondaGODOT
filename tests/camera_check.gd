extends Node

# Camera validation: FOV/distance behind the player, spring-arm collision with
# a real wall (corridor), and lock-on framing of player + target.
# Runs with: --headless -- --camera-test

var player: Node
var camera: Camera3D
var failures: Array[String] = []
var lines: Array[String] = []

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--camera-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node_or_null("Player")
	camera = player.get_node_or_null("CameraPivot/CameraPitch/Camera3D") if player != null else null
	if player == null or camera == null:
		_check("Player/camera found", false, "player=%s camera=%s" % [player, camera])
		_finish()
		return
	await _run()
	_finish()

func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		lines.append("PASS | " + label + " | " + detail)
		print("PASS | ", label, " | ", detail)
	else:
		failures.append(label)
		lines.append("FAIL | " + label + " | " + detail)
		print("FAIL | ", label, " | ", detail)

func _run() -> void:
	# Open ground: 4-5 m behind, FOV 55-60, camera behind on +Z.
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.set("camera_yaw_target", 0.0)
	player.set("camera_pitch_target", 0.0)
	player.get("camera_pivot").rotation.y = 0.0
	player.get("camera_pitch").rotation.x = 0.0
	await get_tree().create_timer(1.2).timeout
	_check("Camera FOV is 55-60", camera.fov >= 55.0 and camera.fov <= 60.0, "fov=%.1f" % camera.fov)
	var open_dist := camera.global_position.distance_to(player.global_position + Vector3(0.0, 1.5, 0.0))
	_check("Camera distance 4-5 m (open)", open_dist > 4.0 and open_dist < 5.6, "d=%.2f" % open_dist)
	_check("Camera behind player (+Z)", camera.global_position.z > player.global_position.z + 2.0,
		"cam_z=%.2f player_z=%.2f" % [camera.global_position.z, player.global_position.z])

	# West corridor (x -20..-17), player facing +X: the camera is between the
	# player and the west wall at x=-19.92. The spring arm must shorten, not
	# pass through the wall.
	player.global_position = Vector3(-18.5, 0.05, -38.0)
	player.velocity = Vector3.ZERO
	player.set("camera_yaw_target", -PI * 0.5)
	player.set("camera_pitch_target", 0.0)
	player.get("camera_pivot").rotation.y = -PI * 0.5
	player.get("camera_pitch").rotation.x = 0.0
	await get_tree().create_timer(1.6).timeout
	var wall_x := -19.92
	_check("Camera does not cross corridor wall", camera.global_position.x > wall_x + 0.02,
		"cam_x=%.3f wall_inner=%.2f" % [camera.global_position.x, wall_x])
	_check("Camera pulled in by wall", player.global_position.x - camera.global_position.x < 4.0,
		"behind=%.2f" % (player.global_position.x - camera.global_position.x))
	_check("Camera stays above floor", camera.global_position.y > 0.45, "y=%.2f" % camera.global_position.y)
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(camera.global_position, player.global_position + Vector3(0.0, 1.0, 0.0), 4, [player.get_rid()])
	var hit: Dictionary = space.intersect_ray(q)
	_check("Camera->player ray clear in corridor", hit.is_empty(),
		"hit=%s" % (hit.get("collider", "none") if not hit.is_empty() else "none"))

	# Lock-on: camera must see both the player and the target.
	var target: Node = get_tree().current_scene.get_node_or_null("TestTarget")
	if target != null:
		target.set_physics_process(false)
		target.global_position = Vector3(0.0, 0.0, -8.0)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.set("camera_yaw_target", 0.0)
	player.set("camera_pitch_target", 0.0)
	player.get("camera_pivot").rotation.y = 0.0
	player.get("camera_pitch").rotation.x = 0.0
	if target != null:
		player.set("locked_target", target)
	else:
		player._toggle_lock()
	await get_tree().create_timer(1.6).timeout
	var fwd := -camera.global_basis.z
	var to_player: Vector3 = (player.global_position + Vector3(0.0, 1.2, 0.0)) - camera.global_position
	var to_target: Vector3 = Vector3.ZERO
	if target != null:
		to_target = (target.global_position + Vector3(0.0, 1.2, 0.0)) - camera.global_position
	var a_player := acos(clampf(fwd.normalized().dot(to_player.normalized()), -1.0, 1.0))
	var a_target := acos(clampf(fwd.normalized().dot(to_target.normalized()), -1.0, 1.0)) if target != null else -1.0
	_check("Lock-on frames player", a_player < deg_to_rad(35.0), "angle=%.1f" % rad_to_deg(a_player))
	_check("Lock-on frames target", a_target >= 0.0 and a_target < deg_to_rad(35.0), "angle=%.1f" % rad_to_deg(a_target))
	var lock_dist := camera.global_position.distance_to(player.global_position)
	_check("Lock-on distance 5-7 m", lock_dist > 5.0 and lock_dist < 7.5, "d=%.2f" % lock_dist)
	_check("Lock-on camera above floor", camera.global_position.y > 0.5, "y=%.2f" % camera.global_position.y)

func _finish() -> void:
	if failures.is_empty():
		print("CAMERA_TEST: ALL PASS")
		print("CAMERA_RESULTS:")
		for line in lines:
			print(line)
		get_tree().quit(0)
	else:
		print("CAMERA_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)