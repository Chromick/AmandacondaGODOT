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
	enemy = main.get_node("Balarrals")
	hud = main.get_node("Hud")
	await get_tree().process_frame
	await _run()

func _run() -> void:
	await _test_movement()
	await _test_weapon()
	await _test_light_timing()
	await _test_arc()
	await _test_melee_step_in()
	await _test_melee_anti_spam()
	await _test_combat()
	await _test_dodge()
	await _test_hadouken()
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

func _reset_combat_state() -> void:
	enemy.reset_combat()
	enemy.set_physics_process(false)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.state = 0  # IDLE
	player.state_timer = 0.0
	player.hadouken_spawned = false
	player.hadouken_cooldown_timer = 0.0
	player.attack_hitbox.monitoring = false
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.reset_animation()
	if player.locked_target != enemy:
		player._toggle_lock()

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node
	for c in node.get_children():
		var found := _find_mesh(c)
		if found != null:
			return found
	return null

func _mesh_tris(mi: MeshInstance3D) -> int:
	var m := mi.mesh
	if m == null:
		return 0
	var total := 0
	for s in m.get_surface_count():
		var arrays: Array = m.surface_get_arrays(s)
		var idx = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			total += idx.size() / 3
		else:
			total += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return total

func _arc_has_rgb() -> bool:
	var mi: MeshInstance3D = player.arc_mesh
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return false
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var cols = arrays[Mesh.ARRAY_COLOR]
	if cols == null or cols.size() == 0:
		return false
	var has_r := false
	var has_g := false
	var has_b := false
	for c in cols:
		if c.r > 0.5:
			has_r = true
		if c.g > 0.5:
			has_g = true
		if c.b > 0.5:
			has_b = true
	return has_r and has_g and has_b

func _test_weapon() -> void:
	_reset_combat_state()
	_check("Weapon bone on right hand", player.weapon_bone != null and player.weapon_bone.bone_name == &"mixamorig_RightHand", "bone=%s" % (player.weapon_bone.bone_name if player.weapon_bone != null else "none"))
	_check("Keyboard attached to hand bone", player.weapon != null and player.weapon.get_parent() == player.weapon_bone, "parent=%s" % (player.weapon.get_parent() if player.weapon != null else "none"))
	var mi: MeshInstance3D = _find_mesh(player.weapon)
	_check("Keyboard mesh present", mi != null, "mesh=%s" % (mi.name if mi != null else "none"))
	var mat: Material = null
	if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		mat = mi.mesh.surface_get_material(0)
	_check("Keyboard RGB texture kept", mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null, "mat=%s" % (mat.resource_path if mat != null else "none"))
	_check("Keyboard under 30k tris", mi != null and _mesh_tris(mi) < 30000, "tris=%d" % _mesh_tris(mi))
	_check("Keyboard scaled as weapon", player.weapon != null and is_equal_approx(player.weapon.scale.x, 0.28), "scale=%.2f" % (player.weapon.scale.x if player.weapon != null else -1.0))
	if player.weapon != null:
		_check("Keyboard world length ~0.49 m", absf(player.weapon.global_basis.x.length() - 0.49) < 0.05, "len=%.2f" % player.weapon.global_basis.x.length())
		var kb_local: AABB = mi.mesh.get_aabb()
		var kb_thick: float = player.weapon.global_basis.y.length() * kb_local.size.y
		var kb_wide: float = player.weapon.global_basis.z.length() * kb_local.size.z
		_check("Keyboard thickness ~0.07 m (0.40 of source)", absf(kb_thick - 0.070) < 0.012, "thick=%.3f" % kb_thick)
		_check("Keyboard width ~0.17 m", absf(kb_wide - 0.170) < 0.025, "width=%.3f" % kb_wide)
		var key_up: Vector3 = player.weapon.global_basis.y.normalized()
		var hand_x: Vector3 = player.weapon_bone.global_basis.x.normalized()
		_check("Keyboard key face follows hand", absf(key_up.dot(hand_x) - 1.0) < 0.12, "dot=%.2f" % key_up.dot(hand_x))
		_check("Keyboard length follows fingers", player.weapon_bone != null and player.weapon.global_basis.x.dot(player.weapon_bone.global_basis.y) > 0.8, "dot=%.2f" % player.weapon.global_basis.x.dot(player.weapon_bone.global_basis.y))
		var kb_mesh := _find_mesh(player.weapon)
		if kb_mesh != null and kb_mesh.mesh != null:
			var src := kb_mesh.mesh.get_aabb()
			var near_local := Vector3(src.position.x, (src.position.y + src.end.y) * 0.5, src.position.z)
			var near_world: Vector3 = player.weapon.global_transform * near_local
			_check("Keyboard near edge at hand", near_world.distance_to(player.weapon_bone.global_position) < 0.15, "dist=%.2f" % near_world.distance_to(player.weapon_bone.global_position))
	if player.weapon_bone != null and player.weapon != null:
		var d: float = player.weapon.global_position.distance_to(player.weapon_bone.global_position)
		_check("Keyboard held at hand", d < 0.6, "dist=%.2f" % d)
	_check("Keyboard visible in idle", player.weapon != null and player.weapon.visible, "visible=%s" % (player.weapon.visible if player.weapon != null else false))

func _hips_xz_delta(clip: StringName) -> float:
	var anim: Animation = player.anim_player.get_animation(clip)
	if anim == null:
		return -1.0
	for t in range(anim.get_track_count()):
		if anim.track_get_type(t) == 1 and str(anim.track_get_path(t)).contains("Hips"):
			var n: int = anim.track_get_key_count(t)
			if n == 0:
				return -1.0
			var a: Vector3 = anim.track_get_key_value(t, 0)
			var b: Vector3 = anim.track_get_key_value(t, n - 1)
			return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	return -1.0

func _test_arc() -> void:
	_reset_combat_state()
	enemy.global_position = Vector3(4.0, 0.0, 2.0)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player._try_attack("light")
	await get_tree().create_timer(0.45).timeout
	_check("Light arc visible in active window", player.arc_effect != null and player.arc_effect.visible, "state=%d" % player.state)
	_check("Arc mesh has RGB vertices", _arc_has_rgb(), "mesh=%s" % (player.arc_mesh.name if player.arc_mesh != null else "none"))
	var amat: Material = player.arc_mesh.material_override if player.arc_mesh != null else null
	var ok_mat := amat is StandardMaterial3D
	if ok_mat:
		var sm := amat as StandardMaterial3D
		ok_mat = sm.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and not sm.emission_enabled and sm.albedo_color.a < 0.9
	_check("Arc is translucent RGB, not white additive", ok_mat, "mat=%s" % (amat.resource_path if amat != null else "none"))
	if player.arc_mesh != null and player.arc_mesh.mesh != null:
		var aabb: AABB = player.arc_mesh.mesh.get_aabb()
		_check("Arc mesh is small (<1 m)", aabb.size.x < 1.0 and aabb.size.z < 1.0, "size=%s" % aabb.size)
	await get_tree().create_timer(0.6).timeout
	_check("Light arc hidden after active", player.arc_effect != null and not player.arc_effect.visible, "state=%d" % player.state)
	player._try_attack("heavy")
	await get_tree().create_timer(0.75).timeout
	_check("Heavy arc visible and larger", player.arc_effect != null and player.arc_effect.visible and player.arc_mesh != null and player.arc_mesh.scale.x > 1.1, "scale=%.2f" % (player.arc_mesh.scale.x if player.arc_mesh != null else -1.0))
	await get_tree().create_timer(1.0).timeout
	_check("Heavy arc hidden after active", player.arc_effect != null and not player.arc_effect.visible, "state=%d" % player.state)

func _test_melee_step_in() -> void:
	_reset_combat_state()
	enemy.global_position = Vector3(0.0, 0.0, -3.0)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.model.rotation.y = 0.0
	var light_xz := _hips_xz_delta(&"light_attack")
	var heavy_xz := _hips_xz_delta(&"heavy_attack")
	_check("Light clip Hips XZ stripped", light_xz >= 0.0 and light_xz < 0.01, "xz=%.4f" % light_xz)
	_check("Heavy clip Hips XZ stripped", heavy_xz >= 0.0 and heavy_xz < 0.01, "xz=%.4f" % heavy_xz)
	player._try_attack("light")
	var start: Vector3 = player.global_position
	await get_tree().create_timer(0.45).timeout
	var mid: Vector3 = player.global_position
	await get_tree().create_timer(0.7).timeout
	var end: Vector3 = player.global_position
	var moved := start.z - end.z
	_check("Light step-in ~0.6 m", absf(moved - 0.6) < 0.08, "moved=%.2f" % moved)
	_check("Light step-in has no return", end.z <= mid.z + 0.02, "mid=%.2f end=%.2f" % [mid.z, end.z])
	player._try_attack("heavy")
	start = player.global_position
	await get_tree().create_timer(1.9).timeout
	end = player.global_position
	moved = start.z - end.z
	_check("Heavy step-in ~0.9 m", absf(moved - 0.9) < 0.12, "moved=%.2f" % moved)
	_check("Heavy step-in has no return", end.z <= start.z + 0.02, "start=%.2f end=%.2f" % [start.z, end.z])

func _test_melee_anti_spam() -> void:
	_reset_combat_state()
	player.global_position = Vector3(0.0, 0.0, 0.0)
	enemy.global_position = Vector3(6.0, 0.0, 2.0)
	player._try_attack("light")
	var state1: int = player.state
	var stamina1: float = player.stamina
	player._try_attack("light")
	player._try_attack("heavy")
	_check("Melee cannot be spammed during active", player.state == state1 and player.state != 0, "state=%d" % player.state)
	_check("Blocked melee does not charge stamina", is_equal_approx(player.stamina, stamina1), "stam=%.1f -> %.1f" % [stamina1, player.stamina])
	await get_tree().create_timer(1.2).timeout
	_check("Melee finishes and returns to idle", player.state == 0, "state=%d" % player.state)

func _test_combat() -> void:
	enemy.set_physics_process(true)
	enemy.reset_combat()
	enemy.spawn_position = Vector3(2.9, 0.0, 0.2)
	enemy.global_position = Vector3(2.9, 0.0, 0.2)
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
	# Stationary target for the player-damage checks: no dodging/punishing.
	enemy.reset_combat()
	enemy.ai_enabled = false
	enemy.global_position = Vector3(2.9, 0.0, 0.2)
	player.global_position = Vector3(3.2, 0, 1.2)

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

	enemy.health = 40.0
	enemy.dead = false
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
	enemy.set_physics_process(false)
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

func _test_hadouken() -> void:
	_reset_combat_state()
	enemy.spawn_position = Vector3(3.0, 0.0, 0.0)
	enemy.reset_combat()
	enemy.global_position = Vector3(3.0, 0.0, 0.0)
	enemy.set_physics_process(false)
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.locked_target = enemy
	await get_tree().create_timer(0.5).timeout
	var e0: float = enemy.health
	var st0: float = player.stamina
	var ha: Animation = player.anim_player.get_animation(&"hadouken")
	_check("Hadouken animation ~1.2 s", ha != null and is_equal_approx(ha.length, 1.2),
			"len=%.2f" % (ha.length if ha != null else -1.0))
	player._try_hadouken()
	_check("Hadouken starts", player.state == 7, "state=%d" % player.state)
	_check("Hadouken costs stamina", player.stamina < st0 - 25.0, "stam=%.1f -> %.1f" % [st0, player.stamina])
	_check("Hadouken cooldown set", player.hadouken_cooldown_timer > 2.0, "cd=%.2f" % player.hadouken_cooldown_timer)
	await get_tree().create_timer(1.0).timeout
	_check("Projectile waits for extended arms", player.last_projectile == null, "proj=%s" % player.last_projectile)
	await get_tree().create_timer(0.15).timeout
	_check("Hadouken projectile spawned", player.last_projectile != null and is_instance_valid(player.last_projectile), "proj=%s" % player.last_projectile)
	if player.last_projectile != null and is_instance_valid(player.last_projectile):
		_check("Projectile flies fast", player.last_projectile.velocity.length() > 15.0, "speed=%.1f" % player.last_projectile.velocity.length())
		var d: float = player.last_projectile.global_position.distance_to(player.weapon_bone.global_position)
		_check("Projectile leaves hand", d < 2.0, "dist=%.2f" % d)
	await get_tree().create_timer(1.2).timeout
	print("HADOUKEN_DBG proj=", player.last_projectile, " proj_pos=", player.last_projectile.global_position if player.last_projectile != null else null, " boss=", enemy.global_position, " boss_hp=", enemy.health, " invuln=", enemy.is_invulnerable, " dist=", player.last_projectile.global_position.distance_to(enemy.global_position) if player.last_projectile != null else -1.0)
	_check("Hadouken hits enemy", enemy.health < e0 - 15.0, "enemy %.1f -> %.1f" % [e0, enemy.health])
	_check("Hadouken damage is single hit", enemy.health < e0 - 18.0 and enemy.health > e0 - 30.0, "delta=%.1f" % (e0 - enemy.health))
	await get_tree().create_timer(0.5).timeout
	_check("Hadouken cast ends", player.state == 0, "state=%d" % player.state)
	# The real cooldown was checked above; force it so the anti-spam check does
	# not outlast the 2.2 s cooldown inside this test.
	player.hadouken_cooldown_timer = 1.0
	var stamina_blocked: float = player.stamina
	player._try_hadouken()
	_check("Hadouken blocked by cooldown", player.state != 7 and is_equal_approx(player.stamina, stamina_blocked), "state=%d stam=%.1f" % [player.state, player.stamina])
	enemy.set_physics_process(true)

func _test_death() -> void:
	enemy.set_physics_process(true)
	enemy.reset_combat()
	enemy.spawn_position = Vector3(2.9, 0.0, 0.2)
	enemy.global_position = Vector3(2.9, 0.0, 0.2)
	enemy.set_physics_process(false)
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
	await get_tree().create_timer(3.6).timeout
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


func _test_light_timing() -> void:
	_reset_combat_state()
	var lib: AnimationLibrary = player.get("anim_player").get_animation_library(&"")
	var light: Animation = lib.get_animation(&"light_attack")
	_check("Light clip exists", light != null, "")
	if light == null:
		return
	_check("Light clip duration is 0.85 s", absf(light.length - 0.85) < 0.02, "len=%.3f" % light.length)
	_check("Light clip keeps full body tracks", light.get_track_count() == 53, "tracks=%d" % light.get_track_count())
	var keys := 0
	for t in range(light.get_track_count()):
		keys += light.track_get_key_count(t)
	_check("Light clip frame density (>1200 keys)", keys > 1200, "keys=%d" % keys)
	var hips_xz := _track_xz_delta(light, "Hips")
	_check("Light clip is in-place (Hips XZ ~0)", hips_xz < 0.01, "xz=%.4f" % hips_xz)
	var prof := _profile_arm(light, "RightForeArm")
	_check("Light impact inside active window", prof.peak_t >= 0.26 and prof.peak_t <= 0.60, "peak=%.3f (active 0.28-0.58)" % prof.peak_t)
	_check("Light attack has no freeze (low window < 0.15 s)", prof.low_s < 0.15, "low=%.3f peak=%.1f rad/s" % [prof.low_s, prof.peak_speed])
	_check("Light swing is one continuous pass", prof.peak_t > 0.20 and prof.peak_t < 0.75, "peak=%.3f" % prof.peak_t)
	player._try_attack("light")
	_check("Player light timings total 0.85 s", absf(player.attack_prep + player.attack_active + player.attack_recovery - 0.85) < 0.01,
		"%.2f+%.2f+%.2f" % [player.attack_prep, player.attack_active, player.attack_recovery])
	_check("Player active window covers impact", player.attack_prep <= prof.peak_t and prof.peak_t <= player.attack_prep + player.attack_active,
		"peak=%.3f win=%.2f-%.2f" % [prof.peak_t, player.attack_prep, player.attack_prep + player.attack_active])
	player.state = player.State.IDLE
	player.state_timer = 0.0

func _track_xz_delta(anim: Animation, bone: String) -> float:
	for t in range(anim.get_track_count()):
		if not str(anim.track_get_path(t)).contains(bone):
			continue
		var n := anim.track_get_key_count(t)
		if n < 2:
			return -1.0
		var a: Variant = anim.track_get_key_value(t, 0)
		var b: Variant = anim.track_get_key_value(t, n - 1)
		if a is Vector3 and b is Vector3:
			return Vector2((a as Vector3).x, (a as Vector3).z).distance_to(Vector2((b as Vector3).x, (b as Vector3).z))
		if a is Transform3D and b is Transform3D:
			return Vector2((a as Transform3D).origin.x, (a as Transform3D).origin.z).distance_to(Vector2((b as Transform3D).origin.x, (b as Transform3D).origin.z))
	return -1.0

func _profile_arm(anim: Animation, bone: String) -> Dictionary:
	var t := -1
	for i in range(anim.get_track_count()):
		if str(anim.track_get_path(i)).contains(bone):
			t = i
			break
	if t < 0:
		return {"peak_t": -1.0, "peak_speed": 0.0, "low_s": 99.0}
	var keys: Array = []
	for k in range(anim.track_get_key_count(t)):
		keys.append([anim.track_get_key_time(t, k), anim.track_get_key_value(t, k)])
	var fps := 120.0
	var steps := maxi(2, int(ceil(anim.length * fps)))
	var prev: Variant = null
	var speeds: Array[float] = []
	for i in range(steps + 1):
		var time := anim.length * float(i) / float(steps)
		var v: Variant = _sample_keys(keys, time)
		if prev != null and v != null:
			var ang := 0.0
			if prev is Quaternion and v is Quaternion:
				ang = acos(clampf(absf((prev as Quaternion).dot(v as Quaternion)), -1.0, 1.0)) * 2.0
			elif prev is Transform3D and v is Transform3D:
				ang = acos(clampf(absf((prev as Transform3D).basis.get_rotation_quaternion().dot((v as Transform3D).basis.get_rotation_quaternion())), -1.0, 1.0)) * 2.0
			speeds.append(ang * fps)
		prev = v
	var peak_i := 0
	var longest := 0
	var cur := 0
	for i in range(speeds.size()):
		if speeds[i] > speeds[peak_i]:
			peak_i = i
		if speeds[i] < 0.35:
			cur += 1
			longest = maxi(longest, cur)
		else:
			cur = 0
	return {"peak_t": anim.length * float(peak_i) / float(speeds.size()), "peak_speed": speeds[peak_i], "low_s": float(longest) / fps}

func _sample_keys(keys: Array, time: float) -> Variant:
	if keys.is_empty():
		return null
	if time <= float(keys[0][0]):
		return keys[0][1]
	if time >= float(keys[-1][0]):
		return keys[-1][1]
	for i in range(keys.size() - 1):
		var t0: float = keys[i][0]
		var t1: float = keys[i + 1][0]
		if time >= t0 and time <= t1:
			var a: Variant = keys[i][1]
			var b: Variant = keys[i + 1][1]
			var f := (time - t0) / maxf(0.0001, t1 - t0)
			if a is Quaternion and b is Quaternion:
				return (a as Quaternion).slerp(b, f)
			if a is Transform3D and b is Transform3D:
				return Transform3D((a as Transform3D).basis.slerp((b as Transform3D).basis, f), (a as Transform3D).origin.lerp((b as Transform3D).origin, f))
			if a is Vector3 and b is Vector3:
				return (a as Vector3).lerp(b, f)
			return b
	return keys[-1][1]
