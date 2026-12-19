class_name AnimBalarrals
extends RefCounted

# Direct Mixamo binding for the Balarrals boss kit.
#
# The FBX kit and assets/models/Balarrals.glb share the Mixamo bone names, so
# clips are bound by name: no BoneMap, no SkeletonProfile, no retarget math.
# The only model-specific step is rewriting the track prefix: the GLB skeleton
# lives at Node/node_0/Armature under the model root, while the FBX clips use
# "Skeleton3D:...". The kit also ships mirrored attacks (left hand) and a
# Fireball/taunt/roll set the player does not have.

const CLIP_DIR := "res://assets/characters/balarrals_kit/"

# Retime anchors (source fraction -> output seconds) place the left-forearm
# impact inside each attack's active window (light 0.12-0.20, heavy 0.32-0.42).
const LIGHT_OUT := 0.42
const LIGHT_ANCHORS := [[0.0, 0.0], [0.4167, 0.175], [1.0, 0.42]]
const HEAVY_OUT := 0.82
const HEAVY_ANCHORS := [[0.0, 0.0], [0.1863, 0.153], [0.5638, 0.40], [1.0, 0.82]]
const ROLL_SPEED := 1.8
const TAUNT_SPEED := 1.8
const IDLE_SPEED := 1.8
const HADOUKEN_LEN := 2.4
const HADOUKEN_SPEED := 2.0
const HADOUKEN_SPAWN_TIME := 1.10

const SOURCE_CLIPS := {
	"idle": "Balarrals_Idle.fbx",
	"walk": "Balarrals_Walk.fbx",
	"run": "Balarrals_Run.fbx",
	"strafe_left": "Balarrals_StrafeLeft.fbx",
	"strafe_right": "Balarrals_StrafeRight.fbx",
	"walk_back": "Balarrals_WalkBack.fbx",
	"light_attack": "Balarrals_LightAttack.fbx",
	"heavy_attack": "Balarrals_HeavyAttack.fbx",
	"roll_dodge": "Balarrals_Roll.fbx",
	"jump": "Balarrals_Jump.fbx",
	"hit_reaction": "Balarrals_Hit.fbx",
	"death": "Balarrals_Death.fbx",
	"taunt": "Balarrals_Taunt.fbx",
}

const LOCOMOTION := "locomotion"
const LOCK_STATE := "lock_locomotion"
const TAKEOFF_STATE := "takeoff"
const AIR_STATE := "air"
const DEATH_STATE := "death"
const TAUNT_STATE := "taunt"
const ACTION_STATES := ["light", "heavy", "block", "dodge", "hit", "hadouken"]
const ALL_ACTION_STATES := ["light", "heavy", "block", "dodge", "hit", "hadouken"]


static func build(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	if target_skeleton == null or anim_player == null or anim_tree == null:
		push_error("AnimBalarrals: null skeleton/anim_player/anim_tree")
		return null
	var prefix := _path_prefix(target_skeleton, anim_player)
	var lib := _library(anim_player)
	var sources := {}
	for clip_name in SOURCE_CLIPS:
		var anim := _load_clip(String(SOURCE_CLIPS[clip_name]), prefix)
		if anim == null:
			push_error("AnimBalarrals: cannot load " + String(SOURCE_CLIPS[clip_name]))
			continue
		match clip_name:
			"light_attack":
				anim = _retime(anim, LIGHT_OUT, LIGHT_ANCHORS)
			"heavy_attack":
				anim = _retime(anim, HEAVY_OUT, HEAVY_ANCHORS)
			"roll_dodge":
				anim = _resample(anim, ROLL_SPEED)
			"taunt":
				anim = _resample(anim, TAUNT_SPEED)
			"idle":
				anim = _resample(anim, IDLE_SPEED)
			"death":
				_strip_hips_xz(anim)
		lib.add_animation(StringName(clip_name), anim.duplicate())
		sources[clip_name] = anim
	# Fireball: trim to 2.4 s and play 2x so the cast is 1.2 s, matching the
	# player's hadouken timing (projectile spawns on the extended-arms frame).
	var fireball := _load_clip("Balarrals_Fireball.fbx", prefix)
	if fireball != null:
		var trimmed := _trim(fireball, 0.0, HADOUKEN_LEN, Animation.LOOP_NONE)
		var hadouken := _resample(trimmed, HADOUKEN_SPEED)
		lib.add_animation(&"hadouken", hadouken)
		sources["hadouken"] = hadouken
		print("ANIM_BALARRALS hadouken tracks=", hadouken.get_track_count(), " len=", snappedf(hadouken.length, 0.001), " spawn_t=", HADOUKEN_SPAWN_TIME)
	else:
		push_error("AnimBalarrals: Fireball clip missing")
	# Jump: takeoff 0-0.30, airborne loop 0.30-2.3667 (no landing clip).
	if sources.has("jump"):
		var takeoff := _trim(sources["jump"], 0.0, 0.30, Animation.LOOP_NONE)
		var air := _trim(sources["jump"], 0.30, 2.36666666666667, Animation.LOOP_LINEAR)
		lib.add_animation(&"jump_takeoff", takeoff)
		lib.add_animation(&"jump_air", air)
	# Lock-on directional loops (the boss strafes around the player).
	for loop_name in ["strafe_left", "strafe_right", "walk_back"]:
		var a: Animation = lib.get_animation(StringName(loop_name))
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
	# Aliases for the shared state machine contract.
	var run_anim: Animation = lib.get_animation(&"run")
	if run_anim != null:
		lib.add_animation(&"sprint", run_anim.duplicate())
	var idle_anim: Animation = lib.get_animation(&"idle")
	if idle_anim != null:
		lib.add_animation(&"block", idle_anim.duplicate())
	for alias in ["idle", "walk", "run", "sprint", "block", "strafe_left", "strafe_right", "walk_back", "jump_air"]:
		var a2: Animation = lib.get_animation(StringName(alias))
		if a2 != null:
			a2.loop_mode = Animation.LOOP_LINEAR
	var playback := _finish(anim_player, anim_tree, label)
	if playback == null:
		return null
	print("ANIM_BALARRALS ok chars=%s bones=%d clips=%d tracks=%d" % [
		label,
		target_skeleton.get_bone_count(),
		lib.get_animation_list().size(),
		_total_tracks(lib)
	])
	return playback


static func _path_prefix(target_skeleton: Skeleton3D, anim_player: AnimationPlayer) -> String:
	var owner_path := str(anim_player.get_parent().get_path())
	var skel_path := str(target_skeleton.get_path())
	if skel_path.begins_with(owner_path + "/"):
		return skel_path.trim_prefix(owner_path + "/") + ":"
	return "Skeleton3D:"


static func _library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if not anim_player.has_animation_library(&""):
		anim_player.add_animation_library(&"", AnimationLibrary.new())
	return anim_player.get_animation_library(&"")


static func _load_clip(file_name: String, prefix: String) -> Animation:
	var packed: PackedScene = load(CLIP_DIR + file_name)
	if packed == null:
		push_error("AnimBalarrals: cannot load " + file_name)
		return null
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = null
	if ap != null and ap.get_animation_list().size() > 0:
		anim = ap.get_animation(ap.get_animation_list()[0])
	_root_free(root)
	if anim == null:
		push_error("AnimBalarrals: no animation in " + file_name)
		return null
	anim = anim.duplicate()
	_remap_paths(anim, prefix)
	return anim


static func _root_free(root: Node) -> void:
	root.queue_free()


# The GLB skeleton is nested (Node/node_0/Armature); the clips use "Skeleton3D:".
# Rewrite every track prefix so the library paths resolve under the model root.
static func _remap_paths(anim: Animation, prefix: String) -> void:
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		var colon := path.find(":")
		var tail := path.substr(colon + 1) if colon >= 0 else path
		anim.track_set_path(t, NodePath(prefix + tail))


static func _retime(anim: Animation, out_len: float, anchors: Array) -> Animation:
	var out := Animation.new()
	out.length = maxf(0.001, out_len)
	out.loop_mode = anim.loop_mode
	for ti in range(anim.get_track_count()):
		var track := out.add_track(anim.track_get_type(ti))
		out.track_set_path(track, anim.track_get_path(ti))
		for ki in range(anim.track_get_key_count(ti)):
			var src_f: float = anim.track_get_key_time(ti, ki) / maxf(0.001, anim.length)
			out.track_insert_key(track, _map_time(src_f, anchors) * out_len, anim.track_get_key_value(ti, ki))
	return out


static func _map_time(f: float, anchors: Array) -> float:
	for i in range(anchors.size() - 1):
		var f0: float = anchors[i][0]
		var f1: float = anchors[i + 1][0]
		if f <= f1 or i == anchors.size() - 2:
			var span := maxf(0.0001, f1 - f0)
			var local := clampf((f - f0) / span, 0.0, 1.0)
			return lerpf(float(anchors[i][1]), float(anchors[i + 1][1]), local)
	return float(anchors[-1][1])


static func _resample(anim: Animation, speed: float) -> Animation:
	var out := Animation.new()
	out.length = maxf(0.001, anim.length / speed)
	out.loop_mode = anim.loop_mode
	for ti in range(anim.get_track_count()):
		var track := out.add_track(anim.track_get_type(ti))
		out.track_set_path(track, anim.track_get_path(ti))
		for ki in range(anim.track_get_key_count(ti)):
			out.track_insert_key(track, anim.track_get_key_time(ti, ki) / speed, anim.track_get_key_value(ti, ki))
	return out


static func _trim(source: Animation, from: float, to: float, loop_mode: int) -> Animation:
	var out := Animation.new()
	out.length = maxf(0.001, to - from)
	out.loop_mode = loop_mode
	for ti in range(source.get_track_count()):
		var track := out.add_track(source.track_get_type(ti))
		out.track_set_path(track, source.track_get_path(ti))
		for ki in range(source.track_get_key_count(ti)):
			var t: float = source.track_get_key_time(ti, ki)
			if t < from - 0.0001 or t > to + 0.0001:
				continue
			out.track_insert_key(track, clampf(t - from, 0.0, out.length), source.track_get_key_value(ti, ki))
	return out


static func _strip_hips_xz(anim: Animation) -> void:
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == 1 and path.contains("Hips"):
			var n := anim.track_get_key_count(t)
			for k in range(n):
				var v: Vector3 = anim.track_get_key_value(t, k)
				anim.track_set_key_value(t, k, Vector3(0.0, v.y, 0.0))
			return


static func _total_tracks(lib: AnimationLibrary) -> int:
	var n := 0
	for name in lib.get_animation_list():
		n += lib.get_animation(name).get_track_count()
	return n


static func _finish(anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	# Reuse the shared full machine (locomotion/lock 2D, takeoff/air, actions,
	# death) and add the taunt state with transitions from every state.
	var state_machine := AnimSetup._build_state_machine(true, false)
	_add_taunt(state_machine)
	anim_player.root_node = NodePath("..")
	anim_tree.root_node = NodePath("..")
	anim_tree.tree_root = state_machine
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	var playback: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")
	if playback == null:
		push_error("AnimBalarrals: playback null for " + label)
		return null
	for clip_name in ["idle", "walk", "run", "sprint", "jump_takeoff", "jump_air", "roll_dodge", "light_attack", "heavy_attack", "block", "hit_reaction", "death", "strafe_left", "strafe_right", "walk_back", "hadouken", "taunt"]:
		if not anim_player.get_animation_library(&"").has_animation(StringName(clip_name)):
			push_error("AnimBalarrals: clip '%s' missing after bind" % clip_name)
	playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)
	print("ANIM_BALARRALS sm chars=%s transitions=%d" % [label, state_machine.get_transition_count()])
	return playback


static func _add_taunt(state_machine: AnimationNodeStateMachine) -> void:
	var node := AnimationNodeAnimation.new()
	node.animation = &"taunt"
	state_machine.add_node(TAUNT_STATE, node)
	var from_states: Array[String] = [LOCOMOTION, LOCK_STATE, TAKEOFF_STATE, AIR_STATE, "light", "heavy", "block", "dodge", "hit", "hadouken"]
	for from in from_states:
		_add_transition(state_machine, StringName(from), TAUNT_STATE, "to_taunt", 0.15)
	_add_transition(state_machine, TAUNT_STATE, LOCOMOTION, "to_locomotion", 0.25)
	_add_transition(state_machine, TAUNT_STATE, DEATH_STATE, "to_death", 0.25)


static func _add_transition(state_machine: AnimationNodeStateMachine, from: StringName, to: StringName, condition: String, xfade := 0.15) -> void:
	if state_machine.has_transition(from, to):
		return
	var transition := AnimationNodeStateMachineTransition.new()
	transition.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	transition.advance_condition = StringName(condition)
	transition.xfade_time = xfade
	state_machine.add_transition(from, to, transition)


static func start_taunt(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	for action in ALL_ACTION_STATES:
		AnimSetup.set_condition(anim_tree, "to_" + action, false)
	for extra in ["to_locomotion", "to_air", "to_takeoff", "to_lock_locomotion", "to_death"]:
		AnimSetup.set_condition(anim_tree, extra, false)
	AnimSetup.set_condition(anim_tree, "to_taunt", true)


static func reset_taunt(anim_tree: AnimationTree) -> void:
	if anim_tree == null:
		return
	AnimSetup.set_condition(anim_tree, "to_taunt", false)