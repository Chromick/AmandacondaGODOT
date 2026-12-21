extends SceneTree

# Inspect the Balarrals kit: GLB/TPose skeleton + every FBX clip (length, tracks,
# hips root motion, which arm the attacks use, fireball/taunt lengths).
# Usage: godot --headless --script res://tools/inspect_balarrals_kit.gd

const KIT := "res://assets/characters/balarrals_kit/"
const MODEL_GLB := "res://assets/models/Balarrals.glb"
const MODEL_FBX := KIT + "Balarrals_TPose.fbx"

const CLIPS := {
	"idle": "Balarrals_Idle.fbx",
	"walk": "Balarrals_Walk.fbx",
	"run": "Balarrals_Run.fbx",
	"strafe_left": "Balarrals_StrafeLeft.fbx",
	"strafe_right": "Balarrals_StrafeRight.fbx",
	"walk_back": "Balarrals_WalkBack.fbx",
	"light_attack": "Balarrals_LightAttack.fbx",
	"heavy_attack": "Balarrals_HeavyAttack.fbx",
	"fireball": "Balarrals_Fireball.fbx",
	"roll": "Balarrals_Roll.fbx",
	"jump": "Balarrals_Jump.fbx",
	"hit": "Balarrals_Hit.fbx",
	"death": "Balarrals_Death.fbx",
	"taunt": "Balarrals_Taunt.fbx",
	"tpose": "Balarrals_TPose.fbx",
}

func _initialize() -> void:
	_inspect_model(MODEL_GLB, "GLB")
	_inspect_model(MODEL_FBX, "FBX-TPOSE")
	_print_clip_set()
	quit()

func _bones_of(root: Node) -> Dictionary:
	var out := {}
	var skels := root.find_children("*", "Skeleton3D", true, false)
	for s in skels:
		var sk := s as Skeleton3D
		for i in range(sk.get_bone_count()):
			out[StringName(sk.get_bone_name(i))] = true
	return out

func _inspect_model(path: String, label: String) -> void:
	print("=== MODEL ", label, " ", path)
	var packed := load(path)
	if packed == null:
		print("LOAD_FAILED")
		return
	var root: Node = packed.instantiate()
	var skels := root.find_children("*", "Skeleton3D", true, false)
	print("skeleton_nodes=", skels.size())
	for s in skels:
		var sk := s as Skeleton3D
		print(" bones=", sk.get_bone_count())
		var names: Array[String] = []
		for i in range(sk.get_bone_count()):
			names.append(String(sk.get_bone_name(i)))
		print(" first=", names.slice(0, 8))
		print(" last=", names.slice(maxi(0, names.size() - 8)))
		var meshes := root.find_children("*", "MeshInstance3D", true, false)
		for m in meshes:
			var mi := m as MeshInstance3D
			var skin: Skin = mi.get("skin")
			print(" mesh=", mi.name, " tris=", _tris(mi.mesh), " skin=", skin != null, " mats=", _mats(mi))
	var bones := _bones_of(root)
	print(" unique_bones=", bones.size())
	root.free()

func _print_clip_set() -> void:
	var ref: Dictionary = {}
	for key in CLIPS:
		var path: String = KIT + String(CLIPS[key])
		var packed := load(path)
		if packed == null:
			print("CLIP ", key, " LOAD_FAILED")
			continue
		var scene: Node = packed.instantiate()
		var aps := scene.find_children("*", "AnimationPlayer", true, false)
		if aps.is_empty():
			print("CLIP ", key, " NO_ANIMATIONPLAYER")
			scene.free()
			continue
		var ap := aps[0] as AnimationPlayer
		for anim_name in ap.get_animation_list():
			var anim: Animation = ap.get_animation(anim_name)
			if anim == null:
				continue
			print("CLIP %-14s %-22s len=%.3f tracks=%d" % [key, String(anim_name), anim.length, anim.get_track_count()])
			var hips_xz := _hips_xz(anim)
			var r_arm := _arm_span(anim, "RightArm")
			var l_arm := _arm_span(anim, "LeftArm")
			var r_fore := _arm_span(anim, "RightForeArm")
			var l_fore := _arm_span(anim, "LeftForeArm")
			print("   hips_xz=%.3f RightArm=%.2f..%.2f LeftArm=%.2f..%.2f RightFore=%.2f..%.2f LeftFore=%.2f..%.2f" % [
				hips_xz, r_arm[0], r_arm[1], l_arm[0], l_arm[1], r_fore[0], r_fore[1], l_fore[0], l_fore[1]
			])
			if ref.is_empty():
				ref = _bones_of(scene)
			else:
				var missing := 0
				for b in ref.keys():
					if not _bones_of(scene).has(b):
						missing += 1
				print("   bones_vs_first=%d missing" % missing)
		scene.free()

func _hips_xz(anim: Animation) -> float:
	for t in range(anim.get_track_count()):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == 1 and path.contains("Hips"):
			var n := anim.track_get_key_count(t)
			if n == 0:
				return -1.0
			var a: Vector3 = anim.track_get_key_value(t, 0)
			var b: Vector3 = anim.track_get_key_value(t, n - 1)
			return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	return -1.0

# Rotation range (rad) of a bone's rotation track, converted to degrees-ish.
func _arm_span(anim: Animation, bone: String) -> Array:
	var t := -1
	for i in range(anim.get_track_count()):
		if str(anim.track_get_path(i)).contains(bone) and anim.track_get_type(i) == 2:
			t = i
			break
	if t < 0:
		return [0.0, 0.0]
	var vals: Array[float] = []
	for k in range(anim.track_get_key_count(t)):
		var v: Variant = anim.track_get_key_value(t, k)
		if v is Quaternion:
			vals.append((v as Quaternion).get_angle())
		elif v is Transform3D:
			vals.append((v as Transform3D).basis.get_rotation_quaternion().get_angle())
	if vals.is_empty():
		return [0.0, 0.0]
	return [vals.min(), vals.max()]

func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var idx: Array = arrays[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			total += idx.size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] != null:
			total += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return total

func _mats(mi: MeshInstance3D) -> Array[String]:
	var out: Array[String] = []
	if mi.mesh == null:
		return out
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s)
		out.append(m.resource_path if m != null and m.resource_path != "" else (m.get_class() if m != null else "none"))
	return out