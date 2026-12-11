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


func dot(center: Vector2, r: float, c: Color) -> void:  # a small disc, drawn as a diamond (2 triangles)
	var base := pts.size()
	pts.append_array([center + Vector2(-r, 0), center + Vector2(0, -r * 0.9), center + Vector2(r, 0), center + Vector2(0, r * 0.9)])
	cols.append_array([c, c, c, c])
	idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


func blade(a: Vector2, tip: Vector2, w: float, c: Color) -> void:  # a grass tuft as one thin triangle
	var base := pts.size()
	pts.append_array([a + Vector2(-w, 0), a + Vector2(w, 0), tip])
	cols.append_array([c, c, c.lightened(0.15)])
	idx.append_array([base, base + 1, base + 2])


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
		item.draw_multiline_colors(lines, line_cols, -1.0)  # thin primitive lines: half the work of 1-px quads
