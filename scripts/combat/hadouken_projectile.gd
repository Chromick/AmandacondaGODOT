extends Area3D

const VfxSheet := preload("res://scripts/vfx/vfx_sheet.gd")

# Hadouken projectile: the virus sprite (additive billboard, 0.8 s loop) with a
# green omni light. It travels in a straight line, hits the first enemy body and
# applies damage once. The player spawns it with setup(); the test can read the
# velocity/position before it frees itself.

var velocity := Vector3.ZERO
var damage := 22.0
var lifetime := 0.0
var max_lifetime := 2.5
var hit := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # enemy layer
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
	# The projectile is now the virus sheet: additive billboard looping every
	# 0.8 s, plus a green omni light that travels with it. Collision, speed and
	# damage are untouched (they live in setup()/_physics_process).
	var sprite := VfxSheet.create_virus(self)
	if sprite != null:
		sprite.position = Vector3.ZERO

	var light := OmniLight3D.new()
	light.name = "VirusLight"
	light.light_color = Color(0.35, 1.0, 0.45)
	light.light_energy = 3.0
	light.omni_range = 7.0
	light.omni_attenuation = 2.0
	light.shadow_enabled = false
	add_child(light)

func _physics_process(delta: float) -> void:
	if hit:
		return
	lifetime += delta
	if lifetime >= max_lifetime:
		queue_free()
		return
	global_position += velocity * delta
	for body in get_overlapping_bodies():
		if body.is_in_group("enemy") and body.has_method("take_damage"):
			_hit(body)
			return

func _on_body(body: Node3D) -> void:
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		_hit(body)

func _hit(body: Node3D) -> void:
	if hit:
		return
	hit = true
	body.take_damage(damage)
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