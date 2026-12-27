class_name Station3D
extends RefCounted
## The Research Station from outside, from the owner's notes (docs/world.md): about ten domes on the ice, joined
## by corridors on the ground. Five small sleeping quarters, the greenhouse (glazed), the labs, the galley and the
## cliff swallow roost (owner, 22 Dec 2026). The way in leads into the station itself (scenes/station.tscn).

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const SHELL := Color("b8c6d0")
const RIB := Color("5f6f7c")
const GLASS := Color(0.7, 0.9, 0.85, 0.55)
const CORRIDOR := Color("9aa8b2")
const GLOW := Color("ffe0a0")


## The corridors: each dome joined to its nearest neighbours on the ground.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "StationTown"
	node.add_child(town)
	var centres: Array = []
	for t in cd.things:
		if t.kind == "dome":
			centres.append(Vector3(t.x + t.w * 0.5, 0, t.y + t.d * 0.5))
	var joined := {}
	for i in centres.size():
		var best := -1
		var bd := 1e9
		for j in centres.size():
			if j == i or joined.has(Vector2i(mini(i, j), maxi(i, j))):
				continue
			var dd: float = (centres[i] as Vector3).distance_to(centres[j])
			if dd < bd:
				bd = dd
				best = j
		if best >= 0:
			joined[Vector2i(mini(i, best), maxi(i, best))] = true
			town.add_child(corridor(centres[i], centres[best]))


## A dome: a ribbed shell on a low ring wall, a door, round windows; k == 1 is the glazed greenhouse.
static func dome(r: float, k: int) -> Node3D:
	var n := Node3D.new()
	var glazed := k == 1
	var shell := A.ball(r, SHELL, Vector3(0, 0.6, 0))
	shell.scale = Vector3(1, 0.85, 1)
	shell.name = "Walls"
	if glazed:
		var m := A.mat(GLASS)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shell.material_override = m
		for i in 6:                                   # green inside
			n.add_child(A.ball(r * 0.25, Color("4f8f3a"), Vector3(cos(i) * r * 0.5, 0.8, sin(i) * r * 0.5)))
	n.add_child(shell)
	n.add_child(A.cyl(r, r, 0.6, RIB, 20))
	n.get_child(-1).position.y = 0.3
	for i in 3:                                       # rings round the shell
		var ring := A.cyl(r * (0.98 - i * 0.22), r * (1.0 - i * 0.22), 0.12, RIB, 24)
		ring.position.y = 0.6 + r * 0.85 * (0.2 + i * 0.3)
		n.add_child(ring)
	n.add_child(A.box(Vector3(1.0, 1.9, 0.2), Color("4a5a6a"), Vector3(0, 0.95, r - 0.05)))
	for s in [-1.0, 1.0]:
		var w := A.cyl(0.3, 0.3, 0.1, GLOW, 12)
		w.rotation.x = PI * 0.5
		w.position = Vector3(s * r * 0.5, r * 0.55, r * 0.8)
		w.material_override = A.mat(GLOW, 0.5)
		n.add_child(w)
	return n


## A corridor on the ground between two domes: a low tube with windows.
static func corridor(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var tube := A.rod(a + Vector3(0, 1.1, 0), b + Vector3(0, 1.1, 0), 1.0, CORRIDOR)
	n.add_child(tube)
	var steps := int(a.distance_to(b) / 2.0)
	for i in steps:
		var p := a.lerp(b, (i + 0.5) / maxf(1.0, steps)) + Vector3(0, 1.4, 0)
		n.add_child(A.ball(0.2, GLOW, p, 0.4))
	return n
