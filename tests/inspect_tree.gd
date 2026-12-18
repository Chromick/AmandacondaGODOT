extends Node

func _ready() -> void:
	var source: Node = load("res://assets/animations/idle.fbx").instantiate()
	add_child(source)
	var source_player := source.get_node("AnimationPlayer") as AnimationPlayer
	var target: Node = load("res://assets/models/Player_hoodie_old.glb").instantiate()
	add_child(target)
	var target_skel := target.find_child("Skeleton3D", true, false) as Skeleton3D
	print("target_skel=", target_skel, " bones=", target_skel.get_bone_count())
	var tree := AnimationTree.new()
	target_skel.add_child(tree)
	tree.anim_player = NodePath("../../idle/AnimationPlayer")
	tree.root_node = NodePath("..")
	var sm := AnimationNodeStateMachine.new()
	var bs := AnimationNodeBlendSpace1D.new()
	var anim := AnimationNodeAnimation.new()
	anim.animation = &"mixamo_com"
	bs.add_blend_point(anim, 0.0)
	sm.add_node("locomotion", bs)
	tree.tree_root = sm
	tree.active = true
	await get_tree().process_frame
	print("root_node=", tree.root_node, " anim_player=", tree.anim_player)
	var params: Variant = tree.get("parameters")
	print("params prop=", params)
	if params is Dictionary:
		print("keys=", (params as Dictionary).keys())
	tree.set("parameters/locomotion/blend_amount", 1.0)
	print("set blend_amount ok")
	tree.set("parameters/locomotion/blend_position", 1.0)
	print("set blend_position ok")
	tree.set("parameters/locomotion/value", 1.0)
	print("set value ok")
	await get_tree().process_frame
	print("current=", tree.get("parameters/playback"))
	get_tree().quit()
