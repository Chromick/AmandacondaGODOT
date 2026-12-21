extends SceneTree

# Finds the Fireball frame where the right arm is most extended (elbow angle min).

const FILE := "res://assets/characters/player_mixamo/Player_Fireball.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
	var arm := -1
	var fore := -1
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if path.contains("mixamorig_RightArm") and anim.track_get_type(t) == 2:
			arm = t
		elif path.contains("mixamorig_RightForeArm") and anim.track_get_type(t) == 2:
			fore = t
	print("ARM TRACK=", arm, " FORE TRACK=", fore, " len=", anim.length)
	var n := anim.track_get_key_count(fore)
	var best_t := 0.0
	var best_angle := 1e9
	var worst_t := 0.0
	var worst_angle := -1e9
	for k in range(n):
		var qf: Quaternion = anim.track_get_key_value(fore, k)
		var qa: Quaternion = anim.track_get_key_value(arm, k)
		var rel: Quaternion = qf * qa.inverse()
		var angle := rad_to_deg(rel.get_angle())
		if angle < best_angle:
			best_angle = angle
			best_t = anim.track_get_key_time(fore, k)
		if angle > worst_angle:
			worst_angle = angle
			worst_t = anim.track_get_key_time(fore, k)
	print("ELBOW min=", snappedf(best_angle, 0.1), " at t=", snappedf(best_t, 0.001),
		" max=", snappedf(worst_angle, 0.1), " at t=", snappedf(worst_t, 0.001))
	# Sample the relative angle over time.
	var step := maxi(1, n / 10)
	for k in range(0, n, step):
		var qf: Quaternion = anim.track_get_key_value(fore, k)
		var qa: Quaternion = anim.track_get_key_value(arm, k)
		var rel: Quaternion = qf * qa.inverse()
		print("  t=", snappedf(anim.track_get_key_time(fore, k), 0.01),
			" elbow=", snappedf(rad_to_deg(rel.get_angle()), 0.1))
	root.queue_free()
	quit()