extends SceneTree

# Dumps the right-forearm / right-arm transform keys of an attack clip so the
# swing profile (windup, impact, recovery, dead zones) can be read numerically.

const FILE := "res://assets/characters/player_mixamo/Player_LightAttack.fbx"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
	print("CLIP len=", anim.length, " tracks=", anim.get_track_count())
	for want in ["RightForeArm", "RightArm", "Hips"]:
		for t in range(anim.get_track_count()):
			var path := str(anim.track_get_path(t))
			if path.contains(want):
				print("=== ", want, " type=", anim.track_get_type(t), " keys=", anim.track_get_key_count(t))
				for k in range(anim.track_get_key_count(t)):
					var time: float = anim.track_get_key_time(t, k)
					var v: Variant = anim.track_get_key_value(t, k)
					if v is Transform3D:
						var tr: Transform3D = v
						print("%7.3f pos=%s rot=%s" % [time, str(tr.origin), str(tr.basis.get_rotation_quaternion().get_euler() * 180.0 / PI)])
					else:
						print("%7.3f %s" % [time, str(v)])
				break
	root.queue_free()
	quit()