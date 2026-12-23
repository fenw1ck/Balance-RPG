class_name GoodRoad3D
extends RefCounted
## Good Road in 3D, from the owner's notes (docs/world.md; the mock-up in Art-Assets wireframes-rpg/towns4.js):
## an old fishing village, cheap, run-down and not built to code, but very well insulated. Walls of mismatched
## boards with stuffing poking from the gaps, a boarded window, a salvaged porthole, a door hung crooked, sod
## banked against the end walls, very thick seaweed thatch sagging in the middle and held down by rope and
## stones, a tin lean-to and a tarp patch. Tarred net sheds with an upturned boat for a roof; lobster pots, a
## drying rack and nets by the water. Built over the 2D layout (scripts/chunk_data.gd good_road_*).

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const BOARDS := [Color("8a7a66"), Color("6f6252"), Color("9a8a70"), Color("7a6e60"), Color("5e5448"), Color("a08c6c")]
const STUFFING := Color("e4dcc8")
const THATCH := Color("4a4a2e")
const THATCH_DARK := Color("38381f")
const SOD := Color("5f7a42")
const TIN := Color("9aa0a4")
const TARP := Color("3f6aa0")
const TAR := Color("2a2622")
const ROPE := Color("b89a6a")
const STONE := Color("8a867c")


## The waterfront's extras by the net sheds: lobster pots, a drying rack with fish, nets over a rail.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	if cd.piece != "Good Road waterfront":
		return
	var town := Node3D.new()
	town.name = "GoodRoadTown"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	for i in 4:
		var p := lobster_pot()
		var at := Vector2(20.6 + (i % 2) * 0.7, 14.6 + (i / 2) * 0.6)
		p.position = Vector3(at.x, float(v.height(gx + int(at.x), gy + int(at.y))) + (0.42 if i == 3 else 0.0), at.y)
		p.rotation.y = i * 0.7
		town.add_child(p)
	var r := drying_rack()
	r.position = Vector3(18.0, v.height(gx + 18, gy + 11), 11.2)
	town.add_child(r)


## A Good Road home: k picks its boards and patches; damaged ones sag and show a hole in the thatch.
## Front (the door) at +z.
static func shack(w: float, d: float, h: float, k: int, damaged := false) -> Node3D:
	var n := Node3D.new()
	var wall_h := h * 0.62
	var walls := A.box(Vector3(w, wall_h, d), BOARDS[k % BOARDS.size()], Vector3(0, wall_h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	# mismatched boards: strips of other colours across the front and sides, a few set a little proud
	for i in 7:
		var bw := w / 7.0
		var col: Color = BOARDS[(k + i * 3) % BOARDS.size()]
		var lift := (0.04 if (i + k) % 3 == 0 else 0.0)
		n.add_child(A.box(Vector3(bw * 0.92, wall_h - lift, 0.04), col, Vector3(-w * 0.5 + bw * (i + 0.5), (wall_h - lift) * 0.5, d * 0.5 + 0.02)))
		n.add_child(A.box(Vector3(bw * 0.92, wall_h, 0.04), BOARDS[(k + i * 5 + 1) % BOARDS.size()], Vector3(-w * 0.5 + bw * (i + 0.5), wall_h * 0.5, -d * 0.5 - 0.02)))
	# stuffing poking out of the gaps (it is very well insulated)
	for i in 9:
		var sx := -w * 0.45 + w * 0.9 * fmod(i * 0.37 + k * 0.13, 1.0)
		var sy := wall_h * (0.2 + 0.7 * fmod(i * 0.61 + k * 0.29, 1.0))
		n.add_child(A.ball(0.07 + 0.03 * (i % 3), STUFFING, Vector3(sx, sy, d * 0.5 + 0.06)))
	# the door, hung crooked, with a brass knob
	var door := A.box(Vector3(0.8, 1.75, 0.06), Color("5a4a3a"), Vector3(-w * 0.12, 0.9, d * 0.5 + 0.05))
	door.rotation.z = 0.04 + 0.03 * (k % 3)
	n.add_child(door)
	n.add_child(A.ball(0.05, Color("c8a04a"), Vector3(-w * 0.12 + 0.28, 0.95, d * 0.5 + 0.1)))
	# a boarded window, and a porthole someone salvaged
	n.add_child(A.box(Vector3(0.75, 0.6, 0.05), Color("4a5a6a"), Vector3(w * 0.28, wall_h * 0.62, d * 0.5 + 0.04)))
	var plank := A.box(Vector3(0.95, 0.12, 0.05), Color("a07a5a"), Vector3(w * 0.28, wall_h * 0.62, d * 0.5 + 0.08))
	plank.rotation.z = 0.55
	n.add_child(plank)
	var port := A.cyl(0.24, 0.24, 0.08, Color("b08a4a"), 12)
	port.rotation.x = PI * 0.5
	port.position = Vector3(w * 0.36, wall_h * 0.66, -d * 0.5 - 0.06)
	n.add_child(port)
	var glass := A.cyl(0.17, 0.17, 0.1, Color("6a8a9a"), 12)
	glass.rotation.x = PI * 0.5
	glass.position = port.position + Vector3(0, 0, -0.01)
	n.add_child(glass)
	# sod banked against both end walls
	for s in [-1.0, 1.0]:
		var sod := A.box(Vector3(0.7, wall_h * 0.7, d * 0.95), SOD, Vector3(s * (w * 0.5 + 0.12), wall_h * 0.22, 0))
		sod.rotation.z = -s * 0.55                 # a bank leaning on the wall
		n.add_child(sod)
	# the roof: a very thick seaweed thatch, sagging in the middle, rope over it weighted with stones
	var rh := h - wall_h + 0.5
	for i in 3:                                   # three sections, the middle one lower: the sag
		var sag := 0.18 if i == 1 else 0.0
		var sec := _gable(d + 0.9, w / 3.0 + 0.3, rh, THATCH if i != 1 else THATCH_DARK)
		sec.rotation.y = PI * 0.5                 # the ridge runs along the house (x)
		sec.position = Vector3(-w / 3.0 + i * w / 3.0, wall_h - 0.1 - sag, 0)
		n.add_child(sec)
	if damaged:                                   # the storm tore a hole: a dark gap in the thatch
		n.add_child(A.box(Vector3(w * 0.25, 0.25, d * 0.3), Color("1a1814"), Vector3(w * 0.15, wall_h + rh * 0.45, d * 0.12)))
	for i in 3:
		var x := -w * 0.35 + i * w * 0.35
		var top := Vector3(x, wall_h + rh - (0.18 if i == 1 else 0.0) + 0.05, 0)
		for s in [-1.0, 1.0]:
			var eave := Vector3(x, wall_h - 0.15, s * (d * 0.5 + 0.45))
			n.add_child(A.rod(top, eave, 0.025, ROPE))
			n.add_child(A.ball(0.16, STONE, eave + Vector3(0, -0.2, s * 0.05)))
	# a tin lean-to on one end, and a tarp patch on the thatch
	var side := 1.0 if k % 2 == 0 else -1.0
	var lean := A.box(Vector3(1.1, 0.06, d * 0.7), TIN, Vector3(side * (w * 0.5 + 0.55), wall_h * 0.7, 0))
	lean.rotation.z = side * -0.35
	n.add_child(lean)
	for z in [-d * 0.3, d * 0.3]:
		n.add_child(A.rod(Vector3(side * (w * 0.5 + 1.05), 0, z), Vector3(side * (w * 0.5 + 1.05), wall_h * 0.55, z), 0.04, Color("6a5a48")))
	var tarp := A.box(Vector3(w * 0.3, 0.05, d * 0.35), TARP, Vector3(-side * w * 0.2, wall_h + rh * 0.55, -d * 0.18))
	tarp.rotation.x = 0.55
	n.add_child(tarp)
	if damaged:
		n.rotation = Vector3(0.03, 0.0, -0.04)       # sagging: the storm's damage (the 2D world patches it)
	return n


## A tarred net shed with an upturned boat for its roof.
static func net_shed(w: float, d: float, h: float, k: int) -> Node3D:
	var n := Node3D.new()
	var wall_h := h * 0.6
	var walls := A.box(Vector3(w, wall_h, d), TAR, Vector3(0, wall_h * 0.5, 0))
	walls.name = "Walls"
	n.add_child(walls)
	n.add_child(A.box(Vector3(0.7, 1.5, 0.05), Color("3a322a"), Vector3(0, 0.75, d * 0.5 + 0.03)))
	# the boat, keel up: a long half-cylinder of painted planks
	var hull := A.cyl(1.0, 1.0, 1.0, [Color("c8463a"), Color("3f7fb0"), Color("e8d8b0")][(k / 3) % 3], 12)
	hull.rotation.x = PI * 0.5                    # lying along z, keel up; the lower half is inside the walls
	hull.scale = Vector3(w * 0.5, d * 1.2, (h - wall_h) * 0.85)
	hull.position = Vector3(0, wall_h, 0)
	n.add_child(hull)
	n.add_child(A.box(Vector3(0.12, 0.1, d * 1.3), Color("5a4a3a"), Vector3(0, wall_h + h - wall_h + 0.25, 0)))     # the keel
	# nets hung to dry over a rail along the side
	n.add_child(A.rod(Vector3(w * 0.5 + 0.3, 1.6, -d * 0.4), Vector3(w * 0.5 + 0.3, 1.6, d * 0.4), 0.03, Color("6a5a48")))
	var net := A.box(Vector3(0.04, 1.1, d * 0.75), Color("5a6a5a"), Vector3(w * 0.5 + 0.32, 1.05, 0))
	net.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.material_override.albedo_color.a = 0.75
	n.add_child(net)
	return n


static func lobster_pot() -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(0.6, 0.06, 0.4), Color("6a5236"), Vector3(0, 0.03, 0)))
	for i in 4:
		var hoop := A.cyl(0.2, 0.2, 0.03, Color("8a6a48"), 10)
		hoop.rotation.z = PI * 0.5
		hoop.position = Vector3(-0.24 + i * 0.16, 0.2, 0)
		n.add_child(hoop)
	var mesh := A.box(Vector3(0.56, 0.36, 0.36), Color("c8b890"), Vector3(0, 0.2, 0))
	mesh.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override.albedo_color.a = 0.35
	n.add_child(mesh)
	return n


static func drying_rack() -> Node3D:
	var n := Node3D.new()
	for x in [-1.0, 1.0]:
		n.add_child(A.rod(Vector3(x, 0, 0), Vector3(x, 1.7, 0), 0.05, Color("6a5a48")))
	n.add_child(A.rod(Vector3(-1.05, 1.6, 0), Vector3(1.05, 1.6, 0), 0.04, Color("6a5a48")))
	for i in 6:                                   # split fish drying on the rail
		var f := A.box(Vector3(0.14, 0.42, 0.03), Color("c8a878"), Vector3(-0.8 + i * 0.32, 1.35, 0))
		f.rotation.z = 0.08 * (i % 2 * 2 - 1)
		n.add_child(f)
	return n


## A gabled roof: a ridge along z, eaves overhanging, its peak h above its eaves.
static func _gable(w: float, d: float, h: float, c: Color) -> Node3D:
	return Crystal3D._prism(w * 1.15, d, h, c)
