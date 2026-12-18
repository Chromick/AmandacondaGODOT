extends Node

# Renderização do vídeo de validação da Etapa 1 (movimento/correr/pular).
# Uso: Godot --write-movie <avi> --fixed-fps 60 -- --screenshot-test
# O teste encerra sozinho; o ffmpeg extrai os frames pedidos.

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--screenshot-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	var player = main.get_node("Player")
	var enemy = main.get_node("TestTarget")
	enemy.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.set("camera_yaw_target", 0.0)
	player.set("camera_pitch_target", 0.0)
	player.set("camera_distance", 3.2)
	player.get("camera_pivot").rotation.y = 0.0
	player.get("camera_pitch").rotation.x = 0.0
	# Light de validação: a cena-base é noturna e o personagem ficaria muito escuro.
	for i in 2:
		var shot_light := OmniLight3D.new()
		shot_light.name = "ShotLight_%d" % i
		shot_light.position = Vector3(0.0, 4.0, -3.0 - i * 9.0)
		shot_light.light_color = Color(1.0, 0.82, 0.62)
		shot_light.light_energy = 8.0
		shot_light.omni_range = 22.0
		main.add_child(shot_light)
	await get_tree().create_timer(0.6).timeout

	Input.action_press("move_forward")
	await get_tree().create_timer(1.2).timeout
	print("SHOT walk pos=", player.global_position, " blend=", player.locomotion_blend)
	Input.action_release("move_forward")
	await get_tree().create_timer(0.2).timeout

	Input.action_press("move_forward")
	Input.action_press("sprint")
	await get_tree().create_timer(1.2).timeout
	print("SHOT run pos=", player.global_position, " blend=", player.locomotion_blend)
	Input.action_release("sprint")
	await get_tree().create_timer(0.2).timeout

	Input.action_press("jump")
	await get_tree().create_timer(0.45).timeout
	print("SHOT jump pos=", player.global_position, " blend=", player.locomotion_blend)
	Input.action_release("jump")
	await get_tree().create_timer(0.9).timeout
	Input.action_release("move_forward")
	print("SHOT land pos=", player.global_position, " blend=", player.locomotion_blend)
	await get_tree().create_timer(0.4).timeout

	# Plato hero: câmera vai para o lado para mostrar o personagem de perfil.
	player.set("camera_yaw_target", PI * 0.5)
	await get_tree().create_timer(1.2).timeout
	print("SHOT hero pos=", player.global_position, " cam=", player.get_node("CameraPivot/CameraPitch/Camera3D").global_position)
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()