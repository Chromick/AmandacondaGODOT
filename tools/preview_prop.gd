extends Node3D

# Quick single-prop preview for orientation checks (not part of the game).
# Usage: godot --path . res://tools/preview_prop.tscn

const PROP := "res://assets/models/Balarrals_Cadeira.fbx"

func _ready() -> void:
	var packed := load(PROP)
	if packed == null:
		push_error("preview: prop failed to load")
		get_tree().quit(1)
		return
	var prop: Node3D = packed.instantiate()
	prop.name = "PropPreview"
	prop.scale = Vector3.ONE * 2.0
	add_child(prop)
	await get_tree().process_frame

	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.global_position = Vector3(2.4, 1.9, 2.8)
	cam.look_at(Vector3(0.0, 0.9, 0.0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, -35.0, 0.0)
	key.light_energy = 2.0
	add_child(key)

	var ambient := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.10, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.6)
	env.ambient_light_energy = 1.0
	ambient.environment = env
	add_child(ambient)

	await get_tree().create_timer(1.0).timeout
	var img: Image = get_viewport().get_texture().get_image()
	var out := OS.get_environment("USERPROFILE") + "/AppData/Local/hermes/cache/scratch/prop_preview.png"
	var err := img.save_png(out)
	print("PREVIEW saved=", out, " ok=", err == OK, " size=", img.get_size())
	get_tree().quit()