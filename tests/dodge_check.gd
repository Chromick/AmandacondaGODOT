extends Node

# Numeric validation for the Bruno roll bug: the roll clip must be in place
# (Hips XZ zeroed, Y kept) and the CharacterBody must travel the clip's root
# motion distance over the clip's duration, in the input direction, without
# returning to the origin when the clip ends.

const AnimMixamo := preload("res://scripts/anim/anim_mixamo.gd")

var player: Node
var failures: Array[String] = []
var lines: Array[String] = []

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--dodge-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene.get_node_or_null("Main")
	if main == null:
		main = get_tree().current_scene
	player = main.get_node_or_null("Player")
	var enemy := main.get_node_or_null("TestTarget")
	if enemy != null:
		enemy.set_physics_process(false)
		enemy.set_process(false)
	if player == null:
		_fail("player not found")
		_finish()
		return
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.set("camera_yaw_target", 0.0)
	player.get("camera_pivot").rotation.y = 0.0
	await get_tree().create_timer(0.4).timeout

	# 1. The roll clip in the library is in place: Hips XZ ~0, Y still varies.
	var anim: Animation = player.anim_player.get_animation(&"roll_dodge")
	_check("Roll clip exists", anim != null)
	if anim == null:
		_finish()
		return
	var hips_track := -1
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == 1 and path.contains("Hips"):
			hips_track = t
			break
	_check("Roll clip has Hips translation", hips_track >= 0)
	if hips_track >= 0:
		var max_xz := 0.0
		var min_y := 1e9
		var max_y := -1e9
		for k in range(anim.track_get_key_count(hips_track)):
			var v: Vector3 = anim.track_get_key_value(hips_track, k)
			max_xz = maxf(max_xz, maxf(abs(v.x), abs(v.z)))
			min_y = minf(min_y, v.y)
			max_y = maxf(max_y, v.y)
		_check("Roll hips XZ stripped (in place)", max_xz < 0.01, "max XZ=%.4f" % max_xz)
		_check("Roll hips Y kept (crouch/stand)", max_y - min_y > 0.2, "Y range=%.3f" % (max_y - min_y))
	_check("Roll root motion measured from original clip", AnimMixamo.roll_root_motion > 2.0 and AnimMixamo.roll_root_motion < 2.5, "XZ=%.3f" % AnimMixamo.roll_root_motion)

	# 2. Dodge uses the clip duration/distance, not the old 0.45 s / 7 m/s.
	var before: Vector3 = player.global_position
	player._try_dodge(Vector3.FORWARD)  # -Z, camera yaw 0
	_check("Dodge starts in DODGE", player.state == player.State.DODGE, "state=%d" % player.state)
	_check("Dodge duration matches roll clip", abs(player.state_timer - anim.length) < 0.01, "state=%.3f clip=%.3f" % [player.state_timer, anim.length])
	_check("Dodge distance ~2.2 m", abs(player.dodge_distance - 2.2) < 0.15, "dist=%.3f" % player.dodge_distance)
	_check("Dodge speed ~0.93 m/s", abs(player.dodge_speed - 0.93) < 0.05, "speed=%.3f" % player.dodge_speed)

	# 3. Sample the body through the whole roll: it must move forward, never back.
	var samples: Array[float] = []
	var max_forward := -1e9
	var elapsed := 0.0
	while elapsed < anim.length + 0.10:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1
		var forward: float = -player.global_position.z  # distance along FORWARD (-Z)
		samples.append(forward)
		max_forward = maxf(max_forward, forward)
	var after: Vector3 = player.global_position
	var delta := after - before
	var final_forward := -delta.z
	await get_tree().create_timer(0.3).timeout

	_check("Dodge moves in input direction", delta.z < -1.9 and abs(delta.x) < 0.2, "dz=%.3f dx=%.3f" % [delta.z, delta.x])
	_check("Dodge body distance ~2.2 m", abs(final_forward - 2.2) < 0.15, "dist=%.3f" % final_forward)
	_check("Dodge does not return to origin", final_forward > 1.9 and final_forward >= max_forward - 0.1, "final=%.3f max=%.3f" % [final_forward, max_forward])
	_check("Dodge final matches clip root motion", abs(final_forward - AnimMixamo.roll_root_motion) < 0.1, "final=%.3f root=%.3f" % [final_forward, AnimMixamo.roll_root_motion])
	_check("Dodge ends in locomotion", player.state == player.State.IDLE, "state=%d" % player.state)
	_check("Dodge final position stable (no snap)", player.global_position.distance_to(after) < 0.01, "pos=%s" % str(player.global_position))
	_check("Dodge samples monotonic (no return)", _monotonic_forward(samples), "min step=%.3f" % _min_step(samples))
	_finish()

func _monotonic_forward(samples: Array[float]) -> bool:
	for i in range(1, samples.size()):
		if samples[i] < samples[i - 1] - 0.05:
			return false
	return true

func _min_step(samples: Array[float]) -> float:
	var m := 1e9
	for i in range(1, samples.size()):
		m = minf(m, samples[i] - samples[i - 1])
	return m

func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		lines.append("PASS | " + label + " | " + detail)
		print("PASS | ", label, " | ", detail)
	else:
		failures.append(label)
		lines.append("FAIL | " + label + " | " + detail)
		print("FAIL | ", label, " | ", detail)

func _fail(label: String) -> void:
	failures.append(label)
	print("FAIL | ", label)

func _finish() -> void:
	if failures.is_empty():
		print("DODGE_TEST: ALL PASS (", lines.size(), " checks)")
		get_tree().quit(0)
	else:
		print("DODGE_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)