extends Node

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--visual-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	var player = main.get_node("Player")
	var enemy = main.get_node("TestTarget")
	enemy.reset_combat()
	player.global_position = Vector3(0, 0, 0)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	if player.locked_target != enemy:
		player._toggle_lock()
	await get_tree().create_timer(1.0).timeout
	player._try_attack("heavy")
	await get_tree().create_timer(0.6).timeout
	enemy.take_damage(12.0)
	await get_tree().create_timer(0.5).timeout
	var cam = player.get_node("CameraPivot/CameraPitch/Camera3D")
	print("CAM_POS=", cam.global_position, " FWD=", -cam.global_transform.basis.z)
	print("ENEMY_SCREEN=", cam.unproject_position(enemy.global_position))
	print("PLAYER_SCREEN=", cam.unproject_position(player.global_position))
	print("VISUAL_READY player=%s enemy=%s locked=%s enemy_state=%d player_state=%d enemy_anim=%s player_anim=%s" % [player.global_position, enemy.global_position, player.locked_target == enemy, enemy.state, player.state, enemy.anim_playback.get_current_node(), player.anim_playback.get_current_node()])
	get_tree().quit(0)
