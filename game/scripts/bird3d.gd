class_name Bird3D
extends RefCounted
## Bird in 3D, from the owner's notes (docs/world.md, 22 Dec 2026; the mock-up in Art-Assets
## wireframes-rpg/towns4.js): six homes carved into the sea cliff and four houses on the moor just above it,
## with little alleys that lead to the cliff stairs, paths and rope walkways. Just above the sea on the dock: one
## building, a home and the fish shop, with four small fishing boats. Ladders run to the top and only one down to
## the waterline. Puffins nest on the ledges; scraggly bonsai pines grow from the cracks. The feel is acrobatic:
## the locals would rather climb the face. Clothes are made for wind: goggles, waterproofs, climbing shoes.
## The owner, 23 Dec 2026: less industrial, more whimsical and connected to nature. So: warm, mossy rock with
## ferns and wildflowers in every crack, round doors and round windows in wooden frames, window boxes, lanterns,
## driftwood rails and rope, round stone cottages under flowering turf, a stream falling down the face, pennants
## in the wind; no straight metal anywhere.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const SCALE := 5.0                                   # metres per level x this in the world: a real cliff
const ROCK := Color("a08c6e")
const ROCK_WARM := Color("b89a74")
const MOSS := Color("6f8f3f")
const MOSS_DARK := Color("4f6f2f")
const TURF := Color("7a9a4a")
const SEA := Color("3f86a6")
const DRIFT := Color("b8a888")
const WOOD := Color("8a6440")
const ROPE := Color("c8aa78")
const GLOW := Color("ffd98a")
const WATERFALL := Color(0.75, 0.9, 1.0, 0.7)
const FLOWERS := [Color("f2c94c"), Color("e8566a"), Color("f4f0e8"), Color("b77ad8"), Color("ff8a3d")]
const DOORS := [Color("2f7f8f"), Color("c8643a"), Color("e0a32a"), Color("6a8a3a"), Color("8a4a8a"), Color("3f6aa0")]
const HIGH := 24.0                                   # the stand-alone cliff's height above the sea (m)
const LEVELS := [6.0, 12.0, 18.0]
const FLATS := [[-20.0, 0, 9.0], [-4.0, 0, 7.0], [10.0, 1, 9.0], [-14.0, 1, 8.0], [-24.0, 2, 7.0], [2.0, 2, 10.0]]


## In the world (chunk_data.gd bird()): the stream down the face, mossy tufts, flowers, puffins and bonsai pines
## on the ledges, rope walkways and pennants. The ledges' heights come from the world (v.height).
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "BirdTown"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for y in ChunkData.N:                            # nature on every ledge's lip: tufts, ferns, flowers, puffins
		for x in ChunkData.N:
			var t: String = cd.tiles[y][x]
			if t != "turf" and t != "grass":
				continue
			var h: float = v.height(gx + x, gy + y)
			var below: float = v.height(gx + x, gy + y + 1)
			if below < h - 0.5 and r.randf() < 0.55:          # the lip of a ledge
				var p := Vector3(x + 0.5, h, y + 0.85)
				match r.randi_range(0, 4):
					0:
						var pf := puffin()
						pf.position = p
						pf.rotation.y = r.randf_range(-1.0, 1.0)
						town.add_child(pf)
					1:
						town.add_child(flowers(p, r.randi()))
					2:
						var b := bonsai(0.7 + r.randf() * 0.4)
						b.position = p + Vector3(0, -1.6, 0.1)
						town.add_child(b)
					_:
						town.add_child(tuft(p, r.randi()))
				if r.randf() < 0.3:                   # the face isn't flat: warm boulders bulging from it
					var bl := A.ball(r.randf_range(0.9, 1.5), ROCK_WARM if r.randf() < 0.6 else ROCK, p + Vector3(0, -1.4, -0.2))
					bl.scale = Vector3(1.6, 0.9, 0.5)
					town.add_child(bl)
				if r.randf() < 0.35:                  # moss and ferns hanging down the face below
					var m := A.ball(0.45, MOSS_DARK if r.randf() < 0.5 else MOSS, p + Vector3(0, -0.6, 0.12))
					m.scale = Vector3(1.4, 1.6, 0.35)
					town.add_child(m)
	# a stream tumbling down the face from the moor to the sea, pools on each ledge
	var top: float = v.height(gx + 10, gy + 5)
	var fall := A.box(Vector3(0.9, top + 0.5, 0.3), WATERFALL, Vector3(10.5, top * 0.5, 9.05))
	fall.material_override = A.mat(WATERFALL)
	fall.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	town.add_child(fall)
	for y in [9, 13, 17, 21]:
		var pool := A.cyl(0.9, 0.9, 0.08, Color("7fc0d8"), 12)
		pool.position = Vector3(10.5, float(v.height(gx + 10, gy + y)) + 0.05, y + 0.8)
		town.add_child(pool)
	# rope walkways between the ledges' ends (the locals climb; visitors take these)
	for y in [9, 13, 17]:
		var a := Vector3(1.5, float(v.height(gx + 1, gy + y)) + 0.1, y + 1.5)
		var b := Vector3(1.5, float(v.height(gx + 1, gy + y + 4)) + 0.1, y + 5.5)
		town.add_child(_walkway(a, b))
	# pennants on a line along the moor's edge, and lanterns on poles at the top of the stairs
	var e0 := Vector3(1, top + 2.2, 8.6)
	var e1 := Vector3(31, top + 2.2, 8.6)
	town.add_child(A.rod(e0, e1, 0.02, ROPE))
	for i in 16:
		var f := A.cyl(0.0, 0.25, 0.5, FLOWERS[i % FLOWERS.size()], 3)
		f.position = e0.lerp(e1, (i + 0.5) / 16.0) + Vector3(0, -0.3, 0)
		f.rotation.z = PI
		town.add_child(f)
	for x in [24.5, 27.5]:
		town.add_child(lantern_post(Vector3(x, top, 8.0)))


## A piece of Bird in the world, by its kind (chunk_data.gd bird()): a carved home, a moor house, the fish shop.
static func thing(t: Dictionary, k: int) -> Node3D:
	match String(t.kind):
		"flat":
			var f := flat(float(t.w) * 0.95, k)
			f.scale = Vector3(1, 0.9, 1)
			return f
		"shop":
			return fish_shop()
		"house":
			return moor_house(k)
	return null


## The whole town on its own (Practice: view:bird): sea level at y = 0, the face along x at z = 0, the sea toward +z.
static func town() -> Node3D:
	var n := Node3D.new()
	n.name = "Bird"
	var sea := A.box(Vector3(2000, 0.2, 2000), SEA, Vector3(0, -0.1, 0))
	sea.name = "Sea"
	n.add_child(sea)
	var cliff := A.box(Vector3(240, HIGH, 200), ROCK, Vector3(0, HIGH * 0.5, -100))
	cliff.name = "Cliff"
	n.add_child(cliff)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 60:                                      # the face isn't flat: boulders and bulges, warm and mossy
		var b := A.ball(r.randf_range(1.5, 4.0), ROCK_WARM if i % 3 else ROCK, Vector3(r.randf_range(-40, 40), r.randf_range(1, HIGH - 1), r.randf_range(-0.8, 0.2)))
		b.scale = Vector3(1.6, 0.8, 0.45)
		n.add_child(b)
	for i in 40:
		var m := A.ball(r.randf_range(0.6, 1.6), MOSS if i % 2 else MOSS_DARK, Vector3(r.randf_range(-40, 40), r.randf_range(2, HIGH), 0.4))
		m.scale = Vector3(1.6, 1.0, 0.4)
		n.add_child(m)
	var moor := A.box(Vector3(240, 0.6, 200), TURF, Vector3(0, HIGH + 0.3, -100))
	n.add_child(moor)
	for i in 50:                                      # wildflowers over the moor
		n.add_child(flowers(Vector3(r.randf_range(-40, 40), HIGH + 0.6, r.randf_range(-30, -1)), i))
	var fall := A.box(Vector3(1.4, HIGH, 0.4), WATERFALL, Vector3(-9.0, HIGH * 0.5, 0.7))
	fall.material_override = A.mat(WATERFALL)
	fall.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.add_child(fall)
	# the dock, just above the sea: the one building (a home and the fish shop) and four small boats
	n.add_child(A.box(Vector3(22, 1.2, 7), ROCK, Vector3(4, 0.6, 3.5)))
	var dock := A.box(Vector3(14, 0.25, 3), DRIFT, Vector3(6, 1.0, 8.5))
	dock.name = "Pier"
	n.add_child(dock)
	for x in [0.0, 4.0, 8.0, 12.0]:
		n.add_child(A.rod(Vector3(x, -0.5, 9.9), Vector3(x + 0.1, 1.4, 9.9), 0.17, DRIFT.darkened(0.25)))
	var shop := fish_shop()
	shop.position = Vector3(2.0, 1.2, 2.6)
	n.add_child(shop)
	for i in 4:
		var b := boat(i)
		b.position = Vector3(1.0 + i * 3.4, 0.2, 11.6 + (i % 2) * 0.6)
		b.rotation.y = 0.2 * (i % 2 * 2 - 1)
		n.add_child(b)
	n.add_child(_ladder(Vector3(-6.2, -0.3, 7.0), 1.6))
	for k in FLATS.size():
		var f: Array = FLATS[k]
		var fl := flat(float(f[2]), k)
		fl.position = Vector3(float(f[0]), float(LEVELS[int(f[1])]), 0)
		fl.name = "Apartment %d" % (k + 1)
		n.add_child(fl)
	for lv in 3:                                      # a winding ledge path along each row, grassy and flowered
		var y: float = LEVELS[lv]
		for i in 11:
			var seg := A.box(Vector3(4.2, 0.35, 1.2 + 0.25 * sin(i * 1.7)), ROCK_WARM, Vector3(-26 + i * 4.0, y - 0.17, 0.55))
			n.add_child(seg)
			n.add_child(tuft(Vector3(-26 + i * 4.0 + 1.2, y, 1.0), i * 3 + lv))
	n.add_child(_walkway(Vector3(5.5, LEVELS[0], 1.0), Vector3(10.0, LEVELS[1], 1.0)))
	n.add_child(_walkway(Vector3(-10.0, LEVELS[1], 1.0), Vector3(-19.5, LEVELS[2], 1.0)))
	var st := stairs()
	st.position = Vector3(18.0, 0, 0)
	n.add_child(st)
	for x in [-22.0, 4.0, 9.0]:
		n.add_child(_ladder(Vector3(x, LEVELS[2], 0.6), HIGH - LEVELS[2] + 0.4))
	var at := [Vector3(-18, HIGH + 0.6, -9), Vector3(-6, HIGH + 0.6, -12), Vector3(6, HIGH + 0.6, -8), Vector3(14, HIGH + 0.6, -14)]
	for i in 4:
		var h := moor_house(i)
		h.position = at[i]
		h.rotation.y = PI + (0.15 if i % 2 == 0 else -0.1)
		h.name = "Moor house %d" % (i + 1)
		n.add_child(h)
	for i in 4:                                       # the alleys: trodden paths from each house to the edge
		var p: Vector3 = at[i]
		n.add_child(A.box(Vector3(1.2, 0.05, absf(p.z) - 3.0), Color("c8b48c"), Vector3(p.x + 2.6, HIGH + 0.62, (p.z + 3.0) * 0.5 - 1.5)))
	for i in 14:
		var lv: int = i % 3
		var p := puffin()
		p.position = Vector3(-26.0 + fmod(i * 7.3, 46.0), float(LEVELS[lv]), 0.9)
		p.rotation.y = 0.5 * (i % 4) - 0.75
		n.add_child(p)
	for i in 7:
		var b := bonsai(0.8 + 0.25 * (i % 3))
		b.position = Vector3(-28.0 + i * 8.4, 3.5 + fmod(i * 5.7, 17.0), 0.3)
		n.add_child(b)
	return n


## A home carved into the face: a round-topped door, round windows in wooden frames with window boxes, moss
## over the lintel, a lantern, a ledge with a driftwood-and-rope rail. Front at +z.
static func flat(w: float, k: int) -> Node3D:
	var n := Node3D.new()
	var recess := A.box(Vector3(w, 3.0, 0.12), ROCK_WARM.darkened(0.08), Vector3(0, 1.6, 0.05))
	recess.name = "Walls"
	n.add_child(recess)
	var door: Color = DOORS[k % DOORS.size()]
	var dx := -w * 0.33
	n.add_child(A.box(Vector3(1.0, 1.5, 0.08), door, Vector3(dx, 0.75, 0.14)))
	var arch := A.cyl(0.5, 0.5, 0.08, door, 14)                    # the door's round top
	arch.rotation.x = PI * 0.5
	arch.position = Vector3(dx, 1.5, 0.14)
	n.add_child(arch)
	n.add_child(A.ball(0.06, Color("e0b040"), Vector3(dx + 0.3, 0.85, 0.2)))
	var rooms := 2 + k % 2
	for r in rooms:                                   # a round window for each room, framed in wood, a window box
		var x := -w * 0.05 + r * (w * 0.5 / float(rooms))
		var frame := A.cyl(0.48, 0.48, 0.1, WOOD, 14)
		frame.rotation.x = PI * 0.5
		frame.position = Vector3(x, 1.9, 0.14)
		n.add_child(frame)
		var glass := A.cyl(0.38, 0.38, 0.12, GLOW, 14)
		glass.rotation.x = PI * 0.5
		glass.position = Vector3(x, 1.9, 0.15)
		glass.material_override = A.mat(GLOW, 0.35)
		n.add_child(glass)
		n.add_child(A.box(Vector3(0.9, 0.22, 0.3), WOOD, Vector3(x, 1.35, 0.3)))
		for f in 3:
			n.add_child(A.ball(0.1, FLOWERS[(k + r + f) % FLOWERS.size()], Vector3(x - 0.3 + f * 0.3, 1.52, 0.32)))
	for i in int(w * 1.5):                            # moss tumbling over the lintel
		var m := A.ball(0.22 + 0.08 * (i % 3), MOSS if i % 2 else MOSS_DARK, Vector3(-w * 0.5 + 0.3 + i * 0.66, 3.05 - 0.15 * (i % 2), 0.16))
		m.scale = Vector3(1.3, 0.8, 0.5)
		n.add_child(m)
	n.add_child(lantern(Vector3(dx + 0.8, 2.3, 0.35)))
	n.add_child(A.box(Vector3(w, 0.3, 1.8), ROCK_WARM, Vector3(0, -0.15, 0.9)))   # the ledge outside
	var posts := 4
	for i in posts:                                   # a driftwood rail, a little crooked, rope between
		var px := -w * 0.5 + 0.2 + i * (w - 0.4) / float(posts - 1)
		n.add_child(A.rod(Vector3(px, 0, 1.7), Vector3(px + 0.08 * (i % 2 * 2 - 1), 1.0, 1.72), 0.07, DRIFT))
	n.add_child(A.rod(Vector3(-w * 0.5 + 0.2, 0.95, 1.72), Vector3(w * 0.5 - 0.2, 0.92, 1.72), 0.03, ROPE))
	n.add_child(flowers(Vector3(w * 0.32, 0.0, 1.2), k))
	return n


## The dock's one building: a weathered boathouse, home above and the fish shop below, a flowering turf roof,
## porthole windows, a hanging wooden fish for a sign, shells and nets on the wall.
static func fish_shop() -> Node3D:
	var n := Node3D.new()
	var walls := A.box(Vector3(8, 5, 4.4), DRIFT, Vector3(0, 2.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	for i in 9:                                       # weathered boards
		n.add_child(A.box(Vector3(0.06, 5.0, 0.04), DRIFT.darkened(0.18), Vector3(-3.8 + i * 0.95, 2.5, 2.22)))
	var roof := Crystal3D._prism(5.4, 9.0, 2.0, TURF)
	roof.rotation.y = PI * 0.5
	roof.position.y = 5.0
	n.add_child(roof)
	for i in 10:                                      # flowers on the turf
		n.add_child(A.ball(0.14, FLOWERS[i % FLOWERS.size()], Vector3(-3.8 + i * 0.85, 5.9 - 0.4 * (i % 2), 1.0 - 2.0 * (i % 3) * 0.5)))
	n.add_child(A.box(Vector3(4.0, 1.6, 0.1), Color("3a2e22"), Vector3(-1.4, 1.6, 2.22)))   # the shop's opening
	n.add_child(A.box(Vector3(4.2, 0.9, 0.6), DRIFT.darkened(0.1), Vector3(-1.4, 0.45, 2.5)))
	for i in 5:
		n.add_child(A.box(Vector3(0.5, 0.12, 0.2), Color("9ab0b8"), Vector3(-3.0 + i * 0.8, 0.95, 2.5)))
	var awn := A.box(Vector3(4.6, 0.08, 1.4), Color("e8a03a"), Vector3(-1.4, 2.6, 2.8))
	awn.rotation.x = 0.35
	n.add_child(awn)
	n.add_child(A.box(Vector3(0.9, 1.4, 0.1), DOORS[1], Vector3(2.4, 0.7, 2.22)))
	var top := A.cyl(0.45, 0.45, 0.1, DOORS[1], 12)
	top.rotation.x = PI * 0.5
	top.position = Vector3(2.4, 1.4, 2.22)
	n.add_child(top)
	for x in [-2.0, 0.6, 2.6]:                        # portholes upstairs
		var fr := A.cyl(0.42, 0.42, 0.1, Color("b08a4a"), 12)
		fr.rotation.x = PI * 0.5
		fr.position = Vector3(x, 3.7, 2.24)
		n.add_child(fr)
		var gl := A.cyl(0.32, 0.32, 0.12, GLOW, 12)
		gl.rotation.x = PI * 0.5
		gl.position = Vector3(x, 3.7, 2.25)
		gl.material_override = A.mat(GLOW, 0.35)
		n.add_child(gl)
	var sign := A.ball(0.35, Color("4f8fb0"), Vector3(-1.4, 3.05, 2.6))   # a carved wooden fish for a sign
	sign.scale = Vector3(2.2, 0.8, 0.3)
	n.add_child(sign)
	var tail := A.cyl(0.0, 0.3, 0.4, Color("4f8fb0"), 3)
	tail.rotation.z = PI * 0.5
	tail.position = Vector3(-0.4, 3.05, 2.6)
	n.add_child(tail)
	for i in 6:                                       # shells on the wall
		n.add_child(A.ball(0.09, Color("f4e8d8"), Vector3(1.4 + (i % 3) * 0.3, 2.0 + (i / 3) * 0.3, 2.25)))
	return n


static func boat(k: int) -> Node3D:
	var n := Node3D.new()
	var hull := A.cyl(1.0, 1.0, 1.0, [Color("c8643a"), Color("f2ede2"), Color("2f7f8f"), Color("e0a32a")][k % 4], 10)
	hull.rotation.x = PI * 0.5
	hull.scale = Vector3(0.75, 3.2, 0.45)
	n.add_child(hull)
	n.add_child(A.box(Vector3(1.4, 0.1, 3.0), WOOD, Vector3(0, 0.3, 0)))
	n.add_child(A.rod(Vector3(0, 0.3, 0.4), Vector3(0, 2.4, 0.4), 0.05, DRIFT))
	var pen := A.cyl(0.0, 0.18, 0.4, FLOWERS[k % FLOWERS.size()], 3)      # a pennant
	pen.position = Vector3(0.2, 2.3, 0.4)
	pen.rotation.z = -PI * 0.5
	n.add_child(pen)
	return n


## The visitors' stairs: stone steps worn into the face, a rope rail on driftwood posts, flowers in the cracks.
static func stairs() -> Node3D:
	var n := Node3D.new()
	n.name = "Tourist stairs"
	var flights := 6
	var rise := HIGH / flights
	for f in flights:
		var dir := 1.0 if f % 2 == 0 else -1.0
		var y0 := f * rise
		for s in 12:
			var x := dir * (-3.0 + s * 0.5)
			n.add_child(A.box(Vector3(0.55, 0.18, 1.1 + 0.1 * (s % 3)), ROCK_WARM, Vector3(x, y0 + (s + 1) * rise / 12.0, 0.65)))
		n.add_child(A.box(Vector3(1.6, 0.28, 1.3), ROCK_WARM, Vector3(dir * 3.6, y0 + rise, 0.65)))
		n.add_child(tuft(Vector3(dir * 3.6, y0 + rise + 0.1, 1.1), f))
		for s in 3:
			var x := dir * (-3.0 + s * 3.0)
			var yy := y0 + (s * 6 + 1) * rise / 12.0
			n.add_child(A.rod(Vector3(x, yy, 1.25), Vector3(x, yy + 1.0, 1.25), 0.06, DRIFT))
		n.add_child(A.rod(Vector3(dir * -3.0, y0 + 1.0, 1.25), Vector3(dir * 3.0, y0 + rise + 1.0, 1.25), 0.03, ROPE))
	return n


## A round stone cottage on the moor, built for the wind: thick round walls, a domed turf roof covered in
## flowers, a round door, deep round windows, a crooked chimney. Door at -z.
static func moor_house(k: int) -> Node3D:
	var n := Node3D.new()
	var walls := A.cyl(2.6, 2.8, 2.6, Color("a8987c").lightened(0.05 * (k % 3)), 16)
	walls.position.y = 1.3
	walls.name = "Walls"
	n.add_child(walls)
	var roof := A.ball(3.1, TURF, Vector3(0, 2.6, 0))
	roof.scale = Vector3(1.0, 0.55, 1.0)
	n.add_child(roof)
	for i in 14:                                      # wildflowers in the turf
		var a := TAU * i / 14.0
		var rr := 1.2 + 1.2 * float(i % 2)
		n.add_child(A.ball(0.13, FLOWERS[(i + k) % FLOWERS.size()], Vector3(cos(a) * rr, 2.6 + 1.6 * (1.0 - rr / 3.1), sin(a) * rr)))
	var door: Color = DOORS[(k + 2) % DOORS.size()]
	n.add_child(A.box(Vector3(0.95, 1.3, 0.1), door, Vector3(0, 0.65, -2.72)))
	var top := A.cyl(0.48, 0.48, 0.1, door, 12)
	top.rotation.x = PI * 0.5
	top.position = Vector3(0, 1.3, -2.72)
	n.add_child(top)
	for s in [-1.0, 1.0]:
		var w := A.cyl(0.32, 0.32, 0.12, GLOW, 12)
		w.rotation.x = PI * 0.5
		w.position = Vector3(s * 1.5, 1.5, -2.3)
		w.rotation.y = s * 0.55
		w.material_override = A.mat(GLOW, 0.3)
		n.add_child(w)
	var ch := A.cyl(0.25, 0.32, 1.4, Color("8a7a64"), 8)
	ch.position = Vector3(1.2, 3.6, 0.8)
	ch.rotation.z = 0.15
	n.add_child(ch)
	n.add_child(flowers(Vector3(-1.4, 0, -2.9), k))
	return n


static func puffin() -> Node3D:
	var n := Node3D.new()
	n.add_child(A.ball(0.12, Color("1c1c20"), Vector3(0, 0.16, 0)))
	n.add_child(A.ball(0.09, Color("f2f0ea"), Vector3(0, 0.14, 0.06)))
	n.add_child(A.ball(0.08, Color("1c1c20"), Vector3(0, 0.33, 0.01)))
	n.add_child(A.ball(0.055, Color("f2f0ea"), Vector3(0, 0.33, 0.05)))
	var beak := A.cyl(0.0, 0.045, 0.1, Color("f08a2a"), 6)
	beak.rotation.x = PI * 0.5
	beak.position = Vector3(0, 0.32, 0.12)
	n.add_child(beak)
	n.add_child(A.ball(0.03, Color("f08a2a"), Vector3(0.04, 0.0, 0.02)))
	n.add_child(A.ball(0.03, Color("f08a2a"), Vector3(-0.04, 0.0, 0.02)))
	return n


## A scraggly, wind-bent little pine growing out of a crack: a twisted trunk and flat cloud pads.
static func bonsai(s: float) -> Node3D:
	var n := Node3D.new()
	var pts := [Vector3(0, 0, 0), Vector3(0.3, 0.4, 0.3), Vector3(-0.1, 0.8, 0.6), Vector3(0.5, 1.1, 0.8)]
	for i in 3:
		n.add_child(A.rod(pts[i] * s, pts[i + 1] * s, 0.06 * s, Color("5a4232")))
	for p in [Vector3(0.5, 1.15, 0.8), Vector3(-0.15, 0.85, 0.65), Vector3(0.35, 0.5, 0.35)]:
		var pad := A.ball(0.38 * s, Color("3f6a3a"), p * s)
		pad.scale = Vector3(1.4, 0.45, 1.1)
		n.add_child(pad)
	return n


## A little clump of wildflowers.
static func flowers(at: Vector3, k: int) -> Node3D:
	var n := Node3D.new()
	n.position = at
	for i in 5:
		var a := k * 1.7 + i * 1.3
		var p := Vector3(cos(a) * 0.25, 0.0, sin(a) * 0.2)
		n.add_child(A.rod(p, p + Vector3(0, 0.3 + 0.05 * (i % 3), 0), 0.015, MOSS_DARK))
		n.add_child(A.ball(0.07, FLOWERS[(k + i) % FLOWERS.size()], p + Vector3(0, 0.34 + 0.05 * (i % 3), 0)))
	return n


## A tuft of sea grass and ferns.
static func tuft(at: Vector3, k: int) -> Node3D:
	var n := Node3D.new()
	n.position = at
	for i in 6:
		var a := k * 0.9 + i * 1.05
		n.add_child(A.rod(Vector3.ZERO, Vector3(cos(a) * 0.3, 0.5 + 0.1 * (i % 3), sin(a) * 0.3), 0.025, MOSS if i % 2 else Color("9aaa5a")))
	return n


static func lantern(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(0.22, 0.3, 0.22), WOOD, at))
	n.add_child(A.ball(0.1, GLOW, at, 1.2))
	return n


static func lantern_post(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.rod(at, at + Vector3(0.1, 2.2, 0), 0.07, DRIFT))
	n.add_child(lantern(at + Vector3(0.1, 2.35, 0)))
	return n


## Bird's clothes: made for wind. Goggles (over the eyes or pushed up on the head), a waterproof, climbing shoes.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "BirdKit"
	fig.add_child(kit)
	# the coat painted on (close to the body, owner 26 Dec 2026), its hood a shape behind the head
	var cc: Color = [Color("e8b020"), Color("d84a2a"), Color("2f6f9a"), Color("3f7a4a")][k % 4]
	Appearance.paint(fig, "top_col", cc)
	Appearance.paint(fig, "boot_col", Color("c8343a"))            # climbing shoes
	# the hood up over the head (only over short hair: long hair, a bun or a ponytail stays out) or down on the
	# back; goggles up on the hair or down over the eyes (owner, 26 Dec 2026: two states each)
	var style := String(fig.get_meta("hair_style", ""))
	var hood_up := (k / 2) % 2 == 0
	if fig.has_meta("state_hood"):                 # a state chosen for this person (data/character_focus.json)
		hood_up = String(fig.get_meta("state_hood")) == "up"
	hood_up = hood_up and style in ["pixie", "spiked", "curly_short", "bald"]
	# (a hood down is not drawn: its fold on the back read as a block, owner 26 Dec 2026)
	# the sweater's neckline (owner, 27 Dec 2026): a clean scoop; with the hood up, a V in front that the hood
	# joins, hood and sweater one piece in one colour
	if not hood_up:                                # (with the hood up, the hood's opening is the only V)
		Appearance.neckline(fig, "scoop")
	if hood_up:
		var hood := BodyWrap.hood_up(fig, cc)
		hood.set_meta("garment", true)
		kit.add_child(hood)
	var up := k % 2 == 0
	if fig.has_meta("state_goggles"):
		up = String(fig.get_meta("state_goggles")) == "up"
	kit.add_child(BodyWrap.goggles(fig, up))
	fig.set_meta("wear", "climbing coat; hood %s; goggles %s (%s); red climbing shoes" % ["up" if hood_up else "down (not shown)",
		"up" if up else "down", "on the hair above the hairline" if up else "over the eyes"])


static func _ladder(base: Vector3, tall: float) -> Node3D:
	var n := Node3D.new()
	for s in [-0.25, 0.25]:
		n.add_child(A.rod(base + Vector3(s, 0, 0), base + Vector3(s + 0.05, tall, 0), 0.05, DRIFT))
	for i in int(tall / 0.4):
		n.add_child(A.rod(base + Vector3(-0.25, i * 0.4 + 0.2, 0), base + Vector3(0.25, i * 0.4 + 0.2, 0), 0.03, ROPE))
	return n


## A rope walkway: driftwood planks hung between two ropes, sagging a little.
static func _walkway(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var steps := int(a.distance_to(b) / 0.5)
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := a.lerp(b, t) + Vector3(0, -0.6 * sin(t * PI), 0)
		n.add_child(A.box(Vector3(0.9, 0.05, 0.3), DRIFT, p))
	for s in [-0.45, 0.45]:
		n.add_child(A.rod(a + Vector3(s, 0.9, 0), b + Vector3(s, 0.9, 0), 0.025, ROPE))
	return n
