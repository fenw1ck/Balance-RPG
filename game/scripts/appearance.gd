class_name Appearance
extends RefCounted
## A person's look, from the human figure's parts (owner, 16 Dec 2026; docs/characters.md; Art-Assets
## engine/people/human.py): the hairline (round, bangs, a widow's peak, bald), a hair style, the chin
## (round, square, V), the mouth (plain, full, wide), and the colours of skin, hair, eyes and lips. The
## same parts make every character, and the player chooses their own on the New game form.

const MODEL := "res://assets/people/human.glb"
const OPTIONS := {
	"hairline": ["round", "bangs", "widows_peak", "bald"],
	"style": ["short", "bob", "bun", "long", "curls", "ponytail"],
	"chin": ["round", "square", "v"],
	"mouth": ["plain", "full", "wide"],
}
const SKIN := [Color("f1d3bd"), Color("e3b48f"), Color("c98f66"), Color("a86b45"), Color("7d4b2e"), Color("53311e")]
const HAIR := [Color("1d1410"), Color("3b2618"), Color("6e4526"), Color("a8652e"), Color("d6b071"), Color("8a2f1c"), Color("b9b4ad"), Color("efe7d8")]
const EYES := [Color("4a2e1a"), Color("2a1a10"), Color("5a7a3a"), Color("3d6e9a"), Color("7a6a4a"), Color("6a6e76")]
const LIPS := [Color("b87a70"), Color("a8605a"), Color("8e4a44"), Color("c98a80"), Color("6e3a34")]


static func default_look() -> Dictionary:
	return {"hairline": "round", "style": "short", "chin": "round", "mouth": "plain",
		"skin": 1, "hair": 1, "eyes": 0, "lips": 0}


static func label(feature: String, value: String) -> String:
	return {"widows_peak": "widow's peak", "v": "V", "plain": "plain"}.get(value, value)


## Dress a human model in a look: parts shown or hidden, blend shapes, colours.
static func apply(model: Node, look: Dictionary) -> void:
	var lk := default_look()
	lk.merge(look, true)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var n := String(m.name)
		if n.begins_with("hairline_"):
			m.visible = n == "hairline_" + String(lk["hairline"])
		elif n.begins_with("style_"):
			m.visible = n == "style_" + String(lk["style"]) and lk["hairline"] != "bald"
		if n == "head":
			_shape(m, "chin_square", 1.0 if lk["chin"] == "square" else 0.0)
			_shape(m, "chin_v", 1.0 if lk["chin"] == "v" else 0.0)
		if n == "head" or n.begins_with("lip_"):   # the head's skin wraps the lips, so it changes too
			_shape(m, "lips_full", 1.0 if lk["mouth"] == "full" else 0.0)
			_shape(m, "lips_wide", 1.0 if lk["mouth"] == "wide" else 0.0)
		for s in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(s)
			if base == null:
				continue
			var col = _colour_for(String(base.resource_name), lk)
			if col == null:
				continue
			var mat := m.get_surface_override_material(s)
			if mat == null:
				mat = base.duplicate()
				m.set_surface_override_material(s, mat)
			(mat as BaseMaterial3D).albedo_color = col


static func _colour_for(mat_name: String, lk: Dictionary):
	match mat_name:
		"skin":
			return SKIN[int(lk["skin"]) % SKIN.size()]
		"hair":
			return HAIR[int(lk["hair"]) % HAIR.size()]
		"brow_r", "brow_l":
			return HAIR[int(lk["hair"]) % HAIR.size()].darkened(0.25)
		"iris":
			return EYES[int(lk["eyes"]) % EYES.size()]
		"lips":
			return LIPS[int(lk["lips"]) % LIPS.size()]
	return null


static func _shape(m: MeshInstance3D, shape: String, value: float) -> void:
	var i := m.find_blend_shape_by_name(shape)
	if i >= 0:
		m.set_blend_shape_value(i, value)
