extends Node

var player: Node
var enemy: Node
var failures := 0
var lines := PackedStringArray()

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--anim-test"):
		return
	await get_tree().process_frame
	var main := get_tree().current_scene
	player = main.get_node("Player")
	enemy = main.get_node("TestTarget")
	enemy.reset_combat()
	player.global_position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.is_invulnerable = true
	player.invuln_timer = 1000.0
	if player.locked_target != null:
		player._toggle_lock()
	await get_tree().create_timer(0.3).timeout
	guard_state("after initial 0.3s")
	check("Player starts in locomotion", current_of(player) == "locomotion", current_of(player))
	player._try_attack("light")
	await get_tree().create_timer(0.3).timeout
	check("Player light transition", current_of(player) == "light", current_of(player))
	await get_tree().create_timer(2.6).timeout
	check("Player light -> locomotion", current_of(player) == "locomotion", current_of(player))

	player._try_attack("heavy")
	await get_tree().create_timer(0.3).timeout
	check("Player heavy transition", current_of(player) == "heavy", current_of(player))
	player.reset_animation()
	await get_tree().create_timer(0.3).timeout
	check("Player reset -> locomotion", current_of(player) == "locomotion", current_of(player))
	await get_tree().create_timer(1.9).timeout
	player._try_dodge(Vector3.FORWARD)
	await get_tree().create_timer(0.3).timeout
	check("Player dodge transition", current_of(player) == "dodge", current_of(player))
	await get_tree().create_timer(2.6).timeout
	check("Player dodge -> locomotion", current_of(player) == "locomotion", current_of(player))

	player.take_damage(12.0)
	await get_tree().create_timer(0.3).timeout
	check("Player hit transition", current_of(player) == "hit", current_of(player))
	await get_tree().create_timer(0.9).timeout
	check("Player hit -> locomotion", current_of(player) == "locomotion", current_of(player))

	enemy.reset_combat()
	enemy.take_damage(12.0)
	await get_tree().create_timer(0.3).timeout
	check("Enemy hit transition", current_of(enemy) == "hit", current_of(enemy))
	await get_tree().create_timer(0.9).timeout
	check("Enemy hit -> locomotion", current_of(enemy) == "locomotion", current_of(enemy))

	enemy.take_damage(9999.0)
	await get_tree().create_timer(0.3).timeout
	check("Enemy death transition", current_of(enemy) == "death", current_of(enemy))
	enemy.reset_combat()
	await get_tree().create_timer(0.3).timeout
	check("Enemy reset -> locomotion", current_of(enemy) == "locomotion", current_of(enemy))

	player.take_damage(9999.0)
	await get_tree().create_timer(0.3).timeout
	check("Player death transition", current_of(player) == "death", current_of(player))
	player.reset_animation()
	await get_tree().create_timer(0.3).timeout
	check("Player reset -> locomotion", current_of(player) == "locomotion", current_of(player))

	for line in lines:
		print(line)
	if failures == 0:
		print("ANIM_TEST: ALL PASS")
	else:
		print("ANIM_TEST: %d FAIL" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func check(name: String, condition: bool, detail: String) -> void:
	if condition:
		lines.append("PASS " + name + " [" + detail + "]")
	else:
		failures += 1
		lines.append("FAIL " + name + " [" + detail + "]")

func current_of(node: Node) -> StringName:
	var pb = node.get("anim_playback")
	if pb == null:
		return &""
	return pb.get_current_node()

func guard_state(when: String) -> void:
	var pp = player.get("anim_playback")
	var ep = enemy.get("anim_playback")
	if pp == null or ep == null:
		print("ANIM_TEST FAIL: playback null at ", when, " player=", pp, " enemy=", ep)
		get_tree().quit(1)
		return
	var pc: StringName = pp.get_current_node()
	var ec: StringName = ep.get_current_node()
	if pc == null or ec == null or pc == &"" or ec == &"":
		print("ANIM_TEST FAIL: current null at ", when, " player=", pc, " enemy=", ec)
		get_tree().quit(1)
		return
	print("ANIM_TEST playback player=", pp, " enemy=", ep)
	print("ANIM_TEST initial current player=", pc, " enemy=", ec)
	var lib: AnimationLibrary = player.get("anim_player").get_animation_library(&"")
	var names: Array = lib.get_animation_list()
	var e_lib: AnimationLibrary = enemy.get("anim_player").get_animation_library(&"")
	var e_names: Array = e_lib.get_animation_list()
	print("ANIM_TEST clips_player=", names.size(), " ", names)
	print("ANIM_TEST clips_enemy=", e_names.size(), " ", e_names)
	check("Both libraries have 8 clips", names.size() == 8 and e_names.size() == 8, "player=%d enemy=%d" % [names.size(), e_names.size()])
