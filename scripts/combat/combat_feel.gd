class_name CombatFeel
extends RefCounted

# Global hit-stop and camera shake for the duel.
#
# Both the player and the enemies call CombatFeel.frozen() at the top of their
# _physics_process, so a hit stops the whole exchange (not just one body) for
# 40-70 ms. shake() feeds a small decaying offset the player adds to the camera.

static var hitstop_timer := 0.0
static var shake_timer := 0.0

static func hitstop(seconds: float) -> void:
	hitstop_timer = maxf(hitstop_timer, seconds)

static func shake(amount: float) -> void:
	shake_timer = maxf(shake_timer, amount)

static func frozen() -> bool:
	return hitstop_timer > 0.0

static func tick(delta: float) -> void:
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - delta)

# Decaying camera offset in metres; called after tick().
static func shake_offset() -> Vector3:
	if shake_timer <= 0.0:
		return Vector3.ZERO
	var k := clampf(shake_timer / 0.18, 0.0, 1.0)
	return Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.035 * k


# RGB spark burst (red / green / blue) at the impact point. Used by melee
# hits and by the boss's fireball so every impact reads the same way.
static func spawn_sparks(position: Vector3, count: int = 3) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var burst := Node3D.new()
	burst.name = "SparkBurst"
	tree.current_scene.add_child(burst)
	burst.global_position = position
	var colors: Array[Color] = [
		Color(1.0, 0.08, 0.08, 1.0),
		Color(0.08, 1.0, 0.15, 1.0),
		Color(0.10, 0.35, 1.0, 1.0),
	]
	for i in range(count):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.06, 0.45)
		mi.mesh = box
		var col: Color = colors[i % colors.size()]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 5.0
		mi.material_override = mat
		mi.position = Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.5), randf_range(-0.2, 0.2))
		mi.rotation = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		burst.add_child(mi)
		var tw := burst.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "scale", Vector3(2.0, 2.0, 4.0), 0.10)
		tw.tween_property(mat, "albedo_color", Color(col.r, col.g, col.b, 0.0), 0.22).set_delay(0.10)
	var tween := burst.create_tween()
	tween.tween_interval(0.45)
	tween.tween_callback(burst.queue_free)
	burst.add_to_group("sparks")