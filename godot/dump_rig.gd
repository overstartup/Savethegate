extends SceneTree
# Writes the heroes' resting bones and how they hold weapons, for tools/sculpt.py.
func _initialize() -> void:
	await process_frame
	var out := {}
	for f in ["Warlord", "Nightfall", "ShadowRogue", "StoneWarden", "FrostMage"]:
		var m: Node3D = load("res://assets/heroes/%s.glb" % f).instantiate()
		root.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		if out.is_empty():
			var bones := {}
			for i in sk.get_bone_count():
				var r := sk.get_bone_global_rest(i)
				bones[sk.get_bone_name(i)] = [r.origin.x, r.origin.y, r.origin.z]
			out.bones = bones
		sk.reset_bone_poses()
		sk.force_update_all_bone_transforms()
		for a: BoneAttachment3D in m.find_children("*", "BoneAttachment3D", true, false):
			for w: Node in a.get_children():
				var t: Transform3D = sk.get_bone_global_rest(sk.find_bone(a.bone_name)) * w.transform
				var box: AABB = w.mesh.get_aabb()
				print(f, " ", w.name, " on ", a.bone_name, " origin ", t.origin, " x ", t.basis.x, " y ", t.basis.y, " z ", t.basis.z, " box ", box)
		m.free()
	var file := FileAccess.open("res://assets/heroes/rest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(out.bones))
	for b in ["pelvis", "spine_01", "spine_03", "neck_01", "Head", "upperarm_r", "lowerarm_r", "hand_r", "middle_01_r", "thigh_r", "calf_r", "foot_r", "ball_r", "clavicle_r"]: print(b, out.bones[b])
	quit()
