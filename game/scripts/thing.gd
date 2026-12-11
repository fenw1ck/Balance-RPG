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
