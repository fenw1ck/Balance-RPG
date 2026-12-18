class_name Appearance
extends RefCounted
## A person's look, on the new figures made from the approved 2D designs (owner, 17 Dec 2026; Art-Assets
## engine/people/kit.py): a body (female or male; thin, medium or large), a hair style (straight, braided,
## pixie, bun, ponytail, curly, short curls, or bald), a beard for men, the town's clothes (Good Road's
## knit turtleneck or Crystal's kuspuk), and colours: one of ten skin tones, hair, eyes, clothes, trousers.
## Each body is one model with every part on it; a look shows its parts and tints them.

const BODIES := ["f_thin", "f_medium", "f_large", "m_thin", "m_medium", "m_large"]
const OPTIONS := {
	"body": BODIES,
	"hair_style": ["straight", "braid", "pixie", "spiked", "bun", "ponytail", "curly", "curly_short", "bald"],
	"beard": ["none", "short", "full"],
	"outfit": ["goodroad", "crystal"],
}
## The range of skin tones, light to deep, warm throughout (owner: "set a range of skin tones").
const SKIN := [Color("f0c8a8"), Color("e8b996"), Color("dca783"), Color("cf9670"), Color("bf8460"),
	Color("a96f4c"), Color("93603f"), Color("7a4c31"), Color("623b26"), Color("4b2c1d")]
const HAIR := [Color("22191a"), Color("3e2a20"), Color("6b4429"), Color("8e3b22"), Color("b4602d"),
	Color("d9b166"), Color("9a958f"), Color("e9e6df")]
const EYE_NAMES := ["brown", "dark", "hazel", "amber", "green", "blue", "grey"]
const EYES := [Color("5a3a1e"), Color("2b1d14"), Color("7c6a2a"), Color("a8691e"), Color("3f7a4a"), Color("3f74b4"), Color("6b7b88")]
const CLOTHES := [Color("6b7d3a"), Color("2f4560"), Color("a8742a"), Color("8e2a2a"), Color("3f7a4a"), Color("4f6a8a"),
	Color("e8dcc4"), Color("5a4a3a")]
const TROUSERS := [Color("3b3a3a"), Color("2f3540"), Color("4f6a8a"), Color("5a4a3a"), Color("4d3b52")]


static func default_look() -> Dictionary:
	return {"body": "f_medium", "hair_style": "straight", "beard": "none", "outfit": "goodroad",
		"skin": 3, "hair": 2, "eyes": 0, "clothes": 0, "trousers": 0}


static func label(feature: String, value: String) -> String:
	return {"f_thin": "female, thin", "f_medium": "female, medium", "f_large": "female, large",
		"m_thin": "male, thin", "m_medium": "male, medium", "m_large": "male, large",
		"curly_short": "short curls", "braid": "braided", "goodroad": "Good Road", "crystal": "Crystal",
		"none": "none"}.get(value, value)


static func model_path(look: Dictionary) -> String:
	var b := String(look.get("body", "f_medium"))
	return "res://assets/people/kit/body_%s.glb" % (b if b in BODIES else "f_medium")


## A figure for a look: its body's model, idling (the cast's animations), dressed and tinted.
static func make(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Figure"
	var path := model_path(look)
	var model: Node3D = load(path).instantiate() if ResourceLoader.exists(path) else Node3D.new()
	model.rotation.y = PI
	root.add_child(model)
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	model.add_child(ap)
	ap.add_animation_library("", CastMember.library())
	if ap.has_animation("idle"):
		ap.play("idle")
	apply(root, look)
	return root


## Show the look's parts and tint them.
static func apply(model: Node, look: Dictionary) -> void:
	var lk := default_look()
	lk.merge(look, true)
	var male := String(lk["body"]).begins_with("m")
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var n := String(m.name)
		var tint := Color(-1, 0, 0)
		if n == "body" or n.begins_with("body"):
			tint = SKIN[clampi(int(lk["skin"]), 0, SKIN.size() - 1)]
		elif n.begins_with("eyes"):
			_eye(m, EYE_NAMES[clampi(int(lk["eyes"]), 0, EYE_NAMES.size() - 1)])
		elif n.begins_with("hair_"):
			m.visible = _style_of(n) == lk["hair_style"]       # the longest match: "curly" is not "curly_short"
			tint = HAIR[clampi(int(lk["hair"]), 0, HAIR.size() - 1)]
		elif n.begins_with("beard_"):
			m.visible = male and n.begins_with("beard_%s_" % lk["beard"])
			tint = HAIR[clampi(int(lk["hair"]), 0, HAIR.size() - 1)]
		elif n.begins_with("outfit_"):
			m.visible = n.begins_with("outfit_%s_" % lk["outfit"])
			if "trousers" in n:
				tint = TROUSERS[clampi(int(lk["trousers"]), 0, TROUSERS.size() - 1)]
			elif not "boot" in n and not "_trim" in n:     # a kuspuk's trim keeps its own colours
				# the kit's garments are a mid grey (0.64) so their knit shows lighter: lift the tint to match
				var cc: Color = CLOTHES[clampi(int(lk["clothes"]), 0, CLOTHES.size() - 1)]
				tint = Color(minf(cc.r / 0.64, 1.0), minf(cc.g / 0.64, 1.0), minf(cc.b / 0.64, 1.0))
				if "skirt" in n:
					# a kuspuk's skirt is plain (its grey is a vertex colour, not the top's knit texture): the
					# clothes colour itself, so it matches the top
					_tint(m, cc, false)
					tint = Color(-1, 0, 0)
		if tint.r >= 0.0:
			_tint(m, tint)


static func _tint(m: MeshInstance3D, c: Color, vertex := true) -> void:
	if m.mesh == null:
		return
	for s in m.mesh.get_surface_count():
		var base := m.mesh.surface_get_material(s) as BaseMaterial3D
		if base == null:
			continue
		var mat := base.duplicate() as BaseMaterial3D
		mat.albedo_color = c
		if m.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR:
			CastMember.srgb_colours(m.mesh)
			mat.vertex_color_use_as_albedo = vertex
		m.set_surface_override_material(s, mat)


static func _eye(m: MeshInstance3D, colour: String) -> void:
	var tex := load("res://assets/people/kit/eye_%s.png" % colour) as Texture2D
	if tex == null or m.mesh == null:
		return
	for s in m.mesh.get_surface_count():
		var base := m.mesh.surface_get_material(s) as BaseMaterial3D
		if base == null:
			continue
		var mat := base.duplicate() as BaseMaterial3D
		mat.albedo_texture = tex
		m.set_surface_override_material(s, mat)


static func _style_of(n: String) -> String:
	var best := ""
	for st in OPTIONS["hair_style"]:
		if n.begins_with("hair_%s_" % st) and st.length() > best.length():
			best = st
	return best
