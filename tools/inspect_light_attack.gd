extends SceneTree

# Inspects the light/heavy attack clips: length, tracks, and the right-arm
# rotation profile (transform tracks) so dead zones / the impact frame are measured.

const FILE := "res://assets/characters/player_mixamo/Player_LightAttack.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	if packed == null:
		print("LOAD FAILED")
		quit(1)
		return
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null:
		print("NO ANIMATIONPLAYER")
		quit(1)
		return
	for anim_name in ap.get_animation_list():
		var anim: Animation = ap.get_animation(anim_name)
		print("CLIP ", anim_name, " len=", anim.length, " tracks=", anim.get_track_count())
		_profile(anim)
	root.queue_free()
	quit()

func _rot_at(anim: Animation, t: int, time: float) -> Quaternion:
	var v: Variant = anim.interpolate_track(t, time)
	if v is Quaternion:
		return v as Quaternion
	if v is Transform3D:
		return (v as Transform3D).basis.get_rotation_quaternion()
	if v is Vector3:
		return Quaternion.IDENTITY
	return Quaternion.IDENTITY

func _profile(anim: Animation) -> void:
	var tracks: Array[int] = []
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if path.contains("RightForeArm") or path.contains("RightArm"):
			tracks.append(t)
	print("  arm_tracks=", tracks.size())
	if tracks.is_empty():
		return
	var fps := 120.0
	var steps := maxi(2, int(ceil(anim.length * fps)))
	var prev := {}
	var speeds: Array[float] = []
	for i in range(steps + 1):
		var time := anim.length * float(i) / float(steps)
		var key := {}
		for t in tracks:
			key[t] = _rot_at(anim, t, time)
		if prev.size() > 0:
			var d := 0.0
			for t in tracks:
				var a: Quaternion = prev[t]
				var b: Quaternion = key[t]
				d = maxf(d, absf(a.dot(b)))
			var angle := acos(clampf(absf(d), -1.0, 1.0)) * 2.0
			speeds.append(angle * fps)
		prev = key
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
	print("  samples=", speeds.size(), " peak_speed=", snappedf(speeds[peak_i], 0.001), " rad/s at t=", snappedf(anim.length * float(peak_i) / float(speeds.size()), 3))
	print("  longest_low_window_samples=", longest, " (%.3f s)" % (float(longest) / fps))
	# coarse profile every 0.1 s
	var row := ""
	var step := maxi(1, int(fps * 0.1))
	for i in range(0, speeds.size(), step):
		row += "%d:%0.1f " % [i / int(fps), speeds[i]]
	print("  speed profile (t:speed): ", row)
	var keys := 0
	for t in range(anim.get_track_count()):
		keys += anim.track_get_key_count(t)
	print("  total_keys=", keys, " tracks=", anim.get_track_count())