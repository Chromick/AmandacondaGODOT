extends Area3D

# Balarrals fireball: the same visual as the player's hadouken, but it travels
# at the player (collision layer 1) instead of the enemy layer. The boss spawns
# it with setup() from its left hand at range.

const CombatFeel := preload("res://scripts/combat/combat_feel.gd")

var velocity := Vector3.ZERO
var damage := 22.0
var lifetime := 0.0
var max_lifetime := 2.5
var hit := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1  # player layer
	monitoring = true
	monitorable = false
	var shape := SphereShape3D.new()
	shape.radius = 0.18
	$CollisionShape3D.shape = shape
	body_entered.connect(_on_body)
	_build_visual()

func setup(spawn: Vector3, vel: Vector3, dmg: float) -> void:
	global_position = spawn
	velocity = vel
	damage = dmg

func _build_visual() -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "FireballMesh"
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 8
	sphere.rings = 6
	mesh.mesh = sphere
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hadouken_projectile.gdshader")
	mesh.material_override = mat
	add_child(mesh)

	var particles := GPUParticles3D.new()
	particles.name = "Halo"
	particles.amount = 36
	particles.lifetime = 0.7
	particles.local_coords = false
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.direction = Vector3(0, 0, -1)
	proc.spread = 180.0
	proc.initial_velocity_min = 1.0
	proc.initial_velocity_max = 3.0
	proc.gravity = Vector3.ZERO
	proc.damping_min = 1.0
	proc.damping_max = 2.5
	proc.scale_min = 0.4
	proc.scale_max = 1.1
	proc.color = Color(0.35, 1.0, 0.45, 0.9)
	particles.process_material = proc
	var psphere := SphereMesh.new()
	psphere.radius = 0.035
	psphere.height = 0.07
	psphere.radial_segments = 6
	psphere.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.4, 1.0, 0.5, 0.95)
	pmat.emission_enabled = true
	pmat.emission = Color(0.2, 1.0, 0.4, 1.0)
	pmat.emission_energy_multiplier = 2.5
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particles.draw_pass_1 = psphere
	psphere.material = pmat
	add_child(particles)

func _physics_process(delta: float) -> void:
	if hit:
		return
	lifetime += delta
	if lifetime >= max_lifetime:
		queue_free()
		return
	global_position += velocity * delta
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			_hit(body)
			return

func _on_body(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		_hit(body)

func _hit(body: Node3D) -> void:
	if hit:
		return
	hit = true
	body.take_damage(damage)
	CombatFeel.hitstop(0.06)
	CombatFeel.shake(0.10)
	_impact()
	queue_free()

func _impact() -> void:
	var burst := GPUParticles3D.new()
	burst.name = "Impact"
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 24
	burst.lifetime = 0.5
	burst.local_coords = false
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.direction = Vector3.ZERO
	proc.spread = 180.0
	proc.initial_velocity_min = 2.0
	proc.initial_velocity_max = 6.0
	proc.gravity = Vector3.ZERO
	proc.color = Color(0.45, 1.0, 0.55, 1.0)
	burst.process_material = proc
	var psphere := SphereMesh.new()
	psphere.radius = 0.04
	psphere.height = 0.08
	psphere.radial_segments = 6
	psphere.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.5, 1.0, 0.6)
	pmat.emission_enabled = true
	pmat.emission = Color(0.3, 1.0, 0.4)
	pmat.emission_energy_multiplier = 3.0
	burst.draw_pass_1 = psphere
	psphere.material = pmat
	get_tree().current_scene.add_child(burst)
	burst.global_position = global_position
	burst.emitting = true