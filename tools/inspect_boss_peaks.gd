extends SceneTree

# Find the impact peak (max angular speed of the forearm) inside the boss attack
# clips so the retime anchors can place the hit inside the active window.
# Usage: godot --headless --script res://tools/inspect_boss_peaks.gd

const KIT := "res://assets/characters/balarrals_kit/"
const FILES := {
	"light_attack": "Balarrals_LightAttack.fbx",
	"heavy_attack": "Balarrals_HeavyAttack.fbx",
	"fireball": "Balarrals_Fireball.fbx",
	"roll_dodge": "Balarrals_Roll.fbx",
	"taunt": "Balarrals_Taunt.fbx",
	"death": "Balarrals_Death.fbx",
}

func _initialize() -> void:
	for key in FILES:
		var packed := load(KIT + String(FILES[key]))
		if packed == null:
			print("MISSING ", key)
			continue
		var scene: Node = packed.instantiate()
		var ap := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap == null:
			ap = scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var anim := ap.get_animation(ap.get_animation_list()[0])
		print("=== ", key, " len=", anim.length)
		for bone in ["RightForeArm", "LeftForeArm", "RightArm"]:
			var peak := _peak(anim, bone)
			print("  ", bone, " peak_t=%.3f speed=%.1f" % [peak["t"], peak["speed"]])
		scene.free()
	quit()

func _track(anim: Animation, bone: String) -> int:
	for i in range(anim.get_track_count()):
		if str(anim.track_get_path(i)).ends_with(bone) and anim.track_get_type(i) == 2:
			return i
	return -1

func _sample(anim: Animation, t: int, time: float) -> Variant:
	var n := anim.track_get_key_count(t)
	if n == 0:
		return null
	if time <= float(anim.track_get_key_time(t, 0)):
		return anim.track_get_key_value(t, 0)
	if time >= float(anim.track_get_key_time(t, n - 1)):
		return anim.track_get_key_value(t, n - 1)
	for i in range(n - 1):
		var t0 := float(anim.track_get_key_time(t, i))
		var t1 := float(anim.track_get_key_time(t, i + 1))
		if time >= t0 and time <= t1:
			var a: Variant = anim.track_get_key_value(t, i)
			var b: Variant = anim.track_get_key_value(t, i + 1)
			var f := (time - t0) / maxf(0.0001, t1 - t0)
			if a is Quaternion and b is Quaternion:
				return (a as Quaternion).slerp(b as Quaternion, f)
			if a is Transform3D and b is Transform3D:
				return Transform3D((a as Transform3D).basis.slerp((b as Transform3D).basis, f), (a as Transform3D).origin.lerp((b as Transform3D).origin, f))
			if a is Vector3 and b is Vector3:
				return (a as Vector3).lerp(b as Vector3, f)
			return b
	return anim.track_get_key_value(t, n - 1)

func _peak(anim: Animation, bone: String) -> Dictionary:
	var t := _track(anim, bone)
	if t < 0:
		return {"t": -1.0, "speed": 0.0}
	var steps := maxi(2, int(ceil(anim.length * 120.0)))
	var prev: Variant = null
	var best: Dictionary = {"t": 0.0, "speed": -1.0}
	for i in range(steps + 1):
		var time := anim.length * float(i) / float(steps)
		var v: Variant = _sample(anim, t, time)
		if prev != null and v != null:
			var ang := 0.0
			if prev is Quaternion and v is Quaternion:
				ang = acos(clampf(absf((prev as Quaternion).dot(v as Quaternion)), -1.0, 1.0)) * 2.0
			elif prev is Transform3D and v is Transform3D:
				ang = acos(clampf(absf((prev as Transform3D).basis.get_rotation_quaternion().dot((v as Transform3D).basis.get_rotation_quaternion())), -1.0, 1.0)) * 2.0
			var speed: float = ang * 120.0
			if speed > float(best["speed"]):
				best = {"t": time, "speed": speed}
		prev = v
	return best