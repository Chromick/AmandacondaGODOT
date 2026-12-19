extends CharacterBody3D

const AnimSetup := preload("res://scripts/anim/anim_setup.gd")
const AnimMixamo := preload("res://scripts/anim/anim_mixamo.gd")
const CombatFeel := preload("res://scripts/combat/combat_feel.gd")

enum State { IDLE, LIGHT, HEAVY, DODGE, AIR, DEAD, BLOCK, HADOUKEN }

@export var mouse_sensitivity := 0.0025
@export var camera_distance: float = 4.6
@export var camera_lock_distance: float = 6.0
@export var camera_fov: float = 58.0
@export var camera_shoulder: float = 0.35
@export var camera_lock_shoulder: float = 0.7
@export var camera_lerp_rotation: float = 10.0
@export var camera_lerp_follow: float = 14.0
@export var camera_lerp_collision: float = 12.0
@export var gravity := 18.0

var camera_pivot: Node3D
var camera_pitch: Node3D
var model: Node3D
var attack_hitbox: Area3D
var anim_tree: AnimationTree
var anim_player: AnimationPlayer
var anim_playback: AnimationNodeStateMachinePlayback

var locked_target: Node3D
var lock_input := Vector2.ZERO  # x = right (-1..1), y = forward (-1 back..1), target space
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
var dodge_distance: float = 2.2
var dodge_traveled: float = 0.0
var step_in_distance: float = 0.0
var step_in_dir := Vector3.ZERO
var step_in_traveled: float = 0.0
var step_in_window: float = 0.0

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
var camera_distance_current := 4.6
var camera_yaw_target: float = 0.0
var camera_pitch_target: float = 0.0
var faded_mesh: MeshInstance3D = null
var faded_material: Material = null
var faded_previous_override: Material = null
var weapon_bone: BoneAttachment3D
var weapon: Node3D
var arc_effect: Node3D
var arc_mesh: MeshInstance3D
var arc_material: StandardMaterial3D
var last_projectile: Area3D
var hadouken_spawned := false
var hadouken_cooldown_timer := 0.0
var hadouken_max_cooldown := 2.8
var hadouken_data: Dictionary = {}
var jump_velocity: float = 6.0
var fall_gravity_multiplier: float = 1.8
var coyote_time: float = 0.12
var jump_buffer_time: float = 0.12
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var locomotion_blend: float = 0.0
var pose: Node3D
var squash_timer: float = 0.0
var block_held: bool = false
var takeoff_timer: float = 0.0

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
	_spawn_model("PlayerModel", "res://assets/characters/player_mixamo/Player_TPose.fbx", 1.7568)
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
	hadouken_data = balance.get("hadouken", {})
	hadouken_max_cooldown = float(hadouken_data.get("cooldown", 2.8))
	_attach_weapon()
	_build_arc()
	camera = $CameraPivot/CameraPitch/Camera3D
	camera.fov = camera_fov
	camera.near = 0.05
	camera.far = 200.0
	camera_distance_current = camera_distance
	camera_yaw_target = camera_pivot.rotation.y
	camera_pitch_target = camera_pitch.rotation.x
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")

func _spawn_model(node_name: String, glb_path: String, scale_value: float) -> Node3D:
	var packed: PackedScene = load(glb_path)
	if packed == null:
		push_error("PLAYER: failed to load " + glb_path)
		return null
	var root: Node3D = packed.instantiate()
	root.name = node_name
	root.rotation.y = PI
	root.scale = Vector3.ONE * scale_value
	# The Mixamo FBX ships its own AnimationPlayer (rest pose). Remove it so the
	# direct-bound library/state machine built by AnimMixamo is the only one.
	for child in root.get_children():
		if child is AnimationPlayer or child is AnimationTree:
			root.remove_child(child)
			child.queue_free()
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
	if skeleton == null:
		push_error("PLAYER_ANIM: Skeleton3D not found under " + str(model_root.get_path()))
		return
	anim_player = model_root.get_node("AnimationPlayer") as AnimationPlayer
	anim_tree = model_root.get_node("AnimationTree") as AnimationTree
	anim_playback = AnimMixamo.build(skeleton, anim_player, anim_tree, "Player")
	AnimSetup.bind_finished(anim_player, anim_tree, anim_playback, _resolve_anim_state)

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
		lock_input = Vector2.ZERO
		AnimSetup.enter_locomotion(anim_tree)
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

	CombatFeel.tick(delta)
	if CombatFeel.frozen():
		# Hit-stop: the duel freezes for 40-70 ms; the camera keeps its shake.
		_update_camera(delta)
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
	if hadouken_cooldown_timer > 0.0:
		hadouken_cooldown_timer = maxf(0.0, hadouken_cooldown_timer - delta)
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
		if not is_instance_valid(locked_target) or locked_target.get("dead") == true:
			# Lock-on releases the moment the target dies (or is freed).
			locked_target = null
			lock_input = Vector2.ZERO
			AnimSetup.enter_locomotion(anim_tree)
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

	# Lock-on intent in the target's space (x = right, y = forward). The camera
	# faces the target while locked, so the raw stick/key direction is the intent.
	lock_input = Vector2(input_dir.x, input_dir.y)
	if lock_input.length() > 1.0:
		lock_input = lock_input.normalized()
	if locked_target == null or not is_instance_valid(locked_target):
		lock_input = Vector2.ZERO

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

	if state == State.LIGHT or state == State.HEAVY:
		# Committed step-in: the body owns the translation, the clip is in-place.
		# It eases to a stop at ~0.6 m (light) / ~0.9 m (heavy) and never returns.
		_step_in_physics(delta)
	elif state == State.DODGE:
		var ddir := dodge_direction if dodge_direction.length() > 0.1 else direction
		var remaining := maxf(0.0, dodge_distance - dodge_traveled)
		if remaining > 0.0:
			var step := minf(remaining, dodge_speed * delta)
			dodge_traveled += step
			velocity.x = ddir.x * (step / delta)
			velocity.z = ddir.z * (step / delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	elif state == State.AIR:
		# Keep momentum when there is no input; steer while airborne.
		if direction.length() > 0.1:
			var air_speed := run_speed if (Input.is_action_pressed("sprint") and stamina > 0.1) else walk_speed
			velocity.x = direction.x * air_speed
			velocity.z = direction.z * air_speed
	elif locked_target != null and is_instance_valid(locked_target) and lock_input.length() > 0.1:
		# Lock-on strafe: move in the target's space, always facing the target.
		var lock_sprinting := Input.is_action_pressed("sprint") and stamina > 0.1 and lock_input.y > -0.2
		var speed := run_speed if lock_sprinting else walk_speed
		if lock_input.y < -0.2:
			speed = walk_speed  # back-pedal is a walk, never a run
		var to_lock := locked_target.global_position - global_position
		to_lock.y = 0.0
		var lock_yaw := atan2(-to_lock.x, -to_lock.z)
		var lock_facing := Vector3(-sin(lock_yaw), 0.0, -cos(lock_yaw))
		var lock_right := Vector3(-lock_facing.z, 0.0, lock_facing.x)
		var world := lock_facing * (lock_input.y * speed) + lock_right * (lock_input.x * speed)
		velocity.x = world.x
		velocity.z = world.z
		_update_stamina(delta, lock_sprinting)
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
		takeoff_timer = AnimSetup.TAKEOFF_LEN
		AnimSetup.enter_takeoff(anim_tree)

	if state == State.LIGHT or state == State.HEAVY:
		var elapsed := (attack_prep + attack_active + attack_recovery) - state_timer
		if elapsed >= attack_prep and elapsed < attack_prep + attack_active:
			attack_hitbox.monitoring = true
			if not hit_applied:
				var hit_body: Node3D = null
				for body in attack_hitbox.get_overlapping_bodies():
					if body.is_in_group("enemy") and body.has_method("take_damage"):
						hit_body = body
						break
				if hit_body == null:
								# Fallback for enemies whose body shape is not reported by
								# the area overlap (e.g. the boss capsule): use the same
								# hitbox volume in local space so melee still lands.
								for candidate in get_tree().get_nodes_in_group("enemy"):
									if candidate.has_method("take_damage") and candidate.get("dead") != true:
										var local := attack_hitbox.to_local(candidate.global_position)
										if absf(local.z) <= 0.6 and absf(local.x) <= 0.6 and absf(local.y) <= 1.1:
											hit_body = candidate
											break
				if hit_body != null:
					hit_applied = true
					# Melee feel: 60 ms hit-stop, RGB spark burst, tiny camera
					# shake, then the damage (the enemy flinches/knocks back).
					CombatFeel.hitstop(0.06)
					CombatFeel.shake(0.05)
					CombatFeel.spawn_sparks(hit_body.global_position + Vector3(0.0, 1.0, 0.0))
					hit_body.take_damage(attack_damage)
		else:
			attack_hitbox.monitoring = false

	var target_y_rot: float
	var lerp_speed := 14.0
	if state == State.DODGE and dodge_direction.length() > 0.1:
		# Directional roll: the model faces the roll direction (lock-on A/D/S
		# included) and returns to the target after the clip with a lerp, no snap.
		target_y_rot = atan2(-dodge_direction.x, -dodge_direction.z)
		lerp_speed = 18.0
	elif locked_target != null and is_instance_valid(locked_target):
		var to_target := locked_target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() > 0.1:
			target_y_rot = atan2(-to_target.x, -to_target.z)
		else:
			target_y_rot = model.rotation.y
	elif direction.length() > 0.1:
		target_y_rot = atan2(-direction.x, -direction.z)
	else:
		target_y_rot = model.rotation.y
	model.rotation.y = lerp_angle(model.rotation.y, target_y_rot, 1.0 - exp(-lerp_speed * delta))

	if state == State.IDLE and not jumped:
		if Input.is_action_pressed("block") and not block_held:
			_try_block()
		elif Input.is_action_just_pressed("attack_light"):
			_try_attack("light")
		elif Input.is_action_just_pressed("attack_heavy"):
			_try_attack("heavy")
		elif Input.is_action_just_pressed("dodge"):
			_try_dodge(direction)
		elif Input.is_action_just_pressed("hadouken"):
			_try_hadouken()
	if block_held and not Input.is_action_pressed("block"):
		block_held = false
		state = State.IDLE
		state_timer = 0.0
		AnimSetup.enter_locomotion(anim_tree)

	_update_locomotion(delta, Vector2(velocity.x, velocity.z).length())
	_update_arc(delta)
	if state == State.HADOUKEN and not hadouken_spawned:
		var elapsed := (attack_prep + attack_active + attack_recovery) - state_timer
		# Spawn on the Fireball frame with the right arm fully forward (source
		# 2.20 s played at 2x = 1.10 s), not at the start of the active window.
		if elapsed >= AnimMixamo.hadouken_spawn_time:
			_spawn_hadouken_projectile()
			hadouken_spawned = true
	move_and_slide()
	if was_airborne and is_on_floor():
		_land()
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0

	# Jump: takeoff clip for TAKEOFF_LEN, then the airborne loop. Landing has no
	# clip: _land() returns straight to locomotion/idle (or the lock blend).
	if state == State.AIR and takeoff_timer > 0.0:
		takeoff_timer = maxf(0.0, takeoff_timer - delta)
		if takeoff_timer <= 0.0 and AnimSetup.current_state(anim_playback) == &"takeoff":
			AnimSetup.enter_air(anim_tree)

func _update_camera(delta: float) -> void:
	if camera == null or camera_pivot == null or camera_pitch == null:
		return
	var locked := locked_target != null and is_instance_valid(locked_target)
	if locked:
		# Lock-on frames player + target: aim between them, farther back and
		# offset to the side so the target is not hidden behind the player.
		var focus := global_position.lerp(locked_target.global_position, 0.55)
		focus.y = maxf(focus.y, global_position.y + 1.1)
		var to_focus := focus - camera_pitch.global_position
		camera_yaw_target = atan2(-to_focus.x, -to_focus.z)
		camera_pitch_target = clampf(atan2(to_focus.y, Vector2(to_focus.x, to_focus.z).length()), -0.35, 0.6)
	camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, camera_yaw_target, 1.0 - exp(-camera_lerp_rotation * delta))
	camera_pitch.rotation.x = lerp(camera_pitch.rotation.x, camera_pitch_target, 1.0 - exp(-camera_lerp_rotation * delta))

	# Smooth the rig behind the player so movement doesn't jitter the view.
	var pivot_target := global_position + Vector3(0.0, 1.5, 0.0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(pivot_target, 1.0 - exp(-camera_lerp_follow * delta))

	var pivot_pos := camera_pivot.global_position
	var basis := camera_pitch.global_basis
	var desired_dist := camera_lock_distance if locked else camera_distance
	var shoulder := camera_lock_shoulder if locked else camera_shoulder
	var desired_world := pivot_pos + basis * Vector3(shoulder, 0.4, desired_dist)

	# Spring arm on the world layer (4). Pull in before a wall/ceiling and
	# ease back out when the space opens; the player is excluded.
	var query := PhysicsRayQueryParameters3D.create(pivot_pos, desired_world, 4, [self.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var allowed := desired_dist
	if not hit.is_empty():
		var hit_distance: float = (hit.position - pivot_pos).length()
		allowed = minf(allowed, maxf(0.8, hit_distance - 0.05))
	camera_distance_current = lerpf(camera_distance_current, allowed, 1.0 - exp(-camera_lerp_collision * delta))
	var safe_world := pivot_pos + basis * Vector3(shoulder, 0.4, camera_distance_current)

	# Snap if the smoothed position is still inside geometry (thin wall).
	var q2 := PhysicsRayQueryParameters3D.create(pivot_pos, safe_world, 4, [self.get_rid()])
	var h2: Dictionary = get_world_3d().direct_space_state.intersect_ray(q2)
	if not h2.is_empty():
		var d2: float = (h2.position - pivot_pos).length()
		if d2 < camera_distance_current - 0.01:
			camera_distance_current = maxf(0.8, d2 - 0.02)
			safe_world = pivot_pos + basis * Vector3(shoulder, 0.4, camera_distance_current)
	if safe_world.y < 0.45:
		safe_world.y = 0.45
	camera.position = basis.inverse() * (safe_world - pivot_pos)

	# Camera shake from combat feel: a few centimetres of position plus a
	# sub-degree rotation, decaying with the same timer as the hit-stop.
	var shake_offset := CombatFeel.shake_offset()
	if shake_offset != Vector3.ZERO:
		camera.position += shake_offset
		camera.rotation.x += randf_range(-0.0035, 0.0035)
		camera.rotation.y += randf_range(-0.002, 0.002)

	# If something still sits between the camera and the player (low crate,
	# prop), fade it instead of letting it cover the view.
	var chest := global_position + Vector3(0.0, 1.0, 0.0)
	var q3 := PhysicsRayQueryParameters3D.create(safe_world, chest, 4, [self.get_rid()])
	var h3: Dictionary = get_world_3d().direct_space_state.intersect_ray(q3)
	if h3.is_empty():
		_restore_camera_fade()
	else:
		_fade_camera_occluder(h3.collider)

func _fade_camera_occluder(collider: Node) -> void:
	if collider == null:
		return
	var mi := _find_mesh_in(collider)
	if mi == null or mi == faded_mesh:
		return
	_restore_camera_fade()
	var mat := mi.material_override
	if mat == null:
		for s in range(mi.mesh.get_surface_count()):
			var candidate := mi.mesh.surface_get_material(s)
			if candidate is StandardMaterial3D:
				mat = candidate
				break
	if mat is StandardMaterial3D:
		faded_previous_override = mi.material_override
		faded_material = (mat as StandardMaterial3D).duplicate()
		var fm := faded_material as StandardMaterial3D
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = Color(fm.albedo_color.r, fm.albedo_color.g, fm.albedo_color.b, 0.35)
		mi.material_override = faded_material
		faded_mesh = mi

func _restore_camera_fade() -> void:
	if faded_mesh == null:
		return
	faded_mesh.material_override = faded_previous_override
	faded_mesh = null
	faded_material = null
	faded_previous_override = null

func _find_mesh_in(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n as MeshInstance3D
	for c in n.get_children():
		var m := _find_mesh_in(c)
		if m != null:
			return m
	return null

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
	# Single landing pattern: no landing clip and no hold. Return straight to
	# locomotion (or the lock-on blend when moving) so the landing pose cannot
	# bounce or retrigger a jump.
	state = State.IDLE
	state_timer = 0.0
	squash_timer = 0.18
	velocity.y = 0.0
	if locked_target != null and is_instance_valid(locked_target) and lock_input.length() > 0.1:
		AnimSetup.enter_lock_locomotion(anim_tree)
		_apply_lock_blend()
	else:
		AnimSetup.enter_locomotion(anim_tree)

func _resolve_anim_state() -> StringName:
	if not is_on_floor():
		return &"air"
	if locked_target != null and is_instance_valid(locked_target) and lock_input.length() > 0.1:
		return &"lock_locomotion"
	return &"locomotion"

func _update_locomotion(delta: float, planar_speed: float) -> void:
	if anim_tree == null:
		return
	if state != State.IDLE:
		return
	# Never override an action/air that is already playing (take_damage starts
	# "hit" while the player state is still IDLE).
	var current := AnimSetup.current_state(anim_playback)
	if current in AnimSetup.ALL_ACTION_STATES or current == &"air" or current == &"takeoff":
		return
	if _anim_action_pending():
		return
	if locked_target != null and is_instance_valid(locked_target) and lock_input.length() > 0.1:
		# Lock-on: 2D directional blend (strafe left/right, walk back, walk/run).
		AnimSetup.enter_lock_locomotion(anim_tree)
		_apply_lock_blend()
		return
	AnimSetup.enter_locomotion(anim_tree)
	var target := 0.0
	# The 9-clip Mixamo set has no distinct sprint clip: sprint uses run (2.0).
	if planar_speed > run_speed * 0.85:
		target = 2.0
	elif planar_speed > walk_speed * 0.5:
		target = 1.0
	locomotion_blend = lerpf(locomotion_blend, target, 1.0 - exp(-12.0 * delta))
	AnimSetup.set_locomotion(anim_tree, locomotion_blend)

func _anim_action_pending() -> bool:
	if anim_tree == null:
		return false
	for cond in AnimSetup.CONDITIONS.values():
		var active: bool = anim_tree.get("parameters/conditions/" + String(cond))
		if active:
			return true
	return false

func _apply_lock_blend() -> void:
	if anim_tree == null:
		return
	var sprinting := Input.is_action_pressed("sprint") and stamina > 0.1 and lock_input.y > -0.2
	# y: 0 = run forward, 0.5 = walk forward, 1 = walk back.
	var y := 0.0 if sprinting else 0.5
	if lock_input.y < -0.2:
		y = 1.0
	anim_tree.set("parameters/lock_locomotion/blend_position", Vector2(clampf(lock_input.x, -1.0, 1.0), y))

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

func _try_block() -> void:
	if state != State.IDLE:
		return
	var cost := float(balance.get("block_cost", 10.0))
	if stamina < cost:
		return
	stamina -= cost
	block_held = true
	state = State.BLOCK
	state_timer = 0.0
	AnimSetup.start_action(anim_tree, "block")

func _find_meshes(node: Node) -> Array:
	var out: Array = []
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		out.append_array(_find_meshes(c))
	return out

func _attach_weapon() -> void:
	var model_root: Node3D = $Model/Pose/Visual/PlayerModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	if skeleton == null:
		push_error("PLAYER_WEAPON: Skeleton3D not found")
		return
	var bone := BoneAttachment3D.new()
	bone.name = "WeaponBone"
	bone.bone_name = &"mixamorig_RightHand"
	skeleton.add_child(bone)
	var packed: PackedScene = load("res://assets/models/Keyboard_Gamer_RGB.glb")
	if packed == null:
		push_error("PLAYER_WEAPON: keyboard GLB failed to load")
		return
	var weapon_node: Node3D = packed.instantiate()
	weapon_node.name = "KeyboardWeapon"
	# Grip: the hand closes on the keyboard's near short edge, the body extends
	# forward along the fingers and the key face (+Y) turns up. The basis maps
	# local X -> hand +Y (forward), local Y -> hand +X (up), local Z -> -hand Z
	# (180 deg about the hand's (X+Y)/2 diagonal). Scale 0.28 -> ~0.49 m in
	# world (the model root is 1.7568x); local Y is flattened to 0.40 of that,
	# so the slab is ~49 cm long, ~17 cm wide and ~7 cm thick (was ~17.6 cm),
	# with the grip/near edge still on the hand.
	weapon_node.basis = Basis(Quaternion(Vector3(1.0, 1.0, 0.0).normalized(), PI))
	weapon_node.scale = Vector3(0.28, 0.28 * 0.40, 0.28)
	weapon_node.position = Vector3(0.0, 0.16, 0.0)
	bone.add_child(weapon_node)
	weapon_bone = bone
	weapon = weapon_node
	# The basecolor is dark (mean ~60/255); a small emission from the same
	# texture keeps the key legends readable in the night scene without flattening it.
	for mi in _find_meshes(weapon_node):
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var bm := mat as StandardMaterial3D
				if bm.albedo_texture != null:
					bm.emission_enabled = true
					bm.emission_texture = bm.albedo_texture
					bm.emission_energy_multiplier = 0.90

func _build_arc() -> void:
	arc_effect = Node3D.new()
	arc_effect.name = "ArcEffect"
	arc_effect.position = Vector3.ZERO
	arc_effect.visible = false
	$Model.add_child(arc_effect)
	var mesh := _make_arc_mesh()
	arc_mesh = MeshInstance3D.new()
	arc_mesh.name = "ArcMesh"
	arc_mesh.mesh = mesh
	arc_material = StandardMaterial3D.new()
	arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arc_material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	arc_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Vertex colors carry the RGB gradient; no white albedo/emission blowout.
	arc_material.albedo_color = Color(1, 1, 1, 0.55)
	arc_material.vertex_color_use_as_albedo = true
	arc_material.emission_enabled = false
	arc_mesh.material_override = arc_material
	arc_effect.add_child(arc_mesh)

func _make_arc_mesh() -> ArrayMesh:
	# A 135-degree RGB arc around the blade, ~0.42 m radius, translucent.
	# The arc is re-oriented to the weapon each frame, so it follows the strike.
	var arc_segments := 32
	var radial_segments := 6
	var radius := 0.42
	var tube := 0.022
	var sweep := PI * 0.75
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in arc_segments + 1:
		var a := sweep * float(i) / float(arc_segments)
		var radial := Vector3(cos(a), sin(a), 0.0)
		var center_i := Vector3(0.0, 1.0, 0.0) + radial * radius
		for j in radial_segments + 1:
			var t := TAU * float(j) / float(radial_segments)
			var offset := radial * cos(t) * tube + Vector3(0.0, 0.0, 1.0) * sin(t) * tube
			verts.append(center_i + offset)
			normals.append(offset.normalized())
			uvs.append(Vector2(float(i) / float(arc_segments), float(j) / float(radial_segments)))
			var grad := float(i) / float(arc_segments)
			var col: Color
			if grad < 0.5:
				col = Color(1.0, 0.0, 0.0).lerp(Color(0.0, 1.0, 0.0), grad * 2.0)
			else:
				col = Color(0.0, 1.0, 0.0).lerp(Color(0.0, 0.0, 1.0), (grad - 0.5) * 2.0)
			colors.append(col)
	for i in arc_segments:
		for j in radial_segments:
			var a := i * (radial_segments + 1) + j
			var b := a + 1
			var c := a + radial_segments + 1
			var d := c + 1
			indices.append_array([a, b, d, a, d, c])
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _try_hadouken() -> void:
	if state != State.IDLE:
		return
	if hadouken_cooldown_timer > 0.0:
		return
	var data: Dictionary = hadouken_data if not hadouken_data.is_empty() else balance.get("hadouken", {})
	var cost := float(data.get("stamina_cost", 30.0))
	if stamina < cost:
		return
	stamina -= cost
	hadouken_cooldown_timer = float(data.get("cooldown", 2.8))
	attack_prep = float(data.get("prep", 0.35))
	attack_active = float(data.get("active", 0.45))
	attack_recovery = float(data.get("recovery", 1.6))
	state_timer = attack_prep + attack_active + attack_recovery
	state = State.HADOUKEN
	attack_damage = float(data.get("damage", 22.0))
	hit_applied = false
	hadouken_spawned = false
	attack_hitbox.monitoring = false
	AnimSetup.start_action(anim_tree, "hadouken")

func _spawn_hadouken_projectile() -> void:
	var packed: PackedScene = load("res://scenes/combat/hadouken_projectile.tscn")
	if packed == null:
		push_error("HADOUKEN: projectile scene missing")
		return
	var projectile = packed.instantiate()
	get_tree().current_scene.add_child(projectile)
	var spawn := weapon_bone.global_position if weapon_bone != null else global_position + Vector3(0.0, 1.2, -0.4)
	var forward := Vector3.ZERO
	if locked_target != null and is_instance_valid(locked_target):
		forward = locked_target.global_position - spawn
		forward.y = 0.0
	if forward.length() < 0.1:
		forward = -model.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.1:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	spawn += forward * 0.25
	last_projectile = projectile
	projectile.setup(spawn, forward * 20.0, attack_damage)

func _update_arc(_delta: float) -> void:
	if arc_effect == null or arc_mesh == null:
		return
	var show := false
	if state == State.LIGHT or state == State.HEAVY:
		var elapsed := (attack_prep + attack_active + attack_recovery) - state_timer
		if elapsed >= attack_prep and elapsed < attack_prep + attack_active:
			show = true
	arc_effect.visible = show
	if not show:
		return
	# Aim the arc at the blade: local Y follows the weapon's long edge, so the
	# RGB arc sweeps around the strike instead of floating around the body.
	var blade := Vector3.ZERO
	if weapon != null:
		blade = weapon.global_basis.x
	if blade.length() < 0.05:
		blade = -model.global_basis.z
	var y := blade.normalized()
	var ref := Vector3.UP
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.FORWARD
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	var origin := (weapon.global_position if weapon != null else global_position + Vector3(0.0, 1.2, -0.4)) + y * 0.10
	arc_effect.global_transform = Transform3D(Basis(x, y, z), origin)
	var scale := 1.25 if state == State.HEAVY else 1.0
	var pulse := 1.0 + 0.06 * sin(float(Time.get_ticks_msec()) / 60.0)
	arc_mesh.scale = Vector3.ONE * scale * pulse

func _try_attack(kind: String) -> void:
	if state != State.IDLE:
		return
	block_held = false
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
	step_in_distance = float(balance.get("melee_step_in", {}).get(kind, 0.0))
	step_in_dir = _flat_forward()
	step_in_traveled = 0.0
	step_in_window = attack_prep + attack_active
	AnimSetup.start_action(anim_tree, kind)

func _flat_forward() -> Vector3:
	var yaw := model.rotation.y if model != null else 0.0
	return Vector3(-sin(yaw), 0.0, -cos(yaw))

func _step_in_physics(delta: float) -> void:
	if step_in_distance <= 0.01:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var elapsed := (attack_prep + attack_active + attack_recovery) - state_timer
	var progress := clampf(elapsed / maxf(0.01, step_in_window), 0.0, 1.0)
	var eased := progress * progress * (3.0 - 2.0 * progress)
	var target := step_in_distance * eased
	var remaining := target - step_in_traveled
	if remaining > 0.01:
		# Cap the speed so the lunge is a controlled step, not a teleport.
		var speed := minf(remaining / maxf(delta, 0.0001), 3.5)
		velocity.x = step_in_dir.x * speed
		velocity.z = step_in_dir.z * speed
		step_in_traveled += speed * delta
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		step_in_traveled = target

func _try_dodge(direction: Vector3) -> void:
	if state != State.IDLE:
		return
	block_held = false
	var cost := float(balance.get("dodge_cost", 25.0))
	if stamina < cost:
		return
	stamina -= cost
	var dir := direction
	if dir.length() < 0.1:
		if locked_target != null and is_instance_valid(locked_target):
			var away := global_position - locked_target.global_position
			away.y = 0.0
			if away.length() > 0.1:
				dir = away.normalized()
	if dir.length() < 0.1:
		# No input: dodge in the direction the character is facing.
		dir = Vector3(-sin(model.rotation.y), 0.0, -cos(model.rotation.y))
	dodge_direction = dir.normalized()
	# The roll clip owns the timing: the body must travel the clip's root-motion
	# distance over the clip's duration, not a hardcoded 0.45 s / 7 m/s.
	var roll_anim: Animation = anim_player.get_animation(&"roll_dodge") if anim_player != null else null
	var roll_duration := roll_anim.length if roll_anim != null else float(balance.get("dodge_duration", 2.3667))
	dodge_distance = AnimMixamo.roll_root_motion if AnimMixamo.roll_root_motion > 0.1 else float(balance.get("dodge_distance", 2.2))
	dodge_speed = dodge_distance / roll_duration
	dodge_traveled = 0.0
	state = State.DODGE
	state_timer = roll_duration
	invuln_pending = float(balance.get("dodge_iframes_start", 0.12))
	is_invulnerable = false
	invuln_timer = 0.0
	attack_hitbox.monitoring = false
	AnimSetup.start_action(anim_tree, "dodge")

func _end_state() -> void:
	if state == State.LIGHT or state == State.HEAVY:
		attack_hitbox.monitoring = false
		# Leave the attack on the player's timer (the clips are in-place) and
		# blend to locomotion, so the pose does not hold until the raw clip ends
		# and snap back when it does.
		if locked_target != null and is_instance_valid(locked_target) and lock_input.length() > 0.1:
			AnimSetup.enter_lock_locomotion(anim_tree)
			_apply_lock_blend()
		else:
			AnimSetup.enter_locomotion(anim_tree)
		step_in_traveled = 0.0
		step_in_distance = 0.0
	elif state == State.DODGE:
		is_invulnerable = false
		invuln_timer = 0.0
		invuln_pending = 0.0
		dodge_traveled = 0.0
	elif state == State.HADOUKEN:
		hadouken_spawned = false
	state = State.IDLE
	state_timer = 0.0
	hit_applied = false
	dodge_direction = Vector3.ZERO

func take_damage(amount: float) -> void:
	if dead or is_invulnerable:
		return
	health -= amount
	if health <= 0.0:
		health = 0.0
		_die()
	else:
		AnimSetup.start_action(anim_tree, "hit")
		CombatFeel.hitstop(0.06)
		CombatFeel.shake(0.12)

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
