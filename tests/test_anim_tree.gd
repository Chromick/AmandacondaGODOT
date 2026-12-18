extends Node

func _ready() -> void:
	var source: Node = load("res://assets/animations/idle.fbx").instantiate()
	add_child(source)
	var source_player := source.get_node("AnimationPlayer") as AnimationPlayer
	var light_packed := load("res://assets/animations/light_attack.fbx")
	var light_scene: Node = light_packed.instantiate()
	var light_player := light_scene.get_node("AnimationPlayer") as AnimationPlayer
	var light_anim := light_player.get_animation("mixamo_com").duplicate()
	light_anim.loop_mode = Animation.LOOP_NONE
	var lib := source_player.get_animation_library(&"")
	if lib == null:
		lib = AnimationLibrary.new()
		source_player.add_animation_library(&"", lib)
	lib.add_animation("light", light_anim)
	light_scene.queue_free()

	var target: Node = load("res://assets/models/Player_hoodie_old.glb").instantiate()
	add_child(target)
	var target_skel := target.find_child("Skeleton3D", true, false) as Skeleton3D
	var arm := target_skel.find_bone(&"mixamorig_RightArm")
	print("arm_bone=", arm, " bones=", target_skel.get_bone_count())

	var tree := AnimationTree.new()
	target_skel.add_child(tree)
	tree.anim_player = NodePath("../../idle/AnimationPlayer")
	tree.root_node = NodePath("..")
	var sm := AnimationNodeStateMachine.new()
	var bs := AnimationNodeBlendSpace1D.new()
	var idle := AnimationNodeAnimation.new()
	idle.animation = &"mixamo_com"
	bs.add_blend_point(idle, 0.0, 0, &"idle")
	sm.add_node("locomotion", bs)
	var light := AnimationNodeAnimation.new()
	light.animation = &"light"
	sm.add_node("light", light)
	var t := AnimationNodeStateMachineTransition.new()
	t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	t.xfade_time = 0.15
	sm.add_transition("locomotion", "light", t)
	tree.tree_root = sm
	tree.active = true
	await get_tree().process_frame
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	print("playback=", playback)
	print("initial_current=", playback.get_current_node() if playback else "null")
	print("initial_arm_rot=", target_skel.get_bone_pose_rotation(arm))
	tree.set("parameters/locomotion/blend_amount", 0.0)
	playback.travel("light")
	await get_tree().create_timer(0.4).timeout
	print("after_current=", playback.get_current_node() if playback else "null")
	print("after_arm_rot=", target_skel.get_bone_pose_rotation(arm))
	await get_tree().create_timer(0.5).timeout
	print("later_arm_rot=", target_skel.get_bone_pose_rotation(arm))
	get_tree().quit()
