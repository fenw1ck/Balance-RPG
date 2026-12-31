class_name Capital3D
extends RefCounted
## The Capital in 3D, from the owner's notes (docs/world.md; 19 Dec 2026): Spanish-style narrow streets up and
## down a steep hill; bright doors and frames, ornamental iron bars over the windows and doors, iron balconies
## upstairs; concentric walls rising to the castle; squares with arcade markets; a museum and university with a
## cathedral's grandeur (no religion); the mask shop. Clothes: fancier than anywhere: part Edwardian, part
## flamenco, part kimono, dressed for a party. Built over the 2D layout (scripts/chunk_data.gd capital()).

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const SCALE := 2.4                                   # metres per level x this: the hill is steep
const WHITE := [Color("f4efe6"), Color("efe4d0"), Color("f2dcc0"), Color("ecd6cc"), Color("f6f0e4"), Color("e8d8b0")]
const DOORS := [Color("2f6fb0"), Color("2f8f6a"), Color("c8343a"), Color("e8b030"), Color("2aa0a8"), Color("8a3a9a"),
	Color("e8742a")]
const TERRACOTTA := Color("b85a36")
const IRON := Color("1e1c1e")
const STONE := Color("b8ad98")
const STONE_DARK := Color("8a8070")
const SANDSTONE := Color("d8c094")
const SLATE := Color("4a4f5a")
const FLOWERS := [Color("e84a5a"), Color("f05a9a"), Color("f4f0e8"), Color("e8803a")]
const MASKS := [Color("f4f0e8"), Color("3a6ad8"), Color("e8a030"), Color("4f9a4a"), Color("c83a3a"), Color("8a6ad8"),
	Color("222222"), Color("d8c84a")]


## The town's extras: lanterns round the main square, banners on the castle.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "CapitalTown"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	for p in [Vector2(14.2, 4.2), Vector2(19.8, 4.2), Vector2(14.2, 6.8), Vector2(19.8, 6.8)]:
		var l := street_lamp()
		l.position = Vector3(p.x, v.height(gx + int(p.x), gy + int(p.y)), p.y)
		town.add_child(l)
	town.add_child(_bunting(Vector3(14.2, 0, 4.2), Vector3(19.8, 0, 6.8), v.height(gx + 16, gy + 5)))


## A Capital home: tall and narrow, whitewashed, a terracotta roof; a bright door in a painted frame with an iron
## grille over its fanlight; iron bars over the ground-floor windows; an iron balcony with flowerpots on each
## floor above. Front (the door) at +z. shop: "masks" hangs Ella Gant's masks round the door.
static func house(w: float, d: float, h: float, k: int, shop := "") -> Node3D:
	var n := Node3D.new()
	var wall: Color = WHITE[k % WHITE.size()]
	var door: Color = DOORS[(k * 3 + 1) % DOORS.size()]
	var walls := A.box(Vector3(w, h, d), wall, Vector3(0, h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	n.add_child(A.box(Vector3(w + 0.12, 0.14, d + 0.12), wall.darkened(0.08), Vector3(0, h, 0)))     # the cornice
	var roof := A.cyl(0.0, maxf(w, d) * 0.78, 0.7, TERRACOTTA, 4)
	roof.rotation.y = PI / 4
	roof.scale = Vector3(w / maxf(w, d), 1.0, d / maxf(w, d))
	roof.position.y = h + 0.42
	n.add_child(roof)
	var front := d * 0.5 + 0.02
	# the door: painted frame, the door, an arched fanlight with an iron grille, a step
	var dx := -w * 0.22 if k % 2 == 0 else w * 0.22
	n.add_child(A.box(Vector3(0.9, 1.95, 0.05), door.lightened(0.45), Vector3(dx, 0.98, front)))
	n.add_child(A.box(Vector3(0.72, 1.8, 0.07), door, Vector3(dx, 0.9, front + 0.01)))
	var fan := A.cyl(0.36, 0.36, 0.06, Color("2a3040"), 12)
	fan.rotation.x = PI / 2
	fan.scale = Vector3(1, 1, 0.5)
	fan.position = Vector3(dx, 1.95, front + 0.01)
	n.add_child(fan)
	for j in 3:                                       # the fanlight's iron rays
		var a := PI * (0.25 + 0.25 * j)
		n.add_child(A.rod(Vector3(dx, 1.95, front + 0.05), Vector3(dx + cos(a) * 0.34, 1.95 + sin(a) * 0.34, front + 0.05), 0.015, IRON))
	n.add_child(A.box(Vector3(1.0, 0.12, 0.3), STONE, Vector3(dx, 0.06, front + 0.12)))
	# the ground-floor window with ornamental iron bars
	var wx := -dx
	n.add_child(A.box(Vector3(0.7, 0.95, 0.05), Color("2a3040"), Vector3(wx, 1.3, front)))
	n.add_child(A.box(Vector3(0.84, 0.08, 0.16), wall.darkened(0.12), Vector3(wx, 0.8, front + 0.05)))
	for b in 4:
		var bx := wx - 0.27 + b * 0.18
		n.add_child(A.rod(Vector3(bx, 0.85, front + 0.12), Vector3(bx, 1.8, front + 0.12), 0.013, IRON))
	n.add_child(A.rod(Vector3(wx - 0.32, 1.32, front + 0.12), Vector3(wx + 0.32, 1.32, front + 0.12), 0.013, IRON))
	n.add_child(A.ball(0.05, IRON, Vector3(wx, 1.84, front + 0.12)))
	# the floors above: tall shuttered windows opening onto iron balconies with flowerpots
	var floors := int((h - 2.2) / 1.6)
	for f in floors:
		var y := 2.6 + f * 1.6
		for side: float in ([0.0] if w < 1.8 else [-w * 0.24, w * 0.24]):
			n.add_child(A.box(Vector3(0.55, 1.0, 0.05), Color("2a3040"), Vector3(side, y + 0.5, front)))
			for s in [-1.0, 1.0]:                      # open shutters in the door's colour
				n.add_child(A.box(Vector3(0.28, 1.0, 0.04), door.darkened(0.1), Vector3(side + s * 0.44, y + 0.5, front + 0.01)))
			n.add_child(A.box(Vector3(0.9, 0.07, 0.42), STONE_DARK, Vector3(side, y, front + 0.2)))     # the balcony slab
			n.add_child(A.rod(Vector3(side - 0.44, y + 0.55, front + 0.4), Vector3(side + 0.44, y + 0.55, front + 0.4), 0.015, IRON))
			for b in 7:                                # its iron railing
				var bx: float = side - 0.42 + b * 0.14
				n.add_child(A.rod(Vector3(bx, y, front + 0.4), Vector3(bx, y + 0.55, front + 0.4), 0.01, IRON))
			for p in 2:
				var px: float = side - 0.28 + p * 0.56
				n.add_child(A.cyl(0.07, 0.05, 0.12, TERRACOTTA, 8))
				n.get_child(-1).position = Vector3(px, y + 0.1, front + 0.28)
				n.add_child(A.ball(0.09, FLOWERS[(k + f + p) % FLOWERS.size()], Vector3(px, y + 0.22, front + 0.28)))
	if shop == "masks":                               # Ella Gant's masks hung round the door, and a sign
		for i in 8:
			var a := PI * (0.1 + 0.8 * float(i) / 7.0)
			var mp := Vector3(dx + cos(a) * 0.75, 1.1 + sin(a) * 1.05, front + 0.06)
			var m := A.cyl(0.13, 0.13, 0.03, MASKS[i], 10)
			m.rotation.x = PI / 2
			m.position = mp
			n.add_child(m)
			for s in [-1.0, 1.0]:
				n.add_child(A.ball(0.025, Color("111111"), mp + Vector3(s * 0.05, 0.02, 0.02)))
		n.add_child(A.rod(Vector3(dx + 0.5, 2.3, front), Vector3(dx + 0.5, 2.3, front + 0.6), 0.02, IRON))
		n.add_child(A.box(Vector3(0.05, 0.45, 0.55), Color("e8b030"), Vector3(dx + 0.5, 2.0, front + 0.45)))
	return n


## The museum and university: a cathedral's grandeur without the religion. Sandstone; a tall nave; two towers
## with spires at the front; a great rose window; three arched doors up a flight of steps. Front at +z.
static func grand(w: float, d: float, h: float) -> Node3D:
	var n := Node3D.new()
	var walls := A.box(Vector3(w, h, d), SANDSTONE, Vector3(0, h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := A.cyl(0.0, w * 0.72, 1.6, SLATE, 4)
	roof.rotation.y = PI / 4
	roof.scale = Vector3(1.0, 1.0, d / w)
	roof.position.y = h + 0.8
	n.add_child(roof)
	var front := d * 0.5 + 0.02
	for s in [-1.0, 1.0]:                             # the towers and their spires
		var tx: float = s * (w * 0.5 - 0.35)
		n.add_child(A.box(Vector3(0.9, h + 3.0, 0.9), SANDSTONE.darkened(0.05), Vector3(tx, (h + 3.0) * 0.5, front - 0.35)))
		n.add_child(A.cyl(0.0, 0.6, 2.4, SLATE, 8))
		n.get_child(-1).position = Vector3(tx, h + 3.0 + 1.2, front - 0.35)
		for y in [h * 0.45, h * 0.75, h + 1.5]:
			n.add_child(A.box(Vector3(0.22, 0.7, 0.05), Color("2a3040"), Vector3(tx, y, front + 0.11)))
	var rose := A.cyl(0.9, 0.9, 0.08, Color("6a5ab8"), 16)
	rose.rotation.x = PI / 2
	rose.position = Vector3(0, h * 0.68, front + 0.02)
	n.add_child(rose)
	for j in 8:                                       # the rose window's tracery
		var a := TAU * j / 8.0
		n.add_child(A.rod(Vector3(0, h * 0.68, front + 0.08), Vector3(cos(a) * 0.88, h * 0.68 + sin(a) * 0.88, front + 0.08), 0.03, SANDSTONE))
	n.add_child(A.ball(0.18, Color("e8c040"), Vector3(0, h * 0.68, front + 0.1), 0.6))
	for i in 3:                                       # three arched doors
		var dx: float = (i - 1) * 0.85
		var tall: float = 1.9 if i == 1 else 1.5
		n.add_child(A.box(Vector3(0.6, tall, 0.06), Color("5a3a24"), Vector3(dx, tall * 0.5 + 0.45, front)))
		var arch := A.cyl(0.3, 0.3, 0.07, Color("5a3a24"), 10)
		arch.rotation.x = PI / 2
		arch.position = Vector3(dx, tall + 0.45, front)
		n.add_child(arch)
	for s in 3:                                       # the steps up to them
		n.add_child(A.box(Vector3(w * 0.8, 0.15, 0.3), STONE, Vector3(0, 0.075 + s * 0.15, front + 0.75 - s * 0.25)))
	for s in [-1.0, 1.0]:                             # buttresses down the sides
		for j in 3:
			n.add_child(A.box(Vector3(0.25, h * 0.7, 0.4), SANDSTONE.darkened(0.08), Vector3(s * (w * 0.5 + 0.1), h * 0.35, -d * 0.3 + j * d * 0.3)))
	return n


## The castle at the hilltop: a crenellated keep, a round tower at each corner with a slate cone, banners.
static func castle(w: float, d: float, h: float) -> Node3D:
	var n := Node3D.new()
	var walls := A.box(Vector3(w, h, d), STONE, Vector3(0, h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	_crenels(n, w, d, h, STONE)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p: Vector3 = Vector3(sx * w * 0.5, 0, sz * d * 0.5)
			n.add_child(A.cyl(0.75, 0.8, h + 2.0, STONE.darkened(0.06), 12))
			n.get_child(-1).position = p + Vector3(0, (h + 2.0) * 0.5, 0)
			n.add_child(A.cyl(0.0, 0.95, 1.8, SLATE, 12))
			n.get_child(-1).position = p + Vector3(0, h + 2.9, 0)
			n.add_child(A.rod(p + Vector3(0, h + 3.7, 0), p + Vector3(0, h + 4.6, 0), 0.03, IRON))
			n.add_child(A.box(Vector3(0.6, 0.35, 0.03), DOORS[2] if sx * sz > 0 else DOORS[3], p + Vector3(0.32, h + 4.4, 0)))
			for y in [h * 0.4, h * 0.75]:
				n.add_child(A.box(Vector3(0.12, 0.5, 0.05), Color("1e2028"), p + Vector3(0, y, 0.78 * sz)))
	n.add_child(A.box(Vector3(1.2, 2.2, 0.08), Color("4a3020"), Vector3(0, 1.1, d * 0.5 + 0.02)))     # the gate
	var arch := A.cyl(0.6, 0.6, 0.09, Color("4a3020"), 12)
	arch.rotation.x = PI / 2
	arch.position = Vector3(0, 2.2, d * 0.5 + 0.02)
	n.add_child(arch)
	for b in 5:                                       # the portcullis bars
		n.add_child(A.rod(Vector3(-0.48 + b * 0.24, 0.0, d * 0.5 + 0.08), Vector3(-0.48 + b * 0.24, 2.5, d * 0.5 + 0.08), 0.02, IRON))
	return n


static func _crenels(n: Node3D, w: float, d: float, h: float, c: Color) -> void:
	for side in 4:
		var length := w if side % 2 == 0 else d
		var count := int(length / 0.5)
		for i in count:
			if i % 2 == 1:
				continue
			var t := -length * 0.5 + (i + 0.5) * length / count
			var p := Vector3(t, h + 0.2, d * 0.5) if side == 0 else (Vector3(t, h + 0.2, -d * 0.5) if side == 2 else
				(Vector3(w * 0.5, h + 0.2, t) if side == 1 else Vector3(-w * 0.5, h + 0.2, t)))
			n.add_child(A.box(Vector3(0.3, 0.4, 0.3), c, p))


## A stretch of town wall: dressed stone with a merlon on top.
static func wall(h: float, k: int) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(1.0, h, 1.0), STONE.darkened(0.04 * (k % 3)), Vector3(0, h * 0.5, 0)))
	if k % 2 == 0:
		n.add_child(A.box(Vector3(0.5, 0.4, 1.0), STONE, Vector3(0, h + 0.2, 0)))
	return n


## The arcade market: a colonnade of arches along the square, a terracotta roof, stalls of goods beneath.
static func arcade(w: float, d: float, h: float) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(w, 0.3, d + 0.6), WHITE[1], Vector3(0, h, 0)))
	n.add_child(A.box(Vector3(w + 0.2, 0.2, d + 0.9), TERRACOTTA, Vector3(0, h + 0.25, -0.1)))
	n.add_child(A.box(Vector3(w, h, 0.2), WHITE[0], Vector3(0, h * 0.5, -d * 0.5 - 0.2)))     # the back wall
	var cols := int(w) + 1
	for i in cols:
		var x: float = -w * 0.5 + i * w / float(cols - 1)
		n.add_child(A.cyl(0.12, 0.14, h - 0.6, WHITE[0], 8))
		n.get_child(-1).position = Vector3(x, (h - 0.6) * 0.5, d * 0.5 + 0.2)
		if i < cols - 1:                               # the arch to the next column
			var arch := A.cyl(w / float(cols - 1) * 0.5, w / float(cols - 1) * 0.5, 0.25, WHITE[0], 10)
			arch.rotation.x = PI / 2
			arch.scale = Vector3(1, 1, 0.55)
			arch.position = Vector3(x + w / float(cols - 1) * 0.5, h - 0.45, d * 0.5 + 0.2)
			n.add_child(arch)
			var goods: Color = [Color("e84a3a"), Color("f0c040"), Color("7ab04a"), Color("e8803a"), Color("8a5ad8")][i % 5]
			n.add_child(A.box(Vector3(0.7, 0.7, 0.5), Color("7a5636"), Vector3(x + 0.5, 0.35, 0.0)))
			for g in 4:
				n.add_child(A.ball(0.08, goods, Vector3(x + 0.28 + g * 0.15, 0.78, 0.05)))
	return n


static func fountain() -> Node3D:
	var n := Node3D.new()
	n.add_child(A.cyl(0.9, 1.0, 0.5, STONE, 16))
	n.get_child(0).position.y = 0.25
	var water := A.cyl(0.8, 0.8, 0.05, Color("5aa0d0"), 16)
	water.position.y = 0.47
	n.add_child(water)
	n.add_child(A.cyl(0.12, 0.18, 1.4, STONE, 8))
	n.get_child(2).position.y = 1.0
	n.add_child(A.cyl(0.4, 0.3, 0.15, STONE, 12))
	n.get_child(3).position.y = 1.7
	return n


static func street_lamp() -> Node3D:
	var n := Node3D.new()
	n.name = "Lamp"
	n.add_child(A.rod(Vector3.ZERO, Vector3(0, 2.6, 0), 0.04, IRON))
	n.add_child(A.rod(Vector3(0, 2.5, 0), Vector3(0.35, 2.6, 0), 0.025, IRON))
	n.add_child(A.ball(0.12, Color("ffd890"), Vector3(0.35, 2.45, 0), 1.2))
	return n


static func _bunting(a: Vector3, b: Vector3, y: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Bunting"
	for line in [[Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)], [Vector3(a.x, 0, b.z), Vector3(b.x, 0, a.z)]]:
		var p0: Vector3 = line[0] + Vector3(0, y + 3.0, 0)
		var p1: Vector3 = line[1] + Vector3(0, y + 3.0, 0)
		n.add_child(A.rod(p0, p1, 0.01, Color("3a3028")))
		for i in 12:
			var t := (i + 0.5) / 12.0
			var p := p0.lerp(p1, t) - Vector3(0, sin(t * PI) * 0.4 + 0.12, 0)
			n.add_child(A.box(Vector3(0.18, 0.22, 0.02), DOORS[i % DOORS.size()], p))
	return n


## The Capital's people, dressed for a party: part Edwardian (a long coat, a waistcoat, a top hat), part
## flamenco (a ruffled skirt in red or black with a flower in the hair), part kimono (a wrapped robe with a
## wide sash).
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "CapitalKit"
	fig.add_child(kit)
	# clothes close to the body (owner, 26 Dec 2026): the coat and dress painted on, their skirts fitted shapes
	TownDress.sewn_hair(fig)
	match k % 3:
		0:                                            # Edwardian: a frock coat with tails, a red waistcoat
			var coat := Color("2a2a3a")
			Appearance.paint(fig, "top_col", coat)
			Appearance.paint(fig, "trouser_col", Color("3a3a40"))
			# sewn (owner, 29 Dec 2026): the coat's body, its tails behind, the waistcoat over it, the trousers
			# (owner, 30 Dec 2026, inside out: the shirt, the waistcoat to the top of the hips, the frock coat open
			# down the front over it, its tails sewn on at its hem behind; the trousers)
			TownDress.sewn(fig, [["trousers", "trouser_col"], ["dressshirt", Color("ece6da")], ["waistcoat", Color("a8323a")],
				["frockcoat", coat], ["tails", coat], ["frockcollar", coat.lightened(0.14)]])
			# (owner, 30 Dec 2026: the frock coat's front continuous, its skirt all round; buttoned to the chest and
			# above that a broad collar and lapels, a double triangle, never touching the neck)
			kit.add_child(BodyWrap.hat(fig, Color("1a1a22"), 0.055, 0.2, 1.0, 0.003, 16))   # the top hat
			fig.set_meta("wear", "Edwardian: frock coat with a broad collar and lapels, red waistcoat, trousers, top hat")
		1:                                            # flamenco: fitted to the knee, then the ruffles
			var red := Color("c8243a") if k % 2 == 0 else Color("1e1a22")
			Appearance.paint(fig, "top_col", red)
			fig.set_meta("legs_under", true)              # (the stance as the sewn skirt was fitted on)
			# sewn (owner, 29 Dec 2026): the bodice, the skirt, its two ruffles a shade lighter and darker
			TownDress.sewn(fig, [["bodice", red], ["flamenco", red], ["ruffle1", red.lightened(0.25)], ["ruffle2", red.darkened(0.2)]])
			var ring := BodyWrap.head_ring(fig, 12)  # the flower tucked into the hair above the ear
			kit.add_child(A.ball(0.05, Color("e8304a"), ring[3]))
			fig.set_meta("wear", "flamenco dress: fitted bodice, skirt with two ruffles; a flower in the hair")
		2:                                            # kimono: straight and close, the obi and its bow at the back
			var kc := Color("3a5aa8") if k % 2 == 0 else Color("d87a9a")
			Appearance.paint(fig, "top_col", kc)
			Appearance.paint(fig, "trouser_col", kc)
			fig.set_meta("legs_under", true)              # (the stance as the sewn robe was fitted on)
			# sewn (owner, 29 Dec 2026): the kimono's body crossed in a V, its robe to the ankle, the obi over it
			TownDress.sewn(fig, [["vshirt", kc], ["robe", kc], ["obi", Color("e8c040")]])
			# (the bow on the obi itself, at its middle, at the back: 30 Dec 2026, on Ash it had sat above it)
			var obi_y := 1.05
			var sk := fig.find_child("Skeleton3D", true, false) as Skeleton3D
			if sk and sk.find_bone("pelvis") >= 0:
				obi_y = sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y - 0.01
			# (centred at the back and close to the band: owner, 30 Dec 2026)
			var bp_ := BodyWrap.surface_point(fig, obi_y, PI, 0.04)
			var bow := A.box(Vector3(0.16, 0.1, 0.03), Color("e8c040"), Vector3(0.0, bp_.y, bp_.z))
			bow.name = "carried_bow"
			kit.add_child(bow)
			fig.set_meta("wear", "kimono with an obi, tied in a bow at the back")
