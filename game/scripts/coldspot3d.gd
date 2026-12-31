class_name Coldspot3D
extends RefCounted
## Coldspot in 3D, from the owner's notes (docs/world.md; the mock-ups in Art-Assets wireframes-rpg/towns3.js and
## towns4.js): one great, intricate temple front carved shallowly into the glacier's ice over generations, in the
## spirit of Al-Khazneh at Petra; massive doors at ground level into the great hall. Inside the blast's radius
## the town is broken; homes outside it are carved into the ice with dogleg entrances, light reflected deep into
## the ice. Clothes: wide skirts with aprons and a ribbon at the bottom edge.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const ICE := Color("bcdcea")
const ICE_DEEP := Color("7fb0cc")
const ICE_LIT := Color("dff2fa")
const GLOW := Color("bff0ff")
const DOOR := Color("3a4a5a")


## The glacier: ice cliffs over every "wall" tile, taller toward the back, with deep blue cracks.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	node.add_child(ice_walls(cd, 9.0, 20.0))


## Ice blocks over a chunk's wall tiles (the glacier, the passage's broken ice): one mesh.
static func ice_walls(cd: ChunkData, low: float, high: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in ChunkData.N:
		for x in ChunkData.N:
			if cd.tiles[y][x] != "wall":
				continue
			var h := lerpf(high, low, float(y) / ChunkData.N) + 3.0 * sin(x * 1.7 + y * 0.9)
			h = maxf(2.0, h)
			var col := ICE.lerp(ICE_DEEP, 0.15 * float((x * 5 + y * 3) % 4))
			_column(st, Vector3(x, 0, y), h, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Ice"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.25
	mi.material_override = m
	return mi


static func _column(st: SurfaceTool, at: Vector3, h: float, col: Color) -> void:
	st.set_color(col)
	var c := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]
	for i in 4:
		var a: Vector3 = at + c[i]
		var b: Vector3 = at + c[(i + 1) % 4]
		for p in [a, b, b + Vector3(0, h, 0), a, b + Vector3(0, h, 0), a + Vector3(0, h, 0)]:
			st.add_vertex(p)
	st.set_color(col.lightened(0.2))
	for p in [at + Vector3(0, h, 0), at + Vector3(1, h, 1), at + Vector3(1, h, 0), at + Vector3(0, h, 0), at + Vector3(0, h, 1), at + Vector3(1, h, 1)]:
		st.add_vertex(p)


## The great front, carved shallowly into the ice: a lower storey of columns with a pediment over the massive
## doors, an upper storey with a round tholos between two half-pediments, carved figures between the columns,
## light glowing from within. Width w, front at +z, standing on the ground at the glacier's face.
static func temple(w: float, d: float, h: float) -> Node3D:
	var n := Node3D.new()
	var back := A.box(Vector3(w, h, d), ICE, Vector3(0, h * 0.5, 0))
	back.name = "Walls"
	n.add_child(back)
	var f := d * 0.5 + 0.05
	var lower := h * 0.48
	# the lower storey: six columns, a pediment, the doors
	for i in 6:
		var x := -w * 0.4 + i * w * 0.16
		var col := A.cyl(0.45, 0.5, lower - 1.0, ICE_LIT, 12)
		col.position = Vector3(x, (lower - 1.0) * 0.5 + 0.3, f + 0.4)
		n.add_child(col)
		n.add_child(A.box(Vector3(1.3, 0.4, 1.0), ICE_LIT, Vector3(x, lower - 0.6, f + 0.4)))   # capitals
		n.add_child(A.box(Vector3(1.3, 0.3, 1.0), ICE_LIT, Vector3(x, 0.15, f + 0.4)))          # bases
	n.add_child(A.box(Vector3(w * 0.9, 0.8, 1.2), ICE_LIT, Vector3(0, lower - 0.1, f + 0.4)))       # the entablature
	var ped := Crystal3D._prism(w * 0.55, 1.0, 2.6, ICE_LIT)
	ped.position = Vector3(0, lower + 0.3, f + 0.4)
	n.add_child(ped)
	n.add_child(A.box(Vector3(w * 0.16, lower * 0.72, 0.3), DOOR, Vector3(0, lower * 0.36, f + 0.1)))       # the doors
	n.add_child(A.box(Vector3(0.08, lower * 0.72, 0.32), Color("8ab0c8"), Vector3(0, lower * 0.36, f + 0.12)))
	var lit := A.box(Vector3(w * 0.14, 0.4, 0.2), GLOW, Vector3(0, lower * 0.74, f + 0.15))           # light from the hall
	lit.material_override = A.mat(GLOW, 0.8)
	n.add_child(lit)
	# the upper storey: the tholos (a round temple) between two half-pediments, with its own columns and cone
	var up := lower + 3.0
	var thol := A.cyl(w * 0.1, w * 0.1, h - up - 2.5, ICE_LIT, 16)
	thol.position = Vector3(0, up + (h - up - 2.5) * 0.5, f - 0.1)
	n.add_child(thol)
	for i in 5:
		var a := -0.9 + i * 0.45
		var col := A.cyl(0.25, 0.28, h - up - 2.5, ICE, 10)
		col.position = Vector3(sin(a) * w * 0.11, up + (h - up - 2.5) * 0.5, f - 0.1 + cos(a) * w * 0.11)
		n.add_child(col)
	var cone := A.cyl(0.0, w * 0.12, 2.0, ICE_LIT, 16)
	cone.position = Vector3(0, h - 1.5, f - 0.1)
	n.add_child(cone)
	n.add_child(A.ball(0.5, ICE_LIT, Vector3(0, h - 0.3, f - 0.1)))                                   # the urn on top
	for s in [-1.0, 1.0]:
		var half := Crystal3D._prism(w * 0.3, 1.0, 2.0, ICE_LIT)
		half.position = Vector3(s * w * 0.32, up + 2.2, f + 0.2)
		n.add_child(half)
		for i in 2:
			var col := A.cyl(0.3, 0.32, 3.6, ICE_LIT, 10)
			col.position = Vector3(s * (w * 0.22 + i * w * 0.16), up + 0.3, f + 0.3)
			n.add_child(col)
		for i in 2:                                   # carved figures between the lower columns
			var fig := A.ball(0.45, ICE_DEEP, Vector3(s * (w * 0.32 - i * w * 0.16) + s * w * 0.08, lower * 0.5, f + 0.3))
			fig.scale = Vector3(0.6, 2.4, 0.4)
			n.add_child(fig)
	return n


## A home carved into the ice, outside the blast's reach: a dogleg entrance (you step in, turn, step on) so the
## cold stays out, and light reflected deep inside. Front at +z.
static func ice_home(w: float, d: float, h: float, k: int) -> Node3D:
	var n := Node3D.new()
	var body := A.box(Vector3(w, h, d), ICE, Vector3(0, h * 0.5, 0))
	body.name = "Walls"
	n.add_child(body)
	n.add_child(A.box(Vector3(1.2, 2.1, 0.6), ICE_LIT, Vector3(-w * 0.2, 1.05, d * 0.5 + 0.3)))      # the porch wall
	n.add_child(A.box(Vector3(1.0, 2.0, 0.1), DOOR, Vector3(w * 0.1, 1.0, d * 0.5 + 0.02)))           # the turned door
	var glow := A.box(Vector3(0.7, 0.7, 0.1), GLOW, Vector3(w * 0.3, h * 0.6, d * 0.5 + 0.02))
	glow.material_override = A.mat(GLOW, 0.6)
	n.add_child(glow)
	return n


## The blast's broken ground: shattered ice heaved up round a dark scorch.
static func crater(w: float, d: float) -> Node3D:
	var n := Node3D.new()
	var scorch := A.cyl(w * 0.45, w * 0.5, 0.06, Color("4a4a50"), 16)
	scorch.position.y = 0.03
	n.add_child(scorch)
	for i in 14:
		var a := TAU * i / 14.0
		var shard := A.box(Vector3(0.8, 1.2 + (i % 4) * 0.5, 0.4), ICE.darkened(0.1 * (i % 3)), Vector3(cos(a) * w * 0.5, 0.5, sin(a) * d * 0.5))
		shard.rotation = Vector3(0.3 * sin(i), a, 0.5 * cos(i * 1.3))
		n.add_child(shard)
	return n


## Coldspot's clothes: wide skirts with aprons and a ribbon round the bottom edge.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "ColdspotKit"
	fig.add_child(kit)
	# close to the body (owner, 26 Dec 2026): a bell skirt fitted at the waist, its ribbon and the apron on it
	var sc: Color = [Color("3a5a8a"), Color("8a2f3a"), Color("2f6a4a"), Color("5a3a6a")][k % 4]
	fig.set_meta("legs_under", true)              # (the stance as the sewn skirt was fitted on)
	# all sewn (owner, 29 Dec 2026): the warm top, the bell skirt, its ribbon and the apron on it
	TownDress.sewn(fig, [["warmtop", Color("e8e0d0")], ["bellskirt", sc],
		["ribbon", [Color("e8c040"), Color("f4f0e8"), Color("e85a6a")][k % 3]], ["apronbib", Color("f2ece0")], ["apron", Color("f2ece0")],
		["aprontie", Color("f2ece0")], ["apronbow", Color("f2ece0")]])
	# (a band at the end of each sleeve, where the owner chose one for this person: Ember, 30 Dec 2026)
	if (fig.get_meta("state_worn", {}) as Dictionary).has("cuffband"):
		TownDress.sewn(fig, [["cuffband", "#947b29"]])
	# (owner, 30 Dec 2026: the apron its own garment, anyone's: a square bib with a halter neck, pockets)
	TownDress.sewn_hair(fig)
	fig.set_meta("wear", "warm top; bell skirt with a ribbon at the hem; apron with a bib, halter neck, pockets and a waist tie in a bow")
	Appearance.paint(fig, "top_col", Color("e8e0d0"))                                                 # a warm top
