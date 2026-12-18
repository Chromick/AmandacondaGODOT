extends CharacterBody3D

const AnimSetup := preload("res://scripts/anim/anim_setup.gd")

enum State { IDLE, LIGHT, HEAVY, DODGE, AIR, DEAD }

@export var mouse_sensitivity := 0.0025
@export var camera_distance: float = 4.5
@export var gravity := 18.0

var camera_pivot: Node3D
var camera_pitch: Node3D
var model: Node3D
var attack_hitbox: Area3D
var anim_tree: AnimationTree
var anim_player: AnimationPlayer
var anim_playback: AnimationNodeStateMachinePlayback

var locked_target: Node3D
var checkpoint_position := Vector3.ZERO

var health: float
var max_health: float
var stamina: float
var max_stamina: float

var state: State = State.IDLE
var state_timer: float = 0.0
var attack_prep: float = 0.0
var attack_active: float = 0.0
var attack_recovery: float = 0.0
var attack_damage: float = 0.0
var hit_applied: bool = false
var dodge_direction := Vector3.ZERO

var invuln_timer: float = 0.0
var invuln_pending: float = 0.0
var is_invulnerable: bool = false

var dead: bool = false
var balance: Dictionary = {}
var walk_speed: float = 3.0
var run_speed: float = 5.5
var dodge_speed: float = 7.0
var sprint_drain: float = 8.0
var regen_delay: float = 0.8
var stamina_delay: float = 0.0

var camera: Camera3D
var camera_yaw_target: float = 0.0
var camera_pitch_target: float = 0.0
var jump_velocity: float = 6.0
var fall_gravity_multiplier: float = 1.8
var coyote_time: float = 0.12
var jump_buffer_time: float = 0.12
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var locomotion_blend: float = 0.0
var pose: Node3D
var squash_timer: float = 0.0

func _ready() -> void:
	camera_pivot = $CameraPivot
	camera_pitch = $CameraPivot/CameraPitch
	model = $Model
	# Pose node: procedural lean/squash applied to the visual only, never to the capsule.
	pose = Node3D.new()
	pose.name = "Pose"
	$Model.add_child(pose)
	$Model/Visual.reparent(pose)
	attack_hitbox = $Model/AttackHitbox
	await get_tree().process_frame
	_spawn_model("PlayerModel", "res://assets/models/Player_hoodie_old.glb", 1.7568)
	_animations()
	balance = Balance.player()
	max_health = float(balance.get("max_health", 100.0))
	max_stamina = float(balance.get("max_stamina", 100.0))
	health = max_health
	stamina = max_stamina
	walk_speed = float(balance.get("walk_speed", 3.0))
	run_speed = float(balance.get("run_speed", 5.5))
	dodge_speed = float(balance.get("dodge_speed", 7.0))
	sprint_drain = float(balance.get("sprint_drain", 8.0))
	regen_delay = float(balance.get("stamina_regen_delay", 0.8))
	jump_velocity = float(balance.get("jump_velocity", 6.0))
	fall_gravity_multiplier = float(balance.get("fall_gravity_multiplier", 1.8))
	coyote_time = float(balance.get("coyote_time", 0.12))
	jump_buffer_time = float(balance.get("jump_buffer_time", 0.12))
	camera = $CameraPivot/CameraPitch/Camera3D
	camera_yaw_target = camera_pivot.rotation.y
	camera_pitch_target = camera_pitch.rotation.x
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body)

func _spawn_model(node_name: String, glb_path: String, scale_value: float) -> Node3D:
	var packed: PackedScene = load(glb_path)
	if packed == null:
		push_error("PLAYER: failed to load " + glb_path)
		return null
	var root: Node3D = packed.instantiate()
	root.name = node_name
	root.rotation.y = PI
	root.scale = Vector3.ONE * scale_value
	$Model/Pose/Visual.add_child(root)
	var anim_player := AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	anim_player.root_node = NodePath("..")
	root.add_child(anim_player)
	var anim_tree := AnimationTree.new()
	anim_tree.name = "AnimationTree"
	anim_tree.anim_player = NodePath("AnimationPlayer")
	anim_tree.root_node = NodePath("..")
	anim_tree.active = true
	root.add_child(anim_tree)
	return root

func _animations() -> void:
	var model_root: Node3D = $Model/Pose/Visual/PlayerModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	var mesh := AnimSetup.find_skinned_mesh(model_root)
	print("PLAYER_ANIM model=", model_root, " skel=", skeleton, " bones=", skeleton.get_bone_count() if skeleton else -1, " mesh=", mesh, " skin=", mesh.get("skin") if mesh else null, " children=", model_root.get_children().map(func(n: Node) -> String: return String(n.name)), " visual_children=", model_root.get_parent().get_children().map(func(n: Node) -> String: return String(n.name)))
	if skeleton == null:
		push_error("PLAYER_ANIM: Skeleton3D not found under " + str(model_root.get_path()))
		return
	anim_player = model_root.get_node("AnimationPlayer") as AnimationPlayer
	anim_tree = model_root.get_node("AnimationTree") as AnimationTree
	anim_playback = AnimSetup.build(skeleton, anim_player, anim_tree, "Player")
	AnimSetup.bind_finished(anim_player, anim_tree, anim_playback, func() -> bool: return not is_on_floor() and (state == State.IDLE or state == State.AIR))

func reset_animation() -> void:
	AnimSetup.reset_animation(anim_tree, anim_playback)
	squash_timer = 0.0
	if pose != null:
		pose.scale = Vector3.ONE
		pose.rotation.x = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if locked_target == null:
			camera_yaw_target = wrapf(camera_yaw_target - event.relative.x * mouse_sensitivity, -PI, PI)
			camera_pitch_target = clampf(camera_pitch_target - event.relative.y * mouse_sensitivity, -0.35, 0.6)
	elif event.is_action_pressed("lock_on"):
		_toggle_lock()

func _toggle_lock() -> void:
	if locked_target != null:
		locked_target = null
		return
	var best: Node3D = null
	var best_sq := 30.0 * 30.0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node3D and node != self and node.get("dead") != true:
			var d: float = node.global_position.distance_squared_to(global_position)
			if d < best_sq:
				best_sq = d
				best = node
	locked_target = best

func _physics_process(delta: float) -> void:
	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= gravity * delta
		move_and_slide()
		return

	var was_airborne := not is_on_floor()

	if state != State.IDLE and state != State.AIR:
		state_timer -= delta
		if state_timer <= 0.0:
			_end_state()

	if is_invulnerable:
		invuln_timer -= delta
		if invuln_timer <= 0.0:
			is_invulnerable = false
			invuln_timer = 0.0
	if invuln_pending > 0.0:
		invuln_pending -= delta
		if invuln_pending <= 0.0:
			is_invulnerable = true
			invuln_timer = float(balance.get("dodge_iframes_duration", 0.3))

	_update_camera(delta)

	var input_dir := Input.get_vector("move_left", "move_right", "move_backward", "move_forward")
	if Input.get_connected_joypads().has(0):
		var stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			-Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		)
		if stick.length() > 0.2:
			input_dir = input_dir.move_toward(stick.normalized(), delta * 12.0)

	if locked_target != null:
		if not is_instance_valid(locked_target):
			locked_target = null
		else:
			var to_target := locked_target.global_position - global_position
			var flat := Vector2(to_target.x, to_target.z)
			if flat.length() > 0.1:
				camera_yaw_target = atan2(-to_target.x, -to_target.z)
				camera_pitch_target = clampf(atan2(to_target.y, flat.length()), -0.35, 0.6)

	var yaw := camera_pivot.rotation.y
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-forward.z, 0.0, forward.x)
	var direction := forward * input_dir.y + right * input_dir.x
	if direction.length() > 1.0:
		direction = direction.normalized()

	# Gravity. Falling uses a stronger multiplier for a snappier descent.
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		var g := gravity
		if velocity.y < 0.0:
			g *= fall_gravity_multiplier
		velocity.y -= g * delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if state == State.DODGE:
		var ddir := dodge_direction if dodge_direction.length() > 0.1 else direction
		velocity.x = ddir.x * dodge_speed
		velocity.z = ddir.z * dodge_speed
	elif state == State.AIR:
		# Keep momentum when there is no input; steer while airborne.
		if direction.length() > 0.1:
			var air_speed := run_speed if (Input.is_action_pressed("sprint") and stamina > 0.1) else walk_speed
			velocity.x = direction.x * air_speed
			velocity.z = direction.z * air_speed
	else:
		var sprinting := Input.is_action_pressed("sprint") and direction.length() > 0.1 and stamina > 0.1
		_update_stamina(delta, sprinting)
		var speed := run_speed if sprinting and stamina > 0.1 else walk_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

	var jumped := false
	if state == State.IDLE and jump_buffer_timer > 0.0 and (is_on_floor() or coyote_timer > 0.0):
		velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		state = State.AIR
		state_timer = 0.0
		jumped = true
		AnimSetup.enter_air(anim_tree)

	if state == State.LIGHT or state == State.HEAVY:
		var elapsed := (attack_prep + attack_active + attack_recovery) - state_timer
		if elapsed >= attack_prep and elapsed < attack_prep + attack_active:
			attack_hitbox.monitoring = true
			if not hit_applied:
				for body in attack_hitbox.get_overlapping_bodies():
					if body.is_in_group("enemy") and body.has_method("take_damage"):
						body.take_damage(attack_damage)
						hit_applied = true
						break
		else:
			attack_hitbox.monitoring = false

	if locked_target != null and is_instance_valid(locked_target):
		var to_target := locked_target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() > 0.1:
			var target_y_rot := atan2(-to_target.x, -to_target.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_y_rot, 1.0 - exp(-14.0 * delta))
	elif direction.length() > 0.1:
		var target_y_rot := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_y_rot, 1.0 - exp(-14.0 * delta))

	if state == State.IDLE and not jumped:
		if Input.is_action_just_pressed("attack_light"):
			_try_attack("light")
		elif Input.is_action_just_pressed("attack_heavy"):
			_try_attack("heavy")
		elif Input.is_action_just_pressed("dodge"):
			_try_dodge(direction)

	_update_locomotion(delta, Vector2(velocity.x, velocity.z).length())
	move_and_slide()
	if was_airborne and is_on_floor():
		_land()
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0

func _update_camera(delta: float) -> void:
	if camera == null or camera_pivot == null or camera_pitch == null:
		return
	camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, camera_yaw_target, 1.0 - exp(-14.0 * delta))
	camera_pitch.rotation.x = lerp(camera_pitch.rotation.x, camera_pitch_target, 1.0 - exp(-18.0 * delta))

	# Smooth the camera rig behind the player so movement doesn't jitter the view.
	var pivot_target := global_position + Vector3(0.0, 1.5, 0.0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(pivot_target, 1.0 - exp(-16.0 * delta))

	# Pull the camera in if geometry (especially the floor) is between it and the pivot.
	var pivot_pos := camera_pivot.global_position
	var desired_world := camera_pitch.global_position + (camera_pitch.global_basis * Vector3(0.0, 0.4, camera_distance))
	var dir := desired_world - pivot_pos
	var query := PhysicsRayQueryParameters3D.create(pivot_pos, desired_world, 1, [self.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var safe_world := desired_world
	if not hit.is_empty():
		var hit_position: Vector3 = hit.get("position", pivot_pos)
		var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO)
		safe_world = pivot_pos + dir * hit_position.distance_to(pivot_pos)
		if hit_normal.y > 0.5:
			safe_world.y = maxf(safe_world.y, hit_position.y + 0.35)
	if safe_world.y < 0.35:
		safe_world.y = 0.35
	camera.position = camera_pitch.global_basis.inverse() * (safe_world - camera_pitch.global_position)

# Procedural airborne pose (no jump clip yet): forward lean + squash/stretch.
# The Pose node is a child of Model, so the animation tree still drives the bones.
func _process(delta: float) -> void:
	if pose == null:
		return
	if dead:
		pose.scale = Vector3.ONE
		pose.rotation.x = lerp_angle(pose.rotation.x, 0.0, 1.0 - exp(-10.0 * delta))
		return
	var squash_f := 0.0
	if squash_timer > 0.0:
		squash_timer = maxf(0.0, squash_timer - delta)
		var k := clampf(squash_timer / 0.18, 0.0, 1.0)
		squash_f = k * k * (3.0 - 2.0 * k)
	var stretch := 0.0
	if not is_on_floor() and velocity.y > 1.0:
		stretch = clampf((velocity.y - 1.0) / 5.0, 0.0, 1.0) * 0.05
	pose.scale = Vector3(
		1.0 + 0.10 * squash_f - stretch * 0.6,
		maxf(0.7, 1.0 - 0.12 * squash_f + stretch),
		1.0 + 0.10 * squash_f - stretch * 0.6
	)
	var target_lean := 0.0
	if not is_on_floor():
		target_lean = 0.10 if velocity.y > 0.0 else 0.18
	pose.rotation.x = lerp_angle(pose.rotation.x, target_lean, 1.0 - exp(-10.0 * delta))

func _land() -> void:
	state = State.IDLE
	state_timer = 0.0
	squash_timer = 0.18
	velocity.y = 0.0
	AnimSetup.enter_locomotion(anim_tree)

func _update_locomotion(delta: float, planar_speed: float) -> void:
	if anim_tree == null:
		return
	var target := 0.0
	if state == State.IDLE or state == State.AIR:
		if planar_speed > run_speed * 0.85:
			target = 2.0
		elif planar_speed > walk_speed * 0.5:
			target = 1.0
	locomotion_blend = lerpf(locomotion_blend, target, 1.0 - exp(-12.0 * delta))
	AnimSetup.set_locomotion(anim_tree, locomotion_blend)

func _update_stamina(delta: float, sprinting: bool) -> void:
	if state != State.IDLE:
		stamina_delay = maxf(stamina_delay, regen_delay)
		return
	if sprinting:
		stamina = maxf(0.0, stamina - sprint_drain * delta)
		stamina_delay = maxf(stamina_delay, regen_delay)
	else:
		stamina_delay -= delta
		if stamina_delay <= 0.0 and stamina < max_stamina:
			stamina = minf(max_stamina, stamina + float(balance.get("stamina_regen", 12.0)) * delta)

func _try_attack(kind: String) -> void:
	if state != State.IDLE:
		return
	var key := "light_attack" if kind == "light" else "heavy_attack"
	var data: Dictionary = balance.get(key, {})
	var cost := float(data.get("stamina_cost", 0.0))
	if stamina < cost:
		return
	stamina -= cost
	state = State.LIGHT if kind == "light" else State.HEAVY
	attack_prep = float(data.get("prep", 0.35))
	attack_active = float(data.get("active", 0.15))
	attack_recovery = float(data.get("recovery", 0.35))
	state_timer = attack_prep + attack_active + attack_recovery
	attack_damage = float(data.get("damage", 0.0))
	hit_applied = false
	attack_hitbox.monitoring = false
	AnimSetup.start_action(anim_tree, kind)

func _try_dodge(direction: Vector3) -> void:
	if state != State.IDLE:
		return
	var cost := float(balance.get("dodge_cost", 25.0))
	if stamina < cost:
		return
	stamina -= cost
	var dir := direction
	if dir.length() < 0.1:
		if locked_target != null and is_instance_valid(locked_target):
			var away := global_position - locked_target.global_position
			away.y = 0.0
			dir = away.normalized()
		else:
			dir = -Vector3(-sin(camera_pivot.rotation.y), 0.0, -cos(camera_pivot.rotation.y))
	dodge_direction = dir.normalized()
	state = State.DODGE
	state_timer = float(balance.get("dodge_duration", 0.45))
	invuln_pending = float(balance.get("dodge_iframes_start", 0.12))
	is_invulnerable = false
	invuln_timer = 0.0
	attack_hitbox.monitoring = false
	AnimSetup.start_action(anim_tree, "dodge")

func _end_state() -> void:
	if state == State.LIGHT or state == State.HEAVY:
		attack_hitbox.monitoring = false
	elif state == State.DODGE:
		is_invulnerable = false
		invuln_timer = 0.0
		invuln_pending = 0.0
	state = State.IDLE
	state_timer = 0.0
	hit_applied = false
	dodge_direction = Vector3.ZERO

func _on_attack_hitbox_body(body: Node3D) -> void:
	if hit_applied:
		return
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		body.take_damage(attack_damage)
		hit_applied = true

func take_damage(amount: float) -> void:
	if dead or is_invulnerable:
		return
	health -= amount
	if health <= 0.0:
		health = 0.0
		_die()
	else:
		AnimSetup.start_action(anim_tree, "hit")

func _die() -> void:
	if dead:
		return
	dead = true
	health = 0.0
	state = State.DEAD
	AnimSetup.start_action(anim_tree, "death")
	velocity = Vector3.ZERO
	attack_hitbox.monitoring = false
	set_physics_process(false)
	await get_tree().create_timer(3.2).timeout
	reset_animation()
	global_position = checkpoint_position
	health = max_health
	stamina = max_stamina
	is_invulnerable = true
	invuln_timer = 1.0
	invuln_pending = 0.0
	dead = false
	state = State.IDLE
	set_physics_process(true)
	_reset_enemy()

func _reset_enemy() -> void:
	for node in get_tree().get_nodes_in_group("enemy"):
		if node.has_method("reset_combat"):
			node.reset_combat()

func set_checkpoint(position: Vector3) -> void:
	checkpoint_position = position
