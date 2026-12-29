class_name Appearance

extends RefCounted

## Hairstyles built as their own layers (Art-Assets garments.py hair_layer, owner 28 Dec 2026): put on in place of
## the kit's own mesh of that style
const LAYER_HAIR := ["bun", "braid", "bob", "ponytail", "spiked", "pixie", "straight", "curly", "curly_short", "half_up"]
## A person's look, on the new figures made from the approved 2D designs (owner, 17 Dec 2026; Art-Assets
## engine/people/kit.py): a body (female or male; thin, medium or large), a hair style (straight, braided,
## pixie, bun, ponytail, curly, short curls, or bald), a beard for men, the town's clothes (Good Road's
## knit turtleneck or Crystal's kuspuk), and colours: one of ten skin tones, hair, eyes, clothes, trousers.
## Each body is one model with every part on it; a look shows its parts and tints them.

const PAINTED := preload("res://shaders/painted_body.gdshader")
const BODIES := ["f_thin", "f_medium", "f_large", "m_thin", "m_medium", "m_large"]
const OPTIONS := {
	"body": BODIES,
	"hair_style": ["straight", "straight_framed", "braid", "pixie", "spiked", "bun", "ponytail", "curly", "curly_short", "half_up", "bald"],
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
		"curly_short": "short curls", "half_up": "half up", "braid": "braided", "goodroad": "Good Road", "crystal": "Crystal",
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
	root.set_meta("body", String(look.get("body", "f_medium")) if String(look.get("body", "")) in BODIES else "f_medium")
	root.set_meta("hair_style", String(look.get("hair_style", "straight")))
	apply(root, look)
	return root


## Show the look's parts and tint them.
static func apply(model: Node, look: Dictionary) -> void:
	var lk := default_look()
	lk.merge(look, true)
	var male := String(lk["body"]).begins_with("m")
	var body := _painted_body(model, lk)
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
			var part := _painted_part(n)
			if body and part != "":          # painted on the body now: the shell hides, its colour goes to the paint
				m.visible = false
				m.set_meta("paint", part)
				m.set_meta("paint_body", body)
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


## Which painted layer a garment shell is (owner, 26 Dec 2026: clothes that hug the body are painted on it):
## its shirt, trousers or boots; "" for the shapes that change the outline (the kuspuk's skirt and trim).
static func _painted_part(n: String) -> String:
	if "skirt" in n or "_trim" in n:
		return ""
	if "boot" in n:
		return "boot_col"
	if "trousers" in n:
		return "trouser_col"
	if n.ends_with("_top"):
		return "top_col"
	return ""


## The body's material as the layered paint (skin, the outfit's garments, an upper layer), if this body has
## its masks.
static func _painted_body(model: Node, lk: Dictionary) -> MeshInstance3D:
	var key := String(lk["body"]) if String(lk["body"]) in BODIES else "f_medium"
	var mask_path := "res://assets/people/kit/mask_%s_%s.png" % [key, lk["outfit"]]
	if not ResourceLoader.exists(mask_path):
		return null
	for mi in model.find_children("body*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var sm := m.get_surface_override_material(0) as ShaderMaterial
		if sm == null:
			var base := m.mesh.surface_get_material(0) as BaseMaterial3D
			sm = ShaderMaterial.new()
			sm.shader = PAINTED
			if base:
				sm.set_shader_parameter("skin_tex", base.albedo_texture)
			m.set_surface_override_material(0, sm)
		sm.set_shader_parameter("mask_tex", load(mask_path))
		sm.set_shader_parameter("boot_col", Color("4a3426") if lk["outfit"] == "goodroad" else Color("5a4230"))
		return m
	return null


## A colour as OKLab (lightness, green-red, blue-yellow): distances there match how different colours look.
static func oklab(c: Color) -> Vector3:
	var r := c.srgb_to_linear()
	var l := 0.4122214708 * r.r + 0.5363325363 * r.g + 0.0514459929 * r.b
	var m := 0.2119034982 * r.r + 0.6806995451 * r.g + 0.1073969566 * r.b
	var s := 0.0883024619 * r.r + 0.2817188376 * r.g + 0.6299787005 * r.b
	l = pow(maxf(l, 0.0), 1.0 / 3.0)
	m = pow(maxf(m, 0.0), 1.0 / 3.0)
	s = pow(maxf(s, 0.0), 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


## Clothes and hair accessories are never close to the skin or the hair colour (owner, 26 Dec 2026: "color
## will substantially differ from skin color and hair color"; Amber's bark-brown sweater melted into her
## skin): the colour as it is if it stands apart from every colour in `avoid`, else the nearest shade of it
## that does: lighter or darker first, then more saturated, then another hue.
## A shade chosen instead never reads as bare skin either (anyone's skin tone: a tan sweater on a dark-skinned
## person looked like no sweater).
static func distinct(c: Color, avoid: Array, min_d := 0.13) -> Color:
	var own := func(x: Color) -> float:
		var best := INF
		for a in avoid:
			best = minf(best, oklab(x).distance_to(oklab(a)))
		return best
	if own.call(c) >= min_d:                     # the sheet's colour stands apart from this person: keep it
		return c
	var far := func(x: Color) -> float:          # a shade chosen instead is not one that reads as anyone's skin
		var best: float = own.call(x)
		for sk in SKIN:
			best = minf(best, oklab(x).distance_to(oklab(sk)) * min_d / 0.07)
		return best
	var tries: Array[Color] = []
	# (never down to near-black: a black sweater on dark skin melted into it just the same)
	for dv in [0.25, -0.25, 0.4, -0.4, 0.55, -0.55]:
		tries.append(Color.from_hsv(c.h, c.s, clampf(c.v + dv, 0.28, 1.0)))
	for ds in [0.35, 0.5]:
		for dv in [0.2, -0.2]:
			tries.append(Color.from_hsv(c.h, clampf(c.s + ds, 0.0, 1.0), clampf(c.v + dv, 0.28, 1.0)))
	for dh in [0.08, -0.08, 0.17, -0.17, 0.33, 0.5]:
		tries.append(Color.from_hsv(fposmod(c.h + dh, 1.0), maxf(c.s, 0.45), clampf(c.v, 0.3, 0.9)))
	# and, when several colours must be avoided at once (dark skin, dark trousers), clearer shades all round
	for k in 12:
		for sv in [Vector2(0.6, 0.6), Vector2(0.5, 0.8), Vector2(0.75, 0.45)]:
			tries.append(Color.from_hsv(fposmod(c.h + k / 12.0, 1.0), sv.x, sv.y))
	# of the shades that stand apart, the one that changes the colour least and stands furthest apart
	var best := tries[tries.size() - 1]
	var score := -INF
	for t in tries:
		var f: float = far.call(t)
		if f >= min_d:
			var sc := f - 1.5 * oklab(t).distance_to(oklab(c))
			if sc > score:
				score = sc
				best = t
	return best


## Paint one of the body's garment layers ("top_col", "trouser_col", "boot_col") in a colour.
static func paint(fig: Node, part: String, c: Color) -> void:
	for mi in fig.find_children("outfit_*", "MeshInstance3D", true, false):
		if String(mi.get_meta("paint", "")) == part:
			_tint(mi, c)


## An upper layer painted over the body and its clothes (Acorn's vines: "vines"), for a figure from make().
## A button-down shirt painted on (its own detail, the top buttons open), and with coat true a long coat's body and
## sleeves over it in coat_col, open down the front (owner, 27 Dec 2026).
static func shirt(fig: Node, coat := false, coat_col := Color("6a4228")) -> void:
	var body_mi := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/extra_%s.png" % String(fig.get_meta("body", "f_medium"))
	if body_mi == null or not ResourceLoader.exists(path):
		return
	var sm := body_mi.get_surface_override_material(0) as ShaderMaterial
	if sm:
		sm.set_shader_parameter("extra_tex", load(path))
		sm.set_shader_parameter("shirt_mode", 1.0)
		sm.set_shader_parameter("coat_mode", 1.0 if coat else 0.0)
		sm.set_shader_parameter("coat_col", coat_col)


## A neckline painted on the top: "scoop" (a clean low U in front, the base of the neck behind) or "v" (owner,
## 27 Dec 2026).
static func neckline(fig: Node, kind: String) -> void:
	var body_mi := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/neck_%s.png" % String(fig.get_meta("body", "f_medium"))
	if body_mi == null or not ResourceLoader.exists(path):
		return
	var sm := body_mi.get_surface_override_material(0) as ShaderMaterial
	if sm:
		sm.set_shader_parameter("neck_tex", load(path))
		sm.set_shader_parameter("neck_mode", 2.0 if kind == "v" else 1.0)


## Under a long coat: the shirt painted only up to the coat's top edge, except in the coat's open front.
static func coat_neck(fig: Node) -> void:
	var body_mi := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/neck_%s.png" % String(fig.get_meta("body", "f_medium"))
	if body_mi == null or not ResourceLoader.exists(path):
		return
	var sm := body_mi.get_surface_override_material(0) as ShaderMaterial
	if sm:
		sm.set_shader_parameter("neck_tex", load(path))
		sm.set_shader_parameter("coat_neck", 1.0)


static func overlay(fig: Node, layer: String) -> void:
	var body_mi := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/%s_%s.png" % [layer, String(fig.get_meta("body", "f_medium"))]
	if body_mi == null or not ResourceLoader.exists(path):
		return
	var sm := body_mi.get_surface_override_material(0) as ShaderMaterial
	if sm:
		sm.set_shader_parameter("over_tex", load(path))
		sm.set_shader_parameter("use_over", 1.0)


static func _tint(m: MeshInstance3D, c: Color, vertex := true) -> void:
	if m.has_meta("paint"):                  # a garment painted on the body: its colour goes to the paint
		var b := m.get_meta("paint_body") as MeshInstance3D
		var sm := b.get_surface_override_material(0) as ShaderMaterial if b else null
		if sm:
			sm.set_shader_parameter(String(m.get_meta("paint")), c)
		return
	if m.name == "body" and m.get_surface_override_material(0) is ShaderMaterial:
		(m.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("skin_tint", c)
		return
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
