extends Node2D
## Draws the ground of one chunk: tiles, the walls under raised levels, and the stairs.
## Placeholder colours until the Art-Assets tiles arrive; the tile grid can be shown or hidden.

const COL := {
	"sea": Color("2f5d78"), "sand": Color("b8a072"), "grass": Color("5f7b46"), "lane": Color("6f8a52"),
	"stairs": Color("5f7b46"), "path": Color("8a7a5c"), "pier": Color("7a5c3a"),
}

var chunk: ChunkData
var show_grid := true


func _draw() -> void:
	for ty in ChunkData.N:
		for tx in ChunkData.N:
			_tile(tx, ty)


func _quad(p: Array, fill: Color, edge := Color(0, 0, 0, 0)) -> void:
	var pts := PackedVector2Array(p)
	draw_colored_polygon(pts, fill)
	if edge.a > 0.0:
		pts.append(p[0])
		draw_polyline(pts, edge, 1.0, true)


func _tile(tx: int, ty: int) -> void:
	var t := chunk.kind(tx, ty)
	var l := chunk.level(tx, ty)
	var h := l + (0.3 if t == "pier" else 0.0) + (-0.15 if t == "sea" else 0.0)
	var a: Vector2 = Iso.to_screen(tx, ty, h)
	var b: Vector2 = Iso.to_screen(tx + 1, ty, h)
	var c: Vector2 = Iso.to_screen(tx + 1, ty + 1, h)
	var d: Vector2 = Iso.to_screen(tx, ty + 1, h)
	var wall := Color(0.75, 0.54, 0.16, 0.5) if show_grid else Color(0, 0, 0, 0)
	if l > 0:  # the faces toward the camera, only where the neighbour is lower
		if chunk.level(tx + 1, ty) < l or not chunk.inside(tx + 1, ty):
			_quad([b, c, Iso.to_screen(tx + 1, ty + 1, 0), Iso.to_screen(tx + 1, ty, 0)], Color("4a3c2a"), wall)
		if chunk.level(tx, ty + 1) < l or not chunk.inside(tx, ty + 1):
			_quad([d, c, Iso.to_screen(tx + 1, ty + 1, 0), Iso.to_screen(tx, ty + 1, 0)], Color("3d3122"), wall)
	_quad([a, b, c, d], COL[t], Color(1, 0.9, 0.7, 0.18) if show_grid else Color(0, 0, 0, 0))
	if t == "stairs":  # four steps climbing the wall, the highest against the lane
		for k in 4:
			var x0 := tx + k / 4.0
			var x1 := tx + (k + 1) / 4.0
			var hh := (4 - k) / 4.0
			_quad([Iso.to_screen(x1, ty, 0), Iso.to_screen(x1, ty + 1, 0), Iso.to_screen(x1, ty + 1, hh), Iso.to_screen(x1, ty, hh)], Color("6a5a40"), Color("e9d39a"))
			_quad([Iso.to_screen(x0, ty + 1, 0), Iso.to_screen(x1, ty + 1, 0), Iso.to_screen(x1, ty + 1, hh), Iso.to_screen(x0, ty + 1, hh)], Color("5a4a34"), Color("c08a2a"))
			_quad([Iso.to_screen(x0, ty, hh), Iso.to_screen(x1, ty, hh), Iso.to_screen(x1, ty + 1, hh), Iso.to_screen(x0, ty + 1, hh)], Color("a08a62"), Color("e9d39a"))
