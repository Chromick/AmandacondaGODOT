class_name AnimMixamo
extends RefCounted

# Direct Mixamo binding for the player.
#
# The 9 clips in assets/characters/player_mixamo/ were exported with the same
# Mixamo rig as Player_TPose.fbx (65 bones, track paths "Skeleton3D:mixamorig_*").
# They are therefore added to the target AnimationLibrary unchanged: no BoneMap,
# no SkeletonProfile, no retarget math, no manual track copying. The only
# manipulation is trimming the jump clip into takeoff/air/land segments so the
# existing 0.30 s / 0.40 s state timers stay seamless (same bones, same values).
const CLIP_DIR := "res://assets/characters/player_mixamo/"

# Net XZ displacement of the original roll hips (root motion), measured before
# the XZ strip. The body uses this distance so the capsule travels the same
# path the baked clip used, without the visual snap at the clip's end.
static var roll_root_motion: float = 0.0

const SOURCE_CLIPS := {
	"idle": "Player_Idle.fbx",
	"walk": "Player_Walk.fbx",
	"run": "Player_Run.fbx",
	"light_attack": "Player_LightAttack.fbx",
	"heavy_attack": "Player_HeavyAttack.fbx",
	"roll_dodge": "Player_Roll.fbx",
	"jump": "Player_Jump.fbx",
	"hit_reaction": "Player_Hit.fbx",
	"death": "Player_Death.fbx",
	# Lock-on directional variants (same Mixamo rig, rifle-hold upper body).
	"strafe_left": "Player_StrafeLeft.fbx",
	"strafe_right": "Player_StrafeRight.fbx",
	"jog_strafe_left": "Player_JogStrafeLeft.fbx",
	"jog_strafe_right": "Player_JogStrafeRight.fbx",
	"walk_back": "Player_WalkBack.fbx",
}

# Jump segments (source times, seconds). Takeoff ends where air starts; the
# airborne clip loops. There is no landing clip: _land() returns straight to
# locomotion/idle so the landing pose cannot bounce or retrigger a jump.
const TAKEOFF_FROM := 0.0
const TAKEOFF_TO := 0.30
const AIR_FROM := 0.30
const AIR_TO := 2.36666666666667
# Light attack re-time: the source 2.4 s clip has its windup at ~0.9 s, the
# impact/extreme reach at ~1.3 s and a long slow tail. Map it to the 0.85 s
# state (0.28 prep / 0.30 active / 0.27 recover) so the impact lands inside
# the active window and the swing never freezes mid-state.
const LIGHT_RETIME_OUT := 0.85
# Fireball FBX: animation-only, same 65-bone Mixamo rig. Trim the cast to the
# combat window and play it 2x so the full animation is ~1.2 s. The projectile
# spawns on the frame with the right arm fully forward (source 2.20 s -> 1.10 s).
const HADOUKEN_LEN := 2.4
const HADOUKEN_SPEED := 2.0
const HADOUKEN_SPAWN_SOURCE := 2.20
static var hadouken_spawn_time: float = HADOUKEN_SPAWN_SOURCE / HADOUKEN_SPEED

const LOCOMOTION := "locomotion"
const TAKEOFF_STATE := "takeoff"
const AIR_STATE := "air"
const DEATH_STATE := "death"


static func build(target_skeleton: Skeleton3D, anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	if target_skeleton == null or anim_player == null or anim_tree == null:
		push_error("AnimMixamo: null skeleton/anim_player/anim_tree")
		return null
	var lib := _library(anim_player)
	var sources := {}
	for clip_name in SOURCE_CLIPS:
		var anim := _load_clip(String(SOURCE_CLIPS[clip_name]))
		if anim == null:
			push_error("AnimMixamo: cannot load " + String(SOURCE_CLIPS[clip_name]))
			continue
		_validate_bones(target_skeleton, anim, clip_name)
		if clip_name == "light_attack" or clip_name == "heavy_attack":
			# Baked Hips XZ (light: a 7 cm sway that returns; heavy: 56 cm forward)
			# makes the capsule slide and the mesh snap back when the clip ends.
			# Keep both clips in place; the CharacterBody owns a small step-in.
			var melee_xz := _strip_hips_xz(anim)
			print("ANIM_MIXAMO %s root_motion XZ=%.3f (strip XZ, in-place)" % [clip_name, melee_xz])
		elif clip_name == "roll_dodge":
					# The Mixamo roll bakes root motion on the Hips. Keep the clip
					# in place (XZ zeroed, Y kept) and let the CharacterBody own the
					# translation during the roll, so the model cannot snap back when
					# the clip ends and locomotion starts.
					roll_root_motion = _strip_hips_xz(anim)
					print("ANIM_MIXAMO roll_dodge root_motion XZ=", roll_root_motion, " (strip XZ, keep Y)")
		if clip_name == "light_attack":
			anim = _retime_light(anim)
			print("ANIM_MIXAMO light_attack re-timed len=", anim.length, " (0.28/0.30/0.27)")
		# The jump source is consumed by the three state segments below and is
		# not a separate library entry (keeps the 13-clip library contract).
		if clip_name != "jump":
			lib.add_animation(StringName(clip_name), anim.duplicate())
		sources[clip_name] = anim
	if not sources.has("jump"):
		push_error("AnimMixamo: jump clip missing, cannot build states")
		return null
	# The jump source is used for the two airborne segments; it is not a separate
	# library entry (the state machine uses jump_takeoff/jump_air).
	var takeoff := _trim(sources["jump"], TAKEOFF_FROM, TAKEOFF_TO, Animation.LOOP_NONE)
	var air := _trim(sources["jump"], AIR_FROM, AIR_TO, Animation.LOOP_LINEAR)
	lib.add_animation(&"jump_takeoff", takeoff)
	lib.add_animation(&"jump_air", air)
	# Strafe clips were downloaded on another character and can carry a
	# different unit scale on the Hips track (cm vs m), which sinks/floats
	# the body when blended. Normalize their Hips height to the walk clip.
	var ref_hips_y := _hips_avg_y(sources["walk"])
	for norm_name in ["strafe_left", "strafe_right", "jog_strafe_left", "jog_strafe_right", "walk_back"]:
		_normalize_hips_height(sources[norm_name], ref_hips_y, norm_name)
	# Lock-on directional loops; they run in the 2D blend space, not the 1D one.
	for loop_name in ["strafe_left", "strafe_right", "jog_strafe_left", "jog_strafe_right", "walk_back"]:
		lib.add_animation(StringName(loop_name), sources[loop_name].duplicate())
		lib.get_animation(StringName(loop_name)).loop_mode = Animation.LOOP_LINEAR
	# Aliases kept for the 13-clip library contract and the legacy state machine.
	lib.add_animation(&"sprint", sources["run"].duplicate())
	lib.add_animation(&"block", sources["idle"].duplicate())
	# Hadouken: the supplied Fireball FBX (same rig, animation-only), trimmed to
	# 2.4 s and resampled 2x so the cast is ~1.2 s. The projectile spawns on the
	# frame with the right arm fully forward (source 2.20 s -> 1.10 s).
	var fireball := _load_clip("Player_Fireball.fbx")
	if fireball != null:
		_validate_bones(target_skeleton, fireball, "hadouken")
		var trimmed := _trim(fireball, 0.0, HADOUKEN_LEN, Animation.LOOP_NONE)
		var hadouken := _resample(trimmed, HADOUKEN_SPEED)
		lib.add_animation(&"hadouken", hadouken)
		print("ANIM_MIXAMO hadouken tracks=", hadouken.get_track_count(), " len=", hadouken.length,
			" speed=", HADOUKEN_SPEED, " spawn_t=", snappedf(hadouken_spawn_time, 0.001))
	for alias in ["idle", "walk", "run", "sprint", "block"]:
		var a: Animation = lib.get_animation(StringName(alias))
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
	var playback := _finish(anim_player, anim_tree, label)
	if playback == null:
		return null
	print("ANIM_MIXAMO ok chars=%s bones=%d clips=%d tracks=%d" % [
		label,
		target_skeleton.get_bone_count(),
		lib.get_animation_list().size(),
		_total_tracks(lib)
	])
	return playback


static func _library(anim_player: AnimationPlayer) -> AnimationLibrary:
	if not anim_player.has_animation_library(&""):
		anim_player.add_animation_library(&"", AnimationLibrary.new())
	return anim_player.get_animation_library(&"")


static func _load_clip(file_name: String) -> Animation:
	var packed: PackedScene = load(CLIP_DIR + file_name)
	if packed == null:
		push_error("AnimMixamo: cannot load " + file_name)
		return null
	var root: Node = packed.instantiate()
	var ap := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim: Animation = null
	if ap != null and ap.get_animation_list().size() > 0:
		anim = ap.get_animation(ap.get_animation_list()[0])
	root.queue_free()
	if anim == null:
		push_error("AnimMixamo: no animation in " + file_name)
		return null
	return anim.duplicate()

# Remove the baked XZ root motion from the roll's Hips translation track,
# keeping Y (the crouch/stand height) so the pose still reads correctly.
# Returns the net XZ distance the original clip travelled (for the body).
static func _strip_hips_xz(anim: Animation) -> float:
	var track := -1
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == 1 and path.contains("Hips"):
			track = t
			break
	if track < 0:
		push_warning("AnimMixamo: roll clip has no Hips translation track")
		return 0.0
	var n := anim.track_get_key_count(track)
	if n == 0:
		return 0.0
	var first: Vector3 = anim.track_get_key_value(track, 0)
	var last: Vector3 = anim.track_get_key_value(track, n - 1)
	var distance := Vector2(first.x, first.z).distance_to(Vector2(last.x, last.z))
	for k in range(n):
		var v: Vector3 = anim.track_get_key_value(track, k)
		anim.track_set_key_value(track, k, Vector3(0.0, v.y, 0.0))
	return distance

static func _hips_track(anim: Animation) -> int:
	for t in range(anim.get_track_count()):
		if anim.track_get_type(t) == 1 and str(anim.track_get_path(t)).contains("Hips"):
			return t
	return -1


static func _hips_avg_y(anim: Animation) -> float:
	var track := _hips_track(anim)
	if track < 0 or anim.track_get_key_count(track) == 0:
		return 0.0
	var sum := 0.0
	for k in range(anim.track_get_key_count(track)):
		sum += (anim.track_get_key_value(track, k) as Vector3).y
	return sum / anim.track_get_key_count(track)


static func _normalize_hips_height(anim: Animation, ref_y: float, label: String) -> void:
	var avg_y := _hips_avg_y(anim)
	if ref_y <= 0.0 or avg_y <= 0.0:
		return
	var ratio := ref_y / avg_y
	if ratio > 0.8 and ratio < 1.25:
		return
	var track := _hips_track(anim)
	for k in range(anim.track_get_key_count(track)):
		var v: Vector3 = anim.track_get_key_value(track, k)
		anim.track_set_key_value(track, k, v * ratio)
	print("ANIM_MIXAMO %s hips Y normalized avg=%.3f ref=%.3f ratio=%.4f" % [label, avg_y, ref_y, ratio])


static func _validate_bones(target_skeleton: Skeleton3D, anim: Animation, label: String) -> void:
	var missing := {}
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		var c := path.find(":")
		var bone := path.substr(c + 1) if c >= 0 else path
		if target_skeleton.find_bone(bone) < 0:
			missing[bone] = true
	if not missing.is_empty():
		push_error("AnimMixamo: clip '%s' has %d bones absent from target: %s" % [label, missing.size(), str(missing.keys().slice(0, 8))])


static func _trim(source: Animation, from: float, to: float, loop_mode: int) -> Animation:
	var out := Animation.new()
	out.length = maxf(0.001, to - from)
	out.loop_mode = loop_mode
	for ti in source.get_track_count():
		var track := out.add_track(source.track_get_type(ti))
		out.track_set_path(track, source.track_get_path(ti))
		for ki in source.track_get_key_count(ti):
			var t: float = source.track_get_key_time(ti, ki)
			if t < from - 0.0001 or t > to + 0.0001:
				continue
			out.track_insert_key(track, clampf(t - from, 0.0, out.length), source.track_get_key_value(ti, ki))
	return out


# Compress every key time by 1/speed while keeping the key values, which is
# exactly a 2x playback speed without relying on Animation.speed_scale (absent
# in 4.7). Used for the Fireball cast so the spell and the projectile timer match.
static func _resample(anim: Animation, speed: float) -> Animation:
	var out := Animation.new()
	out.length = maxf(0.001, anim.length / speed)
	out.loop_mode = anim.loop_mode
	for ti in range(anim.get_track_count()):
		var track := out.add_track(anim.track_get_type(ti))
		out.track_set_path(track, anim.track_get_path(ti))
		for ki in range(anim.track_get_key_count(ti)):
			var t: float = anim.track_get_key_time(ti, ki) / speed
			out.track_insert_key(track, t, anim.track_get_key_value(ti, ki))
	return out

# Re-time every key of anim through piecewise source->output fractions.
# Values (rotations/positions) are untouched; only the timing changes, so
# the swing keeps its shape and the impact lands on the active window.
static func _retime_light(anim: Animation) -> Animation:
	var src_len := anim.length
	if src_len <= 0.01:
		return anim
	var anchors := [
		[0.0, 0.0],
		[0.90 / src_len, 0.28 / LIGHT_RETIME_OUT],
		[1.30 / src_len, 0.50 / LIGHT_RETIME_OUT],
		[1.0, 1.0],
	]
	var out := Animation.new()
	out.length = LIGHT_RETIME_OUT
	out.loop_mode = anim.loop_mode
	for ti in range(anim.get_track_count()):
		var track := out.add_track(anim.track_get_type(ti))
		out.track_set_path(track, anim.track_get_path(ti))
		for ki in range(anim.track_get_key_count(ti)):
			var t: float = anim.track_get_key_time(ti, ki) / src_len
			out.track_insert_key(track, _map_time(t, anchors) * LIGHT_RETIME_OUT, anim.track_get_key_value(ti, ki))
	return out

static func _map_time(f: float, anchors: Array) -> float:
	for i in range(anchors.size() - 1):
		var f0: float = anchors[i][0]
		var f1: float = anchors[i + 1][0]
		if f <= f1 or i == anchors.size() - 2:
			var span := maxf(0.0001, f1 - f0)
			var local := clampf((f - f0) / span, 0.0, 1.0)
			return lerpf(anchors[i][1], anchors[i + 1][1], local)
	return float(anchors[-1][1])

static func _total_tracks(lib: AnimationLibrary) -> int:
	var n := 0
	for name in lib.get_animation_list():
		n += lib.get_animation(name).get_track_count()
	return n


static func _finish(anim_player: AnimationPlayer, anim_tree: AnimationTree, label: String) -> AnimationNodeStateMachinePlayback:
	# Reuse the project's full state machine: it expects the clip names
	# (idle/walk/run/sprint, jump_takeoff/air, roll_dodge, light/heavy/block/
	# hit/death) plus the lock-on directional blend (strafe_left/strafe_right/
	# walk_back) and the takeoff/air conditions. No land state: landing goes
	# straight back to locomotion.
	var state_machine := AnimSetup._build_state_machine(true, false, true)
	anim_player.root_node = NodePath("..")
	anim_tree.root_node = NodePath("..")
	anim_tree.tree_root = state_machine
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true
	var playback: AnimationNodeStateMachinePlayback = anim_tree.get("parameters/playback")
	if playback == null:
		push_error("AnimMixamo: playback null for " + label)
		return null
	for clip_name in ["idle", "walk", "run", "sprint", "jump_takeoff", "jump_air", "roll_dodge", "light_attack", "heavy_attack", "block", "hit_reaction", "death", "strafe_left", "strafe_right", "jog_strafe_left", "jog_strafe_right", "walk_back", "hadouken"]:
		if not anim_player.get_animation_library(&"").has_animation(StringName(clip_name)):
			push_error("AnimMixamo: clip '%s' missing after bind" % clip_name)
	playback.travel(LOCOMOTION)
	anim_tree.set("parameters/locomotion/blend_position", 0.0)
	print("ANIM_MIXAMO sm chars=%s transitions=%d" % [label, state_machine.get_transition_count()])
	return playback
