extends SceneTree

# Inspects baked root motion and the Fireball hand extension frame.
# Run: Godot --headless --path . --script res://tools/inspect_root_motion.gd

const DIR := "res://assets/characters/player_mixamo/"
const CLIP_FILES := {
	"idle": "Player_Idle.fbx",
	"light_attack": "Player_LightAttack.fbx",
	"heavy_attack": "Player_HeavyAttack.fbx",
	"roll_dodge": "Player_Roll.fbx",
	"hadouken": "Player_Fireball.fbx",
}

func _initialize() -> void:
	for name in CLIP_FILES:
		var packed: PackedScene = load(DIR + String(CLIP_FILES[name]))
		if packed == null:
			print("MISSING ", name)
			continue
		var root: Node = packed.instantiate()
		var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap == null or ap.get_animation_list().is_empty():
			print("NOANIM ", name)
			root.queue_free()
			continue
		var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
		print("CLIP ", name, " len=", snappedf(anim.length, 0.001), " tracks=", anim.get_track_count())
		var hips := -1
		var hand := -1
		var forearm := -1
		for t in range(anim.get_track_count()):
			var path := str(anim.track_get_path(t))
			if anim.track_get_type(t) == 1 and path.contains("Hips"):
				hips = t
			if path.contains("mixamorig_RightHand") and anim.track_get_type(t) == 1:
				hand = t
			if path.contains("mixamorig_RightForeArm") and anim.track_get_type(t) == 4:
				forearm = t
		if hips >= 0:
			var n := anim.track_get_key_count(hips)
			var a: Vector3 = anim.track_get_key_value(hips, 0)
			var b: Vector3 = anim.track_get_key_value(hips, n - 1)
			print("  HIPS XZ delta=", Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)), " first=", a, " last=", b)
		else:
			print("  no HIPS translation track")
		if hand >= 0 and forearm >= 0:
			# Angle between upper arm and forearm per keyframe of the forearm track.
			var best_t := 0.0
			var best_angle := 1e9
			var worst_angle := -1e9
			var worst_t := 0.0
			var nf := anim.track_get_key_count(forearm)
			for k in range(nf):
				var q: Quaternion = anim.track_get_key_value(forearm, k)
				# The forearm track is local to the upper arm; use its angle from rest
				# as a proxy for how far the elbow is extended.
				var angle := rad_to_deg(q.get_angle())
				if angle < best_angle:
					best_angle = angle
					best_t = anim.track_get_key_time(forearm, k)
				if angle > worst_angle:
					worst_angle = angle
					worst_t = anim.track_get_key_time(forearm, k)
			print("  FOREARM angle min=", snappedf(best_angle, 0.1), " at t=", snappedf(best_t, 0.001),
				" max=", snappedf(worst_angle, 0.1), " at t=", snappedf(worst_t, 0.001))
		root.queue_free()
	quit()