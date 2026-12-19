extends Node

var data: Dictionary = {}

func _ready() -> void:
	var file := FileAccess.open("res://data/balance.json", FileAccess.READ)
	if file == null:
		push_error("data/balance.json não foi encontrado")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("data/balance.json inválido")

func player() -> Dictionary:
	return data.get("player", {})

func enemy() -> Dictionary:
	return data.get("enemy_test", {})

func boss() -> Dictionary:
	return data.get("boss", {})
