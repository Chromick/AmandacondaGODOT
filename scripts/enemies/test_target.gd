extends CharacterBody3D

const AnimSetup := preload("res://scripts/anim/anim_setup.gd")

enum State { CHASE, TELEGRAPH, ATTACK, RECOVERY, DEAD }

var max_health: float
var health: float
var dead: bool = false
var spawn_position := Vector3.ZERO

var state: State = State.CHASE
var state_timer: float = 0.0
var hit_applied: bool = false

var player: Node3D
var telegraph_light: OmniLight3D
var telegraph_mesh: MeshInstance3D
var attack_hitbox: Area3D
var anim_tree: AnimationTree
var anim_player: AnimationPlayer
var anim_playback: AnimationNodeStateMachinePlayback

var balance: Dictionary = {}
var gravity := 18.0
var death_tween: Tween

func _ready() -> void:
	await get_tree().process_frame
	add_to_group("enemy")
	balance = Balance.enemy()
	max_health = float(balance.get("max_health", 120.0))
	health = max_health
	spawn_position = global_position
	telegraph_light = $TelegraphLight
	telegraph_mesh = $TelegraphMesh
	attack_hitbox = $AttackHitbox
	attack_hitbox.body_entered.connect(_on_attack_body)
	_spawn_model("ChatanaModel", "res://assets/models/Chatana.glb", 1.75)
	_animations()
	_reset_visuals()

func _spawn_model(node_name: String, glb_path: String, scale_value: float) -> Node3D:
	var packed: PackedScene = load(glb_path)
	if packed == null:
		push_error("CHATANA: failed to load " + glb_path)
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
	var model_root: Node3D = $Model/Visual/ChatanaModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	var mesh := AnimSetup.find_skinned_mesh(model_root)
	print("CHATANA_ANIM model=", model_root, " skel=", skeleton, " bones=", skeleton.get_bone_count() if skeleton else -1, " mesh=", mesh, " skin=", mesh.get("skin") if mesh else null, " children=", model_root.get_children().map(func(n: Node) -> String: return String(n.name)))
	if skeleton == null:
		push_error("CHATANA_ANIM: Skeleton3D not found under " + str(model_root.get_path()))
		return
	anim_player = model_root.get_node("AnimationPlayer") as AnimationPlayer
	anim_tree = model_root.get_node("AnimationTree") as AnimationTree
	anim_playback = AnimSetup.build(skeleton, anim_player, anim_tree, "Chatana", false, false)
	AnimSetup.bind_finished(anim_player, anim_tree, anim_playback)
	AnimSetup.set_blend(anim_tree, 0.8)

func _physics_process(delta: float) -> void:
	if dead:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
	if player.get("dead"):
		velocity.x = 0.0
		velocity.z = 0.0
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var to_player := player.global_position - global_position
	var flat := Vector2(to_player.x, to_player.z)
	var dist := flat.length()
	if dist < 0.1:
		return

	match state:
		State.CHASE:
			_face_to(flat, delta)
			if dist <= float(balance.get("attack_range", 2.2)):
				_set_state(State.TELEGRAPH)
			else:
				var speed := float(balance.get("chase_speed", 2.2))
				velocity.x = (to_player.x / dist) * speed
				velocity.z = (to_player.z / dist) * speed
				move_and_slide()
		State.TELEGRAPH:
			velocity.x = 0.0
			velocity.z = 0.0
			_face_to(flat, delta)
			state_timer -= delta
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 80.0)
			telegraph_light.light_energy = lerpf(2.0, 5.0, pulse)
			telegraph_mesh.scale = Vector3.ONE * lerpf(0.9, 1.15, pulse)
			if state_timer <= 0.0:
				_set_state(State.ATTACK)
		State.ATTACK:
			velocity.x = 0.0
			velocity.z = 0.0
			_face_to(flat, delta)
			state_timer -= delta
			_try_hit_player()
			if state_timer <= 0.0:
				_set_state(State.RECOVERY)
		State.RECOVERY:
			velocity.x = 0.0
			velocity.z = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				_set_state(State.CHASE)

func _face_to(flat: Vector2, delta: float) -> void:
	if flat.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-12.0 * delta))

func _set_state(new_state: State) -> void:
	state = new_state
	match new_state:
		State.CHASE:
			AnimSetup.set_blend(anim_tree, 0.8)
		State.TELEGRAPH:
			state_timer = float(balance.get("telegraph", 0.8))
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = true
			telegraph_light.light_energy = 2.0
			AnimSetup.start_action(anim_tree, "light")
			AnimSetup.set_blend(anim_tree, 0.0)
		State.ATTACK:
			state_timer = float(balance.get("active", 0.25))
			hit_applied = false
			attack_hitbox.monitoring = true
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0
			AnimSetup.start_action(anim_tree, "light")
			AnimSetup.set_blend(anim_tree, 0.0)
		State.RECOVERY:
			state_timer = float(balance.get("recovery", 0.8)) + float(balance.get("cooldown", 0.6))
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0
			AnimSetup.set_blend(anim_tree, 0.0)
		State.DEAD:
			AnimSetup.start_action(anim_tree, "death")
		_:
			state_timer = 0.0
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0
			AnimSetup.set_blend(anim_tree, 0.8)

func _try_hit_player() -> void:
	if hit_applied:
		return
	for body in attack_hitbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.get("is_invulnerable") != true and body.get("dead") != true:
			body.take_damage(float(balance.get("damage", 12.0)))
			hit_applied = true
			return

func _on_attack_body(body: Node3D) -> void:
	if hit_applied:
		return
	if body.is_in_group("player") and body.get("is_invulnerable") != true and body.get("dead") != true:
		body.take_damage(float(balance.get("damage", 12.0)))
		hit_applied = true

func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	if health <= 0.0:
		health = 0.0
		_die()
	else:
		AnimSetup.start_action(anim_tree, "hit")

func _die() -> void:
	dead = true
	health = 0.0
	state = State.DEAD
	AnimSetup.start_action(anim_tree, "death")
	state_timer = 0.0
	velocity = Vector3.ZERO
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	death_tween = create_tween()
	death_tween.tween_property(self, "scale", Vector3(0.2, 0.2, 0.2), 0.5)
	death_tween.parallel().tween_property(self, "position:y", -1.2, 0.5)

func reset_combat() -> void:
	dead = false
	health = max_health
	state = State.CHASE
	state_timer = 0.0
	AnimSetup.reset_animation(anim_tree, anim_playback)
	AnimSetup.set_blend(anim_tree, 0.8)
	hit_applied = false
	velocity = Vector3.ZERO
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	if death_tween and death_tween.is_valid():
		death_tween.kill()
	death_tween = null
	global_position = spawn_position
	position.y = 0.0
	scale = Vector3.ONE
	_reset_visuals()

func _reset_visuals() -> void:
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	attack_hitbox.monitoring = false
