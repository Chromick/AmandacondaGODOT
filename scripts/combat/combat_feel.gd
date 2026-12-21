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


# Impacto RGB frame-a-frame no ponto do acerto. Antes eram 3 caixinhas
# (vermelha/verde/azul) que pareciam travessoes; agora e o sprite de impacto
# (mesmo sistema do slash/virus: sheet RGBA + material aditivo).
static func spawn_sparks(position: Vector3, count: int = 3) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	VfxSheet.create_impact(tree.current_scene, position)