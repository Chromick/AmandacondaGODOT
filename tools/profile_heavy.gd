extends SceneTree

# Profiles the light attack clip: right-forearm rotation speed, longest low
# motion window (dead zone), peak (impact), and Hips XZ travel.

const FILE := "res://assets/characters/player_mixamo/Player_HeavyAttack.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
	print("CLIP len=", anim.length, " tracks=", anim.get_track_count())
	_profile(anim, "RightForeArm")
	_profile(anim, "RightArm")
	_profile_hips(anim)
	root.queue_free()
	quit()

func _track(anim: Animation, needle: String) -> int:
	for t in range(anim.get_track_count()):
		if str(anim.track_get_path(t)).contains(needle):
			return t
	return -1

func _keys(anim: Animation, t: int) -> Array:
	var out: Array = []
	for k in range(anim.track_get_key_count(t)):
		out.append([anim.track_get_key_time(t, k), anim.track_get_key_value(t, k)])
	return out

func _sample(keys: Array, time: float) -> Variant:
	if keys.is_empty():
		return null
	if time <= float(keys[0][0]):
		return keys[0][1]
	if time >= float(keys[-1][0]):
		return keys[-1][1]
	for i in range(keys.size() - 1):
		var t0: float = keys[i][0]
		var t1: float = keys[i + 1][0]
		if time >= t0 and time <= t1:
			var a: Variant = keys[i][1]
			var b: Variant = keys[i + 1][1]
			var f := (time - t0) / maxf(0.0001, t1 - t0)
			if a is Quaternion and b is Quaternion:
				return (a as Quaternion).slerp(b, f)
			if a is Transform3D and b is Transform3D:
				var ta: Transform3D = a
				var tb: Transform3D = b
				return Transform3D(ta.basis.slerp(tb.basis, f), ta.origin.lerp(tb.origin, f))
			if a is Vector3 and b is Vector3:
				return (a as Vector3).lerp(b, f)
			return b
	return keys[-1][1]

func _profile(anim: Animation, needle: String) -> void:
	var t := _track(anim, needle)
	if t < 0:
		print("NO TRACK ", needle)
		return
	var keys := _keys(anim, t)
	print("=== ", needle, " keys=", keys.size())
	var fps := 120.0
	var steps := maxi(2, int(ceil(anim.length * fps)))
	var prev: Variant = null
	var speeds: Array[float] = []
	for i in range(steps + 1):
		var time := anim.length * float(i) / float(steps)
		var v: Variant = _sample(keys, time)
		if prev != null and v != null:
			var ang := 0.0
			if prev is Quaternion and v is Quaternion:
				ang = acos(clampf(absf((prev as Quaternion).dot(v as Quaternion)), -1.0, 1.0)) * 2.0
			elif prev is Transform3D and v is Transform3D:
				ang = acos(clampf(absf((prev as Transform3D).basis.get_rotation_quaternion().dot((v as Transform3D).basis.get_rotation_quaternion())), -1.0, 1.0)) * 2.0
			speeds.append(ang * fps)
		prev = v
	var longest := 0
	var cur := 0
	var peak_i := 0
	for i in range(speeds.size()):
		if speeds[i] < 0.35:
			cur += 1
			longest = maxi(longest, cur)
		else:
			cur = 0
		if speeds[i] > speeds[peak_i]:
			peak_i = i
	print("  samples=", speeds.size(), " peak=", snappedf(speeds[peak_i], 0.001), " rad/s t=", snappedf(anim.length * float(peak_i) / float(speeds.size()), 3))
	print("  longest_low_samples=", longest, " (%.3f s)" % (float(longest) / fps))
	var row := ""
	var step := maxi(1, int(fps * 0.05))
	for i in range(0, speeds.size(), step):
		row += "%d:%0.1f " % [i / int(fps), speeds[i]]
	print("  profile: ", row)

func _profile_hips(anim: Animation) -> void:
	var t := _track(anim, "Hips")
	if t < 0:
		print("NO HIPS")
		return
	var keys := _keys(anim, t)
	print("=== HIPS keys=", keys.size())
	var first: Variant = keys[0][1]
	var last: Variant = keys[-1][1]
	if first is Transform3D and last is Transform3D:
		print("  start=", (first as Transform3D).origin, " end=", (last as Transform3D).origin)
		print("  XZ delta=", Vector2((first as Transform3D).origin.x, (first as Transform3D).origin.z).distance_to(Vector2((last as Transform3D).origin.x, (last as Transform3D).origin.z)))
	else:
		print("  start=", first, " end=", last)