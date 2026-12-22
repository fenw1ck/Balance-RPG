class_name PackLook
## The free packs given one look (owner, 22 Dec 2026: "make the assets from different locations seem to fit
## together better with color palette"). Every pack material becomes shaders/pack_toon.gdshader: toon light,
## no shine, and its colour pulled onto the biome's two-tone ramp for that kind of material. Biomes follow the
## 60-30-10 rule: the blocking mass (forest, cliffs) is dark and cool, the ground light, the accents
## (paths, people, things to pick up) keep their own colours.
##
## Packs live in assets/packs (Art-Assets engine/packs/convert.py; credits in data/credits.json). A nature
## pack holds its variants side by side; meshes() returns one mesh per variant, base at the origin.

const SHADER := preload("res://shaders/pack_toon.gdshader")

const PINES := "res://assets/packs/pines.glb"
const BIRCHES := "res://assets/packs/birches.glb"
const DEAD_TREES := "res://assets/packs/dead_trees.glb"
const ROCKS := "res://assets/packs/rocks.glb"
const BUSHES := "res://assets/packs/bushes.glb"
const GRASS := "res://assets/packs/grass.glb"
const HOUSES := "res://assets/packs/houses.glb"          # KayKit Medieval Hexagon Pack (CC0): a hex tile across
const TOWN_PROPS := "res://assets/packs/town_props.glb"
const MOUNTAINS := "res://assets/packs/mountains.glb"

## biome -> material kind -> [dark, light, ramp]
const BIOMES := {
	"arctic": {
		"foliage": [Color("10241f"), Color("2f5246"), 1.0],    # black spruce: the 60, dark and cool
		"bark": [Color("231a16"), Color("4a3a30"), 1.0],
		"birch_bark": [Color("8f8a84"), Color("f1eee6"), 1.0],
		"birch_leaves": [Color("4a3238"), Color("8a6a62"), 1.0],   # winter twigs, purple-brown
		"rock": [Color("3a4148"), Color("8c96a2"), 1.0],
		"grass": [Color("5d6a55"), Color("a9b49a"), 1.0],
	},
	"station": {
		"foliage": [Color("0e2020"), Color("29463f"), 1.0],
		"bark": [Color("1f1916"), Color("43362e"), 1.0],
		"birch_bark": [Color("8f8a84"), Color("eeeae2"), 1.0],
		"birch_leaves": [Color("40303a"), Color("7a5e60"), 1.0],
		"rock": [Color("2c4a66"), Color("8fb4d4"), 1.0],       # blue ice cliffs: darker than the snow (the 60 against the 30)
		"grass": [Color("56625a"), Color("9aa898"), 1.0],
	},
	"temperate": {
		"foliage": [Color("1c3a1e"), Color("6a9a4a"), 1.0],
		"bark": [Color("2e2218"), Color("6a5038"), 1.0],
		"birch_bark": [Color("9a958c"), Color("f0ece2"), 1.0],
		"birch_leaves": [Color("4a6a2a"), Color("b4c86a"), 1.0],
		"rock": [Color("4a4842"), Color("a8a296"), 1.0],
		"grass": [Color("3a5a24"), Color("8ab04a"), 1.0],
	},
}

static var _mats := {}       # "biome/material name" -> ShaderMaterial
static var _meshes := {}     # "biome/path" -> [Mesh]


static func kind_of(mat_name: String, path := "") -> String:
	var n := mat_name.to_lower()
	var birch := path.contains("birch") or n.contains("birch")
	if n.contains("rock"):
		return "rock"
	if n.contains("grass"):
		return "grass"
	if n.contains("leaves") or n.contains("bush"):
		return "birch_leaves" if birch else "foliage"
	if n.contains("bark") or n.contains("trunk"):
		return "birch_bark" if birch else "bark"
	return ""


## A pack material in the shared finish. ramp 0 keeps the model's own colours (the animals).
static func material(src: Material, biome: String, kind := "", ramp := -1.0) -> ShaderMaterial:
	var key := "%s/%d/%s/%d" % [biome, src.get_instance_id() if src else 0, kind, int(ramp * 100)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var sm := src as BaseMaterial3D
	if sm:
		m.set_shader_parameter("base", sm.albedo_color)
		if sm.albedo_texture:
			m.set_shader_parameter("tex", sm.albedo_texture)
			m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("cut", sm.alpha_scissor_threshold if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.02)
	var pal: Dictionary = BIOMES.get(biome, BIOMES["arctic"])
	if kind != "" and pal.has(kind):
		var p: Array = pal[kind]
		m.set_shader_parameter("dark", p[0])
		m.set_shader_parameter("light", p[1])
		m.set_shader_parameter("ramp", p[2] if ramp < 0.0 else ramp)
	else:
		m.set_shader_parameter("ramp", 0.0 if ramp < 0.0 else ramp)
	_mats[key] = m
	return m


## One mesh per variant in a nature pack, in the biome's finish (cached; meshes are shared).
static func meshes(path: String, biome := "arctic") -> Array:
	var key := biome + "/" + path
	if _meshes.has(key):
		return _meshes[key]
	var out := []
	var packed = load(path)
	if packed == null:
		push_warning("missing pack " + path)
		return out
	var root: Node = packed.instantiate()
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = (c as MeshInstance3D).mesh
		var mesh := ArrayMesh.new()
		for si in src.get_surface_count():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(si))
			var sm := src.surface_get_material(si)
			mesh.surface_set_material(si, material(sm, biome, kind_of(sm.resource_name if sm else "", path)))
		mesh.resource_name = c.name
		out.append(mesh)
	root.free()
	_meshes[key] = out
	return out


## A single variant as a node (variant wraps round), for one-off trees and rocks.
static func piece(path: String, variant := 0, biome := "arctic") -> MeshInstance3D:
	var ms := meshes(path, biome)
	var mi := MeshInstance3D.new()
	if not ms.is_empty():
		mi.mesh = ms[posmod(variant, ms.size())]
	return mi


## Give an instanced scene (an animal, a prop) the shared finish; ramp 0 keeps its own colours.
static func apply(node: Node, biome := "arctic", ramp := 0.0) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for si in m.get_surface_count():
			var sm := m.surface_get_material(si)
			(mi as MeshInstance3D).set_surface_override_material(si, material(sm, biome, kind_of(sm.resource_name if sm else ""), ramp))


## A backdrop that closes the view (owner, 22 Dec 2026: "buildings, mountains, cliffs block out the long view
## more of the time"): a ring of rock blocks, with spruce in front where `pines` > 0, round `centre` between
## radius `r0` and `r1`, over the arc from `a0` to `a1` (radians; 0 is +X, PI/2 is +Z). Height runs from `h0`
## to `h1` m and dips to `low` x where the arc's angle is near `low_at` (a lower side the eye can rest on).
## One MultiMesh per variant; no shadows (big and far). Returns the node.
static func ring(parent: Node, centre: Vector3, r0: float, r1: float, a0: float, a1: float, biome := "arctic",
		seed := 1, h0 := 7.0, h1 := 14.0, pines := 0.6, low := 1.0, low_at := INF) -> Node3D:
	var rocks := meshes(ROCKS, biome)
	var trees := meshes(PINES, biome).filter(func(m): return m.resource_name != "PineTree_4")
	var node := Node3D.new()
	node.name = "Backdrop"
	parent.add_child(node)
	if rocks.is_empty():
		return node
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var per := {}
	var arc := (a1 - a0) * (r0 + r1) * 0.5
	var n := int(arc / 3.2)
	for i in n:
		var a := lerpf(a0, a1, (float(i) + r.randf()) / n)
		var dist := r.randf_range(r0, r1)
		var p := centre + Vector3(cos(a), 0, sin(a)) * dist
		var h := r.randf_range(h0, h1)
		if low_at != INF:
			var d := absf(angle_difference(a, low_at))
			h *= lerpf(low, 1.0, clampf(d / 0.9, 0.0, 1.0))
		var m: Mesh = rocks[r.randi() % rocks.size()]
		var w := h * r.randf_range(0.8, 1.2)
		per[m] = per.get(m, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(w, h, w)), p - Vector3(0, 0.4, 0))]
		if not trees.is_empty() and r.randf() < pines:
			var tp := centre + Vector3(cos(a), 0, sin(a)) * (r0 - r.randf_range(1.5, 5.0))
			var tm: Mesh = trees[r.randi() % trees.size()]
			per[tm] = per.get(tm, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.1, 1.7)), tp)]
	for m in per:
		var list: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
	return node
