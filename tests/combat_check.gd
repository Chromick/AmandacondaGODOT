extends Node

var player
var enemy
var hud
var failures: Array[String] = []
var lines: Array[String] = []

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--combat-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node("Player")
	enemy = main.get_node("TestTarget")
	hud = main.get_node("Hud")
	await get_tree().process_frame
	await _run()

func _run() -> void:
	await _test_movement()
	await _test_combat()
	await _test_dodge()
	await _test_death()
	await _test_stamina_regen()
	if failures.is_empty():
		print("COMBAT_TEST: ALL PASS")
		print("COMBAT_RESULTS:")
		for line in lines:
			print(line)
		get_tree().quit(0)
	else:
		print("COMBAT_TEST: FAILURES=", failures.size())
		for failure in failures:
			print(" - ", failure)
		get_tree().quit(1)

func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		var line := "PASS | " + label + " | " + detail
		lines.append(line)
		print(line)
	else:
		failures.append(label)
		var line := "FAIL | " + label + " | " + detail
		lines.append(line)
		print(line)

func _test_movement() -> void:
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	if player.locked_target != null:
		player._toggle_lock()
	player.get("camera_pivot").rotation.y = 0.0
	player.get("camera_pitch").rotation.x = 0.0
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0).timeout
	var w_pos: Vector3 = player.global_position
	Input.action_release("move_forward")
	Input.action_press("move_backward")
	await get_tree().create_timer(1.0).timeout
	var s_pos: Vector3 = player.global_position
	Input.action_release("move_backward")
	_check("W moves away from camera (Z decreases)", w_pos.z < -2.0, "W_Z=%.2f" % w_pos.z)
	_check("S moves toward camera (Z increases)", s_pos.z > w_pos.z + 1.0, "S_Z=%.2f W_Z=%.2f" % [s_pos.z, w_pos.z])
	player.global_position = Vector3.ZERO

func _test_combat() -> void:
	enemy.reset_combat()
	player.global_position = Vector3(3.2, 0, 1.2)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	if player.locked_target != enemy:
		player._toggle_lock()
	await get_tree().create_timer(0.6).timeout
	_check("Lock-on targets enemy", player.locked_target == enemy, str(player.locked_target))

	var saw_telegraph := false
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline and not saw_telegraph:
		await get_tree().process_frame
		if enemy.state == 1:
			saw_telegraph = true
			_check("Enemy telegraph visual is on", enemy.telegraph_mesh.visible, "state=1")
			break
	_check("Enemy enters telegraph state", saw_telegraph, "state=%d" % enemy.state)

	var e0: float = enemy.health
	player._try_attack("light")
	await get_tree().create_timer(1.0).timeout
	_check("Light attack damages enemy", enemy.health < e0 - 5.0, "enemy %.1f -> %.1f" % [e0, enemy.health])
	_check("Light attack costs stamina", player.stamina < player.max_stamina - 1.0, "stamina=%.1f" % player.stamina)

	await get_tree().process_frame
	_check("HUD enemy bar visible and synced", hud.enemy_bar.visible and absf(hud.enemy_bar.value - enemy.health) < 1.0, "hud=%.1f enemy=%.1f" % [hud.enemy_bar.value, enemy.health])

	var e1: float = enemy.health
	player._try_attack("heavy")
	await get_tree().create_timer(1.8).timeout
	_check("Heavy attack damages enemy", enemy.health < e1 - 10.0, "enemy %.1f -> %.1f" % [e1, enemy.health])

	var guard := 0
	while enemy.health > 0.0 and guard < 12:
		player._try_attack("light")
		await get_tree().create_timer(0.95).timeout
		guard += 1
	await get_tree().process_frame
	_check("Enemy dies to player attacks", enemy.dead and enemy.health <= 0.0, "health=%.1f dead=%s" % [enemy.health, str(enemy.dead)])
	await get_tree().create_timer(0.3).timeout
	_check("HUD enemy bar hides on death", not hud.enemy_bar.visible, "visible=%s" % str(hud.enemy_bar.visible))

func _test_dodge() -> void:
	enemy.reset_combat()
	player.global_position = Vector3(3.2, 0, 1.2)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = false
	player.invuln_timer = 0.0
	if player.locked_target != null:
		player._toggle_lock()
	await get_tree().create_timer(0.5).timeout
	var hp: float = player.health
	player._try_dodge(Vector3.FORWARD)
	await get_tree().create_timer(0.25).timeout
	_check("Dodge grants i-frames", player.is_invulnerable, "invuln=%s" % str(player.is_invulnerable))
	player.take_damage(12.0)
	_check("Dodge i-frames block damage", is_equal_approx(player.health, hp), "health=%.1f" % player.health)
	await get_tree().create_timer(0.6).timeout
	_check("Dodge ends and i-frames expire", not player.is_invulnerable, "invuln=%s" % str(player.is_invulnerable))

func _test_death() -> void:
	enemy.reset_combat()
	enemy.health = 40.0
	enemy.dead = false
	player.global_position = Vector3(3.2, 0, 1.2)
	player.velocity = Vector3.ZERO
	player.health = 20.0
	player.stamina = player.max_stamina
	player.is_invulnerable = false
	player.invuln_timer = 0.0
	if player.locked_target != null:
		player._toggle_lock()
	await get_tree().create_timer(0.5).timeout
	player.take_damage(12.0)
	player.take_damage(12.0)
	_check("Player death triggers", player.dead, "dead=%s health=%.1f" % [str(player.dead), player.health])
	await get_tree().create_timer(2.5).timeout
	_check("Player respawns at checkpoint", not player.dead and is_equal_approx(player.health, player.max_health), "health=%.1f pos=%s" % [player.health, player.global_position])
	_check("Enemy resets after player death", not enemy.dead and is_equal_approx(enemy.health, enemy.max_health), "enemy health=%.1f dead=%s" % [enemy.health, str(enemy.dead)])
	_check("Player respawns at origin", player.global_position.length() < 1.0, "pos=%s" % player.global_position)
	await get_tree().create_timer(0.4).timeout
	_check("HUD player bars synced after respawn", absf(hud.hp_bar.value - player.health) < 1.0 and absf(hud.stamina_bar.value - player.stamina) < 1.0, "hp=%.1f stam=%.1f" % [hud.hp_bar.value, hud.stamina_bar.value])

func _test_stamina_regen() -> void:
	player.global_position = Vector3.ZERO
	player.stamina = 100.0
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0).timeout
	var drained: float = player.stamina
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check("Sprint drains stamina", drained < 95.0, "stamina=%.1f" % drained)
	await get_tree().create_timer(2.0).timeout
	_check("Stamina regenerates standing still", player.stamina > drained + 5.0, "drained=%.1f now=%.1f" % [drained, player.stamina])
	player.stamina = 0.0
	player._try_attack("light")
	player._try_attack("heavy")
	player._try_dodge(Vector3.FORWARD)
	_check("No stamina: attacks/dodge blocked", player.state == 0 and player.stamina == 0.0, "state=%d stam=%.1f" % [player.state, player.stamina])
