extends Node2D
## Draws the ground of one chunk: tiles, the walls under raised levels, and stairs (climbing in any
## of the four directions). Placeholder colours until the Art-Assets tiles arrive.
## The node sits at the chunk's corner; drawing is in the chunk's local tiles.
## The chunk is drawn as 16 patches of 8 by 8 tiles (9 Dec 2026, for speed): the screen only draws the
## patches in view, and new patches are built a few a frame (main.gd), so walking never stalls.

const P := 8  # tiles per patch side


class Patch extends Node2D:
	var g  # the Ground
	var px := 0
	var py := 0
	var built := false

	func build() -> void:
		built = true
		queue_redraw()

	func center() -> Vector2:
		return g.position + Iso.to_screen(px * P + P / 2.0, py * P + P / 2.0, 0)

	func _draw() -> void:
		if not built:
			return
		g.B = Batch.new()
		for ty in range(py * P, py * P + P):
			for tx in range(px * P, px * P + P):
				g._tile(tx, ty)
		g.B.flush(self)
		g.B = null

const COL := {
	"sea": Color("2f5d78"), "sand": Color("b8a072"), "grass": Color("5f7b46"), "lane": Color("6f8a52"), "rise": Color("5f7b46"),
	"stairs": Color("5f7b46"), "path": Color("8a7a5c"), "pier": Color("7a5c3a"), "river": Color("3f7896"),
	"stones": Color("8c8c84"), "bridge": Color("7a5c3a"), "rock": Color("8c8c84"), "field": Color("6a4e32"), "bed": Color("5a4030"),
	"cave": Color("4a4238"), "wall": Color("1e1a16"), "flags": Color("cfc6b2"), "snow": Color("e4eaee"), "ice": Color("a9c9d9"), "duct": Color("3e464e"),
}

## Palettes from the Euclid art (Art-Assets floors.js: oak planks, limestone flags), and dirt.
const OAK := [Color("b0814f"), Color("a47548"), Color("bb8c58"), Color("9a6c40")]
const STONE := [Color("cfc6b2"), Color("c2b8a2"), Color("d8d0bd"), Color("b9ae97")]
const SHINGLE := [Color("9a9488"), Color("8e887c"), Color("a49e92")]
const DIRT := [Color("8a7a5c"), Color("857558"), Color("8f7f60")]

var chunk: ChunkData
var show_grid := true
var cpos := Vector2i.ZERO


func setup(c: ChunkData, cpos_: Vector2i) -> void:
	chunk = c
	cpos = cpos_
	position = Iso.to_screen(cpos_.x * ChunkData.N, cpos_.y * ChunkData.N, 0)


func S(x: float, y: float, h: float) -> Vector2:
	return Iso.to_screen(x, y, h)


var B: Batch


## The patches, back to front (by diagonal, then row): made once, built later by build().
func patches() -> Array:
	if get_child_count() == 0:
		var order: Array = []
		for py in ChunkData.N / P:
			for px in ChunkData.N / P:
				order.append(Vector2i(px, py))
		order.sort_custom(func(a, b): return a.x + a.y < b.x + b.y or (a.x + a.y == b.x + b.y and a.y < b.y))
		for o in order:
			var p := Patch.new()
			p.g = self
			p.px = o.x
			p.py = o.y
			add_child(p)
	return get_children()


func redraw_all() -> void:
	for p in get_children():
		p.queue_redraw()


func _quad(p: Array, fill: Color, edge := Color(0, 0, 0, 0)) -> void:
	B.poly(p, fill)
	if edge.a > 0.0:
		B.outline(p, edge)


func _tile(tx: int, ty: int) -> void:
	var t := chunk.kind(tx, ty)
	var l := chunk.level(tx, ty)
	var h: float = l + {"pier": 0.3, "bridge": 0.4, "sea": -0.15, "river": -0.1}.get(t, 0.0)
	var a: Vector2 = S(tx, ty, h)
	var b: Vector2 = S(tx + 1, ty, h)
	var c: Vector2 = S(tx + 1, ty + 1, h)
	var d: Vector2 = S(tx, ty + 1, h)
	var wall := Color(0.75, 0.54, 0.16, 0.5) if show_grid else Color(0, 0, 0, 0)
	if l > 0:  # the faces toward the camera, only where the neighbour is lower (other chunks count as level 0)
		if tx + 1 >= ChunkData.N or chunk.level(tx + 1, ty) < l:
			_quad([b, c, S(tx + 1, ty + 1, 0), S(tx + 1, ty, 0)], Color("4a3c2a"), wall)
		if ty + 1 >= ChunkData.N or chunk.level(tx, ty + 1) < l:
			_quad([d, c, S(tx + 1, ty + 1, 0), S(tx, ty + 1, 0)], Color("3d3122"), wall)
	if t == "grass" or t == "lane" or t == "rise":
		Nature.draw_tile(B, S, tx, ty, cpos.x * ChunkData.N + tx, cpos.y * ChunkData.N + ty, h,
			chunk.worked_at(tx, ty), chunk.grime.get(Vector2i(tx, ty), 0.0), chunk.moisture(tx, ty))
		if show_grid:
			B.outline([a, b, c, d], Color(1, 0.9, 0.7, 0.14))
	else:
		_quad([a, b, c, d], COL.get(t, Color.MAGENTA), Color(1, 0.9, 0.7, 0.18) if show_grid else Color(0, 0, 0, 0))
	var gx := cpos.x * ChunkData.N + tx
	var gy := cpos.y * ChunkData.N + ty
	var hsh := absi((gx * 73856093) ^ (gy * 19349663)) % 997
	if t == "pier" and chunk.piece.begins_with("Good Road") and hsh % 5 == 0:  # a missing plank: water shows
		B.poly([a, b, c, d], Color("2f5d78").darkened(0.2))
		for k in [0.0, 1.0]:
			B.line(S(tx, ty + k, h + 0.01), S(tx + 1, ty + k, h + 0.01), Color("4f3524"))
	elif t == "pier" or t == "bridge":  # planks across the walkway, oak from Euclid's floors.js palette
		B.poly([a, b, c, d], OAK[hsh % 4] if t == "bridge" else Color("8a7a64").darkened(0.08 * (hsh % 3)))
		for k in range(1, 4):
			B.line(S(tx, ty + k * 0.25, h + 0.01), S(tx + 1, ty + k * 0.25, h + 0.01), Color("4f3524"))
	elif t == "duct":  # an air duct: a grate underfoot
		for k in range(1, 4):
			B.line(S(tx, ty + k * 0.25, h + 0.01), S(tx + 1, ty + k * 0.25, h + 0.01), Color("2a3036"))
	elif t == "snow" and hsh % 6 == 0:  # drifts: a soft blue shadow
		B.dot(S(tx + 0.5, ty + 0.6, h + 0.01), 3.0, Color("cfd9e0"))
	elif t == "ice":  # sea ice: cracks
		B.line(S(tx + 0.1, ty + 0.2 + (hsh % 5) * 0.12, h + 0.01), S(tx + 0.9, ty + 0.5, h + 0.01), Color("d8ecf4"))
	elif t == "flags":  # the Capital's paving: limestone flags (Euclid floors.js), laid in courses
		B.poly([a, b, c, d], STONE[hsh % 4])
		B.line(a, b, Color("a89e88"))
		B.line(S(tx + (0.5 if ty % 2 == 0 else 0.0), ty, h + 0.01), S(tx + (0.5 if ty % 2 == 0 else 0.0), ty + 1, h + 0.01), Color("a89e88"))
	elif t == "path" and chunk.piece.begins_with("Good Road"):  # trodden shingle and mud (section 14: nothing paved)
		B.poly([a, b, c, d], SHINGLE[hsh % 3].darkened(0.18))
		if hsh % 3 == 0:
			B.dot(S(tx + 0.3 + (hsh % 5) * 0.1, ty + 0.5, h + 0.01), 2.0, SHINGLE[0].lightened(0.1))
	elif t == "path":  # a dirt road: two wheel ruts and the odd stone
		B.poly([a, b, c, d], DIRT[hsh % 3])
		if hsh % 5 == 0:
			B.dot(S(tx + 0.3 + (hsh % 7) * 0.06, ty + 0.4, h + 0.01), 2.0, Color("a89a7c"))
	elif t == "sand" and chunk.piece.begins_with("Good Road"):  # a shingle beach (section 14): grey with pebbles
		B.poly([a, b, c, d], SHINGLE[hsh % 3])
		for k in 2:
			B.dot(S(tx + 0.2 + ((hsh >> k) % 7) * 0.1, ty + 0.25 + ((hsh >> (k + 3)) % 6) * 0.1, h + 0.01), 2.2, SHINGLE[(hsh + k + 1) % 3].lightened(0.15))
	elif t == "sand" and hsh % 2 == 0:  # ripples
		B.line(S(tx + 0.15, ty + 0.3 + (hsh % 5) * 0.1, h + 0.01), S(tx + 0.85, ty + 0.4 + (hsh % 5) * 0.1, h + 0.01), Color("a68e62"))
	if t == "field":  # worked rows
		for k in 3:
			B.line(S(tx + 0.1, ty + 0.2 + k * 0.3, h + 0.02), S(tx + 0.9, ty + 0.2 + k * 0.3, h + 0.02), Color("4a3422"))
	if t == "stones":
		for k in 3:
			B.dot(S(tx + 0.3 + k * 0.2, ty + 0.25 + k * 0.25, h + 0.05), 5.0, Color("b0aca0"))
	if t == "stairs":
		_stairs(tx, ty, chunk.stairs.get(Vector2i(tx, ty), Vector2i(-1, 0)))


## Four step blocks, the highest against the upper level, drawn back to front. Tops are grass with
## a path down the centre; sides and risers are the walls' dirt, with no edge lines, so the stairs
## blend into the wall they climb (owner, 9 Dec 2026).
const WALL_E := Color("4a3c2a")   # faces toward the east (same as the walls)
const WALL_S := Color("3d3122")   # faces toward the south
const STEP_GRASS := Color("5f7b46")
const STEP_PATH := Color("8a7a5c")


func _stairs(tx: int, ty: int, dir: Vector2i) -> void:
	var blocks: Array = []
	for k in 4:
		var u0 := k / 4.0
		var u1 := (k + 1) / 4.0
		var hh := (k + 1) / 4.0
		var r: Rect2
		if dir.x < 0:
			r = Rect2(tx + 1 - u1, ty, 0.25, 1)
		elif dir.x > 0:
			r = Rect2(tx + u0, ty, 0.25, 1)
		elif dir.y < 0:
			r = Rect2(tx, ty + 1 - u1, 1, 0.25)
		else:
			r = Rect2(tx, ty + u0, 1, 0.25)
		blocks.append([r, hh])
	blocks.sort_custom(func(p, q): return p[0].get_center().x + p[0].get_center().y < q[0].get_center().x + q[0].get_center().y)
	var along_x := dir.x != 0  # the climb runs along x: the path is a band in y, and the reverse
	for bl in blocks:
		var r: Rect2 = bl[0]
		var hh: float = bl[1]
		var x0 := r.position.x
		var y0 := r.position.y
		var x1 := r.end.x
		var y1 := r.end.y
		# east face: a riser when the stairs climb toward the west, else a side
		_quad([S(x1, y0, 0), S(x1, y1, 0), S(x1, y1, hh), S(x1, y0, hh)], WALL_E)
		if dir.x < 0:
			_quad([S(x1, ty + 0.35, 0), S(x1, ty + 0.65, 0), S(x1, ty + 0.65, hh), S(x1, ty + 0.35, hh)], STEP_PATH.darkened(0.35))
		# south face: a riser when the stairs climb toward the north, else a side
		_quad([S(x0, y1, 0), S(x1, y1, 0), S(x1, y1, hh), S(x0, y1, hh)], WALL_S)
		if dir.y < 0:
			_quad([S(tx + 0.35, y1, 0), S(tx + 0.65, y1, 0), S(tx + 0.65, y1, hh), S(tx + 0.35, y1, hh)], STEP_PATH.darkened(0.45))
		# top: grass, with the path down the centre
		_quad([S(x0, y0, hh), S(x1, y0, hh), S(x1, y1, hh), S(x0, y1, hh)], STEP_GRASS.lightened(0.04 * hh))
		if along_x:
			_quad([S(x0, ty + 0.35, hh), S(x1, ty + 0.35, hh), S(x1, ty + 0.65, hh), S(x0, ty + 0.65, hh)], STEP_PATH)
		else:
			_quad([S(tx + 0.35, y0, hh), S(tx + 0.65, y0, hh), S(tx + 0.65, y1, hh), S(tx + 0.35, y1, hh)], STEP_PATH)
