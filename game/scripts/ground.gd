extends Node2D
## Draws the ground of one chunk: tiles, the walls under raised levels, and stairs (climbing in any
## of the four directions). Placeholder colours until the Art-Assets tiles arrive.
## The node sits at the chunk's corner; drawing is in the chunk's local tiles.

const COL := {
	"sea": Color("2f5d78"), "sand": Color("b8a072"), "grass": Color("5f7b46"), "lane": Color("6f8a52"), "rise": Color("5f7b46"),
	"stairs": Color("5f7b46"), "path": Color("8a7a5c"), "pier": Color("7a5c3a"), "river": Color("3f7896"),
	"stones": Color("8c8c84"), "bridge": Color("7a5c3a"), "rock": Color("8c8c84"),
}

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


func _draw() -> void:
	B = Batch.new()
	for ty in ChunkData.N:
		for tx in ChunkData.N:
			_tile(tx, ty)
	B.flush(self)
	B = null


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
			chunk.worked_at(tx, ty), chunk.grime.get(Vector2i(tx, ty), 0.0))
		if show_grid:
			B.outline([a, b, c, d], Color(1, 0.9, 0.7, 0.14))
	else:
		_quad([a, b, c, d], COL.get(t, Color.MAGENTA), Color(1, 0.9, 0.7, 0.18) if show_grid else Color(0, 0, 0, 0))
	if t == "stones":
		for k in 3:
			B.dot(S(tx + 0.3 + k * 0.2, ty + 0.25 + k * 0.25, h + 0.05), 5.0, Color("b0aca0"))
	if t == "stairs":
		_stairs(tx, ty, chunk.stairs.get(Vector2i(tx, ty), Vector2i(-1, 0)))


## Four step blocks, the highest against the upper level, drawn back to front.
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
	for bl in blocks:
		var r: Rect2 = bl[0]
		var hh: float = bl[1]
		var x0 := r.position.x
		var y0 := r.position.y
		var x1 := r.end.x
		var y1 := r.end.y
		_quad([S(x1, y0, 0), S(x1, y1, 0), S(x1, y1, hh), S(x1, y0, hh)], Color("6a5a40"), Color("e9d39a"))
		_quad([S(x0, y1, 0), S(x1, y1, 0), S(x1, y1, hh), S(x0, y1, hh)], Color("5a4a34"), Color("c08a2a"))
		_quad([S(x0, y0, hh), S(x1, y0, hh), S(x1, y1, hh), S(x0, y1, hh)], Color("a08a62"), Color("e9d39a"))
