class_name TownDress
extends RefCounted
## A person dressed for their town (the Characters sheet's starting city), in their own clothes colour (the
## sheet's "Look: clothes colour"): the town's kit from its 3D module, then the top of the outfit and the kit's
## main garment tinted to the person's colour. Crystal and the Research Station wear the cold-weather outfit.

const DRESSERS := {"Acorn": "Acorn3D", "Cotyledon": "Cotyledon3D", "Ruby": "Ruby3D", "Capital": "Capital3D",
	"Bird": "Bird3D", "Tidal": "Tidal3D", "Basket": "Basket3D", "Coldspot": "Coldspot3D", "Pirate's Cove": "Cove3D"}


## The figure for someone in data/character_looks.json, dressed for their town.
static func figure(name: String) -> Node3D:
	var p: Dictionary = people().get(name, {})
	var look: Dictionary = Appearance.default_look()
	look.merge(p.get("look", {}), true)
	var town := String(p.get("town", "Good Road"))
	look["outfit"] = "crystal" if town in ["Crystal", "Research Station"] else "goodroad"
	var fig := Appearance.make(look)
	dress(fig, town, name.length(), Color(String(look.get("clothes_hex", "6b7d3a"))))
	return fig


static func dress(fig: Node3D, town: String, k: int, col: Color) -> void:
	match town:
		"Acorn":
			Acorn3D.dress(fig, k)
		"Cotyledon":
			Cotyledon3D.dress(fig, k)
		"Ruby":
			Ruby3D.dress(fig, k)
		"Capital":
			Capital3D.dress(fig, k)
		"Bird":
			Bird3D.dress(fig, k)
		"Tidal":
			Tidal3D.dress(fig, k)
		"Basket":
			Basket3D.dress(fig, k)
		"Coldspot":
			Coldspot3D.dress(fig, k)
		"Pirate's Cove":
			Cove3D.dress(fig, k)
	for mi in fig.find_children("*", "MeshInstance3D", true, false):    # their own colour on the outfit's top
		var n := String(mi.name)
		if n.begins_with("outfit_") and not "boot" in n and not "trousers" in n and not "_trim" in n:
			# the kit's knit is a mid grey (0.64): lift the colour to match, keeping its hue (an orange stays orange)
			var k2 := minf(1.0 / 0.64, 1.0 / maxf(maxf(col.r, col.g), maxf(col.b, 0.01)))
			Appearance._tint(mi, Color(col.r * k2, col.g * k2, col.b * k2))
	for kit in fig.get_children():                                       # and on the kit's main garment (a coat,
		if not String(kit.name).ends_with("Kit"):                       # a dress: its tallest piece), if it has one
			continue
		var main: MeshInstance3D = null
		for c in kit.get_children():
			var mi := c as MeshInstance3D
			if mi and mi.mesh is CylinderMesh and (mi.mesh as CylinderMesh).height >= 0.4 \
					and (main == null or (mi.mesh as CylinderMesh).height > (main.mesh as CylinderMesh).height):
				main = mi
		if main and main.material_override is BaseMaterial3D:
			var m := (main.material_override as BaseMaterial3D).duplicate() as BaseMaterial3D
			m.albedo_color = col
			main.material_override = m


static var _people: Dictionary = {}


static func people() -> Dictionary:
	if _people.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_looks.json"))
		_people = d.people if d else {}
	return _people
