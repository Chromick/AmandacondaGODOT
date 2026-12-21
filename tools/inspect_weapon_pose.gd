extends SceneTree

# Prints the right-hand / weapon transform relationship in idle.

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var root: Node = packed.instantiate()
	get_root().add_child(root)
	await process_frame
	await create_timer(2.0).timeout
	var player = root.get_node_or_null("Player")
	if player == null:
		print("NO PLAYER")
		quit()
		return
	var skel: Skeleton3D = _find_skel(player)
	var hand = skel.find_bone("mixamorig_RightHand") if skel else -1
	var fore = skel.find_bone("mixamorig_RightForeArm") if skel else -1
	var arm = skel.find_bone("mixamorig_RightArm") if skel else -1
	print("HAND idx=", hand, " fore=", fore, " arm=", arm)
	if hand >= 0:
		var hf: Transform3D = skel.get_bone_global_pose(hand)
		print("HAND pos=", hf.origin, " basis=", hf.basis)
	if fore >= 0:
		var ff: Transform3D = skel.get_bone_global_pose(fore)
		print("FORE pos=", ff.origin, " basis=", ff.basis)
	if arm >= 0:
		var af: Transform3D = skel.get_bone_global_pose(arm)
		print("ARM pos=", af.origin, " basis=", af.basis)
	var weapon = player.get("weapon")
	var wbone = player.get("weapon_bone")
	print("WEAPON parent=", weapon.get_parent().name if weapon != null and weapon.get_parent() != null else "none")
	if weapon != null:
		print("WEAPON pos=", weapon.global_position, " basis=", weapon.global_basis, " scale=", weapon.scale)
		print("WEAPON hand_dist=", weapon.global_position.distance_to(wbone.global_position) if wbone != null else -1)
	if wbone != null:
		print("WBONE pos=", wbone.global_position, " basis=", wbone.global_basis)
	# Keyboard mesh world AABB.
	var mi = _find_mesh(weapon)
	if mi != null:
		print("KEYBOARD world aabb=", _world_aabb(mi))
	# Hand/forearm distance for grip context.
	if hand >= 0 and fore >= 0:
		var hp: Vector3 = skel.get_bone_global_pose(hand).origin
		var fp: Vector3 = skel.get_bone_global_pose(fore).origin
		print("HAND-FORE dist=", hp.distance_to(fp))
	root.queue_free()
	quit()

func _find_skel(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var s: Skeleton3D = _find_skel(c)
		if s != null:
			return s
	return null

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node
	for c in node.get_children():
		var m: MeshInstance3D = _find_mesh(c)
		if m != null:
			return m
	return null

func _world_aabb(mi: MeshInstance3D) -> AABB:
	var src := mi.mesh.get_aabb()
	var xf := mi.global_transform
	var corners := PackedVector3Array([
		src.position, Vector3(src.end.x, src.position.y, src.position.z),
		Vector3(src.position.x, src.end.y, src.position.z), Vector3(src.end.x, src.end.y, src.position.z),
		Vector3(src.position.x, src.position.y, src.end.z), Vector3(src.end.x, src.position.y, src.end.z),
		Vector3(src.position.x, src.end.y, src.end.z), Vector3(src.end.x, src.end.y, src.end.z),
	])
	var aabb := AABB(xf * corners[0], Vector3.ZERO)
	for i in range(1, corners.size()):
		aabb = aabb.expand(xf * corners[i])
	return aabb