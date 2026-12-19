extends Node

var player: Node
var enemy: Node
var failures := 0
var lines := PackedStringArray()

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--anim-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node("Player")
	enemy = main.get_node("Balarrals")
	enemy.reset_combat()
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	if player.locked_target != null:
		player._toggle_lock()
	await get_tree().create_timer(0.3).timeout
	guard_state("after initial 0.3s")
	check("Player starts in locomotion", current_of(player) == "locomotion", current_of(player))
	var dodge_events := InputMap.action_get_events("dodge")
	var has_ctrl := false
	for ev in dodge_events:
		if ev is InputEventKey and ev.physical_keycode == KEY_CTRL:
			has_ctrl = true
	check("Roll is bound to Ctrl (primary)", has_ctrl, "dodge events=%d" % dodge_events.size())
	player._try_attack("light")
	await get_tree().create_timer(0.3).timeout
	check("Player light transition", current_of(player) == "light", current_of(player))
	await get_tree().create_timer(2.6).timeout
	check("Player light -> locomotion", current_of(player) == "locomotion", current_of(player))

	player._try_attack("heavy")
	await get_tree().create_timer(0.3).timeout
	check("Player heavy transition", current_of(player) == "heavy", current_of(player))
	player.reset_animation()
	await get_tree().create_timer(0.3).timeout
	check("Player reset -> locomotion", current_of(player) == "locomotion", current_of(player))
	await get_tree().create_timer(1.9).timeout
	player._try_dodge(Vector3.FORWARD)
	await get_tree().create_timer(0.3).timeout
	check("Player dodge transition", current_of(player) == "dodge", current_of(player))
	# Keep the test target from landing a hit during the long animation wait.
	await get_tree().create_timer(0.5).timeout
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	await get_tree().create_timer(1.0).timeout
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	await get_tree().create_timer(1.1).timeout
	check("Player dodge -> locomotion", current_of(player) == "locomotion", current_of(player))

	player.is_invulnerable = false
	player.invuln_timer = 0.0
	player.take_damage(12.0)
	await get_tree().create_timer(0.3).timeout
	check("Player hit transition", current_of(player) == "hit", current_of(player))
	await get_tree().create_timer(0.9).timeout
	check("Player hit -> locomotion", current_of(player) == "locomotion", current_of(player))

	# Etapa 2/3: jump -> takeoff clip, air loop, and a direct return to locomotion
	# (no landing clip: landing must not bounce or retrigger a jump).
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	Input.action_press("jump")
	await get_tree().create_timer(0.2).timeout
	check("Player jump -> takeoff animation", current_of(player) == "takeoff", current_of(player))
	await get_tree().create_timer(0.35).timeout
	check("Player jump -> air animation", current_of(player) == "air", current_of(player))
	check("Player airborne pose leans/scales", not player.is_on_floor() and (absf(player.pose.rotation.x) > 0.02 or absf(player.pose.scale.y - 1.0) > 0.001), "rot=%.2f scale_y=%.3f" % [player.pose.rotation.x, player.pose.scale.y])
	Input.action_release("jump")
	var landed := false
	for i in range(60):
		await get_tree().create_timer(0.05).timeout
		if player.is_on_floor() and player.state == player.State.IDLE:
			landed = true
			break
	check("Player jump lands", landed, "state=%d" % player.state)
	if landed:
		await get_tree().create_timer(0.05).timeout
		check("Player landing squash", player.squash_timer > 0.0 or player.pose.scale.y < 0.99, "squash_timer=%.2f scale_y=%.3f" % [player.squash_timer, player.pose.scale.y])
		await get_tree().create_timer(0.50).timeout
		check("Player land -> locomotion directly (no land clip)", current_of(player) == "locomotion", current_of(player))
		check("Player squash recovers", absf(player.pose.scale.y - 1.0) < 0.05, "scale_y=%.3f" % player.pose.scale.y)
		# No landing bounce: with no new jump input the player must stay on the floor.
		await get_tree().create_timer(0.5).timeout
		check("No landing bounce / no auto jump", player.is_on_floor() and player.state == player.State.IDLE, "on_floor=%s state=%d" % [str(player.is_on_floor()), player.state])
		check("Player has no jump_land clip", not player.get("anim_player").get_animation_library(&"").has_animation(&"jump_land"), "land clip removed")

	# Lock-on directional: A/D strafe with lateral clips, S walks back, always
	# facing the target; without lock-on the free movement stays 1D.
	enemy.global_position = Vector3(0, 0, -8)
	enemy.set_physics_process(false)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player._toggle_lock()
	await get_tree().create_timer(0.8).timeout
	check("Lock-on acquires target", player.locked_target == enemy, str(player.locked_target))
	var target_yaw := atan2(-(enemy.global_position.x - player.global_position.x), -(enemy.global_position.z - player.global_position.z))
	check("Lock-on faces target", absf(wrapf(player.model.rotation.y - target_yaw, -PI, PI)) < 0.4, "rot=%.2f yaw=%.2f" % [player.model.rotation.y, target_yaw])

	Input.action_press("move_left")
	await get_tree().create_timer(0.9).timeout
	var left_blend: Vector2 = player.anim_tree.get("parameters/lock_locomotion/blend_position")
	var left_x: float = player.global_position.x
	check("A plays lock-on directional state", current_of(player) == "lock_locomotion", str(current_of(player)))
	check("A blends strafe left (x<0)", left_blend.x < -0.5, "x=%.2f y=%.2f" % [left_blend.x, left_blend.y])
	check("A moves left relative to target", left_x < -0.6, "x=%.2f" % left_x)
	Input.action_release("move_left")
	await get_tree().create_timer(0.3).timeout

	Input.action_press("move_right")
	await get_tree().create_timer(0.9).timeout
	var right_blend: Vector2 = player.anim_tree.get("parameters/lock_locomotion/blend_position")
	check("D blends strafe right (x>0)", right_blend.x > 0.5, "x=%.2f y=%.2f" % [right_blend.x, right_blend.y])
	check("D moves right relative to target", player.global_position.x > left_x + 0.6, "x=%.2f" % player.global_position.x)
	Input.action_release("move_right")
	await get_tree().create_timer(0.3).timeout

	Input.action_press("move_backward")
	await get_tree().create_timer(0.9).timeout
	var back_blend: Vector2 = player.anim_tree.get("parameters/lock_locomotion/blend_position")
	check("S blends walk back (y>0.9)", back_blend.y > 0.9 and absf(back_blend.x) < 0.3, "x=%.2f y=%.2f" % [back_blend.x, back_blend.y])
	check("S moves away from target", player.global_position.z > 0.5, "z=%.2f" % player.global_position.z)
	Input.action_release("move_backward")
	await get_tree().create_timer(0.3).timeout
	check("Lock-on still faces target while strafing", absf(wrapf(player.model.rotation.y - target_yaw, -PI, PI)) < 0.4, "rot=%.2f" % player.model.rotation.y)

	# Free movement without lock-on keeps the 1D locomotion blend.
	player._toggle_lock()
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_left")
	await get_tree().create_timer(0.6).timeout
	check("No lock-on: free movement uses locomotion", current_of(player) == "locomotion", str(current_of(player)))
	Input.action_release("move_left")
	await get_tree().create_timer(0.3).timeout

	# End-to-end: the Ctrl key itself triggers the roll (not only the binding).
	player.state = player.State.IDLE
	player.state_timer = 0.0
	player.reset_animation()
	var ctrl_press := InputEventKey.new()
	ctrl_press.physical_keycode = KEY_CTRL
	ctrl_press.pressed = true
	Input.parse_input_event(ctrl_press)
	await get_tree().create_timer(0.30).timeout
	check("Ctrl key press triggers roll", player.state == player.State.DODGE, "state=%d" % player.state)
	var ctrl_release := InputEventKey.new()
	ctrl_release.physical_keycode = KEY_CTRL
	ctrl_release.pressed = false
	Input.parse_input_event(ctrl_release)
	await get_tree().create_timer(0.60).timeout

	# Roll/dodge must use the existing roll_dodge clip.
	player._try_dodge(Vector3.FORWARD)
	await get_tree().create_timer(0.3).timeout
	check("Player roll/dodge animation", current_of(player) == "dodge", current_of(player))
	await get_tree().create_timer(2.8).timeout
	check("Player roll/dodge -> locomotion", current_of(player) == "locomotion", current_of(player))

	enemy.set_physics_process(true)
	enemy.set_process(true)
	enemy.ai_enabled = false
	enemy.reset_combat()
	enemy.take_damage(12.0)
	await get_tree().create_timer(0.3).timeout
	check("Enemy hit transition", current_of(enemy) == "hit", current_of(enemy))
	await get_tree().create_timer(0.9).timeout
	check("Enemy hit -> locomotion", current_of(enemy) == "locomotion", current_of(enemy))

	enemy.take_damage(9999.0)
	await get_tree().create_timer(0.3).timeout
	check("Enemy death transition", current_of(enemy) == "death", current_of(enemy))
	enemy.reset_combat()
	await get_tree().create_timer(0.3).timeout
	check("Enemy reset -> locomotion", current_of(enemy) == "locomotion", current_of(enemy))

	player.take_damage(9999.0)
	await get_tree().create_timer(0.3).timeout
	check("Player death transition", current_of(player) == "death", current_of(player))
	player.reset_animation()
	await get_tree().create_timer(0.3).timeout
	check("Player reset -> locomotion", current_of(player) == "locomotion", current_of(player))

	for line in lines:
		print(line)
	if failures == 0:
		print("ANIM_TEST: ALL PASS")
	else:
		print("ANIM_TEST: %d FAIL" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func check(name: String, condition: bool, detail: String) -> void:
	if condition:
		lines.append("PASS " + name + " [" + detail + "]")
	else:
		failures += 1
		lines.append("FAIL " + name + " [" + detail + "]")

func current_of(node: Node) -> StringName:
	var pb = node.get("anim_playback")
	if pb == null:
		return &""
	return pb.get_current_node()

func guard_state(when: String) -> void:
	var pp = player.get("anim_playback")
	var ep = enemy.get("anim_playback")
	if pp == null or ep == null:
		print("ANIM_TEST FAIL: playback null at ", when, " player=", pp, " enemy=", ep)
		get_tree().quit(1)
		return
	var pc: StringName = pp.get_current_node()
	var ec: StringName = ep.get_current_node()
	if pc == null or ec == null or pc == &"" or ec == &"":
		print("ANIM_TEST FAIL: current null at ", when, " player=", pc, " enemy=", ec)
		get_tree().quit(1)
		return
	print("ANIM_TEST playback player=", pp, " enemy=", ep)
	print("ANIM_TEST initial current player=", pc, " enemy=", ec)
	var lib: AnimationLibrary = player.get("anim_player").get_animation_library(&"")
	var names: Array = lib.get_animation_list()
	var e_lib: AnimationLibrary = enemy.get("anim_player").get_animation_library(&"")
	var e_names: Array = e_lib.get_animation_list()
	print("ANIM_TEST clips_player=", names.size(), " ", names)
	print("ANIM_TEST clips_enemy=", e_names.size(), " ", e_names)
	check("Both libraries have expected clips", names.size() == 16 and e_names.size() == 18 and e_names.has(&"taunt"), "player=%d enemy=%d" % [names.size(), e_names.size()])
	check("Hadouken clip bound", names.has(&"hadouken"), "player clips=%d" % names.size())
	var hadouken_anim: Animation = null
	if names.has(&"hadouken"):
		hadouken_anim = lib.get_animation(&"hadouken")
	check("Hadouken clip is the ~1.2 s cast", hadouken_anim != null and absf(hadouken_anim.length - 1.2) < 0.10, "len=%.2f" % (hadouken_anim.length if hadouken_anim != null else -1.0))
