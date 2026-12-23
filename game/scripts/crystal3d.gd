class_name Crystal3D
extends RefCounted
## Crystal in 3D, from the owner's notes (docs/world.md; the mock-up in Art-Assets wireframes-rpg/towns4.js):
## A-frame houses in bright Norwegian colours in a row along the flood wall; hygge: snow and warmth, a big glazed
## gable, a balcony to jump from into the snow, a chimney smoking. Built over the 2D layout (chunk_data.gd
## crystal()): the sea to the north, the stone flood wall (the quay), the row of A-frames on it.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const PAINT := [Color("b8322e"), Color("e0a32a"), Color("2f5f8f"), Color("3f7a4a"), Color("f2ede2"), Color("8a2f4a")]
const ROOF := Color("2e2a28")
const TRIM := Color("f6f4ee")
const SNOW := Color("f4f8fb")
const GLASS := Color("ffd98a")
const STONE := Color("8f8c86")


## The flood wall's face along the quay, the sea's edge (row QUAY_Y), and a ladder down to a moored boat.
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "CrystalTown"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	var top: float = v.height(gx + 4, gy + ChunkData.CRYSTAL_QUAY)
	var wall := A.box(Vector3(ChunkData.N, top + 2.0, 0.8), STONE, Vector3(ChunkData.N * 0.5, (top - 2.0) * 0.5, ChunkData.CRYSTAL_QUAY + 0.1))
	wall.name = "FloodWall"
	town.add_child(wall)
	for i in int(ChunkData.N / 2):                 # the wall's dressed stones, every other block a shade darker
		town.add_child(A.box(Vector3(1.9, 0.5, 0.06), STONE.darkened(0.12 if i % 2 == 0 else 0.0), Vector3(i * 2.0 + 1.0, top - 0.6, ChunkData.CRYSTAL_QUAY - 0.32)))
	town.add_child(A.box(Vector3(ChunkData.N, 0.25, 1.0), STONE.lightened(0.1), Vector3(ChunkData.N * 0.5, top + 0.12, ChunkData.CRYSTAL_QUAY + 0.2)))   # the coping
	# the ladder down the wall to the water
	for s in [-0.25, 0.25]:
		town.add_child(A.rod(Vector3(20.0 + s, top + 0.6, ChunkData.CRYSTAL_QUAY - 0.38), Vector3(20.0 + s, -1.5, ChunkData.CRYSTAL_QUAY - 0.38), 0.04, Color("3a3a3a")))
	for i in 6:
		town.add_child(A.rod(Vector3(19.75, top - i * 0.5, ChunkData.CRYSTAL_QUAY - 0.38), Vector3(20.25, top - i * 0.5, ChunkData.CRYSTAL_QUAY - 0.38), 0.03, Color("3a3a3a")))


## An A-frame: the roof comes down to the ground on both sides; the gable end at +z is painted, with a big glazed
## triangle, a balcony and a door below. Snow lies on the roof; a chimney smokes on one slope.
static func a_frame(w: float, d: float, h: float, k: int) -> Node3D:
	var n := Node3D.new()
	var paint: Color = PAINT[k % PAINT.size()]
	# the roof: a triangular prism, ridge along z (front to back)
	var roof := _prism(w, d, h, ROOF)
	roof.name = "Walls"
	n.add_child(roof)
	var snow := _prism(w * 0.64, d * 1.0, h * 0.62, SNOW, h * 0.4)          # snow lying on the upper slopes
	n.add_child(snow)
	# the gable ends, painted: a triangle just inside each end
	for z in [d * 0.5 - 0.06, -d * 0.5 + 0.06]:
		var g := _prism(w * 0.9, 0.08, h * 0.92, paint)
		g.position.z = z
		n.add_child(g)
	var front := d * 0.5 + 0.02
	# white trim along both roof edges of the front
	n.add_child(A.rod(Vector3(-w * 0.5, 0, front), Vector3(0, h, front), 0.07, TRIM))
	n.add_child(A.rod(Vector3(w * 0.5, 0, front), Vector3(0, h, front), 0.07, TRIM))
	# the big glazed triangle upstairs, lit warm
	var tri := _prism(w * 0.46, 0.06, h * 0.42, GLASS)
	tri.position = Vector3(0, h * 0.4, front + 0.02)
	tri.material_override = A.mat(GLASS, 0.5)
	n.add_child(tri)
	for i in 3:                                     # its mullions
		n.add_child(A.box(Vector3(0.06, h * 0.4, 0.05), TRIM, Vector3((i - 1) * w * 0.11, h * 0.58, front + 0.06)))
	# the balcony under it: a deck and a rail (the one people jump from into the snow)
	n.add_child(A.box(Vector3(w * 0.5, 0.1, 0.9), Color("6a4a30"), Vector3(0, h * 0.38, front + 0.45)))
	n.add_child(A.box(Vector3(w * 0.5, 0.06, 0.06), TRIM, Vector3(0, h * 0.38 + 0.8, front + 0.88)))
	for i in 6:
		n.add_child(A.box(Vector3(0.05, 0.8, 0.05), TRIM, Vector3(-w * 0.24 + i * w * 0.096, h * 0.38 + 0.4, front + 0.88)))
	# the door and two small windows at ground level, warm light
	n.add_child(A.box(Vector3(0.9, 1.9, 0.06), paint.darkened(0.35), Vector3(0, 0.95, front + 0.02)))
	for s in [-1.0, 1.0]:
		var win := A.box(Vector3(0.5, 0.6, 0.05), GLASS, Vector3(s * w * 0.22, 1.2, front + 0.03))
		win.material_override = A.mat(GLASS, 0.4)
		n.add_child(win)
	# the chimney, through the far slope, with a puff of smoke
	var cx := w * 0.22 * (1.0 if k % 2 == 0 else -1.0)
	n.add_child(A.box(Vector3(0.45, 1.4, 0.45), Color("7a4a3a"), Vector3(cx, h * 0.62 + 0.5, -d * 0.2)))
	n.add_child(A.ball(0.3, Color(0.9, 0.9, 0.92), Vector3(cx + 0.1, h * 0.62 + 1.6, -d * 0.2)))
	n.add_child(A.ball(0.22, Color(0.92, 0.92, 0.94), Vector3(cx + 0.3, h * 0.62 + 2.0, -d * 0.25)))
	return n


## A sled leaning by a door (everyone goes sledding).
static func sled() -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(0.5, 0.06, 1.1), Color("b8322e"), Vector3(0, 0.25, 0)))
	for s in [-0.2, 0.2]:
		n.add_child(A.box(Vector3(0.04, 0.2, 1.2), Color("3a3a3a"), Vector3(s, 0.12, 0.02)))
	n.rotation.x = -1.1
	return n


## A triangular prism: base w on the ground, apex up at h, running d along z. lift raises it (the snow layer).
static func _prism(w: float, d: float, h: float, c: Color, lift := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := d * 0.5
	var l := Vector3(-w * 0.5, lift, 0)
	var r := Vector3(w * 0.5, lift, 0)
	var t := Vector3(0, h + lift, 0)
	var z0 := Vector3(0, 0, -hz)
	var z1 := Vector3(0, 0, hz)
	for tri in [[l + z1, r + z1, t + z1], [r + z0, l + z0, t + z0],
			[l + z0, l + z1, t + z1], [l + z0, t + z1, t + z0], [r + z1, r + z0, t + z0], [r + z1, t + z0, t + z1]]:
		for p in tri:
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := A.mat(c)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi
