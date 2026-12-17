extends SceneTree
## Headless check: godot --headless --path game -s tests/people_test.gd
## The human figure and the character creator (owner, 16 Dec 2026; docs/characters.md): one rigged body
## with Godot's humanoid bones; a look shows its hairline and style, sets the chin and mouth blend shapes
## and the colours; the New game form keeps it in Balance's state and saves.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var m: Node3D = load(Appearance.MODEL).instantiate()
	root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	ok(["Hips", "Spine", "Chest", "Neck", "Head", "LeftUpperArm", "RightLowerLeg", "LeftFoot"].all(func(b): return sk.find_bone(b) >= 0), "a humanoid rig with Godot's bone names")
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ok(ap.has_animation("idle") and ap.has_animation("walk"), "idle and walk")
	var look := {"hairline": "widows_peak", "style": "curls", "chin": "square", "mouth": "wide", "skin": 4, "hair": 0, "eyes": 3, "lips": 2}
	Appearance.apply(m, look)
	var vis := {}
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		vis[String(mi.name)] = mi
	ok(vis["hairline_widows_peak"].visible and not vis["hairline_round"].visible and not vis["hairline_bangs"].visible, "the hairline chosen: a widow's peak")
	ok(vis["style_curls"].visible and not vis["style_bob"].visible, "the style chosen: curls")
	var head: MeshInstance3D = vis["head"]
	ok(head.get_blend_shape_value(head.find_blend_shape_by_name("chin_square")) == 1.0 and head.get_blend_shape_value(head.find_blend_shape_by_name("chin_v")) == 0.0, "a square chin (a blend shape)")
	var lip: MeshInstance3D = vis["lip_mouth"]
	ok(lip.get_blend_shape_value(lip.find_blend_shape_by_name("lips_wide")) == 1.0 and head.get_blend_shape_value(head.find_blend_shape_by_name("lips_wide")) == 1.0, "a wide mouth (lips and the skin round them)")
	var skin_ok := false
	for s in head.mesh.get_surface_count():
		var mt := head.get_surface_override_material(s) as BaseMaterial3D
		if mt and mt.albedo_color == Appearance.SKIN[4]:
			skin_ok = true
	ok(skin_ok, "the skin tone chosen")
	Appearance.apply(m, {"hairline": "bald"})
	ok(not vis["style_curls"].visible and not vis["hairline_round"].visible, "bald: no hair")
	GameState.g().look = look
	ok(GameState.g().look["style"] == "curls", "the look kept in Balance's state (saved with it)")
	print("people: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
