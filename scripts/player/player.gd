extends CharacterBody3D

const AnimSetup := preload("res://scripts/anim/anim_setup.gd")

enum State { IDLE, LIGHT, HEAVY, DODGE, DEAD }

@export var mouse_sensitivity := 0.0025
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

func _ready() -> void:
	camera_pivot = $CameraPivot
	camera_pitch = $CameraPivot/CameraPitch
	model = $Model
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
	$Model/Visual.add_child(root)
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
	var model_root: Node3D = $Model/Visual/PlayerModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	var mesh := AnimSetup.find_skinned_mesh(model_root)
	print("PLAYER_ANIM model=", model_root, " skel=", skeleton, " bones=", skeleton.get_bone_count() if skeleton else -1, " mesh=", mesh, " skin=", mesh.get("skin") if mesh else null, " children=", model_root.get_children().map(func(n: Node) -> String: return String(n.name)), " visual_children=", model_root.get_parent().get_children().map(func(n: Node) -> String: return String(n.name)))
	if skeleton == null:
		push_error("PLAYER_ANIM: Skeleton3D not found under " + str(model_root.get_path()))
		return
	anim_player = model_root.get_node("AnimationPlayer") as AnimationPlayer
	anim_tree = model_root.get_node("AnimationTree") as AnimationTree
	anim_playback = AnimSetup.build(skeleton, anim_player, anim_tree, "Player")
	AnimSetup.bind_finished(anim_player, anim_tree, anim_playback)

func reset_animation() -> void:
	AnimSetup.reset_animation(anim_tree, anim_playback)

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

	if state != State.IDLE:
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

	var input_dir := Input.get_vector("move_left", "move_right", "move_backward", "move_forward")
	if Input.get_connected_joypads().has(0):
		var stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			-Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		)
		if stick.length() > 0.2:
			input_dir = input_dir.move_toward(stick.normalized(), delta * 12.0)

	var yaw := camera_pivot.rotation.y
	if locked_target != null:
		if not is_instance_valid(locked_target):
			locked_target = null
		else:
			var to_target := locked_target.global_position - global_position
			var flat := Vector2(to_target.x, to_target.z)
			if flat.length() > 0.1:
				yaw = atan2(-to_target.x, -to_target.z)
				var pitch_target := clampf(atan2(to_target.y, flat.length()), -0.35, 1.25)
				camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
				camera_pitch.rotation.x = lerp(camera_pitch.rotation.x, pitch_target, 1.0 - exp(-8.0 * delta))
				yaw = camera_pivot.rotation.y

	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-forward.z, 0.0, forward.x)
	var direction := forward * input_dir.y + right * input_dir.x
	if direction.length() > 1.0:
		direction = direction.normalized()

	if state == State.DODGE:
		var ddir := dodge_direction if dodge_direction.length() > 0.1 else direction
		velocity.x = ddir.x * dodge_speed
		velocity.z = ddir.z * dodge_speed
	else:
		var sprinting := Input.is_action_pressed("sprint") and direction.length() > 0.1 and stamina > 0.1
		_update_stamina(delta, sprinting)
		var speed := run_speed if sprinting and stamina > 0.1 else walk_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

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

	if state == State.IDLE:
		if Input.is_action_just_pressed("attack_light"):
			_try_attack("light")
		elif Input.is_action_just_pressed("attack_heavy"):
			_try_attack("heavy")
		elif Input.is_action_just_pressed("dodge"):
			_try_dodge(direction)

	move_and_slide()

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
