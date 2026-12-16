extends CharacterBody3D

@export var walk_speed := 3.0
@export var run_speed := 5.5
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.0025
@export var gravity := 18.0

var camera_pivot: Node3D
var camera_pitch: Node3D
var model: Node3D
var locked_target: Node3D

func _ready() -> void:
	camera_pivot = $CameraPivot
	camera_pitch = $CameraPivot/CameraPitch
	model = $Model
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if locked_target == null:
			camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
			camera_pitch.rotate_x(-event.relative.y * mouse_sensitivity)
			camera_pitch.rotation.x = clampf(camera_pitch.rotation.x, -0.35, 1.25)
	elif event.is_action_pressed("lock_on"):
		_toggle_lock()

func _toggle_lock() -> void:
	if locked_target != null:
		locked_target = null
		return
	var best: Node3D = null
	var best_sq := 30.0 * 30.0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and node != self:
			var d: float = node.global_position.distance_squared_to(global_position)
			if d < best_sq:
				best_sq = d
				best = node
	locked_target = best

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if Input.get_connected_joypads().has(0):
		var stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			-Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		)
		if stick.length() > 0.2:
			input_dir = input_dir.move_toward(stick.normalized(), delta * 12.0)

	var yaw := camera_pivot.rotation.y
	if locked_target != null:
		var to_target := locked_target.global_position - global_position
		var flat := Vector2(to_target.x, to_target.z)
		if flat.length() > 0.1:
			yaw = atan2(-to_target.x, -to_target.z)
			var pitch_target := clampf(atan2(to_target.y, flat.length()), -0.35, 1.25)
			camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
			camera_pitch.rotation.x = lerp(camera_pitch.rotation.x, pitch_target, 1.0 - exp(-8.0 * delta))

	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-forward.z, 0.0, forward.x)
	var direction := forward * input_dir.y + right * input_dir.x
	if direction.length() > 1.0:
		direction = direction.normalized()

	var speed := run_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	move_and_slide()

	if direction.length() > 0.1:
		var target_y_rot := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_y_rot, 1.0 - exp(-14.0 * delta))
