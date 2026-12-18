extends Node

const FILES := [
	"idle.fbx",
	"walk.fbx",
	"run.fbx",
	"light_attack.fbx",
	"heavy_attack.fbx",
	"roll_dodge.fbx",
	"hit_reaction.fbx",
	"death.fbx",
]

func _ready() -> void:
	for file in FILES:
		print("=== ", file)
		var packed := load("res://assets/animations/" + file)
		if packed == null:
			print("LOAD_FAILED")
			continue
		var scene: Node = packed.instantiate()
		print("root=", scene.name, " class=", scene.get_class(), " children=", scene.get_child_count())
		var aps := scene.find_children("*", "AnimationPlayer", true, false)
		if aps.is_empty():
			print("no AnimationPlayer")
		for ap in aps:
			var player := ap as AnimationPlayer
			if player == null:
				continue
			print("  AnimationPlayer=", ap.name, " anims=", player.get_animation_list())
			for anim_name in player.get_animation_list():
				var anim := player.get_animation(anim_name)
				if anim == null:
					continue
				print("    anim=", anim_name, " length=", anim.length, " tracks=", anim.get_track_count())
				for i in range(mini(anim.get_track_count(), 12)):
					print("      track=", i, " type=", anim.track_get_type(i), " path=", anim.track_get_path(i))
		var skels := scene.find_children("*", "Skeleton3D", true, false)
		if skels.is_empty():
			print("no Skeleton3D")
		for skel in skels:
			var s := skel as Skeleton3D
			if s == null:
				continue
			print("  Skeleton3D=", skel.name, " bones=", s.get_bone_count())
			for i in range(mini(s.get_bone_count(), 20)):
				print("    bone ", i, "=", s.get_bone_name(i))
			if s.get_bone_count() > 20:
				print("    ...")
		var meshes := scene.find_children("*", "MeshInstance3D", true, false)
		print("  MeshInstance3D=", meshes.size())
		scene.queue_free()
	get_tree().quit()
