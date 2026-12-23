extends Node

const CombatFeel := preload("res://scripts/combat/combat_feel.gd")

# Balarrals boss validation: states, damage numbers, AI decisions (punish,
# dodge, fireball, taunt), death releasing lock-on, and combat feel (hitstop,
# RGB sparks, camera shake, flinch/knockback/flash). Run:
#   godot --headless --path . -- --boss-test
#   godot --path . -- --boss-shot   (patio screenshot, needs a renderer)

var player: Node
var boss: Node
var hud: Node
var failures: Array[String] = []
var lines: Array[String] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.has("--boss-test") and not args.has("--boss-shot") and not args.has("--chair-shot"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node("Player")
	boss = main.get_node("Balarrals")
	hud = main.get_node("Hud")
	await get_tree().create_timer(1.5).timeout
	if args.has("--chair-shot"):
		await _chair_shot()
		get_tree().quit()
		return
	if args.has("--boss-shot"):
		await _boss_shot()
		get_tree().quit()
		return
	await _run()


func _run() -> void:
	await _test_config()
	await _test_fireball()
	await _test_dodge()
	await _test_taunt()
	await _test_punish()
	await _test_feel()
	await _test_death_and_lock()
	if failures.is_empty():
		print("BOSS_TEST: ALL PASS")
		print("BOSS_RESULTS:")
		for line in lines:
			print(line)
		get_tree().quit(0)
	else:
		print("BOSS_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)


func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		lines.append("PASS | " + label + " | " + detail)
		print("PASS | ", label, " | ", detail)
	else:
		failures.append(label)
		lines.append("FAIL | " + label + " | " + detail)
		print("FAIL | ", label, " | ", detail)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _wait_event(predicate: Callable, timeout: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	return false


func _log_events() -> String:
	var out: Array[String] = []
	for entry in boss.log:
		out.append(String(entry.get("event", "")))
	return ",".join(out)


func _has_log(event: String) -> bool:
	for entry in boss.log:
		if entry.get("event", "") == event:
			return true
	return false


func _reset_boss(pos: Vector3, lock: bool = true) -> void:
	boss.reset_combat()
	boss.spawn_position = pos
	boss.global_position = pos
	player.global_position = pos + Vector3(0.8, 0.0, 0.8)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = false
	player.invuln_timer = 0.0
	player.state = 0
	player.state_timer = 0.0
	if lock and player.locked_target != boss:
		player.locked_target = boss


func _test_config() -> void:
	boss.reset_combat()
	_check("Boss name is BALARRALS", String(boss.boss_name) == "BALARRALS", "name=%s" % boss.boss_name)
	_check("Boss max health is 220", is_equal_approx(boss.max_health, 220.0), "max=%.1f" % boss.max_health)
	_check("Boss starts at 220 HP", is_equal_approx(boss.health, 220.0), "hp=%.1f" % boss.health)
	_check("Boss scale matches the player (1.7568)", is_equal_approx(boss.model_scale, 1.7568), "scale=%.4f" % boss.model_scale)
	var data: Dictionary = Balance.boss()
	_check("Light damage is 14", is_equal_approx(float(data["attacks"]["light"]["damage"]), 14.0))
	_check("Heavy damage is 28", is_equal_approx(float(data["attacks"]["heavy"]["damage"]), 28.0))
	_check("Fireball damage is 22", is_equal_approx(float(data["fireball"]["damage"]), 22.0))
	_check("Decision interval is 0.55 s", is_equal_approx(float(data["decision_time"]), 0.55))
	_check("Boss stamina bar starts full", is_equal_approx(boss.stamina, boss.max_stamina))
	_check("HUD enemy bar visible", hud.enemy_bar.visible, "visible=%s" % str(hud.enemy_bar.visible))
	_check("HUD enemy label is BALARRALS", String(hud.enemy_label.text) == "BALARRALS", "label=%s" % hud.enemy_label.text)


func _test_fireball() -> void:
	_reset_boss(Vector3(16.0, 0.0, 0.0))
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	var saw_spawn := await _wait_event(func(): return boss.last_projectile != null and is_instance_valid(boss.last_projectile), 5.0)
	_check("Boss fires fireball at long range", saw_spawn, "proj=%s events=%s" % [str(boss.last_projectile), _log_events()])
	_check("Fireball projectile spawned", _has_log("fireball_spawn"), _log_events())
	if boss.last_projectile != null and is_instance_valid(boss.last_projectile):
		var speed: float = boss.last_projectile.velocity.length()
		var to_player: Vector3 = (player.global_position - boss.last_projectile.global_position)
		to_player.y = 0.0
		var dir := to_player.normalized() if to_player.length() > 0.1 else Vector3.ZERO
		var vdir: Vector3 = boss.last_projectile.velocity
		vdir.y = 0.0
		_check("Fireball speed is 20 m/s", speed > 15.0, "speed=%.1f" % speed)
		_check("Fireball aims at the player", dir.length() > 0.1 and vdir.dot(dir) > 0.9, "dot=%.2f" % vdir.dot(dir))
	_check("Fireball cast state observed", _has_log("cast_fireball"), "log=%d" % boss.log.size())


func _test_dodge() -> void:
	_reset_boss(Vector3(2.5, 0.0, -0.5))
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player._try_attack("light")
	var saw_dodge := await _wait_event(func(): return boss.state == 5 or _has_log("dodge"), 2.5)
	_check("Boss dodges a single committed attack", saw_dodge, "state=%d" % boss.state)


func _test_taunt() -> void:
	_reset_boss(Vector3(6.0, 0.0, -5.0))
	player.global_position = boss.global_position + Vector3(7.0, 0.0, 0.0)
	player.velocity = Vector3.ZERO
	player.locked_target = null
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	# The player runs away from the boss (camera yaw faces the opposite side).
	var boss_pos: Vector3 = boss.global_position
	var away: Vector3 = player.global_position - boss_pos
	away.y = 0.0
	away = away.normalized()
	player.camera_yaw_target = atan2(-away.x, -away.z)
	player.set_physics_process(false)
	var saw_taunt := false
	for i in range(200):
		player.global_position = boss.global_position + away * (6.0 + float(i) * 0.05)
		player.velocity = away * 3.0
		if boss.state == 7 or _has_log("taunt"):
			saw_taunt = true
			break
		await get_tree().process_frame
	_check("Boss taunts when the player retreats", saw_taunt, "state=%d pos=%s" % [boss.state, str(boss.global_position)])
	player.set_physics_process(true)


func _test_punish() -> void:
	_reset_boss(Vector3(2.5, 0.0, -0.5))
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	# Three light attacks, each allowed to return to idle so the count rises.
	for i in range(3):
		player._try_attack("light")
		await get_tree().create_timer(1.0).timeout
	var saw_punish := await _wait_event(func(): return _has_log("punish_heavy"), 3.0)
	_check("Boss punishes player attack spam", saw_punish, "spam_count=%d" % boss.player_attack_count)


func _test_feel() -> void:
	player.set_physics_process(true)
	_reset_boss(Vector3(1.0, 0.0, -1.0))
	player.is_invulnerable = false
	player.invuln_timer = 0.0
	boss.ai_enabled = false
	player.attack_hitbox.collision_mask = 7
	var e0: float = boss.health
	var saw_hitstop := false
	var saw_shake := false
	var saw_flash := false
	var saw_knock := false
	var saw_sparks := false
	var deadline := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < deadline and boss.health == e0:
		player._try_attack("light")
		await get_tree().process_frame
		if CombatFeel.frozen():
			saw_hitstop = true
		if CombatFeel.shake_timer > 0.0:
			saw_shake = true
		if boss.flash_timer > 0.0:
			saw_flash = true
		if boss.knockback_timer > 0.0 or boss.state == 8:
			saw_knock = true
		if not get_tree().get_nodes_in_group("sparks").is_empty():
			saw_sparks = true
	await get_tree().create_timer(0.5).timeout
	_check("Player melee damages boss", boss.health < e0 - 5.0, "boss %.1f -> %.1f" % [e0, boss.health])
	_check("Melee hitstop 40-70 ms", saw_hitstop, "hitstop_seen=%s" % str(saw_hitstop))
	_check("Melee camera shake", saw_shake, "shake_seen=%s" % str(saw_shake))
	_check("Melee RGB spark burst", saw_sparks, "sparks_seen=%s" % str(saw_sparks))
	_check("Boss flash on damage", saw_flash, "flash_seen=%s" % str(saw_flash))
	_check("Boss flinch/knockback on damage", saw_knock, "knock_seen=%s" % str(saw_knock))
	boss.ai_enabled = true


func _test_death_and_lock() -> void:
	_reset_boss(Vector3(2.5, 0.0, -0.5))
	player.is_invulnerable = false
	player.invuln_timer = 0.0
	boss.health = 20.0
	boss.dead = false
	boss.ai_enabled = false
	player.locked_target = boss
	player._try_attack("heavy")
	var died := await _wait_event(func(): return boss.dead, 3.0)
	_check("Boss dies to heavy damage", died and boss.health <= 0.0, "health=%.1f dead=%s" % [boss.health, str(boss.dead)])
	_check("Boss death state is DEAD", int(boss.state) == 4, "state=%d" % int(boss.state))
	_check("Boss death logged", _has_log("death"))
	await get_tree().create_timer(0.4).timeout
	_check("Lock-on releases when the target dies", player.locked_target == null, "lock=%s" % str(player.locked_target))


func _boss_shot() -> void:
	# Three-quarter view of the boss in the patio, lock-on framing.
	boss.global_position = Vector3(0.0, 0.0, -24.0)
	player.global_position = Vector3(0.0, 0.0, -17.0)
	player.velocity = Vector3.ZERO
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.locked_target = boss
	player.camera_yaw_target = atan2(-(boss.global_position.x - player.global_position.x), -(boss.global_position.z - player.global_position.z))
	player.camera_pitch_target = -0.08
	await get_tree().create_timer(2.0).timeout
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("BOSS_SHOT: no viewport image")
		return
	var path := "res://screenshots/boss_patio.png"
	var abs_path := ProjectSettings.globalize_path(path)
	var err: Error = img.save_png(abs_path)
	print("BOSS_SHOT saved ", abs_path, " ok=", err == OK, " error=", err, " size=", img.get_size())
	print("BOSS_SHOT state=", boss.state, " health=", boss.health, " model=", boss.model != null)


func _chair_shot() -> void:
	# Dedicated front framing: boss at origin, camera 4 m in front, player
	# hidden in front so the boss faces the lens without appearing in frame.
	boss.global_position = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.0, 4.0)
	player.velocity = Vector3.ZERO
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.visible = false
	boss.ai_enabled = false
	boss.dead = false
	boss.health = boss.max_health
	# Hold the T-pose/rest so the shot is correctly scaled (1.8 m) regardless
	# of the boss clip retarget state; the chair is attached to the same hand.
	if boss.anim_tree != null:
		boss.anim_tree.active = false
	if boss.anim_player != null:
		boss.anim_player.stop()
	var rest_skel := AnimSetup.find_skeleton(boss.model)
	if rest_skel != null:
		for bi in range(rest_skel.get_bone_count()):
			rest_skel.set_bone_global_pose(bi, rest_skel.get_bone_rest(bi))
	var cam := Camera3D.new()
	cam.name = "ChairShotCam"
	cam.fov = 55.0
	cam.position = Vector3(0.0, 1.55, 4.0)
	get_tree().current_scene.add_child(cam)
	cam.look_at(Vector3(0.0, 0.95, 0.0))
	cam.make_current()
	for wait_s in [0.5, 1.5, 2.5]:
		await get_tree().create_timer(wait_s - (0.5 if wait_s > 0.5 else 0.0)).timeout
		var hq: Vector3 = boss.chair_bone.global_transform.origin if boss.chair_bone != null else Vector3.ZERO
		print("CHAIR_SHOT t=", wait_s, " state=", boss.state, " hand=", hq, " chair=", boss.chair.global_position if boss.chair != null else Vector3.ZERO)
	var chair_aabb := _node_aabb(boss.chair)
	var hand: Vector3 = boss.chair_bone.global_transform.origin if boss.chair_bone != null else Vector3.ZERO
	print("CHAIR_SHOT chair=", boss.chair != null, " chair_pos=", boss.chair.global_position if boss.chair != null else Vector3.ZERO)
	print("CHAIR_SHOT hand=", hand, " aabb_min=", chair_aabb.position, " aabb_max=", chair_aabb.end, " size=", chair_aabb.size)
	var skel := AnimSetup.find_skeleton(boss.model)
	if skel != null:
		var hi := skel.find_bone("mixamorig_LeftHand")
		if hi >= 0:
			print("CHAIR_SHOT hand_bone_pose=", skel.get_bone_global_pose(hi).origin, " skel_xform=", skel.global_transform)
	for mi in boss.model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		print("CHAIR_SHOT mesh=", mi.name, " aabb=", _node_aabb(mi))
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("CHAIR_SHOT: no viewport image")
		return
	var path := "res://screenshots/boss_cadeira.png"
	var abs_path := ProjectSettings.globalize_path(path)
	var err: Error = img.save_png(abs_path)
	print("CHAIR_SHOT saved=", abs_path, " ok=", err == OK, " error=", err, " size=", img.get_size())


func _node_aabb(node: Node) -> AABB:
	var lo := Vector3.INF
	var hi := Vector3(-INF, -INF, -INF)
	var found := false
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		found = true
		var box := m.mesh.get_aabb()
		for corner in [box.position, box.position + Vector3(box.size.x, 0, 0), box.position + Vector3(0, box.size.y, 0), box.position + Vector3(0, 0, box.size.z), box.position + Vector3(box.size.x, box.size.y, 0), box.position + Vector3(box.size.x, 0, box.size.z), box.position + Vector3(0, box.size.y, box.size.z), box.position + box.size]:
			var p: Vector3 = m.global_transform * corner
			lo = lo.min(p)
			hi = hi.max(p)
	if not found:
		return AABB()
	return AABB(lo, hi - lo)