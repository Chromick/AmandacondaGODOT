extends Node3D

func _ready() -> void:
	print("Amandaconda — mundo carregado.")
	if OS.get_cmdline_user_args().has("--mixamo-shots"):
		await _mixamo_shots()
	if OS.get_cmdline_user_args().has("--weapon-shot"):
		await _weapon_shots()

# Direct viewport capture for the Mixamo integration (no movie/ffmpeg).
func _mixamo_shots() -> void:
	await get_tree().create_timer(2.0).timeout
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		player = get_node_or_null("Player")
	if player == null:
		push_error("SHOTS: player not found")
		get_tree().quit(1)
		return
	# Isolate the capture from the enemy/AI so the frames show pure idle/walk.
	var test_target := get_node_or_null("TestTarget")
	if test_target != null:
		test_target.set_physics_process(false)
		test_target.set_process(false)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(false)
		e.set_process(false)
	player.set("block_held", false)
	player.set("state", 0) # IDLE
	player.set("state_timer", 0.0)
	player.reset_animation()
	await get_tree().create_timer(1.0).timeout
	_capture("res://screenshots/mixamo_idle.png")
	Input.action_press("move_forward")
	await get_tree().create_timer(1.5).timeout
	_capture("res://screenshots/mixamo_walk.png")
	Input.action_release("move_forward")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()

# Weapon/attack screenshot: keyboard on the right hand + RGB melee arc.
# Direct viewport capture, no movie/ffmpeg.
func _weapon_shots() -> void:
	await get_tree().create_timer(2.0).timeout
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		player = get_node_or_null("Player")
	if player == null:
		push_error("WEAPON_SHOT: player not found")
		get_tree().quit(1)
		return
	var test_target := get_node_or_null("TestTarget")
	if test_target != null:
		test_target.set_physics_process(false)
		test_target.set_process(false)
	player.set("block_held", false)
	player.set("state", 0)  # IDLE
	player.set("state_timer", 0.0)
	player.reset_animation()
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	# Three-quarter front view, close enough to read the keyboard in the right hand.
	player.set("camera_yaw_target", PI * 0.75)
	player.set("camera_pitch_target", 0.12)
	player.set("camera_distance", 3.4)
	var key_light := OmniLight3D.new()
	key_light.name = "WeaponKeyLight"
	key_light.position = Vector3(3.5, 4.0, -4.5)
	key_light.light_color = Color(1.0, 0.9, 0.78)
	key_light.light_energy = 6.0
	key_light.omni_range = 24.0
	key_light.shadow_enabled = false
	add_child(key_light)
	await get_tree().create_timer(1.5).timeout
	_capture("res://screenshots/weapon_idle.png")
	player._try_attack("heavy")
	await get_tree().create_timer(0.75).timeout  # heavy active window: 0.60-0.85
	_capture("res://screenshots/weapon_heavy.png")
	await get_tree().create_timer(1.2).timeout
	get_tree().quit()

func _capture(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("SHOTS: no viewport image for " + path)
		return
	var ok: bool = img.save_png(path)
	print("SHOTS saved ", path, " ok=", ok, " size=", img.get_size())
