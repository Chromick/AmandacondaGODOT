extends SceneTree

# Renders the keyboard GLB from several angles so the grip/face orientation can
# be inspected visually (direct viewport capture, no movie/ffmpeg).

const FILE := "res://assets/models/Keyboard_Gamer_RGB.glb"
const OUT := "res://screenshots/keyboard_%s.png"

func _initialize() -> void:
	var packed: PackedScene = load(FILE)
	if packed == null:
		print("LOAD FAILED")
		quit()
		return
	var root: Node3D = packed.instantiate()
	root.name = "KeyboardBoard"
	get_root().add_child(root)
	await process_frame
	# Find the mesh and center it at the origin for the camera.
	var mi := _find_mesh(root)
	if mi == null:
		print("NO MESH")
		quit()
		return
	var center := mi.global_transform * mi.mesh.get_aabb().get_center()
	root.position -= center
	await process_frame
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.near = 0.05
	cam.far = 100.0
	get_root().add_child(cam)
	cam.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_energy = 2.0
	get_root().add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-60, 150, 0)
	fill.light_color = Color(0.6, 0.75, 1.0)
	fill.light_energy = 1.0
	get_root().add_child(fill)
	var shots := [
		{"name": "front", "pos": Vector3(0.0, 0.55, 2.2), "up": Vector3.UP},
		{"name": "top", "pos": Vector3(0.0, 2.2, 0.0), "up": Vector3.BACK},
		{"name": "side", "pos": Vector3(2.2, 0.7, 0.0), "up": Vector3.UP},
		{"name": "threeq", "pos": Vector3(1.5, 1.1, 1.8), "up": Vector3.UP},
	]
	for s in shots:
		cam.global_position = s.pos
		cam.look_at(Vector3.ZERO, s.up)
		await create_timer(0.6).timeout
		var img: Image = get_root().get_texture().get_image()
		var path := OUT % s.name
		var ok := img.save_png(path)
		print("KB ", path, " ok=", ok, " size=", img.get_size())
	root.queue_free()
	quit()

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node
	for c in node.get_children():
		var m: MeshInstance3D = _find_mesh(c)
		if m != null:
			return m
	return null