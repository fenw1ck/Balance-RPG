extends SceneTree
## For each kit body: the skinning matrix of every bone at the start of the idle (the pose people are mostly seen
## in), in the body mesh's own space, for Art-Assets garments.py to build garments in (owner, 27 Dec 2026: built
## with the arms out, the armpits bunched and crushed when they came down).
## IDLE_PEOPLE='{"m_thin": "Name", ...}' IDLE_OUT=path
func _initialize():
	var who: Dictionary = JSON.parse_string(OS.get_environment("IDLE_PEOPLE"))
	var out := {}
	for key in who:
		var fig := TownDress.figure(String(who[key]))
		root.add_child(fig)
		BodyWrap.narrow_stance(fig)
		await process_frame
		var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.current_animation != "":
			ap.seek(0.0, true)
		await process_frame
		var body := fig.find_child("body", true, false) as MeshInstance3D
		var skel := body.get_node(body.skeleton) as Skeleton3D
		var mats := {}
		for j in body.skin.get_bind_count():
			var nm := String(body.skin.get_bind_name(j))
			var bi := skel.find_bone(nm) if nm != "" else body.skin.get_bind_bone(j)
			if nm == "":
				nm = skel.get_bone_name(bi)
			var m: Transform3D = BodyWrap._gp(skel, bi) * body.skin.get_bind_pose(j)
			mats[nm] = [m.basis.x.x, m.basis.y.x, m.basis.z.x, m.origin.x, m.basis.x.y, m.basis.y.y, m.basis.z.y, m.origin.y, m.basis.x.z, m.basis.y.z, m.basis.z.z, m.origin.z]
		out[key] = mats
		fig.queue_free()
	var f := FileAccess.open(OS.get_environment("IDLE_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("idle poses ", out.keys())
	quit()
