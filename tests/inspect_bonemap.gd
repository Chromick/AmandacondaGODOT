extends Node

func _ready() -> void:
	var bm := BoneMap.new()
	print("BoneMap props:")
	for prop in bm.get_property_list():
		var pn := String(prop.name)
		if pn.to_lower().contains("bone") or pn == "profile" or pn == "name":
			print("  prop=", pn, " type=", prop.type, " value=", bm.get(pn))
	print("methods:")
	for m in bm.get_method_list():
		var mn := String(m.name)
		if mn.to_lower().contains("bone") or mn.to_lower().contains("profile"):
			print("  ", mn, " args=", m.args)
	var p := SkeletonProfileHumanoid.new()
	bm.profile = p
	print("after profile: find mixamorig_Hips=", bm.find_profile_bone_name(&"mixamorig_Hips"), " get Hips=", bm.get_skeleton_bone_name(&"Hips"))
	bm.set_skeleton_bone_name(&"Hips", &"mixamorig_Hips")
	print("manual: find mixamorig_Hips=", bm.find_profile_bone_name(&"mixamorig_Hips"), " get Hips=", bm.get_skeleton_bone_name(&"Hips"))
	get_tree().quit()
