extends SceneTree

# Lists animation/material properties related to speed and vertex colors.

func _initialize() -> void:
	var a := Animation.new()
	print("ANIM PROPERTIES:")
	for p in a.get_property_list():
		var n := String(p.name)
		if "speed" in n or "rate" in n:
			print("  ", n, " type=", p.type)
	var node := AnimationNodeAnimation.new()
	print("ANIMNODE PROPERTIES:")
	for p in node.get_property_list():
		var n := String(p.name)
		if "speed" in n or "rate" in n:
			print("  ", n, " type=", p.type)
	var mat := StandardMaterial3D.new()
	print("MATERIAL VERTEX PROPERTIES:")
	for p in mat.get_property_list():
		var n := String(p.name)
		if "vertex" in n or "color" in n and "emission" in n:
			print("  ", n, " type=", p.type)
	quit()