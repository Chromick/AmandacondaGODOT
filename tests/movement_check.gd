extends Node

var player
var camera: Camera3D
var failures: Array[String] = []
var lines: Array[String] = []

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--movement-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node("Player")
	camera = player.get_node("CameraPivot/CameraPitch/Camera3D")
	_reset()
	await get_tree().create_timer(0.4).timeout
	await _run()
	_finish()

func _reset() -> void:
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.set("camera_yaw_target", 0.0)
	player.set("camera_pitch_target", 0.0)
	player.get("camera_pivot").rotation.y = 0.0
	player.get("camera_pitch").rotation.x = 0.0
	player.model.rotation.y = 0.0
	Input.action_release("move_forward")
	Input.action_release("move_backward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("sprint")
	Input.action_release("jump")
	Input.action_release("dodge")

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _run() -> void:
	# Walk: W moves away from the camera (camera behind at +Z), animation = walk.
	Input.action_press("move_forward")
	await _wait(0.8)
	var walk_pos: Vector3 = player.global_position
	var walk_blend: float = player.locomotion_blend
	var walk_tree_blend: float = float(player.get("anim_tree").get("parameters/locomotion/blend_position"))
	Input.action_release("move_forward")
	await _wait(0.3)
	_check("W walks away from camera (Z decreases)", walk_pos.z < -2.0 and absf(walk_pos.x) < 0.2, "Z=%.2f X=%.2f" % [walk_pos.z, walk_pos.x])
	_check("Walk animation uses walk blend (~1)", absf(walk_blend - 1.0) < 0.35, "blend=%.2f" % walk_blend)
	_check("AnimationTree receives walk blend", absf(walk_tree_blend - 1.0) < 0.1, "tree=%.2f" % walk_tree_blend)

	# Run: Shift is faster and drains stamina; animation = run.
	await _wait(0.2)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.8)
	var run_pos: Vector3 = player.global_position
	var run_blend: float = player.locomotion_blend
	var run_tree_blend: float = float(player.get("anim_tree").get("parameters/locomotion/blend_position"))
	var run_stamina: float = player.stamina
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.3)
	var walk_distance: float = walk_pos.distance_to(Vector3.ZERO)
	var run_distance: float = run_pos.distance_to(Vector3.ZERO)
	_check("Run is faster than walk", run_distance > walk_distance * 1.5, "walk=%.2f run=%.2f" % [walk_distance, run_distance])
	_check("Sprint drains stamina", run_stamina < player.max_stamina - 1.0, "stamina=%.1f" % run_stamina)
	_check("Run animation uses run blend (~2)", absf(run_blend - 2.0) < 0.35, "blend=%.2f" % run_blend)
	_check("AnimationTree receives run blend", absf(run_tree_blend - 2.0) < 0.1, "tree=%.2f" % run_tree_blend)

	# Rotation: D strafes right, model smoothly faces the movement direction.
	Input.action_press("move_right")
	await _wait(0.6)
	var rot_right: float = player.model.rotation.y
	Input.action_release("move_right")
	await _wait(0.4)
	_check("Character rotates toward movement (D -> -90 deg)", absf(wrapf(rot_right + PI * 0.5, -PI, PI)) < 0.4, "rot=%.2f" % rot_right)

	# Jump: Space rises, then lands without passing through the floor.
	await _wait(0.3)
	var ground_y: float = player.global_position.y
	var min_y: float = ground_y
	Input.action_press("jump")
	await _wait(0.18)
	min_y = minf(min_y, player.global_position.y)
	await _wait(0.22)
	min_y = minf(min_y, player.global_position.y)
	var peak_y: float = player.global_position.y
	Input.action_release("jump")
	var landed := false
	var elapsed := 0.0
	while elapsed < 3.0:
		await _wait(0.05)
		elapsed += 0.05
		min_y = minf(min_y, player.global_position.y)
		if player.is_on_floor() and absf(player.global_position.y - ground_y) < 0.15:
			landed = true
			break
	_check("Jump rises (Space)", peak_y > ground_y + 0.4, "peak=%.2f ground=%.2f" % [peak_y, ground_y])
	_check("Jump lands without passing floor", landed and min_y > ground_y - 0.12, "landed=%s min=%.2f ground=%.2f" % [str(landed), min_y, ground_y])
	_check("On floor after landing", player.is_on_floor(), "on_floor=%s" % str(player.is_on_floor()))

	# Camera: stays above floor when looking up, and follows behind when level.
	player.set("camera_pitch_target", 0.6)
	await _wait(0.8)
	var cam_y: float = camera.global_position.y
	_check("Camera stays above floor when looking up", cam_y > 0.3 and is_finite(cam_y), "cam_y=%.2f" % cam_y)
	player.set("camera_pitch_target", 0.0)
	await _wait(0.6)
	var cam_dist: float = camera.global_position.distance_to(player.global_position + Vector3(0.0, 1.9, 0.0))
	_check("Camera follows behind player", cam_dist > 3.0, "dist=%.2f" % cam_dist)
	_check("Camera height reasonable", camera.global_position.y > 1.0 and camera.global_position.y < 3.0, "y=%.2f" % camera.global_position.y)

	await _wait(0.6)
	_check("Idle animation blend (~0) when standing", absf(player.locomotion_blend) < 0.25, "blend=%.2f" % player.locomotion_blend)

	# Solid obstacle: a real lamp post (collision cylinder) on the patio edge.
	_reset()
	player.global_position = Vector3(-11.5, 0.05, -22.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	Input.action_press("move_left")
	await _wait(1.2)
	var lamp_pos: Vector3 = player.global_position
	Input.action_release("move_left")
	_check("Solid lamp post blocks movement", lamp_pos.x < -11.0 and lamp_pos.x > -13.0, "X=%.2f" % lamp_pos.x)
	_check("Player contacts lamp post", player.is_on_wall(), "on_wall=%s" % str(player.is_on_wall()))

	# Lock-on directional movement: A/D strafe (lateral), S back-pedals, always
	# facing the target. Validates the movement branch, not only the blend.
	var enemy: Node3D = get_tree().current_scene.get_node_or_null("TestTarget")
	if enemy != null:
		var saved_enemy_pos: Vector3 = enemy.global_position
		enemy.global_position = Vector3(0, 0, -8)
		enemy.set_physics_process(false)
		_reset()
		await get_tree().create_timer(0.3).timeout
		player._toggle_lock()
		await _wait(0.8)
		var yaw := atan2(-(enemy.global_position.x - player.global_position.x), -(enemy.global_position.z - player.global_position.z))
		_check("Lock-on faces target (movement)", absf(wrapf(player.model.rotation.y - yaw, -PI, PI)) < 0.4, "rot=%.2f yaw=%.2f" % [player.model.rotation.y, yaw])
		var start: Vector3 = player.global_position
		Input.action_press("move_left")
		await _wait(0.9)
		var left: Vector3 = player.global_position
		Input.action_release("move_left")
		await _wait(0.2)
		_check("Lock-on A strafes left (x decreases)", left.x < start.x - 0.8, "dx=%.2f" % (left.x - start.x))
		_check("Lock-on A keeps facing target", absf(wrapf(player.model.rotation.y - yaw, -PI, PI)) < 0.4, "rot=%.2f" % player.model.rotation.y)
		Input.action_press("move_backward")
		await _wait(0.9)
		var back: Vector3 = player.global_position
		Input.action_release("move_backward")
		await _wait(0.2)
		_check("Lock-on S back-pedals away (z increases)", back.z > left.z + 0.5, "dz=%.2f" % (back.z - left.z))
		player._toggle_lock()
		await _wait(0.4)
		enemy.global_position = saved_enemy_pos

func _check(label: String, condition: bool, detail: String) -> void:
	if condition:
		lines.append("PASS | " + label + " | " + detail)
		print("PASS | ", label, " | ", detail)
	else:
		failures.append(label)
		lines.append("FAIL | " + label + " | " + detail)
		print("FAIL | ", label, " | ", detail)

func _finish() -> void:
	if failures.is_empty():
		print("MOVEMENT_TEST: ALL PASS")
		get_tree().quit(0)
	else:
		print("MOVEMENT_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)