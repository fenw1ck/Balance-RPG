class_name Cotyledon3D
extends RefCounted
## Cotyledon in 3D, from the owner's notes (docs/world.md; 22 Dec 2026): stucco houses with hanging gardens:
## planted roofs with flowers, window boxes at every window, vines down every wall; the silhouette is nothing like
## a basic home. The classic farm town: a market on the square, the fields of wheat, pens and hay by the dairy.
## Clothes: tunics with lots of pockets (Cotyledon clothes give the wearer 10 extra item slots), or overalls.
## Built over the 2D layout (scripts/chunk_data.gd cotyledon()).

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const STUCCO := [Color("eadcc0"), Color("e8c9a0"), Color("dcb48c"), Color("f0e2cc"), Color("e2bca8")]
const TERRACOTTA := Color("b8643e")
const SOIL := Color("6a4a30")
const LEAF := Color("5f8f3e")
const LEAF_DARK := Color("3f6a2a")
const WOOD := Color("7a5636")
const WHEAT := Color("d8b44a")
const FLOWERS := [Color("e8566a"), Color("f2c94c"), Color("f4f0e8"), Color("b77ad8"), Color("ff8a3d"), Color("6fa8ff")]
const AWNINGS := [Color("c8463a"), Color("3f7fb0"), Color("e0a83a"), Color("4f8f5a")]


## The whole town's extras over the 2D layout: the market on the square, the wheat, pens and hay by the dairy.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "CotyledonTown"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	var px := float(ChunkData.PATH_X)
	var py := float(ChunkData.PATH_Y)
	var ground := func(x: float, z: float) -> float: return v.height(gx + int(x), gy + int(z))
	# the market: stalls round the edge of the square, each with a striped awning and its produce
	var market := Node3D.new()
	market.name = "Market"
	town.add_child(market)
	var spots := [Vector2(px - 4.0, py - 2.6), Vector2(px - 1.5, py - 2.6), Vector2(px + 3.5, py - 2.6),
		Vector2(px - 4.0, py + 3.0), Vector2(px + 1.0, py + 3.0), Vector2(px + 4.0, py + 3.0)]
	for i in spots.size():
		var p: Vector2 = spots[i]
		var st := stall(i)
		st.position = Vector3(p.x, ground.call(p.x, p.y), p.y)
		st.rotation.y = 0.0 if p.y < py else PI
		st.name = "Stall_%d" % i
		market.add_child(st)
	# a fountain in the middle of the square with a planted rim
	var fountain := Node3D.new()
	fountain.name = "Fountain"
	fountain.add_child(A.cyl(1.1, 1.2, 0.5, STUCCO[0], 16))
	fountain.get_child(0).position.y = 0.25
	var water := A.cyl(0.95, 0.95, 0.05, Color("6aa8c8"), 16)
	water.position.y = 0.47
	fountain.add_child(water)
	fountain.add_child(A.cyl(0.12, 0.16, 1.2, STUCCO[0], 8))
	fountain.get_child(2).position.y = 0.9
	for k in 10:
		var a := TAU * float(k) / 10.0
		fountain.add_child(A.ball(0.12, FLOWERS[k % FLOWERS.size()], Vector3(cos(a) * 1.15, 0.55, sin(a) * 1.15)))
	fountain.position = Vector3(px + 0.5, ground.call(px, py), py + 0.5)
	town.add_child(fountain)
	# the wheat: rows of golden stalks over every field tile (one multimesh for the lot)
	var stalks: Array[Transform3D] = []
	for y in ChunkData.N:
		for x in ChunkData.N:
			if cd.tiles[y][x] != "field":
				continue
			for k in 6:
				var ox := 0.15 + 0.7 * float(k % 3) / 2.0 + 0.05 * sin(float(x * 7 + y * 3 + k))
				var oz := 0.25 + 0.5 * float(k / 3)
				var h := 0.75 + 0.15 * sin(float(x * 3 + y * 5 + k * 2))
				var t := Transform3D(Basis().scaled(Vector3(1, h, 1)).rotated(Vector3(0, 1, 0), float(k)), Vector3(x + ox, ground.call(x, y), y + oz))
				stalks.append(t)
	if not stalks.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = wheat_tuft()
		mm.instance_count = stalks.size()
		for i in stalks.size():
			mm.set_instance_transform(i, stalks[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "Wheat"
		town.add_child(mmi)
	# pens and hay by the dairy (or the seed store, where the dairy didn't fit)
	var by := {}
	for t in cd.things:
		if t.kind == "house":
			by[String(t.name)] = t
	var host: Dictionary = by.get("the dairy", by.get("the seed store", by.values()[0] if not by.is_empty() else {}))
	if not host.is_empty():
		var pen := pens()
		var side := 1.0 if host.x + host.w + 5 < ChunkData.N else -1.0
		var px2: float = host.x + host.w + 2.5 if side > 0 else host.x - 2.5
		pen.position = Vector3(px2, ground.call(px2, host.y), host.y + 1.5)
		pen.name = "Pens"
		town.add_child(pen)


## A Cotyledon house: rounded stucco walls, arched door and windows, window boxes full of flowers at every
## window, vines down the walls, and a planted roof (a garden on top: soil, grass, flowers, a little tree).
static func house(w: float, d: float, k: int, label: String) -> Node3D:
	var n := Node3D.new()
	var col: Color = STUCCO[k % STUCCO.size()]
	var h := 3.2 if label != "the dairy" else 3.8
	var walls := A.box(Vector3(w, h, d), col, Vector3(0, h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	n.add_child(A.box(Vector3(w + 0.2, 0.25, d + 0.2), TERRACOTTA, Vector3(0, h + 0.12, 0)))      # the roof's lip
	var soil := A.box(Vector3(w - 0.2, 0.2, d - 0.2), SOIL, Vector3(0, h + 0.3, 0))
	soil.name = "RoofGarden"
	n.add_child(soil)
	for i in 14:                                             # the garden on the roof
		var x := (fmod(float(i) * 0.618, 1.0) - 0.5) * (w - 0.8)
		var z := (fmod(float(i) * 0.371 + 0.2, 1.0) - 0.5) * (d - 0.8)
		if i % 3 == 0:
			n.add_child(A.ball(0.35 + 0.1 * float(i % 2), LEAF if i % 2 else LEAF_DARK, Vector3(x, h + 0.55, z)))
		else:
			n.add_child(A.cyl(0.0, 0.18, 0.45, LEAF, 6))
			n.get_child(-1).position = Vector3(x, h + 0.6, z)
			n.add_child(A.ball(0.09, FLOWERS[(i + k) % FLOWERS.size()], Vector3(x, h + 0.86, z)))
	var tree := Node3D.new()                                 # a little tree in a corner of the roof
	tree.add_child(A.cyl(0.06, 0.09, 1.2, WOOD, 6))
	tree.get_child(0).position.y = 0.6
	tree.add_child(A.ball(0.6, LEAF_DARK, Vector3(0, 1.4, 0)))
	tree.position = Vector3(w * 0.3, h + 0.4, -d * 0.25)
	n.add_child(tree)
	# the front (+z): an arched door, windows with boxes, vines
	var front := d * 0.5 + 0.02
	n.add_child(A.box(Vector3(0.9, 1.7, 0.06), WOOD, Vector3(-w * 0.15, 0.85, front)))
	n.add_child(A.cyl(0.45, 0.45, 0.06, WOOD, 12))
	n.get_child(-1).rotation.x = PI * 0.5
	n.get_child(-1).position = Vector3(-w * 0.15, 1.7, front)
	var wins := [Vector3(w * 0.25, 1.4, front), Vector3(-w * 0.35, 2.4, front), Vector3(w * 0.1, 2.4, front), Vector3(w * 0.35, 2.4, front)]
	for i in wins.size():
		var p: Vector3 = wins[i]
		if p.y > h - 0.5:
			continue
		n.add_child(window_with_box(k + i))
		n.get_child(-1).position = p
		var back := window_with_box(k + i + 3)          # every wall has its windows and boxes, the back too
		back.position = Vector3(-p.x, p.y, -front)
		back.rotation.y = PI
		n.add_child(back)
	for side in [-1.0, 1.0]:                                 # side windows with boxes too
		var wb := window_with_box(k + 7)
		wb.position = Vector3(side * (w * 0.5 + 0.02), 2.2, 0)
		wb.rotation.y = side * PI * 0.5
		n.add_child(wb)
	for i in 5:                                              # vines hanging down from the roof garden
		var x := (float(i) / 4.0 - 0.5) * (w - 0.4)
		var len := 1.2 + 0.9 * float((i * 7 + k) % 3)
		for face in [1.0, -1.0]:                             # down the front and the back
			var vine := A.box(Vector3(0.18, len, 0.05), LEAF_DARK, Vector3(x * face, h - len * 0.5 + 0.1, (front + 0.01) * face))
			n.add_child(vine)
			for j in int(len / 0.35):
				n.add_child(A.ball(0.08, LEAF if j % 2 else LEAF_DARK, Vector3(x * face + (0.08 if j % 2 else -0.08), h - 0.2 - float(j) * 0.35, (front + 0.04) * face)))
	return n


## A window: dark glass under an arched stucco frame, and a wooden box below it overflowing with flowers.
static func window_with_box(k: int) -> Node3D:
	var n := Node3D.new()
	var glass := A.box(Vector3(0.55, 0.7, 0.05), Color("3a4a5a"), Vector3.ZERO)
	n.add_child(glass)
	n.add_child(A.box(Vector3(0.75, 0.08, 0.1), TERRACOTTA, Vector3(0, 0.4, 0.02)))
	n.add_child(A.box(Vector3(0.8, 0.22, 0.25), WOOD, Vector3(0, -0.48, 0.12)))
	for i in 5:
		n.add_child(A.ball(0.09, FLOWERS[(i + k) % FLOWERS.size()], Vector3(-0.3 + 0.15 * float(i), -0.3, 0.14)))
		n.add_child(A.ball(0.07, LEAF, Vector3(-0.25 + 0.15 * float(i), -0.38, 0.22)))
	return n


## A market stall: four posts, a striped awning, a counter with crates of produce.
static func stall(k: int) -> Node3D:
	var n := Node3D.new()
	for sx in [-0.9, 0.9]:
		for sz in [-0.5, 0.5]:
			n.add_child(A.box(Vector3(0.08, 2.0, 0.08), WOOD, Vector3(sx, 1.0, sz)))
	var ac: Color = AWNINGS[k % AWNINGS.size()]
	for i in 5:                                              # the awning's stripes
		var s := A.box(Vector3(0.4, 0.05, 1.3), ac if i % 2 == 0 else Color("f4f0e8"), Vector3(-0.8 + 0.4 * float(i), 2.05, 0.05))
		s.rotation.x = -0.18
		n.add_child(s)
	n.add_child(A.box(Vector3(1.9, 0.8, 0.7), WOOD, Vector3(0, 0.4, 0.15)))
	var produce := [WHEAT, Color("e0702a"), Color("6f9a48"), Color("c8463a"), Color("f2d36a")]
	for i in 3:
		var crate := A.box(Vector3(0.5, 0.2, 0.45), Color("9a7650"), Vector3(-0.6 + 0.6 * float(i), 0.9, 0.15))
		n.add_child(crate)
		for j in 4:
			n.add_child(A.ball(0.08, produce[(i + k + j) % produce.size()], Vector3(-0.75 + 0.6 * float(i) + 0.1 * float(j), 1.04, 0.1 + 0.06 * float(j % 2))))
	return n


## Pens by the dairy: a wooden rail fence round a yard, a water trough, hay bales.
static func pens() -> Node3D:
	var n := Node3D.new()
	var w := 4.0
	var d := 3.0
	for i in 9:
		var t := float(i) / 8.0
		for p in [Vector3(-w * 0.5 + w * t, 0, -d * 0.5), Vector3(-w * 0.5 + w * t, 0, d * 0.5)]:
			n.add_child(A.box(Vector3(0.1, 1.0, 0.1), WOOD, p + Vector3(0, 0.5, 0)))
	for i in 7:
		var t := float(i) / 6.0
		for p in [Vector3(-w * 0.5, 0, -d * 0.5 + d * t), Vector3(w * 0.5, 0, -d * 0.5 + d * t)]:
			n.add_child(A.box(Vector3(0.1, 1.0, 0.1), WOOD, p + Vector3(0, 0.5, 0)))
	for hgt in [0.45, 0.85]:
		n.add_child(A.box(Vector3(w, 0.07, 0.06), WOOD, Vector3(0, hgt, -d * 0.5)))
		n.add_child(A.box(Vector3(w, 0.07, 0.06), WOOD, Vector3(0, hgt, d * 0.5)))
		n.add_child(A.box(Vector3(0.06, 0.07, d), WOOD, Vector3(-w * 0.5, hgt, 0)))
		n.add_child(A.box(Vector3(0.06, 0.07, d), WOOD, Vector3(w * 0.5, hgt, 0)))
	n.add_child(A.box(Vector3(1.2, 0.35, 0.4), Color("6a6a6a"), Vector3(1.0, 0.18, -0.8)))
	n.add_child(A.box(Vector3(1.1, 0.04, 0.32), Color("6aa8c8"), Vector3(1.0, 0.34, -0.8)))
	for i in 3:
		var bale := A.cyl(0.4, 0.4, 0.6, WHEAT.darkened(0.1), 12)
		bale.rotation.z = PI * 0.5
		bale.position = Vector3(-1.2 + 0.7 * float(i), 0.4, 0.6)
		n.add_child(bale)
	return n


## A tuft of wheat: a few thin stalks with heads, as one mesh (for the fields' multimesh).
static func wheat_tuft() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := float(k) * 2.1
		var base := Vector3(cos(a) * 0.05, 0, sin(a) * 0.05)
		var lean := Vector3(cos(a) * 0.06, 0, sin(a) * 0.06)
		var top := base + lean + Vector3(0, 0.75, 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.012
		for vtx in [base - side, base + side, top + side, base - side, top + side, top - side]:
			st.set_color(WHEAT.darkened(0.2))
			st.add_vertex(vtx)
		var hs := side * 3.0                                 # the head: a fat golden blade at the top
		for vtx in [top - hs, top + hs, top + Vector3(0, 0.18, 0), top - hs, top + Vector3(0, 0.18, 0), top + hs]:
			st.set_color(WHEAT)
			st.add_vertex(vtx)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.surface_set_material(0, mat)
	return m


## Cotyledon's clothes on a figure (owner): a tunic with lots of pockets (even k), or overalls (odd k).
static func dress(fig: Node3D, k: int) -> void:
	var overalls := k % 2 == 1
	var tunic: Color = [Color("c8a46a"), Color("8aa05a"), Color("b8643e"), Color("d8c8a0")][k % 4]
	var denim := Color("3f5f8a")
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("outfit_") and not "boot" in n:
			Appearance._tint(mi, denim if overalls and ("trousers" in n) else (Color("e8dcc0") if overalls else tunic))
	var kit := Node3D.new()
	kit.name = "CotyledonKit"
	fig.add_child(kit)
	# close to the body (owner, 26 Dec 2026): the bib and the tunic's hem fitted, pockets on the surface
	fig.set_meta("wear", "shirt; denim overalls with a bib pocket; boots" if overalls else "tunic with many pockets; trousers; boots")
	TownDress.sewn_hair(fig)
	if overalls:                          # the bib and two straps
		# sewn (owner, 29 Dec 2026): the shirt, the denim trousers and the bib over them
		TownDress.sewn(fig, [["shirt", Color("e8dcc0")], ["trousers", denim], ["bib", denim]])
		for s in [-1.0, 1.0]:
			kit.add_child(BodyWrap.strap(fig, s, 0.014, denim, 1.3, -0.09 * s * s))
		kit.add_child(A.box(Vector3(0.1, 0.08, 0.015), denim.darkened(0.2), BodyWrap.surface_point(fig, 1.25, 0.0, 0.012)))   # the bib pocket
	else:                                 # the tunic's hem and its many pockets
		# sewn (owner, 29 Dec 2026): the tunic, its skirt to mid-thigh, the trousers
		TownDress.sewn(fig, [["tunic", tunic], ["tunicskirt", tunic], ["trousers", tunic.darkened(0.3)]])
		var pk := tunic.darkened(0.25)
		for p in [Vector2(1.3, -0.45), Vector2(1.3, 0.45), Vector2(0.95, -0.5), Vector2(0.95, 0.5), Vector2(0.93, 0.0),
				Vector2(0.9, -1.3), Vector2(0.9, 1.3)]:
			kit.add_child(A.box(Vector3(0.08, 0.07, 0.015), pk, BodyWrap.surface_point(fig, p.x, p.y, 0.045 if p.x < 1.0 else 0.008)))
