extends SceneTree

# Inspects baked root motion in the Hips translation track over time.

const DIR := "res://assets/characters/player_mixamo/"
const CLIP_FILES := {
	"light_attack": "Player_LightAttack.fbx",
	"heavy_attack": "Player_HeavyAttack.fbx",
}

func _initialize() -> void:
	for name in CLIP_FILES:
		var packed: PackedScene = load(DIR + String(CLIP_FILES[name]))
		var root: Node = packed.instantiate()
		var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
		print("CLIP ", name, " len=", snappedf(anim.length, 0.001), " tracks=", anim.get_track_count())
		for t in range(anim.get_track_count()):
			var path := str(anim.track_get_path(t))
			if anim.track_get_type(t) == 1 and path.contains("Hips"):
				var n := anim.track_get_key_count(t)
				var first: Vector3 = anim.track_get_key_value(t, 0)
				var maxd := 0.0
				var maxk := 0
				var max_pos := first
				for k in range(n):
					var v: Vector3 = anim.track_get_key_value(t, k)
					var d := Vector2(v.x, v.z).distance_to(Vector2(first.x, first.z))
					if d > maxd:
						maxd = d
						maxk = k
						max_pos = v
				print("  HIPS track=", t, " keys=", n, " first=", first, " last=", anim.track_get_key_value(t, n - 1))
				print("  max XZ from first=", snappedf(maxd, 0.001), " at key ", maxk, " t=", snappedf(anim.track_get_key_time(t, maxk), 0.001), " pos=", max_pos)
				# Sample every 6th key.
				var step := maxi(1, n / 12)
				var samples: Array[String] = []
				for k in range(0, n, step):
					var v: Vector3 = anim.track_get_key_value(t, k)
					samples.append("%s:(%.2f,%.2f)" % [snappedf(anim.track_get_key_time(t, k), 0.01), v.x, v.z])
				print("  samples=", " ".join(samples))
		root.queue_free()
	quit()