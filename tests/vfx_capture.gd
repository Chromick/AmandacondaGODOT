extends Node

# Captura de prova dos VFX em cena escura, com a camera enquadrando o efeito
# inteiro e grande. Uso:
#   Godot --path . --resolution 1280x720 res://tests/vfx_capture.tscn
#
# O tamanho nao e "chutado" na captura: a camera encaixa no quadro medindo o
# billboard projetado (256 px * pixel_size * scale), entao o mesmo script
# mostra o tamanho no mundo e o enquadramento. Fundo escuro azulado (nao cinza,
# nao preto) para o preto opaco ser distinguivel do fundo.

const VfxSheet := preload("res://scripts/vfx/vfx_sheet.gd")

const SLASH_PATH := "res://screenshots/vfx_slash_meio.png"
const VIRUS_PATH := "res://screenshots/vfx_virus.png"
const EARLY_PATH := "res://screenshots/.tmp_slash_f3.png"

const CELL := 256.0
const SLASH_WORLD_SIZE := 2.2
const VIRUS_WORLD_SIZE := 0.8
const FRAME_W := 1280.0
const FRAME_H := 720.0
const TARGET_FRAC := 0.72   # billboard ocupa 72% da altura do quadro

var slash: AnimatedSprite3D
var virus: AnimatedSprite3D
var cam: Camera3D

func _ready() -> void:
	_setup()
	await get_tree().create_timer(0.6).timeout
	_fire_slash()
	_fit_camera(slash, SLASH_WORLD_SIZE)
	slash.frame = 3
	await _capture(EARLY_PATH, "SLASH_F3")  # frame 3, so para o diff de animacao
	slash.frame = 8
	await _capture(SLASH_PATH, "SLASH")  # frame 8: arco mais largo
	slash.play()
	await get_tree().create_timer(0.2).timeout
	print("PLAYBACK slash frame=", slash.frame, " (deve ter avancado de 8)")
	slash.visible = false
	await get_tree().create_timer(0.2).timeout
	_fire_virus()
	await _wait_frame(virus, 9)
	_fit_camera(virus, VIRUS_WORLD_SIZE)
	await _capture(VIRUS_PATH, "VIRUS")
	get_tree().quit()

func _wait_frame(s: AnimatedSprite3D, target: int, timeout_s: float = 3.0) -> void:
	var deadline := Time.get_ticks_msec() + int(timeout_s * 1000)
	while s.frame != target and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if s.frame != target:
		push_error("VFX: nao chegou ao frame %d (esta em %d)" % [target, s.frame])

func _setup() -> void:
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.05
	add_child(cam)
	# Fundo escuro azulado: nao e cinza (B > R) e nao e preto (min ~ 13/255).
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.07, 0.16)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _fire_slash() -> void:
	var rig := Node3D.new()
	rig.name = "SlashRig"
	add_child(rig)
	slash = VfxSheet.create_slash(rig)
	if slash == null:
		push_error("VFX: slash null")
		get_tree().quit(2)
		return
	slash.global_position = Vector3.ZERO
	slash.visible = true
	# sem play aqui: a captura deve congelar o frame pedido (3 e 8)

func _fire_virus() -> void:
	# Projetil real: suas _ready chamam VfxSheet.create_virus (mesma factory do hadouken).
	var packed: PackedScene = load("res://scenes/combat/hadouken_projectile.tscn")
	if packed == null:
		push_error("VFX: projectile scene missing")
		get_tree().quit(2)
		return
	var proj = packed.instantiate()
	add_child(proj)
	proj.setup(Vector3.ZERO, Vector3.ZERO, 22.0)
	var found: Node3D = null
	for c in proj.find_children("*", "Node3D", true, false):
		if c.name == "VirusSprite":
			found = c
			break
	virus = found
	if virus == null:
		push_error("VFX: VirusSprite not found in projectile")
		get_tree().quit(2)
		return
	virus.global_position = Vector3.ZERO
	virus.pause()
	virus.frame = 9

# Encaixa a camera para o billboard de `world_size` metros ocupar TARGET_FRAC
# da altura do quadro, com o centro no alvo. Ajusta a distancia por iteracao
# medindo o retangulo projetado dos 4 cantos (billboard sempre face a camera).
func _fit_camera(target: Node3D, world_size: float) -> void:
	var half := 0.5 * world_size * target.scale.x
	var center := target.global_position
	var h := FRAME_H * TARGET_FRAC
	var dist := 3.0
	for i in range(20):
		_place(center, dist)
		var r := _quad_rect(center, half)
		if r.size.y <= 1.0:
			continue
		dist *= r.size.y / h
		if absf(r.size.y - h) < 1.0:
			break
	_place(center, dist)
	print("CAM dist=%.3f rect=%s" % [dist, _quad_rect(center, half)])

func _place(center: Vector3, dist: float) -> void:
	cam.global_position = center + Vector3(0.0, 0.30, dist)
	cam.look_at(center, Vector3.UP)

func _quad_rect(center: Vector3, half: float) -> Rect2:
	var pts := PackedVector3Array([
		center + Vector3(-half, -half, 0.0),
		center + Vector3(half, -half, 0.0),
		center + Vector3(half, half, 0.0),
		center + Vector3(-half, half, 0.0),
	])
	var minv := Vector2(1e18, 1e18)
	var maxv := Vector2(-1e18, -1e18)
	for p in pts:
		var s := cam.unproject_position(p)
		minv.x = minf(minv.x, s.x)
		minv.y = minf(minv.y, s.y)
		maxv.x = maxf(maxv.x, s.x)
		maxv.y = maxf(maxv.y, s.y)
	return Rect2(minv, maxv - minv)

func _capture(path: String, tag: String) -> void:
	var n: Node3D = slash if tag.begins_with("SLASH") else virus
	var world := SLASH_WORLD_SIZE if tag.begins_with("SLASH") else VIRUS_WORLD_SIZE
	var ps := float(n.get("pixel_size"))
	var rect := _quad_rect(n.global_position, 0.5 * world * n.scale.x)
	var margin := minf(minf(rect.position.x, rect.position.y),
		minf(FRAME_W - (rect.position.x + rect.size.x), FRAME_H - (rect.position.y + rect.size.y)))
	print("%s frame=%d/%d world=%.3f m pixel_size=%.6f scale=%.2f rect=%s margin=%.1fpx" % [
		tag, n.frame, n.sprite_frames.get_frame_count(n.animation),
		world * n.scale.x, ps, n.scale.x, rect, margin
	])
	if margin < 8.0:
		push_error("VFX: %s cortado na borda (margin %.1fpx)" % [tag, margin])
	# espera 2 frames pintados: get_image() pode devolver o frame anterior
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("VFX: no image")
		return
	print("CAPTURE %s ok=%s size=%s" % [path, img.save_png(path), img.get_size()])