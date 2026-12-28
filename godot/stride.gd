extends SceneTree
# Measures how fast the ground passes under the feet in each Move animation, and the attack reach.
func _initialize() -> void:
	await process_frame
	for f in DirAccess.get_files_at("res://assets/heroes"):
		if not f.ends_with(".glb"): continue
		var m: Node3D = load("res://assets/heroes/" + f).instantiate()
		root.add_child(m)
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var out := []
		for foot in ["foot_l", "foot_r"]:
			var b := sk.find_bone(foot)
			if b < 0: continue
			var an := ap.get_animation("Move")
			var pts := []
			ap.play("Move")
			for i in 41:
				ap.seek(an.length * i / 40.0, true)
				sk.force_update_all_bone_transforms()
				pts.append(sk.get_bone_global_pose(b).origin)
			var low := 9.0
			for p in pts: low = minf(low, p.y)
			var sp := []
			for i in 40:
				if pts[i].y < low + 0.05 and pts[i + 1].y < low + 0.05: sp.append(-(pts[i + 1].z - pts[i].z) / (an.length / 40.0))
			sp.sort()
			out.append(snappedf(sp[sp.size() / 2], 0.01) if sp.size() else -1)
		var names := []
		for i in sk.get_bone_count(): names.append(sk.get_bone_name(i))
		print(f, " len ", snappedf(ap.get_animation("Move").length, 0.01), " ground speed ", out, " skel scale ", sk.global_transform.basis.get_scale(), " parts ", m.find_children("*", "MeshInstance3D", true, false).map(func(x): return x.name))
		if f == "Bavarian.glb": print(names)
		m.free()
	quit()
