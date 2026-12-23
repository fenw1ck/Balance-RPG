class_name Bird3D
extends RefCounted
## Bird in 3D, from the owner's notes (docs/world.md, 22 Dec 2026; the mock-up in Art-Assets
## wireframes-rpg/towns4.js): six apartments carved into the sea cliff and four houses on the moor just above it,
## with little alleys that lead to the cliff stairs, paths and rope walkways. Just above the sea on the dock: one
## building, a home and the fish shop, with four small fishing boats. The cliff homes are carved with some
## windows, one room deep or more; paths on the outside join neighbouring rooms; ladders run to the cliff top and
## only one down to the waterline. Puffins nest on the ledges; scraggly bonsai-shaped pines grow from the cracks
## in the face. The feel is acrobatic: the locals would rather climb the face. Clothes are made for wind: goggles
## (on the head or over the eyes), waterproofs, climbing shoes.
## Bird is not on the world map yet (the eastern continent is still to come): Practice shows it on its own.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const ROCK := Color("7a7268")
const ROCK_DARK := Color("5f584f")
const STRATA := Color("8e857a")
const TURF := Color("6f8a4a")
const SEA := Color("2f6f9a")
const WOOD := Color("7a5a3a")
const ROPE := Color("b89a6a")
const GLOW := Color("ffd98a")
const HIGH := 24.0                                   # the cliff's height above the sea (m)
const LEVELS := [6.0, 12.0, 18.0]                    # the three rows of carved homes
## The six apartments: [x, level, width] (two or three rooms each, shown by their windows).
const FLATS := [[-20.0, 0, 9.0], [-4.0, 0, 7.0], [10.0, 1, 9.0], [-14.0, 1, 8.0], [-24.0, 2, 7.0], [2.0, 2, 10.0]]


## The whole town, sea level at y = 0, the cliff face along x at z = 0, the sea toward +z.
static func town() -> Node3D:
	var n := Node3D.new()
	n.name = "Bird"
	# the sea, and the cliff: a block of rock with strata, a grassy moor on top
	var sea := A.box(Vector3(2000, 0.2, 2000), SEA, Vector3(0, -0.1, 0))
	sea.name = "Sea"
	n.add_child(sea)
	var cliff := A.box(Vector3(240, HIGH, 200), ROCK, Vector3(0, HIGH * 0.5, -100))
	cliff.name = "Cliff"
	n.add_child(cliff)
	for i in 9:                                       # the strata: bands across the face, a little proud
		var y := 2.0 + i * 2.5 + (0.6 if i % 2 == 0 else 0.0)
		n.add_child(A.box(Vector3(240, 0.35 + 0.2 * (i % 3), 0.2), STRATA if i % 2 == 0 else ROCK_DARK, Vector3(0, y, 0.08)))
	n.add_child(A.box(Vector3(240, 0.4, 200), TURF, Vector3(0, HIGH + 0.2, -100)))
	# the dock, just above the sea: the one building (a home and the fish shop) and four small boats
	n.add_child(A.box(Vector3(22, 1.2, 7), Color("6a6258"), Vector3(4, 0.6, 3.5)))
	var dock := A.box(Vector3(14, 0.25, 3), WOOD, Vector3(6, 1.0, 8.5))
	dock.name = "Pier"
	n.add_child(dock)
	for x in [0.0, 4.0, 8.0, 12.0]:
		n.add_child(A.rod(Vector3(x, -0.5, 9.9), Vector3(x, 1.3, 9.9), 0.15, WOOD.darkened(0.2)))
	var shop := fish_shop()
	shop.position = Vector3(2.0, 1.2, 2.6)
	n.add_child(shop)
	for i in 4:
		var b := boat(i)
		b.position = Vector3(1.0 + i * 3.4, 0.2, 11.6 + (i % 2) * 0.6)
		b.rotation.y = 0.2 * (i % 2 * 2 - 1)
		n.add_child(b)
	# the only ladder down to the waterline, from the dock's edge
	n.add_child(_ladder(Vector3(-6.2, -0.3, 7.0), 1.6))
	# the six carved apartments, their ledges, and the paths joining neighbours
	for k in FLATS.size():
		var f: Array = FLATS[k]
		var fl := flat(float(f[2]), k)
		fl.position = Vector3(float(f[0]), float(LEVELS[int(f[1])]), 0)
		fl.name = "Apartment %d" % (k + 1)
		n.add_child(fl)
	for lv in 3:                                      # a ledge path along each row, joining the rooms outside
		var y: float = LEVELS[lv]
		n.add_child(A.box(Vector3(44, 0.3, 1.1), ROCK_DARK, Vector3(-6, y - 0.15, 0.55)))
	# rope walkways between rows where the ledges don't meet
	n.add_child(_walkway(Vector3(5.5, LEVELS[0], 1.0), Vector3(10.0, LEVELS[1], 1.0)))
	n.add_child(_walkway(Vector3(-10.0, LEVELS[1], 1.0), Vector3(-19.5, LEVELS[2], 1.0)))
	# the tourist stairs: switchbacks from the dock to the top (the locals climb the face instead)
	var st := stairs()
	st.position = Vector3(18.0, 0, 0)
	n.add_child(st)
	# ladders from the top row up to the moor
	for x in [-22.0, 4.0, 9.0]:
		n.add_child(_ladder(Vector3(x, LEVELS[2], 0.6), HIGH - LEVELS[2] + 0.4))
	# the moor: four houses with alleys between, leading to the stairs and ladders
	var at := [Vector3(-18, HIGH + 0.4, -9), Vector3(-6, HIGH + 0.4, -12), Vector3(6, HIGH + 0.4, -8), Vector3(14, HIGH + 0.4, -14)]
	for i in 4:
		var h := moor_house(i)
		h.position = at[i]
		h.rotation.y = PI + (0.15 if i % 2 == 0 else -0.1)
		h.name = "Moor house %d" % (i + 1)
		n.add_child(h)
	for i in 4:                                       # the alleys: gravel ways from each house to the cliff edge
		var p: Vector3 = at[i]
		n.add_child(A.box(Vector3(1.4, 0.05, absf(p.z) - 3.0), Color("b0a48c"), Vector3(p.x + 2.6, HIGH + 0.43, (p.z + 3.0) * 0.5 - 1.5)))
	n.add_child(A.box(Vector3(44, 0.05, 1.6), Color("b0a48c"), Vector3(0, HIGH + 0.43, -1.4)))   # the cliff-top way
	# puffins on the ledges, bonsai pines in the cracks
	for i in 14:
		var lv: int = i % 3
		var p := puffin()
		p.position = Vector3(-26.0 + fmod(i * 7.3, 46.0), float(LEVELS[lv]), 0.9)
		p.rotation.y = 0.5 * (i % 4) - 0.75
		n.add_child(p)
	for i in 7:
		var b := bonsai(0.8 + 0.25 * (i % 3))
		b.position = Vector3(-28.0 + i * 8.4, 3.5 + fmod(i * 5.7, 17.0), 0.1)
		n.add_child(b)
	return n


## An apartment carved into the face: a darker recess, a door, two or three windows (one per room), a balcony
## ledge outside. Front at +z.
static func flat(w: float, k: int) -> Node3D:
	var n := Node3D.new()
	var recess := A.box(Vector3(w, 3.2, 0.15), ROCK_DARK, Vector3(0, 1.7, 0.05))
	recess.name = "Walls"
	n.add_child(recess)
	n.add_child(A.box(Vector3(w + 0.4, 0.25, 0.25), STRATA, Vector3(0, 3.4, 0.12)))   # the carved lintel
	n.add_child(A.box(Vector3(0.95, 2.1, 0.06), [Color("2f5f8f"), Color("b8322e"), Color("e0a32a")][k % 3], Vector3(-w * 0.35, 1.05, 0.16)))
	var rooms := 2 + k % 2
	for r in rooms:                                   # a window for each room, lit; storage and sleeping nooks deeper in
		var x := -w * 0.1 + r * (w * 0.55 / float(rooms))
		var win := A.box(Vector3(0.9, 0.9, 0.06), GLOW, Vector3(x, 1.8, 0.16))
		win.material_override = A.mat(GLOW, 0.4)
		n.add_child(win)
	n.add_child(A.box(Vector3(w, 0.3, 1.8), ROCK, Vector3(0, -0.15, 0.9)))             # the balcony ledge
	for i in 4:                                       # a rope rail along it
		n.add_child(A.rod(Vector3(-w * 0.5 + i * w / 3.0, 0, 1.75), Vector3(-w * 0.5 + i * w / 3.0, 1.0, 1.75), 0.04, WOOD))
	n.add_child(A.rod(Vector3(-w * 0.5, 1.0, 1.75), Vector3(w * 0.5, 1.0, 1.75), 0.03, ROPE))
	return n


## The dock's one building: a home upstairs and the fish shop below, with its counter open to the pier.
static func fish_shop() -> Node3D:
	var n := Node3D.new()
	var walls := A.box(Vector3(8, 5, 4.4), Color("dcd2c0"), Vector3(0, 2.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := Crystal3D._prism(9.0, 5.2, 2.0, Color("3f4a52"))
	roof.rotation.y = PI * 0.5
	roof.scale = Vector3(5.2 / 9.0, 1, 9.0 / 5.2)
	roof.position.y = 5.0
	n.add_child(roof)
	n.add_child(A.box(Vector3(4.0, 1.6, 0.1), Color("2a2a2a"), Vector3(-1.4, 1.6, 2.22)))     # the shop's opening
	n.add_child(A.box(Vector3(4.2, 0.9, 0.6), Color("b8c8d0"), Vector3(-1.4, 0.45, 2.5)))     # the counter on ice
	for i in 5:
		n.add_child(A.box(Vector3(0.5, 0.12, 0.2), Color("9ab0b8"), Vector3(-3.0 + i * 0.8, 0.95, 2.5)))
	var awn := A.box(Vector3(4.6, 0.08, 1.4), Color("2f7f8f"), Vector3(-1.4, 2.6, 2.8))
	awn.rotation.x = 0.35
	n.add_child(awn)
	n.add_child(A.box(Vector3(0.9, 2.0, 0.1), Color("b8322e"), Vector3(2.4, 1.0, 2.22)))      # the home's door
	for x in [-2.0, 0.6, 2.6]:
		var w := A.box(Vector3(0.8, 0.8, 0.06), GLOW, Vector3(x, 3.7, 2.24))
		w.material_override = A.mat(GLOW, 0.4)
		n.add_child(w)
	var sign := Label3D.new()
	sign.text = "Fish"
	sign.font_size = 64
	sign.outline_size = 10
	sign.pixel_size = 0.01
	sign.position = Vector3(-1.4, 3.0, 2.3)
	n.add_child(sign)
	return n


static func boat(k: int) -> Node3D:
	var n := Node3D.new()
	var hull := A.cyl(1.0, 1.0, 1.0, [Color("c8463a"), Color("f2ede2"), Color("3f7fb0"), Color("e0a32a")][k % 4], 10)
	hull.rotation.x = PI * 0.5
	hull.scale = Vector3(0.75, 3.2, 0.45)
	n.add_child(hull)
	n.add_child(A.box(Vector3(1.4, 0.1, 3.0), WOOD, Vector3(0, 0.3, 0)))
	n.add_child(A.rod(Vector3(0, 0.3, 0.4), Vector3(0, 2.4, 0.4), 0.05, WOOD))
	return n


## The tourist stairs: a zigzag of flights and landings up the face, with a rail.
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
			n.add_child(A.box(Vector3(0.55, 0.15, 1.2), Color("9a8e7a"), Vector3(x, y0 + (s + 1) * rise / 12.0, 0.65)))
		n.add_child(A.box(Vector3(1.6, 0.25, 1.3), Color("9a8e7a"), Vector3(dir * 3.6, y0 + rise, 0.65)))   # the landing
		n.add_child(A.rod(Vector3(dir * -3.0, y0 + 1.0, 1.25), Vector3(dir * 3.0, y0 + rise + 1.0, 1.25), 0.04, Color("3a3a3a")))
	return n


## A low stone house on the moor, built for the wind: thick walls, a turf roof, small deep windows.
static func moor_house(k: int) -> Node3D:
	var n := Node3D.new()
	var walls := A.box(Vector3(6.0, 2.6, 4.5), Color("8e877c").lightened(0.05 * (k % 3)), Vector3(0, 1.3, 0))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := Crystal3D._prism(5.4, 6.6, 1.8, TURF)
	roof.rotation.y = PI * 0.5
	roof.position.y = 2.6
	n.add_child(roof)
	n.add_child(A.box(Vector3(0.9, 1.9, 0.1), [Color("2f5f8f"), Color("e0a32a"), Color("3f7a4a"), Color("b8322e")][k % 4], Vector3(-1.2, 0.95, -2.28)))
	for x in [0.8, 2.2]:
		var w := A.box(Vector3(0.6, 0.6, 0.08), GLOW, Vector3(x, 1.5, -2.28))
		w.material_override = A.mat(GLOW, 0.3)
		n.add_child(w)
	n.add_child(A.box(Vector3(0.6, 1.0, 0.6), Color("6a5a4a"), Vector3(2.2, 3.9, 0.6)))        # the chimney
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


## Bird's clothes: made for wind. Goggles (over the eyes or pushed up on the head), a waterproof, climbing shoes.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "BirdKit"
	fig.add_child(kit)
	var coat := A.cyl(0.21, 0.24, 0.62, [Color("e8b020"), Color("d84a2a"), Color("2f6f9a"), Color("3f7a4a")][k % 4], 12)
	coat.position.y = 1.18
	kit.add_child(coat)
	var hood := A.ball(0.16, coat.material_override.albedo_color.darkened(0.1), Vector3(0, 1.62, 0.07))
	kit.add_child(hood)
	var up := k % 2 == 0                              # goggles up on the head, or over the eyes
	var gy := 1.83 if up else 1.69
	for s in [-0.05, 0.05]:
		var lens := A.cyl(0.04, 0.04, 0.03, Color("2a2a2a"), 10)
		lens.rotation.x = PI * 0.5
		lens.position = Vector3(s, gy, -0.13 if not up else -0.06)
		kit.add_child(lens)
		var glass := A.cyl(0.03, 0.03, 0.035, Color("6ab0c8"), 10)
		glass.rotation.x = PI * 0.5
		glass.position = Vector3(s, gy, (-0.13 if not up else -0.06) - 0.005)
		kit.add_child(glass)
	kit.add_child(A.box(Vector3(0.26, 0.03, 0.26), Color("2a2a2a"), Vector3(0, gy, 0.0)))   # the strap
	for s in [-0.09, 0.09]:                           # climbing shoes
		kit.add_child(A.box(Vector3(0.1, 0.08, 0.24), Color("c8343a"), Vector3(s, 0.04, -0.03)))


static func _ladder(base: Vector3, tall: float) -> Node3D:
	var n := Node3D.new()
	for s in [-0.25, 0.25]:
		n.add_child(A.rod(base + Vector3(s, 0, 0), base + Vector3(s, tall, 0), 0.04, WOOD))
	for i in int(tall / 0.4):
		n.add_child(A.rod(base + Vector3(-0.25, i * 0.4 + 0.2, 0), base + Vector3(0.25, i * 0.4 + 0.2, 0), 0.03, WOOD))
	return n


## A rope walkway: planks hung between two ropes, sagging a little.
static func _walkway(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var steps := int(a.distance_to(b) / 0.5)
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := a.lerp(b, t) + Vector3(0, -0.6 * sin(t * PI), 0)
		n.add_child(A.box(Vector3(0.3, 0.05, 0.9), WOOD, p))
	for s in [-0.45, 0.45]:
		n.add_child(A.rod(a + Vector3(0, 0.9, s), b + Vector3(0, 0.9, s), 0.025, ROPE))
	return n
