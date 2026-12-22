extends SceneTree
## Headless check: godot --headless --path game -s tests/animals_test.gd
## The rigged alpaca and moose (Art-Assets engine/animals/ungulate.py --rig; owner, 16 Dec 2026): one shared
## rig; their actions play and move the bones; the moose lies down once (onto its wrists) and then lies.
## The free pack animals (Quaternius, CC0; owner, 22 Dec 2026): the alpaca, wolf, fox, deer and stag answer to
## the same action names, wear the shared toon finish, and graze with their heads down.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _neck(a: RiggedAnimal) -> Quaternion:
	var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
	var b := sk.find_bone("Neck0") if not a.pack else sk.find_bone("Neck1")
	if b < 0:
		b = sk.find_bone("Head")
	return sk.get_bone_pose_rotation(b)


func _neck_chain(a: RiggedAnimal) -> Array:
	var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
	var out := []
	for n in ["Neck1", "Neck2", "Neck3", "Head"]:
		var b := sk.find_bone(n)
		if b >= 0:
			out.append(sk.get_bone_pose_rotation(b))
	return out


func _bend(x: Array, y: Array) -> float:
	var t := 0.0
	for i in mini(x.size(), y.size()):
		t += (x[i] as Quaternion).angle_to(y[i])
	return t


func _initialize():
	for kind in ["moose", "alpaca", "wolf", "fox", "deer", "stag"]:
		var a := RiggedAnimal.make(kind)
		root.add_child(a)
		var want := ["idle", "walk", "graze"] + (["scamper"] if kind == "alpaca" else (["lie_down", "lying"] if kind == "moose" else ["run"]))
		ok(want.all(func(n): return a.can(n)), "%s: %s" % [kind, ", ".join(want)])
		var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
		if a.pack:
			var mis := a.find_children("*", "MeshInstance3D", true, false)
			var mi: MeshInstance3D = mis[0]
			ok(mis.all(func(x): return range((x as MeshInstance3D).mesh.get_surface_count()).all(func(si): return (x as MeshInstance3D).get_surface_override_material(si) is ShaderMaterial)), "%s: the shared toon finish" % kind)
			var box := mi.get_aabb()
			ok(box.size.y > 0.2 and box.size.y < 3.0, "%s: a sensible size (%.2f m tall)" % [kind, box.size.y])
		else:
			ok(["Hips", "Neck0", "Head", "Upperarm_L", "Thigh_R", "Pastern_L", "Hindpastern_R"].all(func(b): return sk.find_bone(b) >= 0), "%s: the shared rig's bones" % kind)
		a.act("idle", 1.0, 0.0)
		a.step(0.5)
		var up := _neck(a)
		var chain := _neck_chain(a)
		a.act("graze", 1.0, 0.0)
		a.step(1.0 if a.pack else 0.5)
		if a.pack:     # the pack rigs bend the whole neck chain
			ok(_bend(chain, _neck_chain(a)) > 0.4, "%s: grazing bends the neck down (%.2f rad along it)" % [kind, _bend(chain, _neck_chain(a))])
		else:
			ok(up.angle_to(_neck(a)) > 0.5, "%s: grazing puts its head down (the neck turns %.2f rad)" % [kind, up.angle_to(_neck(a))])
		ok(a.player.get_animation("Walk" if a.pack else "walk").loop_mode == Animation.LOOP_LINEAR, "%s: the walk loops" % kind)
		if kind == "moose":
			ok(a.player.get_animation("lie_down").loop_mode == Animation.LOOP_NONE, "moose: lying down happens once")
	print("animals: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
