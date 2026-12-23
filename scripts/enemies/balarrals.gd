extends CharacterBody3D

# Balarrals - the mirror duel boss. 220 HP, 14/28 damage, 0.55 s decision,
# own stamina, telegraphed light/heavy with a real punish window, a roll to
# dodge, a fireball at range and a taunt when the player retreats or whiffs.
# The model and clips are the downloaded kit bound directly by bone name (no
# retarget); the boss always faces the player and uses the lock-on 2D blend.

const AnimBalarrals := preload("res://scripts/anim/anim_balarrals.gd")
const AnimSetup := preload("res://scripts/anim/anim_setup.gd")
const CombatFeel := preload("res://scripts/combat/combat_feel.gd")

enum State { CHASE, TELEGRAPH, ATTACK, RECOVERY, DEAD, DODGE, CAST, TAUNT, HIT }

const HIT_REACTION_LEN := 0.433
const FIREBALL_RECOVERY := 0.65
const DODGE_RECOVERY := 0.40
const AGGRO_RANGE := 18.0

var boss_name := "BALARRALS"
var max_health: float = 220.0
var health: float = 220.0
var dead: bool = false
var state: State = State.CHASE
var state_timer: float = 0.0
var decision_timer: float = 0.55
var decision_interval: float = 0.55
var attack_cooldown: float = 0.0
var stamina: float = 100.0
var max_stamina: float = 100.0
var stamina_delay: float = 0.0

var player: Node3D
var spawn_position := Vector3.ZERO
var model_scale := 1.7568

var attack_kind := ""
var attack_active_left: float = 0.0
var hit_applied: bool = false
var is_invulnerable: bool = false

var knockback_vel := Vector3.ZERO
var knockback_timer: float = 0.0
var knockback_time: float = 0.35
var flash_timer: float = 0.0
var flash_meshes: Array[MeshInstance3D] = []
var flash_originals: Array = []

var dodge_direction := Vector3.ZERO
var dodge_traveled: float = 0.0
var dodge_distance: float = 2.0
var dodge_speed: float = 1.5
var dodge_cooldown: float = 0.0
var dodge_iframes_timer: float = 0.0
var dodge_iframes_active: bool = false
var dodge_side: int = 1

var fire_cooldown: float = 0.0
var fireball_spawned: bool = false
var last_projectile: Area3D = null
var react_attack_timer: float = 0.0
var react_attack_pending: bool = false

var taunt_cooldown: float = 0.0
var taunt_played: bool = false
var player_attack_count: int = 0
var player_attack_window: float = 0.0
var player_was_attacking: bool = false
var player_pending_attack: bool = false
var health_at_player_attack: float = 0.0
var player_miss: bool = false
var retreat_timer: float = 0.0
var attack_count: int = 0

var telegraph_light: OmniLight3D
var telegraph_mesh: MeshInstance3D
var attack_hitbox: Area3D
var anim_tree: AnimationTree
var anim_player: AnimationPlayer
var anim_playback: AnimationNodeStateMachinePlayback
var fire_bone: BoneAttachment3D
var chair: Node3D
var chair_bone: BoneAttachment3D
var chair_offset := Vector3(-0.10, 0.0, -0.10)
var model: Node3D
var boss_moving: bool = false

var balance: Dictionary = {}
var elapsed: float = 0.0
var log: Array = []
var ai_enabled: bool = true


func _ready() -> void:
	add_to_group("enemy")
	# Grab the runtime nodes before the first physics frame (this function is
	# async and yields once), otherwise _physics_process sees Nil references.
	telegraph_light = $TelegraphLight
	telegraph_mesh = $TelegraphMesh
	attack_hitbox = $AttackHitbox
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if player == null and get_tree().current_scene != null:
		player = get_tree().current_scene.get_node_or_null("Player")
	balance = Balance.boss()
	max_health = float(balance.get("max_health", 220.0))
	health = max_health
	max_stamina = float(balance.get("stamina", {}).get("max", 100.0))
	stamina = max_stamina
	decision_interval = float(balance.get("decision_time", 0.55))
	decision_timer = decision_interval
	model_scale = 100.0  # Balarrals_TPose.fbx is in cm: 100x -> 1,80 m tall
	var hit_data: Dictionary = balance.get("hit", {})
	knockback_time = float(hit_data.get("knockback_time", 0.35))
	spawn_position = global_position
	model = $Model
	_spawn_model("BalarralsModel", "res://assets/characters/balarrals_kit/Balarrals_TPose.fbx", model_scale)
	_animations()
	_prepare_hitbox()
	_attach_fire_bone()
	_attach_chair()
	# Balarrals weapon is a chair (prop attached separately), NOT the keyboard.
	# _attach_keyboard() removed 2026-12-21 at Bruno's correction.
	_reset_visuals()
	_log("spawn", "health=%d scale=%.4f" % [int(max_health), model_scale])


func _spawn_model(node_name: String, glb_path: String, scale_value: float) -> void:
	var packed: PackedScene = load(glb_path)
	if packed == null:
		push_error("BALARRALS: failed to load " + glb_path)
		return
	var root: Node3D = packed.instantiate()
	root.name = node_name
	root.rotation.y = PI
	root.scale = Vector3.ONE * scale_value
	$Model/Visual.add_child(root)
	# The FBX scene ships its own AnimationPlayer (T-pose clip); reuse it and
	# add the state machine on top, instead of nesting a second player.
	var anim_player := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if anim_player == null:
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		root.add_child(anim_player)
	anim_player.root_node = NodePath("..")
	var anim_tree := root.get_node_or_null("AnimationTree") as AnimationTree
	if anim_tree == null:
		anim_tree = AnimationTree.new()
		anim_tree.name = "AnimationTree"
		root.add_child(anim_tree)
	anim_tree.anim_player = anim_player.get_path()
	anim_tree.root_node = NodePath("..")
	anim_tree.active = true


func _animations() -> void:
	var model_root: Node3D = $Model/Visual/BalarralsModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	var mesh := AnimSetup.find_skinned_mesh(model_root)
	if skeleton == null:
		push_error("BALARRALS_ANIM: Skeleton3D not found under " + str(model_root.get_path()))
		return
	anim_player = model_root.get_node("AnimationPlayer") as AnimationPlayer
	anim_tree = model_root.get_node("AnimationTree") as AnimationTree
	anim_playback = AnimBalarrals.build(skeleton, anim_player, anim_tree, "Balarrals")
	if anim_playback == null:
		push_error("BALARRALS_ANIM: playback null")
	AnimSetup.reset_animation(anim_tree, anim_playback)


func _attach_fire_bone() -> void:
	var model_root: Node3D = $Model/Visual/BalarralsModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	if skeleton == null:
		return
	var bone := BoneAttachment3D.new()
	bone.name = "FireBone"
	# Mirrored kit: the cast/attacks are left-handed, keyboard included.
	bone.bone_name = &"mixamorig_LeftHand"
	skeleton.add_child(bone)
	fire_bone = bone


func _attach_chair() -> void:
	var model_root: Node3D = $Model/Visual/BalarralsModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	if skeleton == null:
		push_error("BALARRALS_CHAIR: Skeleton3D not found")
		return
	var bone := BoneAttachment3D.new()
	bone.name = "ChairBone"
	bone.bone_name = &"mixamorig_LeftHand"
	skeleton.add_child(bone)
	chair_bone = bone
	var packed: PackedScene = load("res://assets/models/Balarrals_Cadeira.fbx")
	if packed == null:
		push_error("BALARRALS_CHAIR: chair FBX failed to load")
		return
	var chair_node: Node3D = packed.instantiate()
	chair_node.name = "ChairWeapon"
	# Single mesh (chair + chains): 1.0 m along X, 0.624 m along Z, 0.435 m
	# along Y. The boss root is 100x (FBX cm), so 1.0 m world -> local 0.01.
	# Same grip logic as the player's keyboard: child of the hand
	# BoneAttachment with a local basis/scale/position, following the hand
	# animation. No per-frame global transform override (that floated it).
	# Basis first, scale after: setting basis overwrites the scale.
	var grip_basis := Basis(Quaternion(Vector3(1.0, 1.0, 0.0).normalized(), PI))
	chair_node.basis = Basis(-grip_basis.x, grip_basis.y, grip_basis.z)
	chair_node.scale = Vector3.ONE * 0.01
	chair_node.position = Vector3(-0.001, 0.003, 0.0)
	bone.add_child(chair_node)
	chair = chair_node


func _update_chair_transform() -> void:
	# Keep the chair upright relative to the boss while the hand follows the
	# animation: the BoneAttachment carries the grip, the basis cancels the
	# hand roll so the chair does not twist through the torso in idle.
	if chair == null or chair_bone == null or model == null:
		return
	if not is_instance_valid(chair) or not is_instance_valid(chair_bone):
		return
	var hand := chair_bone.global_transform.origin
	var mrot := model.global_basis.orthonormalized()
	var model_basis := Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1))
	chair.global_transform = Transform3D(mrot * model_basis, hand + mrot * chair_offset)


func _process(_delta: float) -> void:
	pass  # chair follows the hand BoneAttachment, like the player keyboard


func _attach_keyboard() -> void:
	var model_root: Node3D = $Model/Visual/BalarralsModel
	var skeleton := AnimSetup.find_skeleton(model_root)
	if skeleton == null:
		return
	var bone := BoneAttachment3D.new()
	bone.name = "KeyboardBone"
	bone.bone_name = &"mixamorig_LeftHand"
	skeleton.add_child(bone)
	var packed: PackedScene = load("res://assets/models/Keyboard_Gamer_RGB.glb")
	if packed == null:
		push_error("BALARRALS_WEAPON: keyboard GLB failed to load")
		return
	var weapon_node: Node3D = packed.instantiate()
	weapon_node.name = "KeyboardWeapon"
	# Same grip transform as the player, mirrored on the hand's X axis so the
	# keyboard sits in the left hand facing the other way (det = -1).
	var basis := Basis(Quaternion(Vector3(1.0, 1.0, 0.0).normalized(), PI))
	var mirrored := Basis(-basis.x, basis.y, basis.z)
	weapon_node.basis = mirrored
	# Boss model root is scaled 100x (FBX in cm), so the weapon transform
	# must be divided by 100/1.7568 to match the player's world size.
	weapon_node.scale = Vector3(0.00492, 0.00492 * 0.40, 0.00492)
	weapon_node.position = Vector3(-0.00035, 0.00281, 0.0)
	bone.add_child(weapon_node)
	# Key legends emissive, as on the player, so the prop reads at night.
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


func _find_meshes(node: Node) -> Array:
	var out: Array = []
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append(node)
	for c in node.get_children():
		out.append_array(_find_meshes(c))
	return out


# The attack hitbox follows the model (which turns to face the player) instead
# of the body root: reparent it under the scaled model and divide the local
# box/position by the model scale so the world size stays 1.2 x 2.0 x 1.2.
func _prepare_hitbox() -> void:
	if attack_hitbox == null:
		attack_hitbox = $AttackHitbox
	var model_root: Node3D = $Model/Visual/BalarralsModel
	if model_root == null or not is_instance_valid(attack_hitbox.get_parent()):
		return
	attack_hitbox.reparent(model_root, true)
	attack_hitbox.position = Vector3(0.0, 1.0 / model_scale, -1.4 / model_scale)
	var shape_node := attack_hitbox.get_node_or_null("AttackShape") as CollisionShape3D
	if shape_node != null and shape_node.shape is BoxShape3D:
		var box := shape_node.shape as BoxShape3D
		box.size = Vector3(1.2, 2.0, 1.2) / model_scale


func _physics_process(delta: float) -> void:
	if dead:
		return
	if CombatFeel.frozen():
		CombatFeel.tick(delta)
		return
	CombatFeel.tick(delta)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null and get_tree().current_scene != null:
			player = get_tree().current_scene.get_node_or_null("Player")
		if player == null:
			return
	if player.get("dead") == true:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	elapsed += delta
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	state_timer = maxf(0.0, state_timer - delta)
	decision_timer = maxf(0.0, decision_timer - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	taunt_cooldown = maxf(0.0, taunt_cooldown - delta)
	flash_timer = maxf(0.0, flash_timer - delta)
	knockback_timer = maxf(0.0, knockback_timer - delta)
	player_attack_window = maxf(0.0, player_attack_window - delta)
	_track_player(delta)
	if react_attack_pending:
		react_attack_timer -= delta
		if react_attack_timer <= 0.0:
			react_attack_pending = false
			_try_reactive_dodge()
	_update_stamina(delta)

	if knockback_timer > 0.0:
		var k := knockback_timer / knockback_time
		velocity.x = knockback_vel.x * k
		velocity.z = knockback_vel.z * k
	elif state == State.DODGE:
		var remaining := maxf(0.0, dodge_distance - dodge_traveled)
		if remaining > 0.0:
			var step := minf(remaining, dodge_speed * delta)
			dodge_traveled += step
			velocity.x = dodge_direction.x * (step / delta)
			velocity.z = dodge_direction.z * (step / delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

	match state:
		State.CHASE:
			_chase(delta)
		State.TELEGRAPH:
			_telegraph(delta)
		State.ATTACK:
			_attack(delta)
		State.RECOVERY:
			_recovery(delta)
		State.DODGE:
			_dodge(delta)
		State.CAST:
			_cast(delta)
		State.TAUNT:
			_taunt(delta)
		State.HIT:
			_hit_state(delta)
		State.DEAD:
			velocity.x = 0.0
			velocity.z = 0.0

	move_and_slide()
	_update_facing(delta)
	_update_flash(delta)
	_update_dodge_iframes(delta)


func _track_player(delta: float) -> void:
	# The player script's enum: IDLE 0, LIGHT 1, HEAVY 2, DODGE 3, AIR 4, DEAD 5.
	var pstate: int = int(player.get("state"))
	var attacking: bool = pstate == 1 or pstate == 2
	if attacking and not player_was_attacking:
		player_attack_count += 1
		player_attack_window = float(balance.get("punish", {}).get("player_spam_window", 3.0))
		player_pending_attack = true
		health_at_player_attack = health
		# Single committed attack: react with a short dodge telegraph so the
		# boss is not waiting out the full decision interval when the strike
		# lands (the player's active window starts ~0.28 s in).
		var spam_count: int = int(balance.get("punish", {}).get("player_spam_count", 3))
		if player_attack_count < spam_count and state == State.CHASE:
			react_attack_pending = true
			react_attack_timer = 0.12
	elif not attacking and player_was_attacking and player_pending_attack:
		if health >= health_at_player_attack - 0.01:
			player_miss = true
		player_pending_attack = false
	player_was_attacking = attacking
	# Retreat: the player moves away and the gap is wide enough.
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() > 0.1:
		var away: Vector3 = to_player.normalized()
		var pvel: Vector3 = player.get("velocity")
		pvel.y = 0.0
		if pvel.dot(away) > 0.6 and to_player.length() > 4.0:
			retreat_timer = minf(3.0, retreat_timer + delta)
		else:
			retreat_timer = maxf(0.0, retreat_timer - delta * 2.0)


func _update_stamina(delta: float) -> void:
	var in_action: bool = state == State.TELEGRAPH or state == State.ATTACK or state == State.CAST or state == State.TAUNT or state == State.HIT
	if in_action:
		stamina_delay = maxf(stamina_delay, 1.0)
		return
	stamina_delay -= delta
	if stamina_delay <= 0.0 and stamina < max_stamina:
		stamina = minf(max_stamina, stamina + float(balance.get("stamina", {}).get("regen", 10.0)) * delta)


func _chase(delta: float) -> void:
	if not ai_enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		boss_moving = false
		return
	if decision_timer <= 0.0:
		_decide()
		if state != State.CHASE:
			return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var lateral := 0.0
	var moving := true
	if dist <= float(balance.get("ranges", {}).get("heavy", 3.6)) and dist > float(balance.get("ranges", {}).get("light", 2.8)):
		# Just outside light range: circle at mid distance (strafe).
		lateral = sin(elapsed * 1.7) * 0.8
	elif dist <= float(balance.get("ranges", {}).get("light", 2.8)):
		# In range: keep a small circle so the duel is not static.
		lateral = sin(elapsed * 1.3) * 0.6
		moving = dist > 1.2
	if not moving:
		velocity.x = 0.0
		velocity.z = 0.0
		boss_moving = false
		return
	var speed := float(balance.get("speed", 1.3))
	var to_lock := to_player
	var yaw := atan2(-to_lock.x, -to_lock.z)
	var facing := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-facing.z, 0.0, facing.x)
	var dir := facing + right * lateral
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	boss_moving = true
	_anim_locomotion(delta, lateral, 0.5, speed)


func _try_reactive_dodge() -> void:
	if state != State.CHASE:
		return
	if player_attack_count >= int(balance.get("punish", {}).get("player_spam_count", 3)):
		return
	var dodge_data: Dictionary = balance.get("dodge", {})
	if stamina < float(dodge_data.get("stamina_cost", 20.0)) or dodge_cooldown > 0.0:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() > 4.5:
		return
	_start_dodge()

func _decide() -> void:
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var ranges: Dictionary = balance.get("ranges", {})
	var attacks: Dictionary = balance.get("attacks", {})
	var heavy_range := float(ranges.get("heavy", 3.6))
	var light_range := float(ranges.get("light", 2.8))
	var fire_range := float(ranges.get("fire", 14.0))
	var spam: Dictionary = balance.get("punish", {})
	var spam_count := int(spam.get("player_spam_count", 3))
	var player_spamming: bool = player_attack_count >= spam_count and player_attack_window > 0.0
	# Intro taunt: one taunt when the player first comes into aggro range.
	if not taunt_played and dist <= AGGRO_RANGE and state == State.CHASE:
		taunt_played = true
		_start_taunt()
		return
	var player_attacking: bool = int(player.get("state")) == 1 or int(player.get("state")) == 2
	var dodge_data: Dictionary = balance.get("dodge", {})
	var taunt_data: Dictionary = balance.get("taunt", {})

	# 1) Punish a player who spams light/heavy: heavy, timed to land in the
	# player's recovery (prep 0.12 / active 0.08 / recovery 0.22 for the player
	# light, heavy prep 0.6 / active 0.25 / recovery 0.7).
	if player_spamming and dist <= heavy_range and stamina >= float(attacks.get("heavy", {}).get("stamina_cost", 20.0)):
		Log_add("punish_heavy", "spam=%d dist=%.2f" % [player_attack_count, dist])
		_start_attack("heavy")
		return
	# 2) Dodge a single committed attack in range.
	if player_attacking and dist <= 4.5 and stamina >= float(dodge_data.get("stamina_cost", 20.0)) and dodge_cooldown <= 0.0:
		_start_dodge()
		return
	# 3) Fireball when the player is out of melee range.
	if dist > fire_range and stamina >= float(balance.get("fireball", {}).get("stamina_cost", 25.0)) and fire_cooldown <= 0.0:
		_start_fireball()
		return
	# 4) Taunt when the player retreats or whiffs a attack.
	var taunt_cd := float(taunt_data.get("cooldown", 4.0))
	if dist > light_range and taunt_cooldown <= 0.0 and stamina >= float(taunt_data.get("stamina_cost", 10.0)):
		if retreat_timer >= float(balance.get("punish", {}).get("retreat_time", 0.8)) or player_miss:
			_start_taunt()
			return
	# 5) Attacks: heavy on the pattern, light otherwise (heavy every 3rd).
	if dist <= heavy_range and stamina >= float(attacks.get("heavy", {}).get("stamina_cost", 20.0)):
		attack_count += 1
		if attack_count % 3 == 0 or float(player.get("health")) < max_health * 0.5:
			_start_attack("heavy")
			return
	if dist <= light_range and stamina >= float(attacks.get("light", {}).get("stamina_cost", 8.0)):
		_start_attack("light")
		return
	# 6) Otherwise approach / strafe (the _chase movement continues).


func _start_attack(kind: String) -> void:
	var attacks: Dictionary = balance.get("attacks", {})
	var data: Dictionary = attacks.get(kind, {})
	var cost := float(data.get("stamina_cost", 0.0))
	if stamina < cost:
		return
	stamina -= cost
	attack_kind = kind
	hit_applied = false
	attack_active_left = float(data.get("active", 0.1))
	state = State.TELEGRAPH
	state_timer = float(data.get("prep", 0.2))
	attack_cooldown = 0.0
	telegraph_mesh.visible = true
	telegraph_light.light_energy = 2.0
	AnimSetup.start_action(anim_tree, StringName(kind))
	Log_add("telegraph_" + kind, "prep=%.2f dmg=%.0f" % [state_timer, float(data.get("damage", 0.0))])


func _telegraph(delta: float) -> void:
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 80.0)
	telegraph_light.light_energy = lerpf(2.0, 5.0, pulse)
	telegraph_mesh.scale = Vector3.ONE * lerpf(0.9, 1.15, pulse)
	if state_timer <= 0.0:
		var data: Dictionary = balance.get("attacks", {}).get(attack_kind, {})
		state = State.ATTACK
		state_timer = float(data.get("active", 0.1)) + float(data.get("recovery", 0.4))
		attack_active_left = float(data.get("active", 0.1))
		hit_applied = false
		attack_hitbox.monitoring = true
		telegraph_mesh.visible = false
		telegraph_light.light_energy = 0.0
		Log_add("attack_" + attack_kind, "active window")


func _attack(delta: float) -> void:
	if attack_active_left > 0.0:
		attack_active_left = maxf(0.0, attack_active_left - delta)
		attack_hitbox.monitoring = true
		if not hit_applied:
			_try_hit_player()
	else:
		attack_hitbox.monitoring = false
	if state_timer <= 0.0:
		attack_hitbox.monitoring = false
		attack_cooldown = float(balance.get("retry", 1.2))
		_end_action()


func _try_hit_player() -> void:
	if hit_applied:
		return
	for body in attack_hitbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.get("is_invulnerable") != true and body.get("dead") != true:
			var dmg: float = float(balance.get("attacks", {}).get(attack_kind, {}).get("damage", 14.0))
			body.take_damage(dmg)
			CombatFeel.spawn_sparks(body.global_position + Vector3(0.0, 1.0, 0.0))
			hit_applied = true
			Log_add("player_hit", "%s dmg=%.0f" % [attack_kind, dmg])
			return


func _recovery(delta: float) -> void:
	if state_timer <= 0.0:
		attack_cooldown = float(balance.get("retry", 1.2))
		_end_action()


func _end_action() -> void:
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	attack_kind = ""
	attack_active_left = 0.0
	hit_applied = false
	state = State.CHASE
	decision_timer = decision_interval
	_anim_locomotion(0.01, 0.0, 0.5, 0.0)


func _start_dodge() -> void:
	var dodge_data: Dictionary = balance.get("dodge", {})
	var cost := float(dodge_data.get("stamina_cost", 20.0))
	if stamina < cost or dodge_cooldown > 0.0:
		return
	stamina -= cost
	dodge_cooldown = float(dodge_data.get("cooldown", 1.2))
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var side := Vector3(-to_player.z, 0.0, to_player.x)
	if side.length() < 0.1:
		side = Vector3(0.0, 0.0, 1.0)
	side = side.normalized() * float(dodge_side)
	dodge_side = -dodge_side
	dodge_direction = side
	dodge_distance = float(dodge_data.get("distance", 2.0))
	var roll_anim: Animation = anim_player.get_animation(&"roll_dodge") if anim_player != null else null
	var dur := roll_anim.length if roll_anim != null else 1.315
	dodge_speed = dodge_distance / dur
	dodge_traveled = 0.0
	dodge_iframes_timer = float(dodge_data.get("iframes_start", 0.12))
	dodge_iframes_active = false
	is_invulnerable = false
	state = State.DODGE
	state_timer = dur
	AnimSetup.start_action(anim_tree, &"dodge")
	Log_add("dodge", "dir=(%.2f,%.2f) dist=%.2f" % [dodge_direction.x, dodge_direction.z, dodge_distance])


func _dodge(delta: float) -> void:
	# The body owns the translation (the clip is in-place); i-frames open after
	# the invulnerable start so the roll is not free for its whole length.
	if state_timer <= 0.0:
		is_invulnerable = false
		dodge_iframes_active = false
		attack_cooldown = float(balance.get("retry", 1.2))
		state = State.RECOVERY
		state_timer = DODGE_RECOVERY


func _update_dodge_iframes(delta: float) -> void:
	if state != State.DODGE:
		if is_invulnerable:
			is_invulnerable = false
		return
	if not dodge_iframes_active:
		dodge_iframes_timer -= delta
		if dodge_iframes_timer <= 0.0:
			dodge_iframes_active = true
			is_invulnerable = true
	if dodge_iframes_active:
		dodge_iframes_timer -= delta
		if dodge_iframes_timer <= 0.0:
			dodge_iframes_active = false
			is_invulnerable = false


func _start_fireball() -> void:
	var fire: Dictionary = balance.get("fireball", {})
	var cost := float(fire.get("stamina_cost", 25.0))
	if stamina < cost or fire_cooldown > 0.0:
		return
	stamina -= cost
	fire_cooldown = float(fire.get("cooldown", 2.2))
	fireball_spawned = false
	state = State.CAST
	state_timer = 1.2
	AnimSetup.start_action(anim_tree, &"hadouken")
	Log_add("cast_fireball", "spawn_t=%.2f" % float(fire.get("spawn_time", 1.10)))


func _cast(delta: float) -> void:
	var elapsed_cast := 1.2 - state_timer
	if not fireball_spawned and elapsed_cast >= float(balance.get("fireball", {}).get("spawn_time", 1.10)):
		_spawn_fireball()
		fireball_spawned = true
	if state_timer <= 0.0:
		state = State.RECOVERY
		state_timer = FIREBALL_RECOVERY
		attack_cooldown = float(balance.get("retry", 1.2))


func _spawn_fireball() -> void:
	var packed: PackedScene = load("res://scenes/combat/boss_fireball.tscn")
	if packed == null:
		push_error("BALARRALS: boss fireball scene missing")
		return
	var projectile = packed.instantiate()
	get_tree().current_scene.add_child(projectile)
	var spawn := fire_bone.global_position if fire_bone != null else global_position + Vector3(0.0, 1.2, -0.5)
	var dir := Vector3.ZERO
	if player != null and is_instance_valid(player):
		dir = player.global_position - spawn
		dir.y = 0.0
	if dir.length() < 0.1:
		dir = -model.global_basis.z if model != null else Vector3.FORWARD
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	spawn += dir * 0.30
	var fire: Dictionary = balance.get("fireball", {})
	projectile.setup(spawn, dir * float(fire.get("speed", 20.0)), float(fire.get("damage", 22.0)))
	last_projectile = projectile
	Log_add("fireball_spawn", "speed=%.0f dmg=%.0f" % [float(fire.get("speed", 20.0)), float(fire.get("damage", 22.0))])


func _start_taunt() -> void:
	var taunt_data: Dictionary = balance.get("taunt", {})
	var cost := float(taunt_data.get("stamina_cost", 10.0))
	if stamina < cost or taunt_cooldown > 0.0:
		return
	stamina -= cost
	taunt_cooldown = float(taunt_data.get("cooldown", 4.0))
	player_miss = false
	retreat_timer = 0.0
	state = State.TAUNT
	state_timer = float(taunt_data.get("duration", 1.6))
	AnimBalarrals.start_taunt(anim_tree)
	Log_add("taunt", "stamina=%.0f" % stamina)


func _taunt(delta: float) -> void:
	if state_timer <= 0.0:
		state = State.CHASE
		decision_timer = decision_interval
		AnimSetup.enter_locomotion(anim_tree)
		AnimBalarrals.reset_taunt(anim_tree)
		_anim_locomotion(0.01, 0.0, 0.5, 0.0)


func _hit_state(delta: float) -> void:
	if state_timer <= 0.0:
		state = State.RECOVERY
		state_timer = float(balance.get("attacks", {}).get("light", {}).get("recovery", 0.22)) + 0.18
		AnimSetup.enter_locomotion(anim_tree)
		_anim_locomotion(0.01, 0.0, 0.5, 0.0)


func take_damage(amount: float, from_position: Vector3 = Vector3.INF) -> void:
	_take_damage(amount, from_position)


func _take_damage(amount: float, from_position: Vector3 = Vector3.INF) -> void:
	if dead or is_invulnerable:
		return
	var src := from_position
	if src == Vector3.INF:
		src = player.global_position if player != null and is_instance_valid(player) else global_position
	health -= amount
	Log_add("damage", "amount=%.0f health=%.0f" % [amount, health])
	if health <= 0.0:
		health = 0.0
		_die()
		return
	# Flinch + knockback + RGB spark-free white flash; the hit is committed.
	var away: Vector3 = global_position - src
	away.y = 0.0
	if away.length() < 0.1:
		away = -model.global_basis.z if model != null else Vector3.FORWARD
	knockback_vel = away.normalized() * float(balance.get("hit", {}).get("knockback_speed", 4.0))
	knockback_timer = knockback_time
	flash_timer = float(balance.get("hit", {}).get("flash_time", 0.12))
	_apply_flash()
	_start_hit_animation()
	CombatFeel.hitstop(float(balance.get("hit", {}).get("hitstop", 0.06)))


func _start_hit_animation() -> void:
	state = State.HIT
	state_timer = HIT_REACTION_LEN
	hit_applied = false
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	AnimSetup.start_action(anim_tree, &"hit")


func _die() -> void:
	dead = true
	health = 0.0
	state = State.DEAD
	state_timer = 0.0
	velocity = Vector3.ZERO
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	AnimSetup.start_action(anim_tree, &"death")
	AnimBalarrals.reset_taunt(anim_tree)
	Log_add("death", "health=0")


func _update_facing(delta: float) -> void:
	if model == null:
		return
	var to_player := player.global_position - global_position if player != null and is_instance_valid(player) else -global_position
	to_player.y = 0.0
	if to_player.length() < 0.1:
		return
	var yaw := atan2(-to_player.x, -to_player.z)
	model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-14.0 * delta))


func _anim_locomotion(delta: float, lateral: float, back: float, speed: float) -> void:
	if anim_tree == null:
		return
	if speed <= 0.1:
		boss_moving = false
		AnimSetup.enter_locomotion(anim_tree)
		AnimSetup.set_locomotion(anim_tree, 0.0)
		return
	boss_moving = true
	AnimSetup.enter_lock_locomotion(anim_tree)
	# Lateral input = pure strafe (the 5-point boss blend has the walk strafes
	# at y=0); forward/back keeps the walk point at y=0.5.
	var y := 0.0 if absf(lateral) > 0.1 else clampf(back, 0.0, 1.0)
	anim_tree.set("parameters/lock_locomotion/blend_position", Vector2(clampf(lateral, -1.0, 1.0), y))


func _update_flash(_delta: float) -> void:
	if flash_timer <= 0.0:
		_unflash()


func _apply_flash() -> void:
	flash_meshes.clear()
	flash_originals.clear()
	for mi in _find_meshes(model):
		if mi == null or mi.mesh == null:
			continue
		var originals: Array = []
		for s in range(mi.mesh.get_surface_count()):
			originals.append(mi.get_surface_override_material(s))
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			if mat == null:
				continue
			var dup := mat.duplicate()
			if dup is StandardMaterial3D:
				var bm := dup as StandardMaterial3D
				bm.albedo_color = Color.WHITE
				bm.emission_enabled = true
				bm.emission = Color.WHITE
				bm.emission_energy_multiplier = 3.0
			else:
				dup.set("albedo_color", Color.WHITE)
			mi.set_surface_override_material(s, dup)
		flash_meshes.append(mi)
		flash_originals.append(originals)


func _unflash() -> void:
	if flash_meshes.is_empty():
		return
	for i in range(flash_meshes.size()):
		var mi: MeshInstance3D = flash_meshes[i]
		var originals: Array = flash_originals[i] if i < flash_originals.size() else []
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			mi.set_surface_override_material(s, originals[s] if s < originals.size() else null)
	flash_meshes.clear()
	flash_originals.clear()


func _reset_visuals() -> void:
	if telegraph_mesh != null:
		telegraph_mesh.visible = false
	if telegraph_light != null:
		telegraph_light.light_energy = 0.0
	if attack_hitbox != null:
		attack_hitbox.monitoring = false
	_unflash()
	if anim_tree != null and anim_playback != null:
		AnimSetup.reset_animation(anim_tree, anim_playback)
		AnimBalarrals.reset_taunt(anim_tree)
		_anim_locomotion(0.01, 0.0, 0.5, 0.0)


func reset_combat() -> void:
	dead = false
	health = max_health
	stamina = max_stamina
	state = State.CHASE
	state_timer = 0.0
	decision_timer = decision_interval
	attack_cooldown = 0.0
	fire_cooldown = 0.0
	dodge_cooldown = 0.0
	taunt_cooldown = 0.0
	knockback_timer = 0.0
	knockback_vel = Vector3.ZERO
	flash_timer = 0.0
	_is_invuln_reset()
	velocity = Vector3.ZERO
	attack_hitbox.monitoring = false
	telegraph_mesh.visible = false
	telegraph_light.light_energy = 0.0
	attack_kind = ""
	attack_active_left = 0.0
	hit_applied = false
	player_attack_count = 0
	player_attack_window = 0.0
	player_pending_attack = false
	player_miss = false
	retreat_timer = 0.0
	attack_count = 0
	dodge_traveled = 0.0
	dodge_side = 1
	taunt_played = false
	fireball_spawned = false
	if anim_tree != null and anim_playback != null:
		AnimSetup.reset_animation(anim_tree, anim_playback)
		AnimBalarrals.reset_taunt(anim_tree)
		anim_tree.set("parameters/locomotion/blend_position", 0.0)
	global_position = spawn_position
	position.y = 0.0
	_log("reset", "health=%d" % int(max_health))


func _is_invuln_reset() -> void:
	is_invulnerable = false
	dodge_iframes_active = false


func _log(event: String, detail: String) -> void:
	log.append({"t": snappedf(elapsed, 0.001), "event": event, "detail": detail})
	if log.size() > 200:
		log.pop_front()


func Log_add(event: String, detail: String) -> void:
	_log(event, detail)