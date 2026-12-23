class_name AnimSetup
extends RefCounted

# Clip sets.
# Legacy (enemy / previous 8 FBX clips) keeps the old behaviour untouched.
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
# KinemIQ Free Animations (CC0 / Quaternius Universal Animation Library),
# retargeted at runtime with BoneMap + SkeletonProfileHumanoid.
const KINEMIQS := {
	"idle": {"file": "Idle_relaxed.glb", "loop": true, "speed": 1.0, "trim": 0.0},
	"walk": {"file": "Walk_forwards.glb", "loop": true, "speed": 1.0, "trim": 0.0},
	"run": {"file": "Run_jog_forwards.glb", "loop": true, "speed": 1.0, "trim": 0.0},
	"sprint": {"file": "Run_sprint.glb", "loop": true, "speed": 1.0, "trim": 0.0},
	"jump_takeoff": {"file": "Jump_take_off.glb", "loop": false, "speed": 1.0, "trim": 0.30, "strip_hips_pos": false},
	"jump_air": {"file": "Jump_in_the_air.glb", "loop": true, "speed": 1.0, "trim": 0.0, "strip_hips_pos": false},
	"jump_land": {"file": "Jump_landing.glb", "loop": false, "speed": 1.0, "trim": 0.40, "strip_hips_pos": false},
	"roll_dodge": {"file": "Dodge_roll.glb", "loop": false, "speed": 1.0, "trim": 0.0},
	"light_attack": {"file": "Sword_slash.glb", "loop": false, "speed": 1.0, "trim": 0.0},
	"heavy_attack": {"file": "Sword_slash.glb", "loop": false, "speed": 1.45, "trim": 0.0},
	"block": {"file": "Block_with_the_sword.glb", "loop": true, "speed": 1.0, "trim": 0.0},
	"hit_reaction": {"file": "Hit_knockback.glb", "loop": false, "speed": 1.0, "trim": 0.0},
	"death": {"file": "Death_fall_backwards.glb", "loop": false, "speed": 1.0, "trim": 0.0},
}
const LOOP_CLIPS := ["idle", "walk", "run", "sprint", "jump_air", "block"]
const LOCOMOTION := "locomotion"
const LOCK_STATE := "lock_locomotion"
const LAND_STATE := "land"
const AIR_STATE := "air"
const TAKEOFF_STATE := "takeoff"
const ACTION_STATES := ["light", "heavy", "dodge", "hit", "hadouken"]
const ALL_ACTION_STATES := ["light", "heavy", "block", "dodge", "hit", "hadouken"]
const DEATH_STATE := "death"
const STATE_CLIPS := {
	"light": "light_attack",
	"heavy": "heavy_attack",
	"block": "block",
	"dodge": "roll_dodge",
	"hit": "hit_reaction",
	"death": "death",
	"hadouken": "hadouken",
}
const CONDITIONS := {
	"light": "to_light",
	"heavy": "to_heavy",
	"block": "to_block",
	"dodge": "to_dodge",
	"hit": "to_hit",
	"death": "to_death",
	"hadouken": "to_hadouken",
}
const TAKEOFF_LEN := 0.30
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

# Humanoid profile (SkeletonProfileHumanoid, 56 bones) mapped to the Quaternius
# Universal rig (source) and to the Mixamo rig (player/enemy target).
const PROFILE_SOURCE := {
	"Root": "root", "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02",
	"UpperChest": "spine_03", "Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftUpperArm": "upperarm_l",
	"LeftLowerArm": "lowerarm_l", "LeftHand": "hand_l",
	"LeftThumbMetacarpal": "thumb_01_l", "LeftThumbProximal": "thumb_02_l",
	"LeftThumbDistal": "thumb_03_l",
	"LeftIndexProximal": "index_01_l", "LeftIndexIntermediate": "index_02_l",
	"LeftIndexDistal": "index_03_l",
	"LeftMiddleProximal": "middle_01_l", "LeftMiddleIntermediate": "middle_02_l",
	"LeftMiddleDistal": "middle_03_l",
	"LeftRingProximal": "ring_01_l", "LeftRingIntermediate": "ring_02_l",
	"LeftRingDistal": "ring_03_l",
	"LeftLittleProximal": "pinky_01_l", "LeftLittleIntermediate": "pinky_02_l",
	"LeftLittleDistal": "pinky_03_l",
	"LeftUpperLeg": "thigh_l", "LeftLowerLeg": "calf_l", "LeftFoot": "foot_l",
	"LeftToes": "ball_l",
	"RightShoulder": "clavicle_r", "RightUpperArm": "upperarm_r",
	"RightLowerArm": "lowerarm_r", "RightHand": "hand_r",
	"RightThumbMetacarpal": "thumb_01_r", "RightThumbProximal": "thumb_02_r",
	"RightThumbDistal": "thumb_03_r",
	"RightIndexProximal": "index_01_r", "RightIndexIntermediate": "index_02_r",
	"RightIndexDistal": "index_03_r",
	"RightMiddleProximal": "middle_01_r", "RightMiddleIntermediate": "middle_02_r",
	"RightMiddleDistal": "middle_03_r",
	"RightRingProximal": "ring_01_r", "RightRingIntermediate": "ring_02_r",
	"RightRingDistal": "ring_03_r",
	"RightLittleProximal": "pinky_01_r", "RightLittleIntermediate": "pinky_02_r",
	"RightLittleDistal": "pinky_03_r",
	"RightUpperLeg": "thigh_r", "RightLowerLeg": "calf_r", "RightFoot": "foot_r",
	"RightToes": "ball_r",
}
const PROFILE_TARGET := {
	"Hips": "mixamorig:Hips", "Spine": "mixamorig:Spine",
	"Chest": "mixamorig:Spine1", "UpperChest": "mixamorig:Spine2",
	"Neck": "mixamorig:Neck", "Head": "mixamorig:Head",
	"LeftShoulder": "mixamorig:LeftShoulder", "LeftUpperArm": "mixamorig:LeftArm",
	"LeftLowerArm": "mixamorig:LeftForeArm", "LeftHand": "mixamorig:LeftHand",
	"LeftThumbMetacarpal": "mixamorig:LeftHandThumb1",
	"LeftThumbProximal": "mixamorig:LeftHandThumb2",
	"LeftThumbDistal": "mixamorig:LeftHandThumb3",
	"LeftIndexProximal": "mixamorig:LeftHandIndex1",
	"LeftIndexIntermediate": "mixamorig:LeftHandIndex2",
	"LeftIndexDistal": "mixamorig:LeftHandIndex3",
	"LeftMiddleProximal": "mixamorig:LeftHandMiddle1",
	"LeftMiddleIntermediate": "mixamorig:LeftHandMiddle2",
	"LeftMiddleDistal": "mixamorig:LeftHandMiddle3",
	"LeftRingProximal": "mixamorig:LeftHandRing1",
	"LeftRingIntermediate": "mixamorig:LeftHandRing2",
	"LeftRingDistal": "mixamorig:LeftHandRing3",
	"LeftLittleProximal": "mixamorig:LeftHandPinky1",
	"LeftLittleIntermediate": "mixamorig:LeftHandPinky2",
	"LeftLittleDistal": "mixamorig:LeftHandPinky3",
	"LeftUpperLeg": "mixamorig:LeftUpLeg", "LeftLowerLeg": "mixamorig:LeftLeg",
	"LeftFoot": "mixamorig:LeftFoot", "LeftToes": "mixamorig:LeftToeBase",
	"RightShoulder": "mixamorig:RightShoulder", "RightUpperArm": "mixamorig:RightArm",
	"RightLowerArm": "mixamorig:RightForeArm", "RightHand": "mixamorig:RightHand",
	"RightThumbMetacarpal": "mixamorig:RightHandThumb1",
	"RightThumbProximal": "mixamorig:RightHandThumb2",
	"RightThumbDistal": "mixamorig:RightHandThumb3",
	"RightIndexProximal": "mixamorig:RightHandIndex1",
	"RightIndexIntermediate": "mixamorig:RightHandIndex2",
	"RightIndexDistal": "mixamorig:RightHandIndex3",
	"RightMiddleProximal": "mixamorig:RightHandMiddle1",
	"RightMiddleIntermediate": "mixamorig:RightHandMiddle2",
	"RightMiddleDistal": "mixamorig:RightHandMiddle3",
	"RightRingProximal": "mixamorig:RightHandRing1",
	"RightRingIntermediate": "mixamorig:RightHandRing2",
	"RightRingDistal": "mixamorig:RightHandRing3",
	"RightLittleProximal": "mixamorig:RightHandPinky1",
	"RightLittleIntermediate": "mixamorig:RightHandPinky2",
	"RightLittleDistal": "mixamorig:RightHandPinky3",
	"RightUpperLeg": "mixamorig:RightUpLeg", "RightLowerLeg": "mixamorig:RightLeg",
	"RightFoot": "mixamorig:RightFoot", "RightToes": "mixamorig:RightToeBase",
}

static var _source_rests: Dictionary = {}
static var _rests_clip := ""

static func build(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String, use_kinemiq := true, full := true) -> AnimationNodeStateMachinePlayback:
	if use_kinemiq:
		return _build_kinemiq(target_skeleton, anim_player, anim_tree, label, full)
	return _build_legacy(target_skeleton, anim_player, anim_tree, label)

static func _build_legacy(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	var idle_scene: Node = load("res://assets/animations/idle.fbx").instantiate()
	var source_skeleton := AnimSetup.find_skeleton(idle_scene) as Skeleton3D
	if source_skeleton == null:
		push_error("AnimSetup: source Skeleton3D not found in idle.fbx")
		idle_scene.queue_free()
		return null
	var source_map := _build_bone_map(source_skeleton)
	var target_map := _build_bone_map(target_skeleton)
	var pos_offset_map := _build_pos_offset_map(source_skeleton, target_skeleton, target_map)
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
		var target_animation := _retarget(source_animation, source_map, target_map, pos_offset_map, clip_name, loop_mode, target_prefix)
		if clip_name == "idle":
			_add_idle_breath(target_animation, clip_name)
		library.add_animation(clip_name, target_animation)
		clip_scene.queue_free()

	var state_machine := _build_state_machine(false)
	anim_player.root_node = NodePath("..")
	anim_tree.root_node = NodePath("..")
	anim_tree.tree_root = state_machine
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	for clip_name in CLIPS:
		var a: Animation = library.get_animation(clip_name)
		if a == null or a.get_track_count() == 0:
			push_error("AnimSetup: clip '%s' has no tracks - bone map/retarget broken" % clip_name)
	var playback: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")
	if playback == null:
		push_error("AnimSetup: playback null for " + label)
		return null
	playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)
	var total_tracks := 0
	for clip_name in CLIPS:
		total_tracks += library.get_animation(clip_name).get_track_count()
	print("ANIM_BAKE ok chars=%s bones=%d clips=%d tracks=%d (legacy)" % [label, target_skeleton.get_bone_count(), CLIPS.size(), total_tracks])
	return playback

static func _build_kinemiq(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String, full: bool) -> AnimationNodeStateMachinePlayback:
	_ensure_source_rests()
	var library := _get_library(anim_player)
	var parent_path := str(anim_player.get_parent().get_path())
	var skeleton_path := str(target_skeleton.get_path())
	var target_prefix: String = skeleton_path.trim_prefix(parent_path + "/") + ":"

	# BoneMap + SkeletonProfileHumanoid: the humanoid profile is the canonical
	# 56-bone list; each BoneMap maps a profile bone to a skeleton bone. The
	# retarget reads the mappings back through the BoneMap (not a parallel dict).
	var profile := SkeletonProfileHumanoid.new()
	var source_map := BoneMap.new()
	source_map.set_profile(profile)
	var target_map := BoneMap.new()
	target_map.set_profile(profile)
	var profile_to_source := {}
	var profile_to_target := {}
	for profile_bone in PROFILE_SOURCE.keys():
		var s := String(PROFILE_SOURCE[profile_bone])
		if _source_rests.has(StringName(s)):
			source_map.set_skeleton_bone_name(StringName(profile_bone), StringName(s))
	for profile_bone in PROFILE_TARGET.keys():
		# The player rig uses Mixamo underscores (mixamorig_Hips), not colons.
		var t := String(PROFILE_TARGET[profile_bone]).replace(":", "_")
		if target_skeleton.find_bone(t) >= 0:
			target_map.set_skeleton_bone_name(StringName(profile_bone), StringName(t))
	# Read the map back through BoneMap: profile bone -> skeleton bone.
	for profile_bone in PROFILE_SOURCE.keys():
		var s := source_map.get_skeleton_bone_name(StringName(profile_bone))
		if s != "":
			profile_to_source[profile_bone] = s
	for profile_bone in PROFILE_TARGET.keys():
		var t := target_map.get_skeleton_bone_name(StringName(profile_bone))
		if t != "":
			profile_to_target[profile_bone] = t
	print("ANIM_MAP source_bones=%d target_bones=%d" % [profile_to_source.size(), profile_to_target.size()])

	var total_tracks := 0
	for clip_name in KINEMIQS:
		var cfg: Dictionary = KINEMIQS[clip_name]
		var packed: PackedScene = load("res://assets/animations/kinemiq/" + String(cfg["file"]))
		if packed == null:
			push_error("AnimSetup: cannot load " + String(cfg["file"]))
			continue
		var clip_scene: Node = packed.instantiate()
		var source_ap := clip_scene.get_node("AnimationPlayer") as AnimationPlayer
		var source_animation: Animation = null
		if source_ap != null and source_ap.get_animation_list().size() > 0:
			source_animation = source_ap.get_animation(source_ap.get_animation_list()[0])
		if source_animation == null:
			push_error("AnimSetup: no animation in " + String(cfg["file"]))
			clip_scene.queue_free()
			continue
		var loop_mode := Animation.LOOP_NONE
		if bool(cfg["loop"]) and LOOP_CLIPS.has(clip_name):
			loop_mode = Animation.LOOP_LINEAR
		var target_animation := _retarget_kinemiq(source_animation, profile_to_source, profile_to_target, target_skeleton, StringName(clip_name), loop_mode, float(cfg["speed"]), float(cfg["trim"]), target_prefix, bool(cfg.get("strip_hips_pos", true)))
		if target_animation == null:
			clip_scene.queue_free()
			continue
		if clip_name == "idle":
			_add_idle_breath(target_animation, clip_name)
		library.add_animation(clip_name, target_animation)
		total_tracks += target_animation.get_track_count()
		print("BAKE ", clip_name, " tracks=", target_animation.get_track_count(), " keys=", _count_keys(target_animation), " len=", target_animation.length)
		clip_scene.queue_free()

	var state_machine := _build_state_machine(full)
	anim_player.root_node = NodePath("..")
	anim_tree.root_node = NodePath("..")
	anim_tree.tree_root = state_machine
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	for clip_name in KINEMIQS:
		if not library.has_animation(StringName(clip_name)):
			push_error("AnimSetup: clip '%s' missing after bake" % clip_name)
			continue
		var a: Animation = library.get_animation(clip_name)
		if a.get_track_count() == 0:
			push_error("AnimSetup: clip '%s' has 0 tracks after retarget" % clip_name)
	var playback: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")
	if playback == null:
		push_error("AnimSetup: playback null for " + label)
		return null
	playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)
	print("ANIM_BAKE ok chars=%s bones=%d clips=%d tracks=%d kinemiq full=%s" % [label, target_skeleton.get_bone_count(), KINEMIQS.size(), total_tracks, str(full)])
	return playback

# Caches the bind/rest local transforms of the Quaternius armature (the same
# hierarchy in every clip). Keys are bone names, values Transform3D (local).
static func _ensure_source_rests() -> void:
	if not _source_rests.is_empty():
		return
	var packed: PackedScene = load("res://assets/animations/kinemiq/Jump_in_the_air.glb")
	if packed == null:
		push_error("AnimSetup: cannot load KinemIQ sample")
		return
	var root: Node = packed.instantiate()
	var armature := _find_node(root, &"Armature")
	if armature == null:
		armature = _find_skeleton(root)
	if armature == null:
		push_error("AnimSetup: Armature not found in KinemIQ sample")
		root.free()
		return
	_collect_rests(armature, _source_rests)
	root.free()

static func _find_node(root: Node, bone_name: StringName) -> Node:
	if String(root.name) == String(bone_name):
		return root
	for c in root.get_children():
		var found := _find_node(c, bone_name)
		if found != null:
			return found
	return null

static func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for c in root.get_children():
		var found := _find_skeleton(c)
		if found != null:
			return found
	return null

static func _collect_rests(node: Node, out: Dictionary) -> void:
	out[StringName(String(node.name))] = (node as Node3D).transform
	for c in node.get_children():
		_collect_rests(c, out)

static func _source_has_bone(bone: String) -> bool:
	_ensure_source_rests()
	return _source_rests.has(StringName(bone))

# Retarget one KinemIQ clip into the target skeleton. Rotations are transferred
# rest-relative (T = T_rest * S_rest^-1 * S) and positions keep the offset from
# the source rest inside the target rest frame, so different rest orientations
# (Quaternius vs Mixamo) and hip heights do not break the pose.
static func _retarget_kinemiq(source: Animation, profile_to_source: Dictionary, profile_to_target: Dictionary, target_skeleton: Skeleton3D, clip_name: StringName, loop_mode: int, speed: float, trim: float, target_prefix: String, strip_hips_pos: bool) -> Animation:
	var target := Animation.new()
	var src_len: float = source.length
	var end_time: float = src_len
	if trim > 0.0 and trim < src_len:
		end_time = trim
	var out_len: float = end_time * speed
	target.length = out_len
	target.loop_mode = loop_mode
	var kept := 0
	# Inverse BoneMap: source bone -> profile bone.
	var source_to_profile := {}
	for pb in profile_to_source.keys():
		source_to_profile[profile_to_source[pb]] = pb
	for ti in source.get_track_count():
		var path := str(source.track_get_path(ti))
		var parts := path.split("/")
		var bone := StringName(parts[parts.size() - 1])
		var profile: StringName = source_to_profile.get(bone, StringName(""))
		if profile == "" or not profile_to_target.has(profile):
			continue
		if strip_hips_pos and profile == StringName("Hips") and source.track_get_type(ti) == 1:
			# Root motion baked on the hips: the controller owns translation.
			continue
		var target_bone := String(profile_to_target[profile])
		var tidx := target_skeleton.find_bone(target_bone)
		if tidx < 0:
			continue
		var t_rest: Transform3D = target_skeleton.get_bone_rest(tidx)
		var s_rest: Transform3D = _source_rests.get(bone, Transform3D())
		if s_rest == Transform3D():
			continue
		var track := target.add_track(source.track_get_type(ti))
		target.track_set_path(track, NodePath(target_prefix + target_bone))
		for ki in source.track_get_key_count(ti):
			var t: float = source.track_get_key_time(ti, ki) * speed
			if t > out_len + 0.0001:
				continue
			var value = source.track_get_key_value(ti, ki)
			target.track_insert_key(track, t, _retarget_value(value, s_rest, t_rest, source.track_get_type(ti)))
			kept += 1
	print("RETARGET ", clip_name, " src_tracks=", source.get_track_count(), " out_tracks=", target.get_track_count(), " keys=", kept)
	if kept == 0:
		push_error("AnimSetup: clip '%s' retargeted to 0 tracks" % clip_name)
		return null
	return target

static func _retarget_value(value, s_rest: Transform3D, t_rest: Transform3D, track_type: int):
	if value is Transform3D:
		var rot: Quaternion = t_rest.basis * (s_rest.basis.inverse() * value.basis)
		var offset_basis: Basis = t_rest.basis * s_rest.basis.inverse()
		return Transform3D(rot, t_rest.origin + offset_basis * (value.origin - s_rest.origin))
	if value is Quaternion:
		var s_rot: Quaternion = s_rest.basis.get_rotation_quaternion()
		return t_rest.basis.get_rotation_quaternion() * (s_rot.inverse() * value)
	if value is Vector3:
		if track_type == 3:  # scale: keep the source scale ratio in the target rest frame
			var s_scale: Vector3 = s_rest.basis.get_scale()
			var t_scale: Vector3 = t_rest.basis.get_scale()
			if s_scale == Vector3.ZERO:
				return value
			return t_scale * (value / s_scale)
		# position: express the offset from the source rest in the target local
		# frame (the source rig is Z-up at the root, the target is Y-up).
		var offset_basis: Basis = t_rest.basis * s_rest.basis.inverse()
		return t_rest.origin + offset_basis * (value - s_rest.origin)
	return value

static func _build_bone_map(skeleton: Skeleton3D) -> Dictionary:
	var map := {}
	if skeleton == null:
		return map
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		var profile_bone := _profile_name(bone_name)
		if profile_bone == "":
			continue
		if not map.has(profile_bone):
			map[profile_bone] = bone_name
	return map

static func _get_library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if not anim_player.has_animation_library(&""):
		anim_player.add_animation_library(&"", AnimationLibrary.new())
	return anim_player.get_animation_library(&"")

static func bind_finished(anim_player: AnimationPlayer, anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback, target_provider: Callable = Callable()) -> void:
	# target_provider returns the state to enter when an action clip finishes:
	# a StringName ("air", "lock_locomotion", "locomotion") or a bool (airborne).
	anim_tree.animation_finished.connect(_on_anim_finished.bind(anim_tree, playback, target_provider))

static func enter_air(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_air", true)
	set_condition(anim_tree, "to_locomotion", false)
	set_condition(anim_tree, "to_takeoff", false)
	for action in ALL_ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func enter_takeoff(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_takeoff", true)
	set_condition(anim_tree, "to_air", false)
	set_condition(anim_tree, "to_locomotion", false)
	for action in ALL_ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func enter_lock_locomotion(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_lock_locomotion", true)
	set_condition(anim_tree, "to_locomotion", false)
	set_condition(anim_tree, "to_air", false)
	set_condition(anim_tree, "to_takeoff", false)
	for action in ALL_ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func enter_locomotion(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	set_condition(anim_tree, "to_locomotion", true)
	set_condition(anim_tree, "to_lock_locomotion", false)
	set_condition(anim_tree, "to_air", false)
	set_condition(anim_tree, "to_takeoff", false)
	for action in ALL_ACTION_STATES:
		set_condition(anim_tree, CONDITIONS[action], false)
	set_condition(anim_tree, "to_death", false)

static func start_action(anim_tree: AnimationTree, action: String) -> void:
	var playback = anim_tree.get("parameters/playback")
	if playback == null:
		return
	print("ANIM_START action=", action, " current=", playback.get_current_node())
	set_condition(anim_tree, "to_locomotion", false)
	set_condition(anim_tree, "to_air", false)
	set_condition(anim_tree, "to_takeoff", false)
	set_condition(anim_tree, "to_lock_locomotion", false)
	for other in ALL_ACTION_STATES:
		if other != action:
			set_condition(anim_tree, CONDITIONS[other], false)
	if CONDITIONS.has(action):
		set_condition(anim_tree, CONDITIONS[action], true)

static func reset_animation(anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback) -> void:
	for condition in CONDITIONS.values():
		set_condition(anim_tree, String(condition), false)
	for extra in ["to_locomotion", "to_air", "to_takeoff", "to_lock_locomotion"]:
		set_condition(anim_tree, extra, false)
	if playback != null:
		playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)

static func set_locomotion(anim_tree: AnimationTree, position: float) -> void:
	if anim_tree == null:
		return
	anim_tree.set("parameters/locomotion/blend_position", clampf(position, 0.0, 3.0))

static func set_locomotion_air(anim_tree: AnimationTree, position: float) -> void:
	if anim_tree == null:
		return
	if anim_tree.has_node("parameters/air/blend_position"):
		anim_tree.set("parameters/air/blend_position", clampf(position, 0.0, 3.0))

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

static func _on_anim_finished(anim_name: StringName, anim_tree: AnimationTree, playback: AnimationNodeStateMachinePlayback, target_provider: Callable = Callable()) -> void:
	if playback == null:
		return
	print("ANIM_FINISHED anim=", anim_name, " current=", playback.get_current_node())
	if playback.get_current_node() in ALL_ACTION_STATES:
		var target: StringName = &"locomotion"
		if target_provider.is_valid():
			var res = target_provider.call()
			if res is StringName:
				target = res
			elif typeof(res) == TYPE_BOOL:
				target = &"air" if res else &"locomotion"
		if target == &"air":
			enter_air(anim_tree)
		elif target == LOCK_STATE:
			enter_lock_locomotion(anim_tree)
		else:
			enter_locomotion(anim_tree)

static func _count_keys(a: Animation) -> int:
	var n := 0
	for ti in a.get_track_count():
		n += a.track_get_key_count(ti)
	return n

static func _profile_name(bone: String) -> String:
	if bone.begins_with("mixamorig_"):
		return bone.trim_prefix("mixamorig_")
	if bone.begins_with("mixamorig:"):
		return bone.trim_prefix("mixamorig:")
	return bone

# --- Legacy retarget (Mixamo source -> Mixamo target) ----------------------

static func _build_pos_offset_map(source_skeleton: Skeleton3D, target_skeleton: Skeleton3D, target_map: Dictionary) -> Dictionary:
	var offsets := {}
	if source_skeleton == null or target_skeleton == null:
		return offsets
	for i in source_skeleton.get_bone_count():
		var profile := _profile_name(source_skeleton.get_bone_name(i))
		if profile == "" or not target_map.has(profile):
			continue
		var ti := target_skeleton.find_bone(String(target_map[profile]))
		if ti < 0:
			continue
		offsets[profile] = target_skeleton.get_bone_rest(ti).origin - source_skeleton.get_bone_rest(i).origin
	return offsets

static func _retarget(source: Animation, source_map: Dictionary, target_map: Dictionary, pos_offset_map: Dictionary, clip_name: String, loop_mode: int, target_prefix: String) -> Animation:
	var target := Animation.new()
	target.length = source.length
	target.loop_mode = loop_mode
	var kept := 0
	for track_index in source.get_track_count():
		var track_type := source.track_get_type(track_index)
		var source_path := source.track_get_path(track_index)
		var source_path_str := str(source_path)
		var bone_part := source_path_str
		var colon := source_path_str.find(":")
		if colon >= 0:
			bone_part = source_path_str.substr(colon + 1)
		var profile_bone := _profile_name(bone_part)
		if profile_bone == "" or not source_map.has(profile_bone):
			continue
		var target_bone := String(target_map.get(profile_bone, ""))
		if target_bone == "":
			continue
		var target_path := target_prefix + target_bone
		var target_track := target.add_track(track_type, 0)
		target.track_set_path(target_track, NodePath(target_path))
		for key_index in source.track_get_key_count(track_index):
			var value = source.track_get_key_value(track_index, key_index)
			if value is Vector3 and pos_offset_map.has(profile_bone):
				value += pos_offset_map[profile_bone]
			target.track_insert_key(target_track, source.track_get_key_time(track_index, key_index), value)
			kept += 1
	if kept == 0:
		push_error("AnimSetup: clip '%s' retargeted to 0 tracks" % clip_name)
	return target

static func _add_idle_breath(a: Animation, clip_name: String) -> void:
	var bones := ["Spine", "Spine2", "Spine1", "Head", "RightShoulder", "LeftShoulder"]
	var amp := {
		"Spine": 0.030, "Spine2": 0.040, "Spine1": 0.030, "Head": 0.020,
		"RightShoulder": 0.015, "LeftShoulder": 0.015,
	}
	var period: float = maxf(0.001, a.length / 4.0)
	var breath_tracks := 0
	for track_index in a.get_track_count():
		var path := str(a.track_get_path(track_index))
		var bone_part := path
		var colon := path.find(":")
		if colon >= 0:
			bone_part = path.substr(colon + 1)
		var profile := _profile_name(bone_part)
		if not bones.has(profile):
			continue
		var depth: float = amp.get(profile, 0.012)
		for ki in a.track_get_key_count(track_index):
			var t: float = a.track_get_key_time(track_index, ki)
			var value = a.track_get_key_value(track_index, ki)
			var s := sin(TAU * t / period)
			var bend := Quaternion(Vector3.UP, 0.9 * depth * s) * Quaternion(Vector3.RIGHT, 0.6 * depth * s)
			if value is Quaternion:
				value = bend * value
			elif value is Transform3D:
				value.basis = Basis(bend) * value.basis
			else:
				continue
			a.track_set_key_value(track_index, ki, value)
			breath_tracks += 1
	print("BREATH %s keys_touched=%d" % [clip_name, breath_tracks])

# --- State machines ---------------------------------------------------------

static func _build_state_machine(full: bool, with_land: bool = true, with_jog_strafe: bool = false) -> AnimationNodeStateMachine:
	var state_machine := AnimationNodeStateMachine.new()
	if full:
		state_machine.add_node(LOCOMOTION, _build_locomotion_blend_full())
		state_machine.add_node(LOCK_STATE, _build_locomotion_blend_2d(with_jog_strafe))
		state_machine.add_node(TAKEOFF_STATE, _single("jump_takeoff"))
		state_machine.add_node(AIR_STATE, _single("jump_air"))
		if with_land:
			state_machine.add_node(LAND_STATE, _single("jump_land"))
	else:
		state_machine.add_node(LOCOMOTION, _build_locomotion_blend_legacy())
		state_machine.add_node(AIR_STATE, _build_locomotion_blend_legacy())
	for action in ALL_ACTION_STATES:
		var node := AnimationNodeAnimation.new()
		node.animation = StringName(STATE_CLIPS[action])
		state_machine.add_node(action, node)
	var death := AnimationNodeAnimation.new()
	death.animation = &"death"
	state_machine.add_node(DEATH_STATE, death)

	if full:
			_add_transition(state_machine, LOCOMOTION, TAKEOFF_STATE, "to_takeoff", 0.10)
			_add_transition(state_machine, TAKEOFF_STATE, AIR_STATE, "to_air", 0.10)
			# Air returns straight to locomotion: there is no landing state/clip.
			_add_transition(state_machine, AIR_STATE, LOCOMOTION, "to_locomotion", 0.15)
			if with_land:
				_add_transition(state_machine, AIR_STATE, LAND_STATE, "to_land", 0.10)
				_add_transition(state_machine, LAND_STATE, LOCOMOTION, "to_locomotion", 0.15)
			_add_transition(state_machine, LOCOMOTION, AIR_STATE, "to_air", 0.10)
			_add_transition(state_machine, LOCOMOTION, LOCK_STATE, "to_lock_locomotion", 0.12)
			_add_transition(state_machine, LOCK_STATE, LOCOMOTION, "to_locomotion", 0.12)
			for action in ALL_ACTION_STATES:
				_add_transition(state_machine, LOCOMOTION, action, CONDITIONS[action], 0.12)
				_add_transition(state_machine, TAKEOFF_STATE, action, CONDITIONS[action], 0.12)
				_add_transition(state_machine, AIR_STATE, action, CONDITIONS[action], 0.12)
				if with_land:
					_add_transition(state_machine, LAND_STATE, action, CONDITIONS[action], 0.12)
				_add_transition(state_machine, LOCK_STATE, action, CONDITIONS[action], 0.12)
				_add_transition(state_machine, action, LOCOMOTION, "to_locomotion", 0.20)
				_add_transition(state_machine, action, LOCK_STATE, "to_lock_locomotion", 0.12)
				_add_transition(state_machine, action, AIR_STATE, "to_air", 0.15)
				_add_transition(state_machine, action, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
			_add_transition(state_machine, AIR_STATE, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
			_add_transition(state_machine, TAKEOFF_STATE, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
			if with_land:
				_add_transition(state_machine, LAND_STATE, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
			_add_transition(state_machine, LOCOMOTION, DEATH_STATE, CONDITIONS[DEATH_STATE], 0.25)
	else:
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
	print("SM full=", full, " transitions=", state_machine.get_transition_count())
	return state_machine

static func _single(clip: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = StringName(clip)
	return node

static func _build_locomotion_blend_full() -> AnimationNodeBlendSpace1D:
	var blend := AnimationNodeBlendSpace1D.new()
	var idle := AnimationNodeAnimation.new()
	idle.animation = &"idle"
	var walk := AnimationNodeAnimation.new()
	walk.animation = &"walk"
	var run := AnimationNodeAnimation.new()
	run.animation = &"run"
	var sprint := AnimationNodeAnimation.new()
	sprint.animation = &"sprint"
	blend.add_blend_point(idle, 0.0, 0, &"idle")
	blend.add_blend_point(walk, 1.0, 0, &"walk")
	blend.add_blend_point(run, 2.0, 0, &"run")
	blend.add_blend_point(sprint, 3.0, 0, &"sprint")
	return blend

static func _build_locomotion_blend_2d(with_jog_strafe: bool = false) -> AnimationNodeBlendSpace2D:
	# Lock-on directional blend: x = lateral (-1 left / +1 right), y = back
	# (0 run-forward / 0.5 walk-forward / 1 walk-back). The character always
	# faces the target, so these are true side-steps and back-pedals.
	# with_jog_strafe adds the run-speed strafes at y=0 and keeps the walk
	# strafes at y=0.5 (one clip can only sit at one y).
	var blend := AnimationNodeBlendSpace2D.new()
	var run := AnimationNodeAnimation.new()
	run.animation = &"run"
	var walk := AnimationNodeAnimation.new()
	walk.animation = &"walk"
	var back := AnimationNodeAnimation.new()
	back.animation = &"walk_back"
	blend.add_blend_point(run, Vector2(0.0, 0.0), 0, &"run")
	blend.add_blend_point(walk, Vector2(0.0, 0.5), 0, &"walk")
	blend.add_blend_point(back, Vector2(0.0, 1.0), 0, &"walk_back")
	if with_jog_strafe:
		var jog_left := AnimationNodeAnimation.new()
		jog_left.animation = &"jog_strafe_left"
		var jog_right := AnimationNodeAnimation.new()
		jog_right.animation = &"jog_strafe_right"
		var walk_left := AnimationNodeAnimation.new()
		walk_left.animation = &"strafe_left"
		var walk_right := AnimationNodeAnimation.new()
		walk_right.animation = &"strafe_right"
		blend.add_blend_point(jog_left, Vector2(-1.0, 0.0), 0, &"jog_strafe_left")
		blend.add_blend_point(jog_right, Vector2(1.0, 0.0), 0, &"jog_strafe_right")
		blend.add_blend_point(walk_left, Vector2(-1.0, 0.5), 0, &"strafe_left")
		blend.add_blend_point(walk_right, Vector2(1.0, 0.5), 0, &"strafe_right")
	else:
		var left := AnimationNodeAnimation.new()
		left.animation = &"strafe_left"
		var right := AnimationNodeAnimation.new()
		right.animation = &"strafe_right"
		blend.add_blend_point(left, Vector2(-1.0, 0.0), 0, &"strafe_left")
		blend.add_blend_point(right, Vector2(1.0, 0.0), 0, &"strafe_right")
	return blend

static func _build_locomotion_blend_legacy() -> AnimationNodeBlendSpace1D:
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