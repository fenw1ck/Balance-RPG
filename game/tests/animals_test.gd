extends SceneTree
## Headless check: godot --headless --path game -s tests/animals_test.gd
## The rigged alpaca and moose (Art-Assets engine/animals/ungulate.py --rig; owner, 16 Dec 2026): one shared
## rig; their actions play and move the bones; the moose lies down once (onto its wrists) and then lies.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _neck(a: RiggedAnimal) -> Quaternion:
	var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
	return sk.get_bone_pose_rotation(sk.find_bone("Neck0"))


func _initialize():
	for kind in ["alpaca", "moose"]:
		var a := RiggedAnimal.make(kind)
		root.add_child(a)
		var want := ["idle", "walk", "graze"] + (["scamper"] if kind == "alpaca" else ["lie_down", "lying"])
		ok(want.all(func(n): return a.player.has_animation(n)), "%s: %s" % [kind, ", ".join(want)])
		var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
		ok(["Hips", "Neck0", "Head", "Upperarm_L", "Thigh_R", "Pastern_L", "Hindpastern_R"].all(func(b): return sk.find_bone(b) >= 0), "%s: the shared rig's bones" % kind)
		a.act("idle", 1.0, 0.0)
		a.step(0.5)
		var up := _neck(a)
		a.act("graze", 1.0, 0.0)
		a.step(0.5)
		ok(up.angle_to(_neck(a)) > 0.5, "%s: grazing puts its head down (the neck turns %.2f rad)" % [kind, up.angle_to(_neck(a))])
		ok(a.player.get_animation("walk").loop_mode == Animation.LOOP_LINEAR, "%s: the walk loops" % kind)
		if kind == "moose":
			ok(a.player.get_animation("lie_down").loop_mode == Animation.LOOP_NONE, "moose: lying down happens once")
	print("animals: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
