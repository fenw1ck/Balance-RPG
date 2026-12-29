class_name Cove3D
extends RefCounted
## Pirate's Cove in 3D, from the owner's notes (docs/world.md; the mock-up in Art-Assets wireframes-rpg): the
## crescent island; a harbour with a cave: huts, stilt boats and cave dwellings, sea-glass windows and fences, a
## crow's nest far above a tropical treeline. Sailing, smuggling, treasure maps and the hidden islands. Clothes:
## the classic pirate (red sash, curved sword, eye patch), or Tidal's bathing suits in bolder colours with flashy
## accessories.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const ROCK := Color("8a7a6a")
const THATCH := Color("c8a85a")
const WOOD := Color("7a5a3a")
const SEAGLASS := [Color("7fd0c0"), Color("8ab8e8"), Color("a8e0a0"), Color("f0c8a0")]
const PALM := Color("4f8f3a")


## A sea-glass fence along the beach.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "CoveTown"
	node.add_child(town)
	for i in 14:
		var a := PI * 0.15 + i * 0.12
		var p := Vector3(16 + cos(a) * 12.5, 0, 16 - sin(a) * 12.5)
		town.add_child(A.rod(p, p + Vector3(0, 1.0, 0), 0.06, WOOD))
		var g := A.box(Vector3(0.5, 0.5, 0.06), SEAGLASS[i % SEAGLASS.size()], p + Vector3(0.3, 0.6, 0))
		g.material_override = A.mat(SEAGLASS[i % SEAGLASS.size()], 0.3)
		town.add_child(g)


## The harbour cave: a rocky mound with a dark mouth, cave homes with sea-glass windows in its face.
static func cave(w: float, d: float, h: float) -> Node3D:
	var n := Node3D.new()
	var mound := A.ball(1.0, ROCK, Vector3(0, 0, 0))
	mound.scale = Vector3(w * 0.6, h, d * 0.8)
	mound.name = "Walls"
	n.add_child(mound)
	var mouth := A.ball(1.0, Color("1a1612"), Vector3(0, 0.6, d * 0.55))
	mouth.scale = Vector3(w * 0.18, h * 0.35, 0.6)
	n.add_child(mouth)
	for i in 4:                                       # cave homes' windows
		var g: Color = SEAGLASS[i % SEAGLASS.size()]
		var win := A.cyl(0.35, 0.35, 0.1, g, 10)
		win.rotation.x = PI * 0.5
		win.position = Vector3(-w * 0.35 + i * w * 0.23, h * 0.45 + (i % 2) * 1.2, d * 0.62 - (i % 2) * 0.5)
		win.material_override = A.mat(g, 0.4)
		n.add_child(win)
	return n


## A hut on stilts: palm-thatched, sea-glass windows, a little ladder.
static func hut(w: float, d: float, h: float, k: int) -> Node3D:
	var n := Node3D.new()
	for x in [-w * 0.4, w * 0.4]:
		for z in [-d * 0.4, d * 0.4]:
			n.add_child(A.rod(Vector3(x, 0, z), Vector3(x, 1.2, z), 0.1, WOOD))
	var walls := A.box(Vector3(w * 0.9, h * 0.45, d * 0.9), Color("b89a6a"), Vector3(0, 1.2 + h * 0.22, 0))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := A.cyl(0.0, maxf(w, d) * 0.75, h * 0.45, THATCH, 8)
	roof.position.y = 1.2 + h * 0.45 + h * 0.2
	n.add_child(roof)
	var g: Color = SEAGLASS[k % SEAGLASS.size()]
	var win := A.box(Vector3(0.6, 0.5, 0.06), g, Vector3(w * 0.2, 1.2 + h * 0.25, d * 0.46))
	win.material_override = A.mat(g, 0.4)
	n.add_child(win)
	for i in 4:
		n.add_child(A.rod(Vector3(-w * 0.2 - 0.25, i * 0.3, d * 0.6), Vector3(-w * 0.2 + 0.25, i * 0.3, d * 0.6), 0.03, WOOD))
	return n


## The crow's nest: a tall mast far above the treeline, a barrel lookout and a flag.
static func nest(h: float) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.rod(Vector3.ZERO, Vector3(0, h, 0), 0.18, WOOD))
	var barrel := A.cyl(0.7, 0.6, 1.0, WOOD.darkened(0.1), 12)
	barrel.position.y = h - 0.3
	n.add_child(barrel)
	n.add_child(A.box(Vector3(1.2, 0.7, 0.04), Color("1a1a1a"), Vector3(0.6, h + 1.2, 0)))      # the flag
	n.add_child(A.ball(0.12, Color("f4f0e8"), Vector3(0.6, h + 1.25, 0.03)))
	for i in int(h / 0.6):                            # rungs
		n.add_child(A.rod(Vector3(-0.25, i * 0.6 + 0.3, 0.2), Vector3(0.25, i * 0.6 + 0.3, 0.2), 0.03, WOOD))
	return n


static func palm(h: float, k: int) -> Node3D:
	var n := Node3D.new()
	var lean := Vector3(0.4 * sin(k), 0, 0.4 * cos(k))
	n.add_child(A.rod(Vector3.ZERO, lean * h * 0.3 + Vector3(0, h, 0), 0.18, Color("8a6a48")))
	var top := lean * h * 0.3 + Vector3(0, h, 0)
	for i in 7:
		var a := TAU * i / 7.0 + k
		var leaf := A.box(Vector3(0.5, 0.06, 2.6), PALM, top + Vector3(cos(a) * 1.1, -0.35, sin(a) * 1.1))
		leaf.rotation = Vector3(0.45, -a + PI * 0.5, 0)
		n.add_child(leaf)
	for i in 3:
		n.add_child(A.ball(0.18, Color("6a4a2a"), top + Vector3(0.2 * cos(i * 2.1), -0.3, 0.2 * sin(i * 2.1))))
	return n


## Pirate's Cove's clothes: the classic pirate: a red sash, a curved sword, an eye patch, a tricorn.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "PirateKit"
	fig.add_child(kit)
	fig.set_meta("wear", "pirate: shirt, red sash, cutlass at the hip, eye patch, tricorn hat")
	# sewn (owner, 29 Dec 2026): the open shirt, the sash over it, the trousers
	TownDress.sewn(fig, [["vshirt", "top_col"], ["sash", Color("c8243a")], ["trousers", "trouser_col"]])
	TownDress.sewn_hair(fig)
	var sword := A.box(Vector3(0.04, 0.7, 0.08), Color("c8c8d0"), BodyWrap.surface_point(fig, 0.75, PI * 0.5, 0.04))
	sword.rotation.z = 0.25
	kit.add_child(sword)
	kit.add_child(A.box(Vector3(0.08, 0.06, 0.02), Color("111111"), Vector3(-0.05 if k % 2 else 0.05, 1.69, -0.14)))   # eye patch
	var seat := BodyWrap.hat_seat(fig)                       # the tricorn on the head, tilted with its band
	# three-sided: its inner circle (half the corner radius) holds the head; the hair is pressed under it
	var hat := A.cyl(2.0 * seat[1] + 0.012, 2.0 * seat[1] + 0.02, 0.12, Color("1e1a1a"), 3)
	hat.transform = Transform3D(seat[2], seat[0]) * Transform3D(Basis(), Vector3(0, 0.06, 0))
	BodyWrap.hat_press(fig, Transform3D(seat[2], seat[0]), seat[1], seat[1], 0.116)
	kit.add_child(hat)
