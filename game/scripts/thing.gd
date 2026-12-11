extends Node2D
## One thing standing in the world (house, tree, fence, boat, person, crate), drawn as a placeholder
## block. The node sits at its footprint's front corner, so Godot's Y-sort draws it in the right
## order (the painter's algorithm, agreed 8 Dec 2026). Things that hide the player fade.

var data: Dictionary
var faded := false

## Plant art from Art-Assets (the art engine's Euclid images, 2x): anchor = where the plant stands,
## px_per_cm sets its true size (1 m = 32 pixels up at normal zoom).
const SPRITES := {
	"pea-mature": {"anchor": Vector2(127.0, 799.9), "px_per_cm": 5.513},
	"nasturtium-mature": {"anchor": Vector2(685.7, 276.1), "px_per_cm": 7.889},
}
var tex: Texture2D


func setup(d: Dictionary) -> void:
	data = d
	position = Iso.to_screen(d.x + d.w, d.y + d.d, 0)
	if d.get("sprite", "") != "":
		tex = load("res://assets/plants/%s.webp" % d.sprite)


func set_faded(f: bool) -> void:
	if f != faded:
		faded = f
		modulate.a = 0.35 if f else 1.0


func P(x: float, y: float, h: float) -> Vector2:
	return Iso.to_screen(x, y, h) - position


func _poly(p: Array, fill: Color, edge := Color("c08a2a")) -> void:
	var pts := PackedVector2Array(p)
	draw_colored_polygon(pts, fill)
	pts.append(p[0])
	if data.damaged:
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], edge, 1.5, 5.0)
	else:
		draw_polyline(pts, edge, 1.5, true)


func _draw() -> void:
	var x: float = data.x
	var y: float = data.y
	var w: float = data.w
	var d: float = data.d
	var h0: float = data.level - (0.1 if data.kind == "boat" else 0.0)
	var h1: float = h0 + data.h
	var top := [P(x, y, h1), P(x + w, y, h1), P(x + w, y + d, h1), P(x, y + d, h1)]
	var right := [P(x + w, y, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x + w, y, h1)]
	var left := [P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x, y + d, h1)]
	match data.kind:
		"plant":
			if data.has("sp"):
				_ring(P(x + 0.5, y + 0.5, h0))
				if _plant_art(P(x + 0.5, y + 0.5, h0)):
					return
			if tex:
				var sp: Dictionary = SPRITES[data.sprite]
				var k: float = Iso.LH / (sp.px_per_cm * 100.0)
				var at := P(x + 0.5, y + 0.5, h0)
				draw_set_transform(at - sp.anchor * k, 0.0, Vector2(k, k))
				draw_texture(tex, Vector2.ZERO)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"house":
			_poly(right, Color("5a4030"))
			_poly(left, Color("4a3426"))
			var r0 := P(x + w / 2, y, h1 + 1.6)
			var r1 := P(x + w / 2, y + d, h1 + 1.6)
			_poly([top[0], top[3], r1, r0], Color("6a2f22"))
			_poly([top[1], top[2], r1, r0], Color("8a4636"))
			_poly([top[3], top[2], r1], Color("5a4030"))
		"tree":
			var b := P(x + 0.5, y + 0.5, h0)
			draw_rect(Rect2(b.x - 2, b.y - 18, 4, 18), Color("5a4030"))
			for i in 4:
				var yy := b.y - (14 + i * (h1 - h0) * Iso.LH * 0.21)
				var r := 26.0 - i * 5.0
				_poly([Vector2(b.x - r, yy), Vector2(b.x + r, yy), Vector2(b.x, yy - (h1 - h0) * Iso.LH * 0.34)], Color("2f5a3a"))
		"bedplant":  # a planted clump: leaves, then flower heads at its tier's height, in the bed's colour
			var b := P(x + 0.5, y + 0.5, h0)
			var tall: float = data.h * Iso.LH
			var col: Color = data.get("colour", Color("8f6fd8"))
			for k in 7:
				var dx := (k - 3) * 2.6
				draw_line(b + Vector2(dx * 0.4, 0), b + Vector2(dx, -tall * (0.75 + 0.05 * (k % 3))), Color("4f7a3a"), 1.4)
				draw_circle(b + Vector2(dx, -tall * (0.8 + 0.06 * (k % 3))), 2.2 + data.get("tier", 0) * 0.5, col)
			draw_circle(b + Vector2(0, -2), 5.0, Color("4a6e36"))
		"npc":
			_person(P(x + 0.5, y + 0.5, h0), data.h, Color("b9a98a"))
		"boat":
			_poly(left, Color("6a4a2c"))
			_poly(right, Color("5a3c22"))
			_poly(top, Color("8a6a42"))
		_:
			_poly(right, Color("6a5034"))
			_poly(left, Color("5a4228"))
			_poly(top, Color("8a6a46"))


## The usable plants' ring (section 18): gold when the codex wants it, green when ready, grey growing.
func _ring(b: Vector2) -> void:
	var c: Color = data.get("ring", Color(0, 0, 0, 0))
	if c.a <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(b + Vector2(cos(a) * 15.0, sin(a) * 7.5))
	draw_polyline(pts, c, 2.0, true)


## Drawn plants (cheap shapes: a few polygons each, no textures). Returns true when drawn, false to use
## the sprite. Leaf clusters with a darker inside, as the art engine's cards and crown darkening.
func _plant_art(b: Vector2) -> bool:
	var stg: String = data.get("stage", "ripe")
	match data.sp:
		"blueberry":
			_blob(b + Vector2(-6, -7), 9.0, 7.0, Color("3f6332"))
			_blob(b + Vector2(5, -9), 8.0, 7.0, Color("4a6e38"))
			_blob(b + Vector2(0, -13), 7.0, 6.0, Color("527a3e"))
			for k in int(data.get("left", 0)):
				draw_circle(b + Vector2(-9 + k * 3.6, -8 - (k % 3) * 3.0), 1.8, Color("3d4fa8"))
			return true
		"birch":
			if stg == "stump":
				draw_rect(Rect2(b.x - 4, b.y - 6, 8, 6), Color("e8e2d4"))
				draw_circle(b + Vector2(0, -6), 4.0, Color("c9b48a"))
				return true
			var tall: float = data.h * Iso.LH
			draw_line(b, b + Vector2(1, -tall * 0.8), Color("ece6d8"), 4.0)
			for k in 5:  # the dark bark marks
				var yy := -tall * (0.1 + k * 0.14)
				draw_line(b + Vector2(-2, yy), b + Vector2(1, yy - 1), Color("2a2620"), 1.5)
			# a narrow, airy crown over the upper half, in hanging leaf clusters (back ones darker)
			var CL := [[-9, 0.50, 0.14], [10, 0.56, 0.14], [-12, 0.68, 0.06], [12, 0.74, 0.06], [-5, 0.84, 0.0],
				[6, 0.90, 0.0], [0, 0.98, 0.0], [1, 0.62, 0.2]]
			for cl in CL:
				_blob(b + Vector2(cl[0], -tall * cl[1]), 12.0, 10.0, Color("74a24c").darkened(cl[2]))
			return true
		"carrot":
			var n: int = {"seedling": 2, "growing": 5, "ripe": 7, "past": 7}[stg]
			var leaf := Color("6fa046") if stg != "past" else Color("a8a046")
			for k in n:
				var a := -PI / 2 + (k - (n - 1) / 2.0) * 0.28
				var L := 5.0 if stg == "seedling" else 13.0
				draw_line(b, b + Vector2(cos(a), sin(a)) * L, leaf, 1.6)
			if stg == "ripe" or stg == "past":  # the orange shoulder at the soil
				draw_circle(b + Vector2(0, 1), 3.2, Color("e07a2a"))
			return true
		"pea":
			if stg == "seedling":
				draw_line(b, b + Vector2(0, -6), Color("6fa046"), 1.6)
				draw_circle(b + Vector2(2, -6), 2.0, Color("7fb050"))
				return true
		"nasturtium":
			if stg == "seedling":
				draw_circle(b + Vector2(0, -3), 3.5, Color("6fa046"))
				return true
	return false


func _blob(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
	var inner := PackedVector2Array()  # the darker inside
	for i in 12:
		var a := TAU * i / 12.0
		inner.append(c + Vector2(cos(a) * rx * 0.5, sin(a) * ry * 0.5 + ry * 0.15))
	draw_colored_polygon(inner, col.darkened(0.2))


func _person(b: Vector2, tall: float, col: Color) -> void:
	var hh := tall * Iso.LH
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(b + Vector2(cos(a) * 6.0, -hh * 0.42 + sin(a) * hh * 0.38))
	draw_colored_polygon(body, col)
	body.append(body[0])
	draw_polyline(body, Color("120c06"), 1.0, true)
	draw_circle(b + Vector2(0, -hh * 0.88), 5.0, col)
	draw_arc(b + Vector2(0, -hh * 0.88), 5.0, 0, TAU, 20, Color("120c06"), 1.0, true)
