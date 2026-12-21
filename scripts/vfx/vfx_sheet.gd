class_name VfxSheet
extends RefCounted

# Builds the 4x4 / 256 px VFX sheets into AnimatedSprite3D billboards.
#
# The sheets are RGBA: the old black background was converted to alpha 0, so the
# transparent parts must stay transparent. The material is additive + unshaded.
#
# AnimatedSprite3D already feeds UV in atlas space of the current frame
# (frame 15 of a 4x4 => 0.75-1.0), so the shader samples UV directly. Adding a
# cell offset again sampled an empty sliver and the slash disappeared.

const CELL := 256
const COLS := 4
const FRAMES := COLS * 4
const SLASH_FPS := 57.0  # 16 frames -> 0.2807 s (~0.28 s), played once
const VIRUS_FPS := 20.0  # 16 frames -> 0.80 s loop
const IMPACT_FPS := 64.0  # 16 frames -> 0.25 s, uma vez
const IMPACT_WORLD_SIZE := 1.1

# Altura no mundo do billboard inteiro (uma cella de 256 px do atlas).
# Slash: 2,2 m (o arco desenhado dentro da cella ~1,9 m). Virus: 0,8 m.
const SLASH_WORLD_SIZE := 2.2
const VIRUS_WORLD_SIZE := 0.8

const SHEET_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D atlas_tex : source_color, filter_linear, repeat_disable;

void fragment() {
		// UV ja vem no espaco do atlas da frame atual (frame 15 => 0.75-1.0),
		// entao nao se soma offset de cella: isso amostrava um retango vazio.
		vec4 tex = texture(atlas_tex, UV);
		ALBEDO = tex.rgb * COLOR.rgb;
		ALPHA = tex.a * COLOR.a;
	}
"""

static func _frames(texture: Texture2D, anim: StringName, fps: float, loop: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation(anim)
	sf.set_animation_loop(anim, loop)
	sf.set_animation_speed(anim, fps)
	for i in FRAMES:
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2((i % COLS) * CELL, (i / COLS) * CELL, CELL, CELL)
		sf.add_frame(anim, frame)
	return sf

static func _billboard(frames: SpriteFrames, texture: Texture2D, world_size: float) -> AnimatedSprite3D:
	var sh := Shader.new()
	sh.code = SHEET_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("atlas_tex", texture)

	var s := AnimatedSprite3D.new()
	s.sprite_frames = frames
	s.material_override = mat   # sem isto o quadrado vinha do material default
	# pixel_size = metros por pixel: a cella de 256 px passa a ter world_size.
	s.pixel_size = world_size / float(CELL)
	# offset 0 com centered = true: o billboard fica centralizado no no, entao o
	# arco nasce na mao/projeteil sem deslocamento (e sem meio escondido atras).
	s.offset = Vector2.ZERO
	s.scale = Vector3.ONE
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	s.centered = true
	return s

# Slash: 16 frames em ~0.28 s, played once, hidden until the attack starts.
# 2,2 m de altura no mundo (quase a altura do personagem).
static func create_slash(parent: Node, scale: float = 1.0) -> AnimatedSprite3D:
	var tex: Texture2D = load("res://assets/vfx/slash_rgb_sheet_final.png")
	if tex == null:
		push_error("VFX: res://assets/vfx/slash_rgb_sheet_final.png not found")
		return null
	var s := _billboard(_frames(tex, &"slash", SLASH_FPS, false), tex, SLASH_WORLD_SIZE)
	s.name = "SlashVFX"
	s.scale = Vector3.ONE * scale
	parent.add_child(s)
	s.visible = false  # entra na arvore ja visivel e so entao esconde (evita state travado)
	return s

# Impacto RGB frame-a-frame no ponto do acerto (substitui as caixinhas
# vermelha/verde/azul antigas). Toca uma vez e se apaga sozinho.
static func create_impact(parent: Node, world_pos: Vector3) -> AnimatedSprite3D:
	var tex: Texture2D = load("res://assets/vfx/impact_rgb_sheet.png")
	if tex == null:
		push_error("VFX: res://assets/vfx/impact_rgb_sheet.png not found")
		return null
	var s := _billboard(_frames(tex, &"impact", IMPACT_FPS, false), tex, IMPACT_WORLD_SIZE)
	s.name = "ImpactVFX"
	parent.add_child(s)
	s.global_position = world_pos
	s.rotation.z = randf() * TAU
	s.animation_finished.connect(s.queue_free)
	s.play()
	return s

# Ranged: virus loops every 0.8 s, always visible while the projectile lives.
# 0,8 m no projetil.
static func create_virus(parent: Node) -> AnimatedSprite3D:
	var tex: Texture2D = load("res://assets/vfx/virus_sheet_final.png")
	if tex == null:
		push_error("VFX: res://assets/vfx/virus_sheet_final.png not found")
		return null
	var s := _billboard(_frames(tex, &"virus", VIRUS_FPS, true), tex, VIRUS_WORLD_SIZE)
	s.name = "VirusSprite"
	parent.add_child(s)
	s.play()
	return s
