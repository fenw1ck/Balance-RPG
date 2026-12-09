class_name Batch
## Collects a chunk's ground into two big draw calls (triangles and lines) instead of hundreds of
## thousands of small ones: meadows have many blades and flowers, and phones must still run fast.

var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()
var lines := PackedVector2Array()
var line_cols := PackedColorArray()


func poly(p: Array, c: Color) -> void:  # a convex polygon, as a fan
	var base := pts.size()
	for v in p:
		pts.append(v)
		cols.append(c)
	for i in range(1, p.size() - 1):
		idx.append_array([base, base + i, base + i + 1])


func dot(center: Vector2, r: float, c: Color) -> void:  # a small six-sided disc
	var p: Array = []
	for k in 6:
		var a := TAU * k / 6.0
		p.append(center + Vector2(cos(a), sin(a)) * r)
	poly(p, c)


func line(a: Vector2, b: Vector2, c: Color) -> void:
	lines.append(a)
	lines.append(b)
	line_cols.append(c)


func outline(p: Array, c: Color) -> void:
	for i in p.size():
		line(p[i], p[(i + 1) % p.size()], c)


func flush(item: CanvasItem) -> void:
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), idx, pts, cols)
	if lines.size() > 0:
		item.draw_multiline_colors(lines, line_cols, 1.0)
