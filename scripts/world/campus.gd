extends Node3D

# Campus universitario noturno - construcao procedural.
# Reutiliza os GLB hero da versao antiga (Guarita, PalmeiraVaso, Elevador,
# BancoFerro, MesaLab) e monta o resto com primitivas/materiais acabados.

const LAYER_WORLD := 4
const FLOOR_H := 3.2
const UPPER_Y := 3.2

# guardado 2026-12-22 a pedido do Bruno, reativar aqui: mude BALARRLALS_IN_PATIO para true
const BALARRLALS_IN_PATIO := false

const PROP_GUARITA := preload("res://assets/models/Guarita_raw.glb")
const PROP_PALMEIRA := preload("res://assets/models/PalmeiraVaso_raw.glb")
const PROP_ELEVADOR := preload("res://assets/models/Elevador_raw.glb")
const PROP_BANCO := preload("res://assets/models/BancoFerro_raw.glb")
const PROP_MESA := preload("res://assets/models/MesaLab_raw.glb")

const SPAWN := Vector3(0.0, 0.0, 2.0)
const STAIR_BOTTOM := Vector3(-18.5, 0.0, -44.0)
const STAIR_TOP := Vector3(-18.5, UPPER_Y, -48.0)
const STAIR_LANDING := Vector3(-18.5, UPPER_Y, -49.5)
const LAB_DOOR := Vector3(3.6, UPPER_Y, -53.0)

var spawn := SPAWN
var stair_bottom := STAIR_BOTTOM
var stair_top := STAIR_TOP
var stair_landing := STAIR_LANDING
var lab_door := LAB_DOOR

var _built := false
var _mats := {}
var _omni := 0
var _bodies := 0
var _tris := 0
var world: Node3D
var grid_ground := {}
var grid_upper := {}
var route_ground: Array[Vector3] = []
var route_upper: Array[Vector3] = []


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--campus-shots"):
		_campus_shots()
	if OS.get_cmdline_user_args().has("--weapon-shot"):
		_weapon_shots()
	# Em jogo normal o boss fica fora do patio; as suítes de teste precisam dele.
	if BALARRLALS_IN_PATIO or _boss_test_mode():
		_spawn_boss()


func _boss_test_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if a in ["--anim-test", "--boss-test", "--boss-shot", "--chair-shot",
				"--campus-test", "--combat-test", "--movement-test",
				"--camera-test", "--bone-test", "--dodge-test", "--visual-test"]:
			return true
	return false


func _spawn_boss() -> void:
	var boss: Node3D = load("res://scenes/enemies/balarrals.tscn").instantiate()
	boss.name = "Balarrals"
	add_child(boss)
	boss.global_position = Vector3(0.0, 0.0, -24.0)
	boss.spawn_position = Vector3(0.0, 0.0, -24.0)


# Direct viewport captures for the campus review (no movie/ffmpeg).
func _campus_shots() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Node = get_node_or_null("Player")
	if player == null:
		push_error("SHOTS: player not found")
		get_tree().quit(1)
		return
	var enemy: Node = get_node_or_null("TestTarget")
	if enemy != null:
		enemy.set_physics_process(false)
		enemy.set_process(false)
	player.set("block_held", false)
	player.set("state", 0)
	player.set("is_invulnerable", true)
	player.set("invuln_timer", 1000.0)
	# Night scene: practical key lights for the review frames.
	for spec in [
		{"pos": Vector3(0, 5, -10), "energy": 10.0, "range": 40.0},
		{"pos": Vector3(-15, 3, -38), "energy": 18.0, "range": 26.0},
		{"pos": Vector3(-19, 3, -38), "energy": 12.0, "range": 20.0},
	]:
		var key := OmniLight3D.new()
		key.position = spec.pos
		key.light_color = Color(1.0, 0.82, 0.62)
		key.light_energy = spec.energy
		key.omni_range = spec.range
		add_child(key)
	var shots := [
		{"path": "res://screenshots/campus_entrada.png", "pos": Vector3(0, 0.2, 0), "yaw": PI, "pitch": 0.0, "dist": 10.0},
		{"path": "res://screenshots/campus_patio.png", "pos": Vector3(0, 0.2, -2), "yaw": PI, "pitch": -0.05, "dist": 14.0},
		{"path": "res://screenshots/campus_corredor.png", "pos": Vector3(-18.5, 0.2, -36), "yaw": PI, "pitch": 0.0, "dist": 5.0},
	]
	for s in shots:
		player.global_position = s.pos
		player.velocity = Vector3.ZERO
		player.set("camera_yaw_target", s.yaw)
		player.set("camera_pitch_target", s.pitch)
		player.set("camera_distance", s.dist)
		await get_tree().create_timer(1.5).timeout
		var img: Image = get_viewport().get_texture().get_image()
		if img == null:
			push_error("SHOTS: no viewport image for " + s.path)
			continue
		var abs_path: String = ProjectSettings.globalize_path(s.path)
		var ok: bool = img.save_png(abs_path)
		print("SHOTS saved ", s.path, " ok=", ok, " size=", img.get_size())
	get_tree().quit()


# Weapon grip review frames: idle and the heavy active window, no enemy/AI.
func _weapon_shots() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Node = get_node_or_null("Player")
	if player == null:
		push_error("SHOTS: player not found")
		get_tree().quit(1)
		return
	var enemy: Node = get_node_or_null("TestTarget")
	if enemy != null:
		enemy.set_physics_process(false)
		enemy.set_process(false)
	player.set("block_held", false)
	player.set("state", 0)  # IDLE
	player.set("state_timer", 0.0)
	player.reset_animation()
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	# Three-quarter front view, close enough to read the keyboard in the right hand.
	player.set("camera_yaw_target", PI * 0.5)
	player.set("camera_pitch_target", 0.02)
	player.set("camera_distance", 2.6)
	var key_light := OmniLight3D.new()
	key_light.name = "WeaponKeyLight"
	key_light.position = Vector3(3.5, 4.0, -4.5)
	key_light.light_color = Color(1.0, 0.9, 0.78)
	key_light.light_energy = 6.0
	key_light.omni_range = 24.0
	key_light.shadow_enabled = false
	add_child(key_light)
	await get_tree().create_timer(1.5).timeout
	print("WEAPON_SCREEN idle ", _project_weapon_bbox(player))
	_capture_weapon("res://screenshots/weapon_idle.png")
	var weapon: Node3D = player.get("weapon")
	if weapon != null:
		weapon.visible = false
		await get_tree().create_timer(0.3).timeout
		_capture_weapon("res://screenshots/weapon_idle_no.png")
		weapon.visible = true
	player._try_attack("heavy")
	await get_tree().create_timer(0.75).timeout  # heavy active window: 0.60-0.85
	print("WEAPON_SCREEN heavy ", _project_weapon_bbox(player))
	_capture_weapon("res://screenshots/weapon_heavy.png")
	if weapon != null:
		weapon.visible = false
		await get_tree().create_timer(0.3).timeout
		_capture_weapon("res://screenshots/weapon_heavy_no.png")
		weapon.visible = true
	await get_tree().create_timer(1.2).timeout
	get_tree().quit()

func _project_weapon_bbox(player: Node) -> String:
	var weapon: Node3D = player.get("weapon")
	var mi := _find_mesh(weapon)
	var cam := get_viewport().get_camera_3d()
	if mi == null or mi.mesh == null or cam == null:
		return "no mesh/cam"
	var src := mi.mesh.get_aabb()
	var pts: Array[Vector3] = []
	for x in [src.position.x, src.end.x]:
		for y in [src.position.y, src.end.y]:
			for z in [src.position.z, src.end.z]:
				pts.append(mi.global_transform * Vector3(x, y, z))
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for p in pts:
		var s := cam.unproject_position(p)
		mn = mn.min(s)
		mx = mx.max(s)
	return "rect=(" + str(mn.x) + "," + str(mn.y) + "," + str(mx.x - mn.x) + "," + str(mx.y - mn.y) + ") center=(" + str((mn + mx).x) + "," + str((mn + mx).y) + ")"

func _capture_weapon(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("SHOTS: no viewport image for " + path)
		return
	var ok: bool = img.save_png(path)
	print("SHOTS saved ", path, " ok=", ok, " size=", img.get_size())

func _enter_tree() -> void:
	if _built:
		return
	_built = true
	world = Node3D.new()
	world.name = "CampusWorld"
	add_child(world)
	_build_environment()
	_build_base()
	_build_entrance()
	_build_patio()
	_build_west_building()
	_build_east_building()
	_build_north_building()
	_build_academic_wing()
	_build_corridor()
	_build_veranda()
	_build_stairs()
	_build_props()
	_build_signs()
	_build_lights()
	_build_grids()


# ---------------------------------------------------------------- material helpers

func _mat(key: String, albedo: Color, roughness: float = 0.8, metallic: float = 0.0,
		emission: Color = Color(0, 0, 0, 0), emission_energy: float = 0.0,
		unshaded: bool = false) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


func _beige() -> Material:
	return _mat("beige", Color(0.58, 0.51, 0.41), 0.86)


func _beige_dark() -> Material:
	return _mat("beige_dark", Color(0.42, 0.36, 0.29), 0.88)


func _burgundy() -> Material:
	return _mat("burgundy", Color(0.26, 0.035, 0.055), 0.62)


func _burgundy_dark() -> Material:
	return _mat("burgundy_dark", Color(0.14, 0.018, 0.03), 0.7)


func _gray() -> Material:
	return _mat("gray", Color(0.21, 0.22, 0.235), 0.9)


func _gray_light() -> Material:
	return _mat("gray_light", Color(0.34, 0.35, 0.36), 0.85)


func _black_tile() -> Material:
	return _mat("black_tile", Color(0.035, 0.036, 0.04), 0.32, 0.15)


func _glass() -> Material:
	var m := _mat("glass", Color(0.58, 0.74, 0.84, 0.16), 0.08, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _iron() -> Material:
	return _mat("iron", Color(0.045, 0.048, 0.055), 0.42, 0.82)


func _iron_white() -> Material:
	return _mat("iron_white", Color(0.72, 0.73, 0.72), 0.38, 0.55)


func _steel() -> Material:
	return _mat("steel", Color(0.62, 0.65, 0.68), 0.24, 1.0)


func _wood() -> Material:
	return _mat("wood", Color(0.30, 0.17, 0.095), 0.72)


func _wood_dark() -> Material:
	return _mat("wood_dark", Color(0.18, 0.10, 0.055), 0.78)


func _emissive_warm() -> Material:
	return _mat("emissive_warm", Color(0.03, 0.02, 0.01), 0.4, 0.0,
		Color(1.0, 0.62, 0.32, 1), 7.0, true)


func _emissive_cool() -> Material:
	return _mat("emissive_cool", Color(0.01, 0.02, 0.04), 0.4, 0.0,
		Color(0.35, 0.65, 1.0, 1), 5.0, true)


func _emissive_red() -> Material:
	return _mat("emissive_red", Color(0.04, 0.005, 0.008), 0.4, 0.0,
		Color(1.0, 0.06, 0.03, 1), 4.0, true)


# ---------------------------------------------------------------- node helpers

func _box(ns: String, size: Vector3, pos: Vector3, rot: Vector3, mat: Material,
		parent: Node, collide: bool = true) -> Node3D:
	var h := Node3D.new()
	h.name = ns
	h.position = pos
	h.rotation = rot
	parent.add_child(h)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	h.add_child(mi)
	if collide:
		_add_box_body(h, ns + "_Body", size)
	return h


func _cyl(ns: String, radius: float, height: float, pos: Vector3, rot: Vector3,
		mat: Material, parent: Node, collide: bool = true, segments: int = 16) -> Node3D:
	var h := Node3D.new()
	h.name = ns
	h.position = pos
	h.rotation = rot
	parent.add_child(h)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.rings = 6
	mesh.radial_segments = segments
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0, height * 0.5, 0)
	h.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.name = ns + "_Body"
		body.collision_layer = LAYER_WORLD
		body.collision_mask = 0
		h.add_child(body)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		cs.position = Vector3(0, height * 0.5, 0)
		body.add_child(cs)
		_bodies += 1
	return h


func _add_box_body(h: Node3D, ns: String, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = ns
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	h.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	_bodies += 1


func _collision_box(ns: String, size: Vector3, pos: Vector3, rot: Vector3) -> void:
	var h := Node3D.new()
	h.name = ns
	h.position = pos
	h.rotation = rot
	world.add_child(h)
	var body := StaticBody3D.new()
	body.name = ns + "_Body"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	h.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	_bodies += 1


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n as MeshInstance3D
	for c in n.get_children():
		var m := _find_mesh(c)
		if m != null:
			return m
	return null


func _mesh_tris(mesh: Mesh) -> int:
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


func _scene_tris(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		total += _mesh_tris((n as MeshInstance3D).mesh)
	for c in n.get_children():
		total += _scene_tris(c)
	return total


func _node_aabb(n: Node) -> AABB:
	var mi := _find_mesh(n)
	if mi == null or mi.mesh == null:
		return AABB()
	return mi.mesh.get_aabb()


func _add_glb(path: PackedScene, ns: String, pos: Vector3, rot_y: float, scale: float,
		parent: Node, coll_mode: String = "box") -> Node3D:
	if path == null:
		push_error("CAMPUS: null GLB")
		return null
	var root: Node3D = path.instantiate()
	root.name = ns
	# The visual must use the same scale as its collision. Measure the combined
	# mesh AABB first, then scale the root and lift it so the model bottom sits
	# on pos.y. Collision shapes are children of the holder at the model base,
	# so a planter/trunk can never float above the floor.
	var local_aabb := _combined_aabb(root)
	if local_aabb.size == Vector3.ZERO:
		local_aabb = AABB(Vector3.ZERO, Vector3.ONE)
	root.scale = Vector3.ONE * scale
	root.position.y = -local_aabb.position.y * scale
	var size := local_aabb.size * scale
	var center := Vector3(local_aabb.position.x * scale, size.y * 0.5, local_aabb.position.z * scale)
	var h := Node3D.new()
	h.name = ns
	h.position = pos
	h.rotation.y = rot_y
	parent.add_child(h)
	h.add_child(root)
	_tris += _scene_tris(root)
	if coll_mode == "box":
		_add_box_body(h, ns + "_Body", size)
		var body := h.get_node_or_null(ns + "_Body") as StaticBody3D
		if body != null:
			for c in body.get_children():
				if c is CollisionShape3D:
					(c as CollisionShape3D).position = center
	elif coll_mode == "palm":
		# Planter base + trunk; the fronds stay visual so players can walk under.
		# The planter is the lower 55% of the model, with its bottom on the
		# ground (holder local y=0), not on a floating slab.
		var w := minf(size.x, size.z) * 0.95
		var hgt := size.y * 0.55
		_add_box_body(h, ns + "_Planter", Vector3(w, hgt, w))
		var planter := h.get_node_or_null(ns + "_Planter") as StaticBody3D
		if planter != null:
			for c in planter.get_children():
				if c is CollisionShape3D:
					(c as CollisionShape3D).position = Vector3(center.x, hgt * 0.5, center.z)
		var trunk_h := size.y * 0.72
		_cyl(ns + "_Trunk", 0.06 * scale, trunk_h, Vector3(center.x, 0.0, center.z),
			Vector3.ZERO, _mat("trunk", Color(0.08, 0.06, 0.04), 0.9), h, true, 8)
	return h

# Combined local AABB of every mesh under n (n's own transform included).
func _combined_aabb(n: Node) -> AABB:
	return _collect_aabb(n, Transform3D.IDENTITY)

func _collect_aabb(n: Node, parent_xf: Transform3D) -> AABB:
	var xf: Transform3D = parent_xf * n.transform
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var src := mi.mesh.get_aabb()
		var corners := PackedVector3Array([
			src.position, Vector3(src.end.x, src.position.y, src.position.z),
			Vector3(src.position.x, src.end.y, src.position.z), Vector3(src.end.x, src.end.y, src.position.z),
			Vector3(src.position.x, src.position.y, src.end.z), Vector3(src.end.x, src.position.y, src.end.z),
			Vector3(src.position.x, src.end.y, src.end.z), Vector3(src.end.x, src.end.y, src.end.z),
		])
		var a := AABB(xf * corners[0], Vector3.ZERO)
		for i in range(1, corners.size()):
			a = a.expand(xf * corners[i])
		out = a
		first = false
	for c in n.get_children():
		var sub := _collect_aabb(c, xf)
		if first:
			out = sub
			first = false
		else:
			out = out.merge(sub)
	return out

func _label(ns: String, text: String, pos: Vector3, rot_y: float, font_size: int,
		color: Color, parent: Node, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.name = ns
	l.text = text
	l.font_size = font_size
	l.modulate = color
	l.position = pos
	l.rotation.y = rot_y
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.outline_size = 2
	l.outline_modulate = Color(0, 0, 0, 0.65)
	parent.add_child(l)
	return l


func _sign(ns: String, text: String, plate_pos: Vector3, plate_size: Vector3,
		label_offset: Vector3, rot_y: float, parent: Node, plate_mat: Material,
		label_color: Color, label_size: int = 64) -> Node3D:
	var h := Node3D.new()
	h.name = ns
	h.position = plate_pos
	h.rotation.y = rot_y
	parent.add_child(h)
	_box(ns + "_Plate", plate_size, Vector3.ZERO, Vector3.ZERO, plate_mat, h, true)
	_label(ns + "_Label", text, label_offset, 0.0, label_size, label_color, h, false)
	return h


func _light(ns: String, pos: Vector3, color: Color, energy: float, range: float,
		shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = ns
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range
	l.shadow_enabled = shadows
	l.shadow_blur = 0.7
	world.add_child(l)
	_omni += 1
	return l


func _lamp_post(ns: String, pos: Vector3, color: Color, energy: float, range: float) -> void:
	_cyl(ns + "_Pole", 0.085, 4.3, pos, Vector3.ZERO, _iron(), world, true, 12)
	_box(ns + "_Arm", Vector3(0.1, 0.1, 1.1), pos + Vector3(0, 4.3, 0.55), Vector3.ZERO, _iron(), world, true)
	_box(ns + "_Lantern", Vector3(0.55, 0.55, 0.55), pos + Vector3(0, 3.95, 1.1), Vector3.ZERO, _steel(), world, true)
	_box(ns + "_Lens", Vector3(0.44, 0.44, 0.44), pos + Vector3(0, 3.95, 1.34), Vector3.ZERO, _emissive_warm(), world, false)
	_light(ns + "_Light", pos + Vector3(0, 3.95, 1.42), color, energy, range, false)


# ---------------------------------------------------------------- environment / base

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.018, 0.03, 1)
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.16, 0.24, 1)
	env.fog_density = 0.021
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.075, 0.105, 0.165, 1)
	env.ambient_light_energy = 0.62
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_hdr_threshold = 1.0
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-35, -30, 0)
	moon.light_color = Color(0.48, 0.60, 0.82, 1)
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.shadow_blur = 0.4
	world.add_child(moon)


func _build_base() -> void:
	# Large ground plane; all campus surfaces sit just above y=0. The ground top
	# is -0.02 so deck/patio/walkway (top 0.00) have a 20 mm separation and the
	# decorative borders/tiles (top 0.02) never share a plane with the floor.
	_box("Ground", Vector3(140, 0.4, 140), Vector3(0, -0.22, -25), Vector3.ZERO, _gray(), world, true)
	# Entrance deck.
	_box("Deck", Vector3(28, 0.06, 20), Vector3(0, -0.03, 2), Vector3.ZERO, _gray_light(), world, true)
	_box("DeckBorderN", Vector3(28, 0.03, 0.4), Vector3(0, 0.005, -8.2), Vector3.ZERO, _black_tile(), world, true)
	_box("DeckBorderS", Vector3(28, 0.03, 0.4), Vector3(0, 0.005, 12.2), Vector3.ZERO, _black_tile(), world, true)
	_box("DeckBorderW", Vector3(0.4, 0.03, 20), Vector3(-14.2, 0.005, 2), Vector3.ZERO, _black_tile(), world, true)
	_box("DeckBorderE", Vector3(0.4, 0.03, 20), Vector3(14.2, 0.005, 2), Vector3.ZERO, _black_tile(), world, true)
	# Entry walkway between gate and patio: ends exactly at the patio edge (z=-12)
	# so it cannot overlap the patio surface.
	_box("Walkway", Vector3(8, 0.06, 4), Vector3(0, -0.03, -10), Vector3.ZERO, _gray(), world, true)
	_box("WalkwayBorderN", Vector3(8, 0.03, 0.3), Vector3(0, 0.005, -12.2), Vector3.ZERO, _black_tile(), world, true)
	_box("WalkwayBorderS", Vector3(8, 0.03, 0.3), Vector3(0, 0.005, -7.8), Vector3.ZERO, _black_tile(), world, true)
	# Central patio.
	_box("Patio", Vector3(28, 0.06, 24), Vector3(0, -0.03, -24), Vector3.ZERO, _gray_light(), world, true)
	_box("PatioBorderN", Vector3(28, 0.03, 0.4), Vector3(0, 0.005, -36.2), Vector3.ZERO, _black_tile(), world, true)
	_box("PatioBorderS", Vector3(28, 0.03, 0.4), Vector3(0, 0.005, -11.8), Vector3.ZERO, _black_tile(), world, true)
	_box("PatioBorderW", Vector3(0.4, 0.03, 24), Vector3(-14.2, 0.005, -24), Vector3.ZERO, _black_tile(), world, true)
	_box("PatioBorderE", Vector3(0.4, 0.03, 24), Vector3(14.2, 0.005, -24), Vector3.ZERO, _black_tile(), world, true)
	# Black tile grid on the patio: parallel strips only. The old cross strip was
	# removed because it overlapped every X strip at the same Y (z-fighting).
	for i in range(-5, 6):
		_box("PatioTileX%02d" % i, Vector3(0.22, 0.02, 20), Vector3(i * 2.4, 0.01, -24), Vector3.ZERO, _black_tile(), world, false)


func _build_entrance() -> void:
	# White wrought-iron gate, leaves open against the piers.
	for side in [-1, 1]:
		var pivot := Vector3(side * 2.5, 0, -8)
		var h := Node3D.new()
		h.name = "GateLeaf_%s" % ("L" if side < 0 else "R")
		h.position = pivot
		h.rotation.y = side * 1.25
		world.add_child(h)
		_box(h.name + "_Stile", Vector3(0.12, 2.8, 0.12), Vector3(1.25, 1.4, 0), Vector3.ZERO, _iron_white(), h, true)
		_box(h.name + "_RailT", Vector3(2.5, 0.1, 0.1), Vector3(1.25, 2.65, 0), Vector3.ZERO, _iron_white(), h, true)
		_box(h.name + "_RailB", Vector3(2.5, 0.1, 0.1), Vector3(1.25, 0.15, 0), Vector3.ZERO, _iron_white(), h, true)
		for i in range(9):
			var x := 0.25 + i * 0.28
			_box(h.name + "_Bar%02d" % i, Vector3(0.05, 2.6, 0.05), Vector3(x, 1.4, 0), Vector3.ZERO, _iron_white(), h, true)
	# Gate piers and header.
	_box("PierW", Vector3(1.4, 3.0, 1.4), Vector3(-3.4, 1.5, -8), Vector3.ZERO, _gray_light(), world, true)
	_box("PierE", Vector3(1.4, 3.0, 1.4), Vector3(3.4, 1.5, -8), Vector3.ZERO, _gray_light(), world, true)
	_box("GateHeader", Vector3(8.6, 0.28, 0.4), Vector3(0, 2.95, -8), Vector3.ZERO, _iron_white(), world, true)
	_box("GateLamp", Vector3(0.5, 0.5, 0.4), Vector3(0, 2.55, -7.6), Vector3.ZERO, _steel(), world, true)
	_box("GateLampLens", Vector3(0.38, 0.38, 0.2), Vector3(0, 2.55, -7.35), Vector3.ZERO, _emissive_warm(), world, false)
	_light("GateLight", Vector3(0, 2.5, -7.2), Color(1.0, 0.72, 0.45), 7.0, 15.0, false)
	# Guard booth (reused GLB).
	_add_glb(PROP_GUARITA, "Guarita", Vector3(-9, 0, -3), 0.0, 2.6, world, "box")
	_light("GuardLight", Vector3(-9, 2.4, -3), Color(1.0, 0.7, 0.42), 4.0, 10.0, false)
	_sign("SignGuarita", "GUARITA", Vector3(-9, 3.35, -2.2), Vector3(1.8, 0.55, 0.2),
		Vector3(0, 0, 0.12), 0.0, world, _burgundy(), Color(0.92, 0.86, 0.76, 1), 48)
	# Deck tables and chairs.
	_table(Vector3(-7, 0, 6))
	_table(Vector3(7, 0, 6))
	_table(Vector3(-7, 0, 10))
	_table(Vector3(7, 0, 10))
	# White guard rail around the deck edges.
	_rail("DeckRailW", Vector3(-14, 1.1, 2), Vector3(0.12, 1.1, 20), Vector3.ZERO)
	_rail("DeckRailE", Vector3(14, 1.1, 2), Vector3(0.12, 1.1, 20), Vector3.ZERO)
	_rail("DeckRailS", Vector3(0, 1.1, 12), Vector3(28, 1.1, 0.12), Vector3.ZERO)


func _table(pos: Vector3) -> void:
	_cyl("TableBase", 0.55, 0.08, pos + Vector3(0, 0.72, 0), Vector3.ZERO, _wood(), world, true, 20)
	_cyl("TableTop", 0.75, 0.1, pos + Vector3(0, 0.78, 0), Vector3.ZERO, _wood_dark(), world, true, 24)
	_cyl("TableLeg", 0.08, 0.7, pos + Vector3(0, 0.35, 0), Vector3.ZERO, _iron(), world, true, 10)
	for side in [-1, 1]:
		for zz in [-0.45, 0.45]:
			var c := pos + Vector3(side * 0.95, 0, zz)
			_box("ChairSeat", Vector3(0.45, 0.08, 0.45), c + Vector3(0, 0.45, 0), Vector3.ZERO, _wood_dark(), world, true)
			_box("ChairBack", Vector3(0.08, 0.5, 0.45), c + Vector3(0, 0.72, -0.28), Vector3.ZERO, _wood_dark(), world, true)
			_box("ChairLeg1", Vector3(0.06, 0.45, 0.06), c + Vector3(-0.18, 0.22, -0.18), Vector3.ZERO, _iron(), world, true)
			_box("ChairLeg2", Vector3(0.06, 0.45, 0.06), c + Vector3(0.18, 0.22, -0.18), Vector3.ZERO, _iron(), world, true)
			_box("ChairLeg3", Vector3(0.06, 0.45, 0.06), c + Vector3(-0.18, 0.22, 0.18), Vector3.ZERO, _iron(), world, true)
			_box("ChairLeg4", Vector3(0.06, 0.45, 0.06), c + Vector3(0.18, 0.22, 0.18), Vector3.ZERO, _iron(), world, true)


func _rail(ns: String, pos: Vector3, size: Vector3, rot: Vector3) -> void:
	_box(ns + "_Panel", size, pos, rot, _iron_white(), world, true)
	var steps := maxi(1, int(size.x / 1.6) if absf(size.x) > absf(size.z) else int(size.z / 1.6))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := pos + Vector3(
			lerpf(-size.x * 0.5, size.x * 0.5, t) if absf(size.x) > absf(size.z) else 0,
			0,
			lerpf(-size.z * 0.5, size.z * 0.5, t) if absf(size.z) > absf(size.x) else 0)
		_box(ns + "_Post%02d" % i, Vector3(0.09, 1.1, 0.09), p, Vector3.ZERO, _iron_white(), world, true)


func _build_patio() -> void:
	# Four hero palms in large concrete planters.
	_add_glb(PROP_PALMEIRA, "Palmeira_W", Vector3(-11, 0, -16), 0.3, 3.2, world, "palm")
	_add_glb(PROP_PALMEIRA, "Palmeira_E", Vector3(11, 0, -16), -0.3, 3.2, world, "palm")
	_add_glb(PROP_PALMEIRA, "Palmeira_WN", Vector3(-11, 0, -34), 1.1, 3.2, world, "palm")
	_add_glb(PROP_PALMEIRA, "Palmeira_EN", Vector3(11, 0, -34), -1.1, 3.2, world, "palm")
	# Iron benches from the reused asset.
	_add_glb(PROP_BANCO, "Banco_P_W", Vector3(-8, 0, -19), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_P_E", Vector3(8, 0, -19), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_P_W2", Vector3(-8, 0, -31), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_P_E2", Vector3(8, 0, -31), 0.0, 1.0, world, "box")
	# A couple of wooden benches built from primitives.
	_wood_bench(Vector3(-5, 0, -27), 0.0)
	_wood_bench(Vector3(5, 0, -27), 0.0)
	_wood_bench(Vector3(-5, 0, -20), PI)
	_wood_bench(Vector3(5, 0, -20), PI)


func _wood_bench(pos: Vector3, rot_y: float) -> void:
	var h := Node3D.new()
	h.name = "WoodBench"
	h.position = pos
	h.rotation.y = rot_y
	world.add_child(h)
	_box(h.name + "_Seat", Vector3(2.2, 0.12, 0.5), Vector3(0, 0.45, 0), Vector3.ZERO, _wood(), h, true)
	_box(h.name + "_Back", Vector3(2.2, 0.6, 0.1), Vector3(0, 0.85, -0.28), Vector3.ZERO, _wood_dark(), h, true)
	for x in [-0.9, 0.9]:
		for z in [-0.18, 0.18]:
			_box(h.name + "_Leg", Vector3(0.09, 0.45, 0.09), Vector3(x, 0.22, z), Vector3.ZERO, _iron(), h, true)


func _build_west_building() -> void:
	# West block: x -24..-17, z -10..-56. Corridor x -20..-17, z -32..-44.
	# Ground floor: west wing + south lobby + north room, corridor void.
	_box("W_GroundWing", Vector3(4, 3.2, 46), Vector3(-22, 1.6, -33), Vector3.ZERO, _beige(), world, true)
	_box("W_GroundLobby", Vector3(3, 3.2, 22), Vector3(-18.5, 1.6, -21), Vector3.ZERO, _beige(), world, true)
	_box("W_GroundNorth", Vector3(3, 3.0, 8), Vector3(-18.5, 1.5, -52), Vector3.ZERO, _beige(), world, true)
	# Corridor floor / walls / ceiling.
	_box("W_CorridorFloor", Vector3(3, 0.1, 12), Vector3(-18.5, -0.03, -38), Vector3.ZERO, _black_tile(), world, true)
	_box("W_CorridorWestWall", Vector3(0.16, 3.2, 12), Vector3(-20, 1.6, -38), Vector3.ZERO, _beige_dark(), world, true)
	_box("W_CorridorEastSouth", Vector3(0.16, 3.2, 1), Vector3(-17, 1.6, -32.5), Vector3.ZERO, _beige_dark(), world, true)
	_box("W_CorridorEastNorth", Vector3(0.16, 3.2, 9), Vector3(-17, 1.6, -39.5), Vector3.ZERO, _beige_dark(), world, true)
	_box("W_CorridorCeiling", Vector3(3, 0.15, 12), Vector3(-18.5, 3.12, -38), Vector3.ZERO, _beige_dark(), world, true)
	# Burgundy floor stripe and wall band.
	_box("W_CorridorStripe", Vector3(3.02, 0.04, 12), Vector3(-18.5, 0.16, -38), Vector3.ZERO, _burgundy(), world, false)
	_box("W_CorridorBand", Vector3(3.04, 0.22, 12), Vector3(-18.5, 2.9, -38), Vector3.ZERO, _burgundy(), world, false)
	# Veranda roof over the west face.
	_box("W_VerandaRoof", Vector3(11, 0.18, 27), Vector3(-18.5, 3.0, -26.5), Vector3.ZERO, _beige_dark(), world, true)
	# Upper floors (3 floors) with burgundy bands.
	# Upper floor with a stairwell void over the flight (x -20..-17, z -48..-44):
	# the single solid box left only 1.8 m of headroom under the slab.
	_box("W_Upper1_N", Vector3(7, 3.2, 8), Vector3(-20.5, 4.8, -52), Vector3.ZERO, _beige(), world, true)
	_box("W_Upper1_S", Vector3(7, 3.2, 34), Vector3(-20.5, 4.8, -27), Vector3.ZERO, _beige(), world, true)
	_box("W_Upper1_W", Vector3(4, 3.2, 4), Vector3(-22.0, 4.8, -46), Vector3.ZERO, _beige(), world, true)
	_box("W_Upper2", Vector3(7, 3.2, 46), Vector3(-20.5, 8.0, -33), Vector3.ZERO, _beige(), world, true)
	_box("W_Upper1Band", Vector3(7.1, 0.22, 46), Vector3(-20.5, 6.35, -33), Vector3.ZERO, _burgundy(), world, false)
	_box("W_Upper2Band", Vector3(7.1, 0.22, 46), Vector3(-20.5, 9.55, -33), Vector3.ZERO, _burgundy(), world, false)
	# Upper stairwell void is kept open; the hall slab is added in the academic wing.
	_box("W_UpperLanding", Vector3(3, 0.2, 8), Vector3(-18.5, UPPER_Y - 0.1, -52), Vector3.ZERO, _gray_light(), world, false)


func _build_east_building() -> void:
	# East block: x 17..24, z -10..-56. Veranda x 13..17, z -13..-40.
	_box("E_GroundWing", Vector3(7, 3.2, 46), Vector3(20.5, 1.6, -33), Vector3.ZERO, _beige(), world, true)
	_box("E_GroundLobby", Vector3(3, 3.2, 22), Vector3(18.5, 1.6, -21), Vector3.ZERO, _beige(), world, true)
	_box("E_GroundNorth", Vector3(3, 3.0, 8), Vector3(18.5, 1.5, -52), Vector3.ZERO, _beige(), world, true)
	# Interior corridor x 19..22, z -32..-44.
	_box("E_CorridorFloor", Vector3(3, 0.1, 12), Vector3(20.5, -0.03, -38), Vector3.ZERO, _black_tile(), world, true)
	_box("E_CorridorWestWall", Vector3(0.16, 3.2, 12), Vector3(19, 1.6, -38), Vector3.ZERO, _beige_dark(), world, true)
	_box("E_CorridorEastWall", Vector3(0.16, 3.2, 12), Vector3(22, 1.6, -38), Vector3.ZERO, _beige_dark(), world, true)
	_box("E_CorridorCeiling", Vector3(3, 0.15, 12), Vector3(20.5, 3.12, -38), Vector3.ZERO, _beige_dark(), world, true)
	_box("E_CorridorStripe", Vector3(3.02, 0.04, 12), Vector3(20.5, 0.16, -38), Vector3.ZERO, _burgundy(), world, false)
	# Veranda roof and upper floors.
	_box("E_VerandaRoof", Vector3(11, 0.18, 27), Vector3(18.5, 3.0, -26.5), Vector3.ZERO, _beige_dark(), world, true)
	_box("E_Upper1", Vector3(7, 3.2, 46), Vector3(20.5, 4.8, -33), Vector3.ZERO, _beige(), world, true)
	_box("E_Upper2", Vector3(7, 3.2, 46), Vector3(20.5, 8.0, -33), Vector3.ZERO, _beige(), world, true)
	_box("E_Upper1Band", Vector3(7.1, 0.22, 46), Vector3(20.5, 6.35, -33), Vector3.ZERO, _burgundy(), world, false)
	_box("E_Upper2Band", Vector3(7.1, 0.22, 46), Vector3(20.5, 9.55, -33), Vector3.ZERO, _burgundy(), world, false)
	# BLOCO 03 sign on the south face.
	_sign("SignBloco03", "BLOCO 03", Vector3(20, 2.4, -9.85), Vector3(3.4, 1.0, 0.2),
		Vector3(0, 0, 0.12), 0.0, world, _burgundy(), Color(0.95, 0.88, 0.78, 1), 88)
	# Iron benches along the east corridor.
	_add_glb(PROP_BANCO, "Banco_E_1", Vector3(20.5, 0, -34), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_E_2", Vector3(20.5, 0, -38), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_E_3", Vector3(20.5, 0, -42), 0.0, 1.0, world, "box")


func _build_north_building() -> void:
	# North block: x -24..24, z -68..-56.
	_box("N_Building", Vector3(48, 9.6, 12), Vector3(0, 4.8, -62), Vector3.ZERO, _beige(), world, true)
	_box("N_Band1", Vector3(48.2, 0.24, 12.2), Vector3(0, 3.25, -62), Vector3.ZERO, _burgundy(), world, false)
	_box("N_Band2", Vector3(48.2, 0.24, 12.2), Vector3(0, 6.45, -62), Vector3.ZERO, _burgundy(), world, false)
	_box("N_Band3", Vector3(48.2, 0.24, 12.2), Vector3(0, 9.65, -62), Vector3.ZERO, _burgundy(), world, false)
	# Recessed windows on the south face.
	for x in range(-18, 23, 6):
		_box("N_Win%02d" % x, Vector3(3.2, 1.6, 0.15), Vector3(x, 2.2, -55.9), Vector3.ZERO, _glass(), world, false)
	_sign("SignBloco01", "BLOCO 01", Vector3(0, 2.6, -55.8), Vector3(4.0, 1.1, 0.2),
		Vector3(0, 0, 0.12), 0.0, world, _burgundy(), Color(0.95, 0.88, 0.78, 1), 88)


func _build_academic_wing() -> void:
	# Upper floor wing x -17..16, z -48..-56. Hall / corridor / lab.
	_box("A_Floor", Vector3(33, 0.2, 8), Vector3(-0.5, UPPER_Y - 0.1, -52), Vector3.ZERO, _gray_light(), world, true)
	_box("A_HallFloor", Vector3(15, 0.1, 8), Vector3(-9.5, UPPER_Y - 0.05, -52), Vector3.ZERO, _black_tile(), world, true)
	_box("A_CorridorFloor", Vector3(6, 0.1, 8), Vector3(1, UPPER_Y - 0.05, -52), Vector3.ZERO, _black_tile(), world, true)
	_box("A_LabFloor", Vector3(12, 0.1, 8), Vector3(10, UPPER_Y - 0.05, -52), Vector3.ZERO, _black_tile(), world, true)
	# Hall / corridor / lab walls. Openings: west hall -> stair landing (z -50..-54),
	# hall -> upper corridor (z -52..-54); the lab door stays closed at x=4.
	_box("A_HallWallW_N", Vector3(0.16, 3.2, 2), Vector3(-17, UPPER_Y + 1.6, -49), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_HallWallW_S", Vector3(0.16, 3.2, 2), Vector3(-17, UPPER_Y + 1.6, -55), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_HallWallE_N", Vector3(0.16, 3.2, 4), Vector3(-2, UPPER_Y + 1.6, -50), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_HallWallE_S", Vector3(0.16, 3.2, 2), Vector3(-2, UPPER_Y + 1.6, -55), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_CorridorWallE", Vector3(0.16, 3.2, 8), Vector3(4, UPPER_Y + 1.6, -52), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_LabWallE", Vector3(0.16, 3.2, 8), Vector3(16, UPPER_Y + 1.6, -52), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_NorthWall", Vector3(33, 3.2, 0.16), Vector3(-0.5, UPPER_Y + 1.6, -56), Vector3.ZERO, _beige_dark(), world, true)
	_box("A_SouthWall", Vector3(33, 3.2, 0.16), Vector3(-0.5, UPPER_Y + 1.6, -48), Vector3.ZERO, _beige_dark(), world, true)
	# Lab door (closed) on the west wall x=4, z -52..-54.
	_box("A_LabDoor", Vector3(0.14, 2.5, 2.0), Vector3(4.07, UPPER_Y + 1.25, -53), Vector3.ZERO, _wood_dark(), world, true)
	_box("A_LabDoorFrame", Vector3(0.3, 2.7, 2.4), Vector3(3.95, UPPER_Y + 1.35, -53), Vector3.ZERO, _burgundy(), world, true)
	# Ceiling / roof.
	_box("A_Ceiling", Vector3(33, 0.2, 8), Vector3(-0.5, UPPER_Y + 3.1, -52), Vector3.ZERO, _beige_dark(), world, true)
	# Burgundy band at the corridor junction.
	_box("A_Band", Vector3(33.1, 0.24, 8.1), Vector3(-0.5, UPPER_Y + 2.95, -52), Vector3.ZERO, _burgundy(), world, false)
	# Lab benches/desks are built in _build_props with the reused MesaLab GLB.
	# Hall: elevator (reused GLB) + round table / black chairs.
	_add_glb(PROP_ELEVADOR, "Elevator", Vector3(-14, UPPER_Y, -52), 0.0, 2.6, world, "box")
	_box("ElevatorFrame", Vector3(1.2, 3.0, 1.8), Vector3(-14, UPPER_Y + 1.5, -52), Vector3.ZERO, _steel(), world, false)
	_round_table(Vector3(-7, UPPER_Y, -52))
	# Hall band sign.
	_sign("SignHall", "HALL", Vector3(-12, UPPER_Y + 3.35, -48.1), Vector3(2.0, 0.7, 0.2),
		Vector3(0, 0, 0.12), PI, world, _burgundy(), Color(0.95, 0.88, 0.78, 1), 64)


func _round_table(pos: Vector3) -> void:
	_cyl("RoundTableBase", 0.6, 0.08, pos + Vector3(0, 0.72, 0), Vector3.ZERO, _wood(), world, true, 20)
	_cyl("RoundTableTop", 0.85, 0.1, pos + Vector3(0, 0.78, 0), Vector3.ZERO, _wood_dark(), world, true, 24)
	_cyl("RoundTableLeg", 0.09, 0.7, pos + Vector3(0, 0.35, 0), Vector3.ZERO, _iron(), world, true, 10)
	for a in range(4):
		var ang := float(a) * PI * 0.5 + PI * 0.25
		var c := pos + Vector3(cos(ang) * 1.25, 0, sin(ang) * 1.25)
		_box("ChairSeat", Vector3(0.45, 0.08, 0.45), c + Vector3(0, 0.45, 0), Vector3.ZERO, _wood_dark(), world, true)
		_box("ChairBack", Vector3(0.08, 0.5, 0.45), c + Vector3(0, 0.72, -0.28), Vector3.ZERO, _wood_dark(), world, true)
		for s in [-1, 1]:
			for z in [-0.18, 0.18]:
				_box("ChairLeg", Vector3(0.06, 0.45, 0.06), c + Vector3(s * 0.18, 0.22, z), Vector3.ZERO, _iron(), world, true)


func _build_corridor() -> void:
	# Long corridor with iron and wooden benches; the route corridor is in the west block.
	for i in range(4):
		var z := -34.0 - i * 3.0
		_add_glb(PROP_BANCO, "Banco_W_%d" % i, Vector3(-19.2, 0, z), 0.0, 1.0, world, "box")
		_add_glb(PROP_BANCO, "Banco_E_%d" % i, Vector3(19.2, 0, z), 0.0, 1.0, world, "box")
	# Windows / strips on the corridor walls.
	for i in range(3):
		_box("W_CorridorWin%02d" % i, Vector3(0.1, 1.4, 2.4), Vector3(-20.05, 2.0, -34.5 - i * 3.0), Vector3.ZERO, _glass(), world, false)


func _build_veranda() -> void:
	# Covered veranda along the west face, open to the patio on the east.
	_box("W_VerandaDeck", Vector3(4, 0.06, 27), Vector3(-15, -0.03, -26.5), Vector3.ZERO, _gray_light(), world, true)
	_box("W_VerandaRailingS", Vector3(4, 1.1, 0.12), Vector3(-15, 0.55, -13.1), Vector3.ZERO, _iron_white(), world, true)
	_box("W_VerandaRailingN", Vector3(4, 1.1, 0.12), Vector3(-15, 0.55, -39.9), Vector3.ZERO, _iron_white(), world, true)
	# West railing split around the corridor doorway: gap z -35.5..-32.5.
	_box("W_VerandaRailingWS", Vector3(0.12, 1.1, 19.5), Vector3(-17.05, 0.55, -22.75), Vector3.ZERO, _iron_white(), world, true)
	_box("W_VerandaRailingWN", Vector3(0.12, 1.1, 4.5), Vector3(-17.05, 0.55, -37.75), Vector3.ZERO, _iron_white(), world, true)
	# Benches on the veranda.
	_add_glb(PROP_BANCO, "Banco_V_1", Vector3(-16, 0, -18), 0.0, 1.0, world, "box")
	_add_glb(PROP_BANCO, "Banco_V_2", Vector3(-16, 0, -36.5), 0.0, 1.0, world, "box")


func _build_stairs() -> void:
	# 16 steps, 0.2 rise, 0.25 run, from z=-44 to z=-48, x -20..-17.
	for i in range(16):
		var y := (i + 1) * 0.2
		var z := -44.0 - 0.25 * (i + 1) + 0.125
		_box("Step%02d" % i, Vector3(3.0, 0.2, 0.25), Vector3(-18.5, y - 0.1, z), Vector3.ZERO, _gray_light(), world, false)
		_box("StepNose%02d" % i, Vector3(3.02, 0.035, 0.06), Vector3(-18.5, y, z - 0.125), Vector3.ZERO, _burgundy(), world, false)
	# White handrails following the slope.
	var slope := atan2(3.2, 4.0)
	# Invisible ramp collider so the capsule can climb the flight smoothly.
	_collision_box("StairRamp", Vector3(3.2, 0.2, 5.12), Vector3(-18.5, 1.5, -46), Vector3(slope, 0, 0))
	for side in [-1.0, 1.0]:
		var x: float = -18.5 + side * 1.45
		var mid := Vector3(x, 1.65, -46.0)
		var h := Node3D.new()
		h.name = "StairRail_%s" % ("L" if side < 0 else "R")
		h.position = mid
		h.rotation.x = slope
		world.add_child(h)
		_box(h.name + "_Rail", Vector3(0.09, 0.09, 4.2), Vector3.ZERO, Vector3.ZERO, _iron_white(), h, true)
		_box(h.name + "_PostA", Vector3(0.12, 0.9, 0.12), Vector3(0, -0.45, -1.9), Vector3.ZERO, _iron_white(), h, true)
		_box(h.name + "_PostB", Vector3(0.12, 0.9, 0.12), Vector3(0, -0.45, 1.9), Vector3.ZERO, _iron_white(), h, true)


func _build_props() -> void:
	# Lab rows: reused MesaLab tables + monitors.
	for row in range(3):
		for col in range(4):
			var x := 6.5 + col * 2.3
			var z := -50.0 - row * 1.8
			_add_glb(PROP_MESA, "LabTable_%d_%d" % [row, col], Vector3(x, UPPER_Y, z), 0.0, 1.25, world, "box")
			# Monitor on the table.
			_box("LabMonitor_%d_%d" % [row, col], Vector3(0.55, 0.35, 0.08),
				Vector3(x, UPPER_Y + 1.25, z + 0.35), Vector3.ZERO, _steel(), world, true)
			_box("LabScreen_%d_%d" % [row, col], Vector3(0.48, 0.28, 0.02),
				Vector3(x, UPPER_Y + 1.25, z + 0.39), Vector3.ZERO, _emissive_cool(), world, false)
	# A few extra lab chairs.
	for i in range(8):
		var x := 6.0 + (i % 4) * 2.3
		var z := -48.8 - int(i / 4) * 1.8
		_box("LabChair_%d" % i, Vector3(0.45, 0.08, 0.45), Vector3(x, UPPER_Y + 0.45, z), Vector3.ZERO, _wood_dark(), world, true)
	# Hall round table chairs already in _build_academic_wing.
	# Guard post light/lens and a couple of wall sconces.
	_box("Sconce1", Vector3(0.25, 0.25, 0.12), Vector3(-13.5, 2.6, -20), Vector3.ZERO, _steel(), world, true)
	_box("Sconce1Lens", Vector3(0.18, 0.18, 0.05), Vector3(-13.4, 2.6, -19.9), Vector3.ZERO, _emissive_warm(), world, false)


func _build_signs() -> void:
	# Patio entrance sign, facing the gate (south).
	_sign("SignPatio", "PATIO CENTRAL", Vector3(5.0, 0.8, -13.2), Vector3(4.0, 1.2, 0.2),
		Vector3(0, 0, 0.12), 0.0, world, _burgundy(), Color(0.96, 0.9, 0.8, 1), 72)
	# Corridor signs on the west wall, facing the corridor (+X).
	_sign("SignCorredor", "CORREDOR", Vector3(-19.9, 2.8, -36), Vector3(2.6, 0.9, 0.2),
		Vector3(0, 0, 0.12), PI * 0.5, world, _burgundy(), Color(0.95, 0.88, 0.78, 1), 64)
	_sign("SignEscada", "ESCADARIA", Vector3(-19.9, 2.8, -42), Vector3(3.0, 1.0, 0.2),
		Vector3(0, 0, 0.12), PI * 0.5, world, _burgundy(), Color(0.95, 0.88, 0.78, 1), 64)
	# Upper lab sign, facing the corridor (-X).
	_sign("SignLab", "LABORATORIO DE INFORMATICA", Vector3(3.9, UPPER_Y + 2.9, -53),
		Vector3(4.4, 1.2, 0.2), Vector3(0, 0, 0.12), -PI * 0.5, world, _burgundy(), Color(0.96, 0.9, 0.8, 1), 56)
	_sign("SignLabFechado", "FECHADO", Vector3(3.9, UPPER_Y + 2.75, -53),
		Vector3(2.4, 0.8, 0.2), Vector3(0, 0, 0.12), -PI * 0.5, world, _burgundy_dark(), Color(1.0, 0.55, 0.4, 1), 54)


func _build_lights() -> void:
	# Few dynamic lights: warm practicals + one cool fill. Shadows off on omni.
	_light("PatioWarm", Vector3(0, 4.0, -20), Color(1.0, 0.68, 0.38), 9.0, 20.0, false)
	_light("PatioCool", Vector3(0, 6.0, -28), Color(0.42, 0.62, 1.0), 3.0, 22.0, false)
	_light("CorridorLight", Vector3(-18.5, 3.4, -36), Color(1.0, 0.76, 0.5), 6.0, 14.0, false)
	_light("HallLight", Vector3(-9, UPPER_Y + 3.6, -52), Color(1.0, 0.78, 0.52), 7.0, 16.0, false)
	_light("LabLight", Vector3(10, UPPER_Y + 3.6, -52), Color(0.55, 0.75, 1.0), 4.0, 14.0, false)
	# Decorative warm sconces / lamp heads (no extra omni).
	for p in [Vector3(-13.5, 3.0, -16), Vector3(-13.5, 3.0, -34), Vector3(13.5, 3.0, -16), Vector3(13.5, 3.0, -34)]:
		_box("Sconce", Vector3(0.3, 0.3, 0.12), p, Vector3.ZERO, _steel(), world, true)
		_box("SconceLens", Vector3(0.22, 0.22, 0.05), p + Vector3(0, 0, 0.08), Vector3.ZERO, _emissive_warm(), world, false)
	# Two lamp posts at the patio edges and one at the corridor mouth.
	_lamp_post("LampPatioW", Vector3(-12.5, 0, -22), Color(1.0, 0.72, 0.45), 8.0, 18.0)
	_lamp_post("LampPatioE", Vector3(12.5, 0, -22), Color(1.0, 0.72, 0.45), 8.0, 18.0)
	_lamp_post("LampCorridor", Vector3(-16.5, 0, -31), Color(1.0, 0.76, 0.5), 6.0, 14.0)


func _build_grids() -> void:
	# Walkable areas are explicit (route corridors, patio, veranda, deck) so the
	# grid validates the designed layout without baking a navmesh.
	_fill_rect(grid_ground, -14, 14, -8, 12)       # entrance deck
	_fill_rect(grid_ground, -4, 4, -14, -8)        # entry walkway
	_fill_rect(grid_ground, -14, 14, -36, -12)     # central patio
	_fill_rect(grid_ground, -17, -13, -13, -40)    # west veranda
	_fill_rect(grid_ground, -20, -17, -32, -44)    # route corridor
	# Obstacles on the ground route.
	_obstacle(grid_ground, -10.5, -7.5, -4.5, -1.5)  # guard booth
	_obstacle(grid_ground, 2.5, 4.3, -8.9, -7.1)     # gate pier E
	_obstacle(grid_ground, -4.3, -2.5, -8.9, -7.1)   # gate pier W
	_obstacle(grid_ground, -8.0, -6.0, 5.0, 7.0)     # deck table W
	_obstacle(grid_ground, 6.0, 8.0, 5.0, 7.0)       # deck table E
	_obstacle(grid_ground, -8.0, -6.0, 9.0, 11.0)    # deck table W2
	_obstacle(grid_ground, 6.0, 8.0, 9.0, 11.0)      # deck table E2
	# Palm planters are 3.04 m boxes; the grid keeps player radius + margin.
	_obstacle(grid_ground, -12.82, -9.18, -17.82, -14.18)  # palm W
	_obstacle(grid_ground, 9.18, 12.82, -17.82, -14.18)    # palm E
	_obstacle(grid_ground, -12.82, -9.18, -35.82, -32.18)  # palm WN
	_obstacle(grid_ground, 9.18, 12.82, -35.82, -32.18)    # palm EN
	_obstacle(grid_ground, -8.8, -7.2, -19.5, -18.5)  # iron bench W
	_obstacle(grid_ground, 7.2, 8.8, -19.5, -18.5)    # iron bench E
	_obstacle(grid_ground, -8.8, -7.2, -31.5, -30.5)  # iron bench W2
	_obstacle(grid_ground, 7.2, 8.8, -31.5, -30.5)    # iron bench E2
	_obstacle(grid_ground, -6.3, -3.7, -27.6, -26.4)  # wood bench
	_obstacle(grid_ground, 3.7, 6.3, -27.6, -26.4)    # wood bench
	_obstacle(grid_ground, -6.3, -3.7, -20.6, -19.4)  # wood bench N
	_obstacle(grid_ground, 3.7, 6.3, -20.6, -19.4)    # wood bench N
	_obstacle(grid_ground, -16.8, -15.2, -18.5, -17.5)  # veranda bench
	_obstacle(grid_ground, -16.8, -15.2, -37.0, -36.0)  # veranda bench 2
	_obstacle(grid_ground, -19.8, -18.6, -34.4, -33.6)  # corridor iron bench
	_obstacle(grid_ground, -19.8, -18.6, -37.4, -36.6)
	_obstacle(grid_ground, -19.8, -18.6, -40.4, -39.6)
	_obstacle(grid_ground, -13.0, -12.0, -22.8, -21.2)  # lamp post W
	_obstacle(grid_ground, 12.0, 13.0, -22.8, -21.2)   # lamp post E
	_obstacle(grid_ground, -16.9, -16.1, -31.8, -30.2) # lamp post corridor
	# Upper floor: west landing + academic hall + corridor. Lab interior is
	# excluded: the lab door is closed and the route ends at the threshold.
	_fill_rect(grid_upper, -20, -17, -48, -56)  # stair landing / west hall
	_fill_rect(grid_upper, -17, -2, -48, -56)   # academic hall
	_fill_rect(grid_upper, -2, 4, -48, -56)     # upper corridor
	_obstacle(grid_upper, -14.9, -13.1, -53.1, -50.9)  # elevator
	_obstacle(grid_upper, -8.6, -5.4, -53.6, -50.4)    # round table
	_obstacle(grid_upper, 3.7, 4.2, -54.2, -51.8)      # lab door frame
	# The cell row z=-47.7 is the stair top, not upper floor: keep only the
	# stair column, otherwise A* walks east along a row with no floor.
	for x in range(0, 200):
		if x != 19:
			grid_upper.erase(Vector2i(x, 45))
	# Doorways: the grid must not cross walls outside the actual openings.
	# Veranda -> corridor doorway at z -35..-33 (west edge of the veranda).
	# Keep only the central cells so the capsule has clearance from both jambs.
	for z in range(51, 104):
		if z < 67 or z > 68:
			grid_ground.erase(Vector2i(21, z))
	# Upper: hall -> stair landing opening z -54..-50 at x=-17.
	for z in range(30, 47):
		if z < 36 or z > 40:
			grid_upper.erase(Vector2i(21, z))
	# Upper: hall -> corridor opening z -54..-52 at x=-2 (column 46 = x -2.1).
	# The old loop used column 47 and a backwards range, so A* crossed the wall.
	for z in range(30, 47):
		if z < 36 or z > 37:
			grid_upper.erase(Vector2i(46, z))


func _fill_rect(grid: Dictionary, x0: float, x1: float, z0: float, z1: float) -> void:
	var cell := 0.6
	var ax0 := minf(x0, x1)
	var ax1 := maxf(x0, x1)
	var az0 := minf(z0, z1)
	var az1 := maxf(z0, z1)
	for x in range(int(floor((ax0 + 30) / cell)), int(floor((ax1 + 30) / cell)) + 1):
		for z in range(int(floor((az0 + 75) / cell)), int(floor((az1 + 75) / cell)) + 1):
			grid[Vector2i(x, z)] = true


func _obstacle(grid: Dictionary, x0: float, x1: float, z0: float, z1: float) -> void:
	var cell := 0.6
	var ax0 := minf(x0, x1)
	var ax1 := maxf(x0, x1)
	var az0 := minf(z0, z1)
	var az1 := maxf(z0, z1)
	for x in range(int(floor((ax0 + 30) / cell)), int(floor((ax1 + 30) / cell)) + 1):
		for z in range(int(floor((az0 + 75) / cell)), int(floor((az1 + 75) / cell)) + 1):
			grid.erase(Vector2i(x, z))


func is_walkable(x: float, z: float, upper: bool = false) -> bool:
	var grid := grid_upper if upper else grid_ground
	var cell := 0.6
	var key := Vector2i(int(floor((x + 30) / cell)), int(floor((z + 75) / cell)))
	return grid.has(key)


func find_path(from: Vector3, to: Vector3, upper: bool = false) -> Array[Vector3]:
	var grid := grid_upper if upper else grid_ground
	if grid.is_empty():
		return []
	var cell := 0.6
	var start := Vector2i(int(floor((from.x + 30) / cell)), int(floor((from.z + 75) / cell)))
	var goal := Vector2i(int(floor((to.x + 30) / cell)), int(floor((to.z + 75) / cell)))
	if not grid.has(start) or not grid.has(goal):
		return []
	var came := {start: start}
	var cost := {start: 0.0}
	var open: Array[Vector2i] = [start]
	var guard := 0
	while not open.is_empty() and guard < 5000:
		guard += 1
		var best := 0
		var best_f := INF
		for i in range(open.size()):
			var n: Vector2i = open[i]
			var g: float = cost.get(n, INF)
			var h: float = Vector2(n.x - goal.x, n.y - goal.y).length() * cell
			var f: float = g + h
			if f < best_f:
				best_f = f
				best = i
		var cur: Vector2i = open[best]
		open.remove_at(best)
		if cur == goal:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cur + d
			if not grid.has(n):
				continue
			var ng: float = cost[cur] + cell
			if ng < cost.get(n, INF):
				cost[n] = ng
				came[n] = cur
				open.append(n)
	if not grid.has(goal):
		return []
	var cells: Array[Vector2i] = []
	var c := goal
	var guard2 := 0
	while c != start and guard2 < 5000:
		guard2 += 1
		cells.push_front(c)
		if not came.has(c):
			return []
		c = came[c]
	cells.push_front(start)
	var out: Array[Vector3] = []
	for c2 in cells:
		out.append(Vector3(c2.x * cell - 30 + cell * 0.5, 0.0, c2.y * cell - 75 + cell * 0.5))
	return out


func stats() -> Dictionary:
	var s := {"bodies": 0, "triangles": 0, "omni_lights": 0}
	_count_stats(world, s)
	return s


func _count_stats(n: Node, s: Dictionary) -> void:
	if n is StaticBody3D:
		s.bodies += 1
	if n is OmniLight3D:
		s.omni_lights += 1
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		s.triangles += _mesh_tris((n as MeshInstance3D).mesh)
	for c in n.get_children():
		_count_stats(c, s)