extends Node
# Numeric proof that the animation reaches the limbs: samples the local pose of
# arm/leg/head/spine bones twice per state and requires real rotation deltas.
# Not a screenshot check - every line below is a measured bone transform.

const BONES := [
	"mixamorig_Hips", "mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2",
	"mixamorig_Neck", "mixamorig_Head",
	"mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm",
	"mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm",
	"mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_RightFoot",
	"mixamorig_LeftUpLeg", "mixamorig_LeftLeg", "mixamorig_LeftFoot",
]

const SHORT := {
	"mixamorig_Hips": "Hips", "mixamorig_Spine": "Spine", "mixamorig_Spine1": "Sp1",
	"mixamorig_Spine2": "Sp2", "mixamorig_Neck": "Neck", "mixamorig_Head": "Head",
	"mixamorig_RightShoulder": "RSh", "mixamorig_RightArm": "RArm", "mixamorig_RightForeArm": "RFore",
	"mixamorig_LeftShoulder": "LSh", "mixamorig_LeftArm": "LArm", "mixamorig_LeftForeArm": "LFore",
	"mixamorig_RightUpLeg": "RUpg", "mixamorig_RightLeg": "RLeg", "mixamorig_RightFoot": "RFoot",
	"mixamorig_LeftUpLeg": "LUpg", "mixamorig_LeftLeg": "LLeg", "mixamorig_LeftFoot": "LFoot",
}

var player: Node
var skel: Skeleton3D
var failures := 0

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--bone-test"):
		return
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	player = get_tree().current_scene.get_node("Player")
	skel = AnimSetup.find_skeleton(player.model)
	if skel == null:
		print("BONE_TEST FAIL: no skeleton")
		get_tree().quit(1)
		return
	await _idle()
	await _walk()
	await _run()
	await _light()
	await _heavy()
	await _dodge()
	await _air()
	await _land()
	await _align_idle()
	await _align_walk()
	if failures == 0:
		print("BONE_TEST: ALL PASS (8 states + alignment)")
	else:
		print("BONE_TEST: %d FAIL" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func _reset() -> void:
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	player.state = player.State.IDLE
	player.state_timer = 0.0
	player.locomotion_blend = 0.0
	player.reset_animation()
	player.model.rotation.y = 0.0
	player.set("camera_yaw_target", 0.0)
	player.set("camera_pitch_target", 0.0)
	player.get("camera_pivot").rotation.y = 0.0
	for a in ["move_forward", "move_backward", "move_left", "move_right", "sprint", "jump", "dodge"]:
		Input.action_release(a)

func _pose() -> Dictionary:
	var out := {}
	for b in BONES:
		var i := skel.find_bone(b)
		if i >= 0:
			out[b] = skel.get_bone_pose(i)
	return out

func _rot_delta(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := {}
	for k in a.keys():
		if not b.has(k):
			continue
		var rel: Basis = a[k].basis * b[k].basis.inverse()
		var tr: float = rel.x.x + rel.y.y + rel.z.z
		d[k] = acos(clampf((tr - 1.0) * 0.5, -1.0, 1.0))
	return d

func _fmt(d: Dictionary, min_val: float = -1.0) -> String:
	var parts := []
	for k in BONES:
		if not d.has(k):
			continue
		var v: float = d[k]
		if min_val >= 0.0 and v < min_val:
			continue
		parts.append("%s=%.2f" % [SHORT.get(k, k), v])
	parts.sort_custom(func(x, y): return x.get_slice("=", 1).to_float() > y.get_slice("=", 1).to_float())
	return " ".join(parts)

func _report(label: String, d: Dictionary, ok: bool, need: String) -> void:
	var status: String = "PASS" if ok else "FAIL"
	if not ok:
		failures += 1
	print("BONE %-6s %-5s need %-28s %s" % [label, status, need, _fmt(d, 0.005)])

# --- Alignment checks: global bone directions, not local deltas -------------
# The character faces +Z in this rig (the source idle's ankle->toe is ~31deg
# from +Z), so forward is the local +Z axis. The head/hips angle is
# sign-independent; the foot angle uses the ankle->toe_end direction.

func _bone_index(name: String) -> int:
	return skel.find_bone(name)

func _forward_local(bone: String) -> Vector3:
	var i := _bone_index(bone)
	if i < 0:
		return Vector3.ZERO
	return skel.get_bone_global_pose(i).basis.z

func _angle_deg(a: Vector3, b: Vector3) -> float:
	if a.length_squared() < 0.0001 or b.length_squared() < 0.0001:
		return 180.0
	return acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)) * 57.29578

func _toe_forward(foot: String, toe: String) -> Vector3:
	var fi := _bone_index(foot)
	var ti := _bone_index(toe)
	if fi < 0 or ti < 0:
		return Vector3.ZERO
	var fp: Vector3 = skel.get_bone_global_pose(fi).origin
	var tp: Vector3 = skel.get_bone_global_pose(ti).origin
	var v := tp - fp
	# Project out pitch: the threshold is about the foot pointing left/right,
	# not the toe being up/down during stance.
	v.y = 0.0
	return v.normalized()

func _hand_below_shoulder(hand: String, shoulder: String) -> bool:
	var hi := _bone_index(hand)
	var si := _bone_index(shoulder)
	if hi < 0 or si < 0:
		return false
	var hy: float = skel.get_bone_global_pose(hi).origin.y
	var sy: float = skel.get_bone_global_pose(si).origin.y
	return hy < sy - 0.01

func _measure_alignment() -> Dictionary:
	var hips := _forward_local("mixamorig_Hips")
	var head := _forward_local("mixamorig_Head")
	var rfoot := _toe_forward("mixamorig_RightFoot", "mixamorig_RightToe_End")
	var lfoot := _toe_forward("mixamorig_LeftFoot", "mixamorig_LeftToe_End")
	var rbase := _toe_forward("mixamorig_RightFoot", "mixamorig_RightToeBase")
	var lbase := _toe_forward("mixamorig_LeftFoot", "mixamorig_LeftToeBase")
	var hips_h := Vector3(hips.x, 0.0, hips.z).normalized()
	return {
		"head_hips": _angle_deg(head, hips),
		"right_foot": _angle_deg(rfoot, hips_h),
		"left_foot": _angle_deg(lfoot, hips_h),
		"right_base": _angle_deg(rbase, hips_h),
		"left_base": _angle_deg(lbase, hips_h),
		"hips_y": skel.get_bone_global_pose(_bone_index("mixamorig_Hips")).origin.y,
		"head_y": skel.get_bone_global_pose(_bone_index("mixamorig_Head")).origin.y,
		"rfoot_y": skel.get_bone_global_pose(_bone_index("mixamorig_RightFoot")).origin.y,
		"lfoot_y": skel.get_bone_global_pose(_bone_index("mixamorig_LeftFoot")).origin.y,
		"hands_ok": _hand_below_shoulder("mixamorig_RightHand", "mixamorig_RightShoulder") and _hand_below_shoulder("mixamorig_LeftHand", "mixamorig_LeftShoulder"),
	}

func _report_align(label: String, m: Dictionary, ok: bool) -> void:
	var status: String = "PASS" if ok else "FAIL"
	if not ok:
		failures += 1
	print("ALIGN %-5s %-5s head/hips=%5.1fdeg feet end R/L=%5.1f/%5.1fdeg base R/L=%5.1f/%5.1fdeg hands_below=%s hipsY=%5.2f headY=%5.2f footY=%5.2f/%5.2f" % [
		label, status, m.head_hips, m.right_foot, m.left_foot, m.get("right_base", 0.0), m.get("left_base", 0.0), str(m.hands_ok),
		m.hips_y, m.head_y, m.rfoot_y, m.lfoot_y
	])

func _align_idle() -> void:
	_reset()
	await get_tree().create_timer(0.6).timeout
	var worst_head := 0.0
	var worst_foot := 0.0
	var worst_r := 0.0
	var worst_l := 0.0
	var worst_rb := 0.0
	var worst_lb := 0.0
	var hands_ok := true
	var last_m := {}
	for s in 3:
		await get_tree().create_timer(0.30).timeout
		var m := _measure_alignment()
		last_m = m
		worst_head = maxf(worst_head, m.head_hips)
		worst_foot = maxf(worst_foot, maxf(m.right_foot, m.left_foot))
		worst_r = maxf(worst_r, m.right_foot)
		worst_l = maxf(worst_l, m.left_foot)
		worst_rb = maxf(worst_rb, m.right_base)
		worst_lb = maxf(worst_lb, m.left_base)
		hands_ok = hands_ok and m.hands_ok
	_report_align("idle", {"head_hips": worst_head, "right_foot": worst_r, "left_foot": worst_l, "right_base": worst_rb, "left_base": worst_lb, "hands_ok": hands_ok, "hips_y": last_m.get("hips_y", 0.0), "head_y": last_m.get("head_y", 0.0), "rfoot_y": last_m.get("rfoot_y", 0.0), "lfoot_y": last_m.get("lfoot_y", 0.0)}, worst_head < 25.0 and worst_foot < 35.0 and hands_ok)

func _align_walk() -> void:
	_reset()
	Input.action_press("move_forward")
	await get_tree().create_timer(1.2).timeout
	var worst_head := 0.0
	var worst_foot := 0.0
	var worst_r := 0.0
	var worst_l := 0.0
	var worst_rb := 0.0
	var worst_lb := 0.0
	var hands_ok := true
	var last_m := {}
	for s in 4:
		await get_tree().create_timer(0.25).timeout
		var m := _measure_alignment()
		last_m = m
		worst_head = maxf(worst_head, m.head_hips)
		worst_foot = maxf(worst_foot, maxf(m.right_foot, m.left_foot))
		worst_r = maxf(worst_r, m.right_foot)
		worst_l = maxf(worst_l, m.left_foot)
		worst_rb = maxf(worst_rb, m.right_base)
		worst_lb = maxf(worst_lb, m.left_base)
		hands_ok = hands_ok and m.hands_ok
	Input.action_release("move_forward")
	_report_align("walk", {"head_hips": worst_head, "right_foot": worst_r, "left_foot": worst_l, "right_base": worst_rb, "left_base": worst_lb, "hands_ok": hands_ok, "hips_y": last_m.get("hips_y", 0.0), "head_y": last_m.get("head_y", 0.0), "rfoot_y": last_m.get("rfoot_y", 0.0), "lfoot_y": last_m.get("lfoot_y", 0.0)}, worst_head < 25.0 and worst_foot < 35.0)

func _idle() -> void:
	_reset()
	await get_tree().create_timer(0.5).timeout
	var a := _pose()
	# More than half a breath period so the phase cannot hide the motion.
	await get_tree().create_timer(1.0).timeout
	var d := _rot_delta(a, _pose())
	var chest: float = maxf(d.get("mixamorig_Spine", 0.0), maxf(d.get("mixamorig_Spine1", 0.0), d.get("mixamorig_Spine2", 0.0)))
	var head: float = d.get("mixamorig_Head", 0.0)
	var shoulder: float = maxf(d.get("mixamorig_RightShoulder", 0.0), d.get("mixamorig_LeftShoulder", 0.0))
	var ok: bool = chest > 0.004 and head > 0.004 and shoulder > 0.004
	_report("idle", d, ok, "chest>0.004 head>0.004 shoulder>0.004")

func _walk() -> void:
	_reset()
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0).timeout
	var a := _pose()
	await get_tree().create_timer(0.45).timeout
	var d := _rot_delta(a, _pose())
	Input.action_release("move_forward")
	var arm: float = maxf(d.get("mixamorig_RightArm", 0.0), d.get("mixamorig_LeftArm", 0.0))
	var leg: float = maxf(d.get("mixamorig_RightLeg", 0.0), d.get("mixamorig_LeftLeg", 0.0))
	var head: float = maxf(d.get("mixamorig_Head", 0.0), d.get("mixamorig_Spine2", 0.0))
	_report("walk", d, arm > 0.06 and leg > 0.08 and head > 0.01, "arm>0.06 leg>0.08 head/spine>0.01")

func _run() -> void:
	_reset()
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await get_tree().create_timer(1.0).timeout
	var a := _pose()
	await get_tree().create_timer(0.45).timeout
	var d := _rot_delta(a, _pose())
	Input.action_release("sprint")
	Input.action_release("move_forward")
	var arm: float = maxf(d.get("mixamorig_RightArm", 0.0), d.get("mixamorig_LeftArm", 0.0))
	var leg: float = maxf(d.get("mixamorig_RightLeg", 0.0), d.get("mixamorig_LeftLeg", 0.0))
	var head: float = maxf(d.get("mixamorig_Head", 0.0), d.get("mixamorig_Spine2", 0.0))
	_report("run", d, arm > 0.10 and leg > 0.12 and head > 0.015, "arm>0.10 leg>0.12 head/spine>0.015")

func _light() -> void:
	_reset()
	player._try_attack("light")
	await get_tree().create_timer(0.45).timeout
	var a := _pose()
	await get_tree().create_timer(0.35).timeout
	var d := _rot_delta(a, _pose())
	var arm: float = maxf(d.get("mixamorig_RightArm", 0.0), d.get("mixamorig_LeftArm", 0.0))
	_report("light", d, arm > 0.15, "attack arm>0.15")

func _heavy() -> void:
	_reset()
	player._try_attack("heavy")
	# Sample across the whole 1.55s state and keep the per-bone maximum, so the
	# check proves the arm swings at some point instead of catching one frame.
	var best := {}
	var prev := _pose()
	await get_tree().create_timer(0.1).timeout
	for i in range(14):
		await get_tree().create_timer(0.1).timeout
		var p := _pose()
		var d := _rot_delta(prev, p)
		for k in d.keys():
			best[k] = maxf(float(best.get(k, 0.0)), d[k])
		prev = p
	var arm: float = maxf(best.get("mixamorig_RightArm", 0.0), best.get("mixamorig_LeftArm", 0.0))
	_report("heavy", best, arm > 0.25, "attack arm>0.25 (max over 1.4s)")

func _dodge() -> void:
	_reset()
	player._try_dodge(Vector3.FORWARD)
	await get_tree().create_timer(0.15).timeout
	var a := _pose()
	await get_tree().create_timer(0.25).timeout
	var d := _rot_delta(a, _pose())
	var movers := 0
	for k in d.keys():
		if d[k] > 0.08:
			movers += 1
	_report("dodge", d, movers >= 5, "5+ bones>0.08")

func _air() -> void:
	_reset()
	Input.action_press("jump")
	await get_tree().create_timer(0.25).timeout
	var a := _pose()
	await get_tree().create_timer(0.40).timeout
	var d := _rot_delta(a, _pose())
	var arm: float = maxf(d.get("mixamorig_RightArm", 0.0), d.get("mixamorig_LeftArm", 0.0))
	var leg: float = maxf(d.get("mixamorig_RightLeg", 0.0), d.get("mixamorig_LeftLeg", 0.0))
	var head: float = maxf(d.get("mixamorig_Head", 0.0), d.get("mixamorig_Spine2", 0.0))
	_report("air", d, arm > 0.10 and leg > 0.10 and head > 0.02, "arm>0.10 leg>0.10 head/spine>0.02")

func _land() -> void:
	# From the airborne pose, wait for the floor and measure the direct return
	# to locomotion (air run cycle -> walk/run) plus the squash over 0.3 s.
	var reached := false
	for i in range(120):
		await get_tree().create_timer(0.05).timeout
		if player.is_on_floor() and player.state == player.State.IDLE:
			reached = true
			break
	if not reached:
		_report("land", _rot_delta(_pose(), _pose()), false, "landing reached")
		return
	var a := _pose()
	await get_tree().create_timer(0.30).timeout
	var d := _rot_delta(a, _pose())
	var movers := 0
	for k in d.keys():
		if d[k] > 0.05:
			movers += 1
	_report("land", d, movers >= 4, "4+ bones>0.05 (landing blend)")
