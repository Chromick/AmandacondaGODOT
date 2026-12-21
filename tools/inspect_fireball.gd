extends SceneTree

# Inspects the Fireball clip: track types and the arm extension frame.

const FILE := "res://assets/characters/player_mixamo/Player_Fireball.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
	print("CLIP len=", anim.length, " tracks=", anim.get_track_count())
	var tracks := {}
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if path.contains("RightArm") or path.contains("RightForeArm") or path.contains("RightHand"):
			tracks[path] = [anim.track_get_type(t), anim.track_get_key_count(t)]
	for k in tracks.keys():
		print("TRACK ", k, " type=", tracks[k][0], " keys=", tracks[k][1])
	# Find the forearm rotation track and sample its angle from the first key.
	var rot_track := -1
	var rot_type := -1
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if path.contains("mixamorig_RightForeArm") and (anim.track_get_type(t) == 3 or anim.track_get_type(t) == 1):
			rot_track = t
			rot_type = anim.track_get_type(t)
			break
	print("FOREMARK TRACK=", rot_track, " type=", rot_type)
	if rot_track >= 0:
		var n := anim.track_get_key_count(rot_track)
		var best_t := 0.0
		var best_val: Variant = null
		var worst_t := 0.0
		var worst_val: Variant = null
		for k in range(n):
			var v: Variant = anim.track_get_key_value(rot_track, k)
			var angle := 0.0
			if v is Quaternion:
				angle = rad_to_deg((v as Quaternion).get_angle())
			elif v is Vector3:
				angle = v.length()
			if best_val == null or angle < best_val:
				best_val = angle
				best_t = anim.track_get_key_time(rot_track, k)
			if worst_val == null or angle > worst_val:
				worst_val = angle
				worst_t = anim.track_get_key_time(rot_track, k)
		print("FOREARM angle min=", snappedf(best_val if best_val != null else 0.0, 0.1), " at t=", snappedf(best_t, 0.001),
			" max=", snappedf(worst_val if worst_val != null else 0.0, 0.1), " at t=", snappedf(worst_t, 0.001))
	root.queue_free()
	quit()