extends Node

var player: Node3D

func _ready() -> void:
	await get_tree().process_frame
	player = get_tree().current_scene.get_node("Player")
	print("MOV_CHECK start=", player.global_position)
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0).timeout
	print("MOV_CHECK W_1s=", player.global_position)
	Input.action_release("move_forward")
	Input.action_press("move_backward")
	await get_tree().create_timer(1.0).timeout
	print("MOV_CHECK S_1s=", player.global_position)
	Input.action_release("move_backward")
	get_tree().quit()
