class_name WeaponTrail
extends MeshInstance3D

# Rastro RGB que segue o teclado de verdade: a cada frame guarda a posicao
# mundial da base e da ponta do teclado e monta uma fita (ribbon) entre as
# posicoes recentes. E o "rastro da lamina como shader por cima" do metodo
# MagmaDev: o efeito nasce do movimento da animacao, nao de um sprite parado.
# Material aditivo + textura arco-iris (assets/vfx/trail_rgb.png), alpha
# desvanecendo com a idade de cada segmento.

const LIFETIME := 0.30  # segundos que cada segmento vive
const MAX_POINTS := 40

const TRAIL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D trail_tex : source_color, filter_linear, repeat_disable;

void fragment() {
	vec4 tex = texture(trail_tex, UV);
	ALBEDO = tex.rgb * COLOR.rgb;
	ALPHA = tex.a * COLOR.a;
}
"""

var _points: Array = []  # [{base: Vector3, tip: Vector3, age: float}]
var _emit_left := 0.0
var _strength := 1.0

func _init() -> void:
	name = "WeaponTrail"
	top_level = true  # posicoes em espaco mundial, sem herdar o movimento do pai
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = TRAIL_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("trail_tex", load("res://assets/vfx/trail_rgb.png"))
	material_override = mat

# Comeca a emitir por `duration` segundos (janela ativa do golpe + folga).
func start(duration: float, heavy: bool) -> void:
	_emit_left = duration
	_strength = 1.35 if heavy else 1.0
	_points.clear()

func update_trail(delta: float, base_pos: Vector3, tip_pos: Vector3) -> void:
	if _emit_left > 0.0:
		_emit_left -= delta
		_points.push_front({"base": base_pos, "tip": tip_pos, "age": 0.0})
		if _points.size() > MAX_POINTS:
			_points.pop_back()
	for p in _points:
		p.age += delta
	while not _points.is_empty() and _points.back().age > LIFETIME:
		_points.pop_back()
	_rebuild()

func _rebuild() -> void:
	if _points.size() < 2:
		mesh = null
		return
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var n := _points.size()
	for i in n:
		var p: Dictionary = _points[i]
		var fade := clampf(1.0 - p.age / LIFETIME, 0.0, 1.0)
		fade = fade * fade * _strength
		verts.append(p.base)
		verts.append(p.tip)
		uvs.append(Vector2(0.0, float(i) / float(n - 1)))
		uvs.append(Vector2(1.0, float(i) / float(n - 1)))
		colors.append(Color(1, 1, 1, fade))
		colors.append(Color(1, 1, 1, fade))
		if i < n - 1:
			var a := i * 2
			indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
