extends Node

func _ready() -> void:
	_ensure("move_forward", [KEY_W])
	_ensure("move_backward", [KEY_S])
	_ensure("move_left", [KEY_A])
	_ensure("move_right", [KEY_D])
	_ensure("sprint", [KEY_SHIFT])
	_ensure("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_ensure("lock_on", [KEY_TAB], [4])
	_ensure("attack_light", [], [], [MOUSE_BUTTON_LEFT])
	_ensure("attack_heavy", [], [], [MOUSE_BUTTON_RIGHT])
	_ensure("dodge", [KEY_C], [JOY_BUTTON_B])
	_ensure("interact", [KEY_F], [JOY_BUTTON_X])
	_ensure("heal", [KEY_Q], [JOY_BUTTON_DPAD_DOWN])

func _ensure(action: String, keys: Array = [], buttons: Array = [], mouse: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
	for button in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)
	for btn in mouse:
		var ev := InputEventMouseButton.new()
		ev.button_index = btn
		ev.pressed = true
		InputMap.action_add_event(action, ev)
