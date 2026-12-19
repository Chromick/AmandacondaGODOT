extends Node

func _ready() -> void:
	_ensure("move_forward", [KEY_W])
	_ensure("move_backward", [KEY_S])
	_ensure("move_left", [KEY_A])
	_ensure("move_right", [KEY_D])
	_ensure("sprint", [KEY_SHIFT])
	_ensure("lock_on", [KEY_TAB], [4], [MOUSE_BUTTON_MIDDLE])
	_ensure("attack_light", [KEY_J], [], [MOUSE_BUTTON_LEFT])
	_ensure("attack_heavy", [KEY_L], [], [MOUSE_BUTTON_RIGHT])
	_ensure("jump", [KEY_SPACE])
	_ensure("dodge", [KEY_CTRL, KEY_K])  # Ctrl is the primary roll key; K kept as an alias.
	_ensure("block", [KEY_C])
	_ensure("hadouken", [KEY_F])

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
