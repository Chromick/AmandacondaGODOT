class_name AnimSetup
extends RefCounted

const CLIPS := {
	"idle": "idle.fbx",
	"walk": "walk.fbx",
	"run": "run.fbx",
	"light_attack": "light_attack.fbx",
	"heavy_attack": "heavy_attack.fbx",
	"roll_dodge": "roll_dodge.fbx",
	"hit_reaction": "hit_reaction.fbx",
	"death": "death.fbx",
}
const LOOP_CLIPS := ["idle", "walk", "run"]
const LOCOMOTION := "locomotion"
const ACTION_STATES := ["light", "heavy", "dodge", "hit"]
const DEATH_STATE := "death"
const STATE_CLIPS := {
	"light": "light_attack",
	"heavy": "heavy_attack",
	"dodge": "roll_dodge",
	"hit": "hit_reaction",
	"death": "death",
}
const AIR_STATE := "air"
const CONDITIONS := {
	"light": "to_light",
	"heavy": "to_heavy",
	"dodge": "to_dodge",
	"hit": "to_hit",
	"death": "to_death",
}
const PROFILE_BONES := [
	"Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"RightHandThumb1", "RightHandThumb2", "RightHandThumb3",
	"RightHandIndex1", "RightHandIndex2", "RightHandIndex3",
	"RightHandMiddle1", "RightHandMiddle2", "RightHandMiddle3",
	"RightHandPinky1", "RightHandPinky2", "RightHandPinky3", "RightHandPinky4",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"LeftHandThumb1", "LeftHandThumb2", "LeftHandThumb3",
	"LeftHandIndex1", "LeftHandIndex2", "LeftHandIndex3",
	"LeftHandMiddle1", "LeftHandMiddle2", "LeftHandMiddle3",
	"LeftHandPinky1", "LeftHandPinky2", "LeftHandPinky3", "LeftHandPinky4",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightToeBegin", "RightToeEnd",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "LeftToeBegin", "LeftToeEnd",
]

static func build(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	var profile := SkeletonProfileHumanoid.new()
	var source_bm := BoneMap.new()
	source_bm.profile = profile
	var target_bm := BoneMap.new()
	target_bm.profile = profile
	var idle_scene: Node = load("res://assets/animations/idle.fbx").instantiate()
	var source_skeleton := idle_scene.get_node("Skeleton3D") as Skeleton3D
	_fill_bone_map(source_bm, source_skeleton)
	_fill_bone_map(target_bm, target_skeleton)
	idle_scene.queue_free()

	var library := _get_library(anim_player)
	var parent_path := str(anim_player.get_parent().get_path())
	var skeleton_path := str(target_skeleton.get_path())
	var target_prefix: String = skeleton_path.trim_prefix(parent_path + "/") + ":"
	for clip_name in CLIPS:
		var source_packed := load("res://assets/animations/" + String(CLIPS[clip_name]))
		var clip_scene: Node = source_packed.instantiate()
		var source_animation_player := clip_scene.get_node("AnimationPlayer") as AnimationPlayer
		var source_animation := source_animation_player.get_animation("mixamo_com")
		if source_animation == null:
			push_error("AnimSetup: no mixamo_com animation in " + clip_name)
			clip_scene.queue_free()
			continue
		var loop_mode := Animation.LOOP_NONE
		if LOOP_CLIPS.has(clip_name):
			loop_mode = Animation.LOOP_LINEAR
		var target_animation := _retarget(source_animation, source_bm, target_bm, clip_name, loop_mode, target_prefix)
		library.add_animation(clip_name, target_animation)
		clip_scene.queue_free()

	var state_machine := _build_state_machine()
	anim_player.root_node = NodePath("..")
	anim_tree.root_node = NodePath("..")
	anim_tree.tree_root = state_machine
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	var playback: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")
	if playback == null:
		push_error("AnimSetup: playback null for " + label)
		return null
	playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)
	print("ANIM_BAKE ok chars=%s bones=%d clips=%d" % [label, target_skeleton.get_bone_count(), CLIPS.size()])
	return playback

static func bind_finished(anim_player: AnimationPlayer, anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback, airborne_provider: Callable = Callable()) -> void:
	anim_tree.animation_finished.connect(_on_anim_finished.bind(anim_tree, playback, airborne_provider))

static func enter_air(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_air", true)
	set_condition(anim_tree, "to_locomotion", false)
	for action in ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func enter_locomotion(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_locomotion", true)
	set_condition(anim_tree, "to_air", false)
	for action in ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func start_action(anim_tree: AnimationTree, action: String) -> void:
	var playback = anim_tree.get("parameters/playback")
	if playback == null:
		return
	print("ANIM_START action=", action, " current=", playback.get_current_node())
	set_condition(anim_tree, "to_locomotion", false)
	set_condition(anim_tree, "to_air", false)
	for other in ACTION_STATES:
		if other != action:
			set_condition(anim_tree, CONDITIONS[other], false)
	set_condition(anim_tree, CONDITIONS[action], true)

static func reset_animation(anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback) -> void:
	for condition in CONDITIONS.values():
		set_condition(anim_tree, String(condition), false)
	set_condition(anim_tree, "to_locomotion", false)
	if playback != null:
		playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)

static func set_locomotion(anim_tree: AnimationTree, position: float) -> void:
	if anim_tree == null:
		return
	anim_tree.set("parameters/locomotion/blend_position", clampf(position, 0.0, 2.0))

static func set_condition(anim_tree: AnimationTree, condition: String, value: bool) -> void:
	anim_tree.set("parameters/conditions/" + condition, value)

static func set_blend(anim_tree: AnimationTree, amount: float) -> void:
	anim_tree.set("parameters/locomotion/blend_amount", amount)

static func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := find_skeleton(child)
		if found != null:
			return found
	return null

static func find_skinned_mesh(root: Node) -> MeshInstance3D:
	if root is MeshInstance3D and root.get("skin") != null:
		return root
	for child in root.get_children():
		var found := find_skinned_mesh(child)
		if found != null:
			return found
	return null

static func current_state(playback: AnimationNodeStateMachinePlayback) -> StringName:
	if playback == null:
		return &"Start"
	return playback.get_current_node()

static func _on_anim_finished(anim_name: StringName, anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback, airborne_provider: Callable = Callable()) -> void:
	if playback == null:
		return
	print("ANIM_FINISHED anim=", anim_name, " current=", playback.get_current_node())
	if playback.get_current_node() in ACTION_STATES:
		var airborne := false
		if airborne_provider.is_valid():
			airborne = bool(airborne_provider.call())
		if airborne:
			set_condition(anim_tree, "to_air", true)
			set_condition(anim_tree, "to_locomotion", false)
		else:
			set_condition(anim_tree, "to_locomotion", true)
			set_condition(anim_tree, "to_air", false)
		for other in ACTION_STATES:
			set_condition(anim_tree, CONDITIONS[other], false)

static func _fill_bone_map(bone_map: BoneMap, skeleton: Skeleton3D) -> void:
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		if not bone_name.begins_with("mixamorig_"):
			continue
		var profile_bone := bone_name.substr(9)
		if not PROFILE_BONES.has(profile_bone):
			continue
		bone_map.set_skeleton_bone_name(profile_bone, bone_name)

static func _get_library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if not anim_player.has_animation_library(&""):
		anim_player.add_animation_library(&"", AnimationLibrary.new())
	return anim_player.get_animation_library(&"")

static func _retarget(source: Animation, source_bm: BoneMap, target_bm: BoneMap, clip_name: String, loop_mode: int, target_prefix: String) -> Animation:
	var target := Animation.new()
	target.length = source.length
	target.loop_mode = loop_mode
	for track_index in source.get_track_count():
		var track_type := source.track_get_type(track_index)
		var source_path := source.track_get_path(track_index)
		var source_path_str := str(source_path)
		var colon := source_path_str.find(":")
		if colon < 0:
			continue
		var bone_name := source_path_str.substr(colon + 1)
		var profile_bone := source_bm.find_profile_bone_name(bone_name)
		if profile_bone == "":
			continue
		var target_bone := target_bm.get_skeleton_bone_name(profile_bone)
		if target_bone == "":
			continue
		var target_path := target_prefix + target_bone
		var target_track := target.add_track(track_type, 0)
		target.track_set_path(target_track, NodePath(target_path))
		for key_index in source.track_get_key_count(track_index):
			target.track_insert_key(target_track, source.track_get_key_time(track_index, key_index), source.track_get_key_value(track_index, key_index))
	return target

static func _build_state_machine() -> AnimationNodeStateMachine:
	var state_machine := AnimationNodeStateMachine.new()
	state_machine.add_node(LOCOMOTION, _build_locomotion_blend())
	state_machine.add_node(AIR_STATE, _build_locomotion_blend())
	for action in ACTION_STATES:
		var node := AnimationNodeAnimation.new()
		node.animation = StringName(STATE_CLIPS[action])
		state_machine.add_node(action, node)
	var death := AnimationNodeAnimation.new()
	death.animation = &"death"
	state_machine.add_node(DEATH_STATE, death)
	for action in ACTION_STATES:
		_add_transition(state_machine, LOCOMOTION, action, CONDITIONS[action], 0.12)
		_add_transition(state_machine, action, LOCOMOTION, "to_locomotion", 0.20)
		_add_transition(state_machine, action, AIR_STATE, "to_air", 0.15)
		for other in ACTION_STATES:
			if other != action:
				_add_transition(state_machine, action, other, CONDITIONS[other])
		_add_transition(state_machine, action, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
	_add_transition(state_machine, LOCOMOTION, AIR_STATE, "to_air", 0.10)
	_add_transition(state_machine, AIR_STATE, LOCOMOTION, "to_locomotion", 0.12)
	for action in ACTION_STATES:
		_add_transition(state_machine, AIR_STATE, action, CONDITIONS[action], 0.12)
	_add_transition(state_machine, AIR_STATE, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
	_add_transition(state_machine, LOCOMOTION, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
	print("SM transitions=", state_machine.get_transition_count())
	for i in state_machine.get_transition_count():
		print("SM ", i, " from=", state_machine.get_transition_from(i), " to=", state_machine.get_transition_to(i), " cond=", state_machine.get_transition(i).advance_condition, " xfade=", state_machine.get_transition(i).xfade_time)
	return state_machine

static func _build_locomotion_blend() -> AnimationNodeBlendSpace1D:
	var blend := AnimationNodeBlendSpace1D.new()
	var idle := AnimationNodeAnimation.new()
	idle.animation = &"idle"
	var walk := AnimationNodeAnimation.new()
	walk.animation = &"walk"
	var run := AnimationNodeAnimation.new()
	run.animation = &"run"
	blend.add_blend_point(idle, 0.0, 0, &"idle")
	blend.add_blend_point(walk, 1.0, 0, &"walk")
	blend.add_blend_point(run, 2.0, 0, &"run")
	return blend

static func _add_transition(state_machine: AnimationNodeStateMachine, from: StringName, to: StringName, condition: String, xfade := 0.15) -> void:
	if state_machine.has_transition(from, to):
		return
	var transition := AnimationNodeStateMachineTransition.new()
	transition.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	transition.advance_condition = StringName(condition)
	transition.xfade_time = xfade
	state_machine.add_transition(from, to, transition)
