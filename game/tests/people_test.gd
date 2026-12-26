extends SceneTree
## Headless check: godot --headless --path game -s tests/people_test.gd
## The character creator on the new figures (owner, 17 Dec 2026; Art-Assets engine/people/kit.py): six
## bodies, each with every hair style, beards for men and the town clothes; a look shows its parts and tints
## them (ten skin tones), the figure idles; the look is kept in the game's state.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _mesh(m: Node, prefix: String) -> Array:
	return m.find_children(prefix + "*", "MeshInstance3D", true, false)


func _initialize():
	for b in Appearance.BODIES:
		ok(ResourceLoader.exists("res://assets/people/kit/body_%s.glb" % b), "the %s body is in the kit" % b)
	var look := {"body": "m_large", "hair_style": "curly_short", "beard": "short", "outfit": "crystal", "skin": 8, "hair": 3, "eyes": 5, "clothes": 4}
	var f := Appearance.make(look)
	root.add_child(f)
	var shown := func(prefix: String) -> bool: return _mesh(f, prefix).any(func(m): return (m as MeshInstance3D).visible)
	ok(shown.call("hair_curly_short_") and not shown.call("hair_braid_") and not shown.call("hair_straight_"), "only the chosen hair style shows")
	ok(shown.call("beard_short_") and not shown.call("beard_full_"), "the short beard, not the full one")
	ok(shown.call("outfit_crystal_") and not shown.call("outfit_goodroad_"), "Crystal's kuspuk, not Good Road's sweater")
	var body: MeshInstance3D = _mesh(f, "body")[0]
	var bm := body.get_surface_override_material(0) as ShaderMaterial
	ok(bm != null and bm.get_shader_parameter("skin_tint") == Appearance.SKIN[8], "the skin is the ninth tone of the range")
	# the clothes that hug the body are painted on it (owner, 26 Dec 2026): the shells hide, the kuspuk's skirt stays
	ok(not shown.call("outfit_crystal_top") and not shown.call("outfit_crystal_trousers") and not shown.call("outfit_crystal_boot"),
		"the shirt, trousers and boots are painted on the body")
	ok(shown.call("outfit_crystal_kuspuk_skirt"), "the kuspuk's skirt is still its own shape")
	ok(bm != null and bm.get_shader_parameter("mask_tex") != null, "the body has its outfit's mask")
	var hair: MeshInstance3D = _mesh(f, "hair_curly_short_")[0]
	ok((hair.get_surface_override_material(0) as BaseMaterial3D).albedo_color == Appearance.HAIR[3], "the hair is tinted")
	var ap: AnimationPlayer = f.find_children("*", "AnimationPlayer", true, false)[0]
	ok(ap.is_playing() and ap.current_animation == "idle", "the figure idles")
	Appearance.apply(f, {"body": "m_large", "hair_style": "bald", "beard": "none"})
	ok(not shown.call("hair_") and not shown.call("beard_"), "bald and clean-shaven")
	var g := Appearance.make({"body": "f_thin", "beard": "full"})
	root.add_child(g)
	ok(not _mesh(g, "beard_").any(func(m): return (m as MeshInstance3D).visible), "no beards on the female bodies")
	GameState.g().look = look
	ok(GameState.g().look["body"] == "m_large", "the look is kept")
	print("people: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
