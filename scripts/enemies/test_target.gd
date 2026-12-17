extends CharacterBody3D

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

var balance: Dictionary = {}
var gravity := 18.0
var death_tween: Tween

func _ready() -> void:
	add_to_group("enemy")
	balance = Balance.enemy()
	max_health = float(balance.get("max_health", 120.0))
	health = max_health
	spawn_position = global_position
	telegraph_light = $TelegraphLight
	telegraph_mesh = $TelegraphMesh
	attack_hitbox = $AttackHitbox
	attack_hitbox.body_entered.connect(_on_attack_body)
	_reset_visuals()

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
		State.TELEGRAPH:
			state_timer = float(balance.get("telegraph", 0.8))
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = true
			telegraph_light.light_energy = 2.0
		State.ATTACK:
			state_timer = float(balance.get("active", 0.25))
			hit_applied = false
			attack_hitbox.monitoring = true
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0
		State.RECOVERY:
			state_timer = float(balance.get("recovery", 0.8)) + float(balance.get("cooldown", 0.6))
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0
		_:
			state_timer = 0.0
			attack_hitbox.monitoring = false
			telegraph_mesh.visible = false
			telegraph_light.light_energy = 0.0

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

func _die() -> void:
	dead = true
	state = State.DEAD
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
