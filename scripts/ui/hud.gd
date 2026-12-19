extends CanvasLayer

var hp_bar: ProgressBar
var stamina_bar: ProgressBar
var hadouken_bar: ProgressBar
var enemy_bar: ProgressBar
var enemy_label: Label
var player: Node = null
var enemy: Node = null

func _ready() -> void:
	layer = 20
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_top = 1.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 24.0
	panel.offset_top = -178.0
	panel.offset_right = 312.0
	panel.offset_bottom = -24.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var hp_label := Label.new()
	hp_label.text = "VIDA"
	hp_label.add_theme_color_override("font_color", Color(0.72, 0.75, 0.78, 1))
	hp_label.add_theme_font_size_override("font_size", 14)
	box.add_child(hp_label)
	hp_bar = _make_bar(Color(0.45, 0.08, 0.07, 1))
	box.add_child(hp_bar)

	var stamina_label := Label.new()
	stamina_label.text = "VIGOR"
	stamina_label.add_theme_color_override("font_color", Color(0.72, 0.75, 0.78, 1))
	stamina_label.add_theme_font_size_override("font_size", 14)
	box.add_child(stamina_label)
	stamina_bar = _make_bar(Color(0.55, 0.38, 0.16, 1))
	box.add_child(stamina_bar)

	var hadouken_label := Label.new()
	hadouken_label.text = "FEITICEIRO  (F)"
	hadouken_label.add_theme_color_override("font_color", Color(0.72, 0.75, 0.78, 1))
	hadouken_label.add_theme_font_size_override("font_size", 14)
	box.add_child(hadouken_label)
	hadouken_bar = _make_bar(Color(0.45, 0.2, 0.9, 1))
	box.add_child(hadouken_bar)

	var enemy_panel := PanelContainer.new()
	enemy_panel.anchor_left = 0.5
	enemy_panel.anchor_top = 0.0
	enemy_panel.anchor_right = 0.5
	enemy_panel.anchor_bottom = 0.0
	enemy_panel.offset_left = -170.0
	enemy_panel.offset_top = 20.0
	enemy_panel.offset_right = 170.0
	enemy_panel.offset_bottom = 92.0
	enemy_panel.visible = false
	enemy_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(enemy_panel)

	var ebox := VBoxContainer.new()
	ebox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ebox.add_theme_constant_override("separation", 2)
	enemy_panel.add_child(ebox)

	enemy_label = Label.new()
	enemy_label.text = "TESTE"
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_label.add_theme_color_override("font_color", Color(0.78, 0.72, 0.66, 1))
	enemy_label.add_theme_font_size_override("font_size", 14)
	ebox.add_child(enemy_label)
	enemy_bar = _make_bar(Color(0.5, 0.12, 0.1, 1))
	ebox.add_child(enemy_bar)

func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if enemy == null or not is_instance_valid(enemy):
		enemy = get_tree().get_first_node_in_group("enemy")

	if player != null:
		var max_hp: float = maxf(_num(player, "max_health", 100.0), 1.0)
		var hp: float = _num(player, "health", 0.0)
		hp_bar.max_value = max_hp
		hp_bar.value = clampf(hp, 0.0, max_hp)

		var max_stamina: float = maxf(_num(player, "max_stamina", 100.0), 1.0)
		var stam: float = _num(player, "stamina", 0.0)
		stamina_bar.max_value = max_stamina
		stamina_bar.value = clampf(stam, 0.0, max_stamina)

		var cd: float = _num(player, "hadouken_cooldown_timer", 0.0)
		var max_cd: float = maxf(_num(player, "hadouken_max_cooldown", 2.8), 1.0)
		hadouken_bar.max_value = max_cd
		hadouken_bar.value = clampf(cd, 0.0, max_cd)

	if enemy != null and not _flag(enemy, "dead", false):
		enemy_bar.visible = true
		var boss_name: Variant = enemy.get("boss_name")
		var enemy_name: Variant = enemy.get("enemy_name")
		enemy_label.text = "BALARRALS" if boss_name != null else String(enemy_name if enemy_name != null else "TESTE")
		var max_hp: float = maxf(_num(enemy, "max_health", 120.0), 1.0)
		var hp: float = _num(enemy, "health", 0.0)
		enemy_bar.max_value = max_hp
		enemy_bar.value = clampf(hp, 0.0, max_hp)
	else:
		enemy_bar.visible = false

func _num(node: Object, key: String, fallback: float) -> float:
	var value: Variant = node.get(key)
	return fallback if value == null else float(value)

func _flag(node: Object, key: String, fallback: bool) -> bool:
	var value: Variant = node.get(key)
	return fallback if value == null else bool(value)

func _make_bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(260, 18)
	bar.show_percentage = false
	bar.max_value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.03, 0.04, 0.88)
	bg.border_color = Color(0.35, 0.38, 0.4, 1)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = fill
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill_style)
	return bar
