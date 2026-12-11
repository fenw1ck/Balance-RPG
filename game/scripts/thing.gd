extends Node2D
class_name Thing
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
		tex = load(("res://assets/props/%s.webp" if d.kind == "prop" else "res://assets/plants/%s.webp") % d.sprite)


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
				if data.get("wet", false):  # watered today: dark, wet soil
					var c := P(x + 0.5, y + 0.5, h0)
					var pts := PackedVector2Array()
					for i in 12:
						pts.append(c + Vector2(cos(TAU * i / 12.0) * 13.0, sin(TAU * i / 12.0) * 6.5))
					draw_colored_polygon(pts, Color(0.16, 0.11, 0.07, 0.55))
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
		"prop":  # Euclid art, standing on the tile's middle, h metres tall
			if tex:
				var k: float = data.h * Iso.LH / tex.get_height()
				var at := P(x + 0.5, y + 0.5, h0)
				draw_set_transform(at - Vector2(tex.get_width() / 2.0, tex.get_height()) * k, 0.0, Vector2(k, k))
				draw_texture(tex, Vector2.ZERO)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"house" when data.get("style", "") == "goodroad":
			_shack(x, y, w, d, h0, h1)
		"house" when data.get("style", "") == "budfarm":
			_shack(x, y, w, d, h0, h1, true)
		"house" when data.get("style", "") == "budbarn":
			_building(x, y, w, d, h0, h1)
		"house" when data.get("style", "") == "ledge":  # Ruby: stone homes cut into the crater's ledges
			_flat(left, Color("6a4a3e"))
			_flat(right, Color("54382e"))
			_flat(top, Color("7a5a4a"))
			var dr := [P(x + w * 0.4, y + d, h0), P(x + w * 0.6, y + d, h0), P(x + w * 0.6, y + d, h0 + 2.0), P(x + w * 0.4, y + d, h0 + 2.0)]
			_flat(dr, Color("2a1e18"))
			var q := [P(x + w, y + d * 0.35, h0 + 1.2), P(x + w, y + d * 0.65, h0 + 1.2), P(x + w, y + d * 0.65, h0 + 2.0), P(x + w, y + d * 0.35, h0 + 2.0)]
			_window(q, Color("c8a888"), 1)
		"house" when data.get("style", "") == "aframe":
			_aframe(x, y, w, d, h0, h1)
		"house" when data.get("style", "") == "netshed":
			_netshed(x, y, w, d, h0, h1)
		"house" when data.has("style"):
			_building(x, y, w, d, h0, h1)
		"house":
			_poly(right, Color("5a4030"))
			_poly(left, Color("4a3426"))
			var r0 := P(x + w / 2, y, h1 + 1.6)
			var r1 := P(x + w / 2, y + d, h1 + 1.6)
			_poly([top[0], top[3], r1, r0], Color("6a2f22"))
			_poly([top[1], top[2], r1, r0], Color("8a4636"))
			_poly([top[3], top[2], r1], Color("5a4030"))
		"tree" when String(data.name).begins_with("apple"):  # a round crown of leaf clusters, fruit
			var b := P(x + 0.5, y + 0.5, h0)
			var tall: float = (h1 - h0) * Iso.LH
			# fruit trees are pruned low and wide: a short trunk, a crown as wide as the tree is tall
			draw_line(b, b + Vector2(0, -tall * 0.35), Color("5a4030"), 5.0)
			var cc := b + Vector2(0, -tall * 0.6)
			var R := tall * 0.2
			for k in 8:
				var a := TAU * k / 8.0
				_blob(cc + Vector2(cos(a) * R * 1.3, sin(a) * R * 0.7), R * 0.75, R * 0.6, Color("5e8a3e").darkened(0.15 if k >= 4 else 0.0))
			_blob(cc + Vector2(0, -R * 0.2), R * 0.9, R * 0.7, Color("6a9646"))
			for k in 12:
				draw_circle(cc + Vector2(sin(k * 2.4) * R * 1.5, cos(k * 1.7) * R * 0.8), 2.4, Color("c43a2a"))
		"crate" when data.name == "beehive":  # white supers stacked under a lid (a Langstroth hive)
			for k in 3:
				var z0 := h0 + 0.1 + k * 0.25
				var bx := [P(x + 0.2, y + 0.2, z0), P(x + 0.8, y + 0.2, z0), P(x + 0.8, y + 0.8, z0), P(x + 0.2, y + 0.8, z0)]
				_flat([P(x + 0.8, y + 0.2, z0), P(x + 0.8, y + 0.8, z0), P(x + 0.8, y + 0.8, z0 + 0.24), P(x + 0.8, y + 0.2, z0 + 0.24)], Color("d8d4c8"))
				_flat([P(x + 0.2, y + 0.8, z0), P(x + 0.8, y + 0.8, z0), P(x + 0.8, y + 0.8, z0 + 0.24), P(x + 0.2, y + 0.8, z0 + 0.24)], Color("f0ece0"))
			var zt := h0 + 0.85
			_flat([P(x + 0.15, y + 0.15, zt), P(x + 0.85, y + 0.15, zt), P(x + 0.85, y + 0.85, zt), P(x + 0.15, y + 0.85, zt)], Color("8a8a86"))
			_flat([P(x + 0.4, y + 0.8, h0 + 0.1), P(x + 0.6, y + 0.8, h0 + 0.1), P(x + 0.6, y + 0.8, h0 + 0.16), P(x + 0.4, y + 0.8, h0 + 0.16)], Color("2a2620"))
		"ladder":  # the mine: its entrance, ladders, the lift
			var b := P(x + 0.5, y + 0.5, h0)
			match data.name:
				"the old mine":  # a timber frame into the hillside, dark inside
					_flat([P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h0 + 2.2), P(x, y + d, h0 + 2.2)], Color("3a3228"))
					_flat([P(x + 0.3, y + d, h0), P(x + w - 0.3, y + d, h0), P(x + w - 0.3, y + d, h0 + 1.8), P(x + 0.3, y + d, h0 + 1.8)], Color("0e0c0a"))
					for fx in [x + 0.2, x + w - 0.2]:
						draw_line(P(fx, y + d, h0), P(fx, y + d, h0 + 2.0), Color("7a5634"), 4.0)
					draw_line(P(x, y + d, h0 + 2.0), P(x + w, y + d, h0 + 2.0), Color("7a5634"), 5.0)
				"the ladder down":  # a hole with a ladder going down
					draw_colored_polygon(PackedVector2Array([b + Vector2(-16, 0), b + Vector2(0, -8), b + Vector2(16, 0), b + Vector2(0, 8)]), Color("0a0806"))
					draw_line(b + Vector2(-5, -6), b + Vector2(-5, 6), Color("9a7a52"), 2.0)
					draw_line(b + Vector2(5, -6), b + Vector2(5, 6), Color("9a7a52"), 2.0)
				"the ladder up":
					draw_line(b + Vector2(-6, 0), b + Vector2(-6, -60), Color("9a7a52"), 2.5)
					draw_line(b + Vector2(6, 0), b + Vector2(6, -60), Color("9a7a52"), 2.5)
					for k in 7:
						draw_line(b + Vector2(-6, -6 - k * 8), b + Vector2(6, -6 - k * 8), Color("9a7a52"), 2.0)
				"the lift":  # an iron cage on a rope
					_frame([b + Vector2(-12, 0), b + Vector2(12, 0), b + Vector2(12, -50), b + Vector2(-12, -50)], Color("8a8a90"), 2.0)
					draw_line(b + Vector2(0, -50), b + Vector2(0, -90), Color("c8b89a"), 1.5)
					for k in 4:
						draw_line(b + Vector2(-12 + k * 8, 0), b + Vector2(-12 + k * 8, -50), Color("6a6a70"), 1.0)
		"damage":  # the broken road
			var b := P(x + 0.5, y + 0.5, h0)
			match int(data.dmg):
				0:  # a fallen spruce: trunk across the way, dead branches
					draw_line(b + Vector2(-34, -4), b + Vector2(34, 6), Color("5a4030"), 7.0)
					for k in 7:
						var q := b + Vector2(-30 + k * 10, -3 + k * 1.4)
						draw_line(q, q + Vector2(-6, -12), Color("3a5a3a"), 2.5)
						draw_line(q, q + Vector2(6, -10), Color("3a5a3a"), 2.5)
				1:  # washed out: a gouge with water standing in it
					draw_colored_polygon(PackedVector2Array([b + Vector2(-30, 0), b + Vector2(0, -14), b + Vector2(30, 0), b + Vector2(0, 14)]), Color("4a3a28"))
					draw_colored_polygon(PackedVector2Array([b + Vector2(-18, 0), b + Vector2(0, -8), b + Vector2(18, 0), b + Vector2(0, 8)]), Color("3f6a80"))
				2:  # rockfall
					for k in 6:
						draw_circle(b + Vector2(-16 + (k * 13) % 32, -4 - (k * 7) % 14), 7.0 - k * 0.5, Color("7a766e").darkened(k * 0.04))
				3:  # a mud hole
					draw_colored_polygon(PackedVector2Array([b + Vector2(-28, 0), b + Vector2(-6, -12), b + Vector2(24, -2), b + Vector2(4, 12)]), Color("4a3622"))
					for k in 3:
						draw_circle(b + Vector2(-8 + k * 8, -1), 2.0, Color("6a5034"))
				4:  # broken planks: a gap with the river showing, jagged ends
					draw_colored_polygon(PackedVector2Array([b + Vector2(-30, 0), b + Vector2(0, -15), b + Vector2(30, 0), b + Vector2(0, 15)]), Color("3f7896"))
					for k in 3:
						draw_line(b + Vector2(-26 + k * 6, -2 - k * 3), b + Vector2(-14 + k * 6, 6 - k * 3), Color("7a5c3a"), 3.0)
		"crate" when data.name == "ice box":  # an old-fashioned ice box: oak, zinc trim, brass latches
			_flat([P(x + 0.85, y + 0.2, h0), P(x + 0.85, y + 0.8, h0), P(x + 0.85, y + 0.8, h0 + 1.0), P(x + 0.85, y + 0.2, h0 + 1.0)], Color("7a5634"))
			_flat([P(x + 0.15, y + 0.8, h0), P(x + 0.85, y + 0.8, h0), P(x + 0.85, y + 0.8, h0 + 1.0), P(x + 0.15, y + 0.8, h0 + 1.0)], Color("9a6c40"))
			_flat([P(x + 0.15, y + 0.2, h0 + 1.0), P(x + 0.85, y + 0.2, h0 + 1.0), P(x + 0.85, y + 0.8, h0 + 1.0), P(x + 0.15, y + 0.8, h0 + 1.0)], Color("b0814f"))
			for z in [0.35, 0.75]:  # two doors: ice above, food below
				_frame([P(x + 0.22, y + 0.8, h0 + z - 0.28), P(x + 0.78, y + 0.8, h0 + z - 0.28), P(x + 0.78, y + 0.8, h0 + z + 0.15), P(x + 0.22, y + 0.8, h0 + z + 0.15)], Color("b8c0c4"), 1.5)
				draw_circle(P(x + 0.7, y + 0.8, h0 + z), 1.8, Color("d4a73a"))
		"crate" when data.name == "anvil":  # an iron anvil on a stump, Ida's tongs against it
			var b := P(x + 0.5, y + 0.5, h0)
			_flat([b + Vector2(-9, 0), b + Vector2(9, 0), b + Vector2(8, -16), b + Vector2(-8, -16)], Color("6a4a30"))
			_flat([b + Vector2(-4, -16), b + Vector2(5, -16), b + Vector2(4, -22), b + Vector2(-3, -22)], Color("3a3a3e"))
			_flat([b + Vector2(-14, -22), b + Vector2(10, -22), b + Vector2(18, -26), b + Vector2(10, -29), b + Vector2(-12, -29)], Color("4a4a50"))
			draw_line(b + Vector2(-12, -29), b + Vector2(10, -29), Color("8a8a92"), 1.5)
			draw_line(b + Vector2(12, 0), b + Vector2(16, -20), Color("2a2a2e"), 1.5)
			draw_line(b + Vector2(14, 0), b + Vector2(16, -20), Color("2a2a2e"), 1.5)
		"crate" when data.name == "signpost":  # a post with an arm for each road, lettered
			var b := P(x + 0.5, y + 0.5, h0)
			draw_line(b, b + Vector2(0, -64), Color("5a4030"), 3.0)
			var arms: Array = [["CRYSTAL", Vector2(0, -60)]] if data.get("arms", []).is_empty() else data.arms
			var k := 0
			for a in arms:
				var at: Vector2 = b + Vector2(0, -58 + k * 12)
				var dx: float = 1.0 if k % 2 == 0 else -1.0
				var bd := [at, at + Vector2(dx * 46, 3), at + Vector2(dx * 46, 12), at + Vector2(0, 9)]
				_flat(bd, Color("a8845a"))
				_frame(bd, Color("5a4030"), 1.0)
				draw_string(ThemeDB.fallback_font, at + Vector2(4 if dx > 0 else -44, 9), a[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("2e2418"))
				k += 1
		"dogcircle":  # a dog's circle (owner): the pole, the chain's worn ring, a bowl, the dog box, the dog
			var c0 := P(x + 0.5, y + 0.5, h0)
			var ring := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				ring.append(P(x + 0.5 + cos(a) * 1.5, y + 0.5 + sin(a) * 1.5, h0 + 0.01))
			draw_colored_polygon(ring, Color(0.55, 0.5, 0.42, 0.35))  # trodden snow inside the circle
			ring.append(ring[0])
			draw_polyline(ring, Color(0.35, 0.3, 0.25, 0.6), 1.0)
			var box := [P(x - 0.6, y - 0.5, h0 + 0.2), P(x + 0.3, y - 0.5, h0 + 0.2), P(x + 0.3, y + 0.3, h0 + 0.2), P(x - 0.6, y + 0.3, h0 + 0.2)]
			for leg in [P(x - 0.5, y + 0.25, h0), P(x + 0.25, y + 0.25, h0), P(x + 0.25, y - 0.45, h0)]:  # short feet
				draw_line(leg, leg + Vector2(0, -6), Color("4a3624"), 2.0)
			_flat([P(x + 0.3, y - 0.5, h0 + 0.2), P(x + 0.3, y + 0.3, h0 + 0.2), P(x + 0.3, y + 0.3, h0 + 0.9), P(x + 0.3, y - 0.5, h0 + 0.9)], Color("8a5a36"))
			_flat([P(x - 0.6, y + 0.3, h0 + 0.2), P(x + 0.3, y + 0.3, h0 + 0.2), P(x + 0.3, y + 0.3, h0 + 0.9), P(x - 0.15, y + 0.3, h0 + 1.25), P(x - 0.6, y + 0.3, h0 + 0.9)], Color("a06a40"))
			draw_circle(P(x - 0.15, y + 0.3, h0 + 0.5), 4.0, Color("2a1e14"))  # the door hole
			_flat([P(x - 0.7, y - 0.55, h0 + 0.9), P(x - 0.15, y - 0.55, h0 + 1.3), P(x - 0.15, y + 0.35, h0 + 1.3), P(x - 0.7, y + 0.35, h0 + 0.9)], Color("5a5a5e"))
			_flat([P(x + 0.4, y - 0.55, h0 + 0.9), P(x - 0.15, y - 0.55, h0 + 1.3), P(x - 0.15, y + 0.35, h0 + 1.3), P(x + 0.4, y + 0.35, h0 + 0.9)], Color("48484c"))
			var bowl := P(x + 1.0, y + 0.9, h0)
			draw_colored_polygon(PackedVector2Array([bowl + Vector2(-5, -1), bowl + Vector2(5, -1), bowl + Vector2(4, 2), bowl + Vector2(-4, 2)]), Color("8a9aa4"))
			draw_line(c0, c0 + Vector2(0, -26), Color("5a4a3a"), 2.5)  # the pole
			if data.get("fence", false):  # a low picket fence along the circle's south and east sides
				for e in [[P(x - 1.5, y + 2.5, h0), P(x + 2.5, y + 2.5, h0)], [P(x + 2.5, y - 1.5, h0), P(x + 2.5, y + 2.5, h0)]]:
					draw_line(e[0] + Vector2(0, -8), e[1] + Vector2(0, -8), Color("8a6a46"), 1.5)
					for k in 9:
						var pp: Vector2 = e[0].lerp(e[1], k / 8.0)
						draw_line(pp, pp + Vector2(0, -11), Color("a8845a"), 1.5)
			if data.get("lights", false):  # twinkly lights strung from this pole to the next
				var to := P(x + 4.5, y + 0.5, h0) + Vector2(0, -26)
				for k in 11:
					var u := k / 10.0
					var pp: Vector2 = (c0 + Vector2(0, -26)).lerp(to, u) + Vector2(0, sin(u * PI) * 10.0)
					draw_circle(pp, 1.8, [Color("ffe27a"), Color("ff8a6a"), Color("8ad8ff"), Color("b8ff8a")][k % 4])
			if not data.get("has_dog", false):
				return
			var dog := P(x + 1.1, y + 0.2, h0)  # a sled dog sitting up: body, head, ears, curled tail
			var fur: Color = [Color("3a3a3e"), Color("c8c0b4"), Color("8a6a4a"), Color("e8e4dc")][abs(String(data.name).hash()) % 4]
			draw_colored_polygon(PackedVector2Array([dog + Vector2(-5, 0), dog + Vector2(5, 0), dog + Vector2(4, -9), dog + Vector2(-3, -10)]), fur)
			draw_circle(dog + Vector2(0, -12), 4.0, fur)
			draw_colored_polygon(PackedVector2Array([dog + Vector2(-3, -14), dog + Vector2(-2, -19), dog + Vector2(0, -15)]), fur.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([dog + Vector2(1, -15), dog + Vector2(3, -19), dog + Vector2(3, -14)]), fur.darkened(0.2))
			draw_circle(dog + Vector2(1.5, -11), 1.6, Color("e8e4dc"))
			draw_arc(dog + Vector2(-6, -4), 3.0, PI * 0.5, PI * 1.6, 8, fur.darkened(0.1), 2.0)
			draw_line(dog + Vector2(-2, -8), c0 + Vector2(0, -3), Color(0.3, 0.3, 0.3, 0.7), 1.0)  # the chain
		"greattree":  # Acorn's great oak: root doors, spiral stairs, a railed platform, canopy houses, crown
			var b := P(x + w / 2.0, y + d / 2.0, h0)
			var tw := 26.0
			_flat([b + Vector2(-tw, 0), b + Vector2(tw, 0), b + Vector2(tw * 0.7, -190), b + Vector2(-tw * 0.7, -190)], Color("5a4632"))
			for side in [-1.0, 1.0]:  # great roots
				_flat([b + Vector2(side * tw, 0), b + Vector2(side * (tw + 22), 8), b + Vector2(side * (tw - 4), -26)], Color("4e3c2a"))
			_flat([b + Vector2(-8, 0), b + Vector2(8, 0), b + Vector2(8, -22), b + Vector2(0, -27), b + Vector2(-8, -22)], Color("2e2218"))
			draw_circle(b + Vector2(5, -11), 1.5, Color("c8a04a"))
			for k in 9:  # the spiral stair winding up the trunk
				var yy := -30.0 - k * 17.0
				var sx := tw * 0.85 * (1.0 if k % 2 == 0 else -1.0)
				draw_line(b + Vector2(-sx, yy), b + Vector2(sx, yy - 17), Color("b89a6a"), 2.0)
			var pz := -180.0
			var plat := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				plat.append(b + Vector2(cos(a) * 70, pz + sin(a) * 30))
			draw_colored_polygon(plat, Color("8a6a44"))
			for i in 20:  # the railing
				var p0: Vector2 = plat[i]
				draw_line(p0, p0 + Vector2(0, -10), Color("6a4e32"), 1.5)
			plat.append(plat[0])
			draw_polyline(plat, Color("6a4e32"), 1.5)
			for hp in [Vector2(-44, -8), Vector2(30, -4), Vector2(-6, 14)]:  # canopy houses on the platform
				var hb := b + Vector2(hp.x, pz + hp.y)
				_flat([hb + Vector2(-13, 0), hb + Vector2(13, 0), hb + Vector2(13, -18), hb + Vector2(-13, -18)], Color("a8845a"))
				_flat([hb + Vector2(-16, -18), hb + Vector2(16, -18), hb + Vector2(0, -32)], Color("5a6e3a"))
				draw_rect(Rect2(hb + Vector2(-4, -12), Vector2(8, 7)), Color("e8c878").darkened(0.3))
			for cl in [[-60, -250, 60], [40, -265, 64], [-10, -300, 70], [70, -225, 44], [-80, -215, 40]]:  # the crown
				_blob(b + Vector2(cl[0], cl[1]), cl[2], cl[2] * 0.7, Color("3f6a32").darkened(0.05 * (cl[0] % 3)))
			draw_line(b + Vector2(66, pz), b + Vector2(300, pz + 60), Color(0.2, 0.2, 0.2, 0.6), 1.0)  # a zipline to the next tree
		"dome":  # a Research Station dome, Grime-streaked, its ribs showing
			var b := P(x + w / 2.0, y + d / 2.0, h0)
			var r := w * Iso.LH * 0.55
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				pts.append(b + Vector2(cos(a) * r * 1.4, sin(a) * r))
			draw_colored_polygon(pts, Color("b8c0c4"))
			for k in range(1, 4):
				draw_arc(b, r * k / 4.0 * 1.4, PI, TAU, 16, Color("8a9298"), 1.0)
			draw_line(b + Vector2(-r * 1.4, 0), b + Vector2(r * 1.4, 0), Color("6a7278"), 2.0)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-6, 0), b + Vector2(6, 0), b + Vector2(6, -14), b + Vector2(-6, -14)]), Color("2a2e30"))
			for k in 4:  # Grime streaks
				draw_line(b + Vector2(-r + k * r * 0.6, -r * 0.6 + k * 4), b + Vector2(-r + k * r * 0.6 + 6, 0), Color(0.45, 0.25, 0.5, 0.5), 3.0)
		"crate" when data.name == "smelter":  # a stone bloomery, glowing at the mouth
			var b := P(x + 0.5, y + 0.5, h0)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-14, 0), b + Vector2(14, 0), b + Vector2(9, -42), b + Vector2(-9, -42)]), Color("7a6e62"))
			draw_circle(b + Vector2(0, -9), 6.0, Color("e8782a"))
			draw_line(b + Vector2(-9, -42), b + Vector2(9, -42), Color("4a423a"), 3.0)
		"crate" when data.name == "a lava tube":  # a dark round mouth in the crater wall
			var b := P(x + 0.5, y + 0.5, h0)
			draw_circle(b + Vector2(0, -8), 11.0, Color("2a1e1a"))
			draw_arc(b + Vector2(0, -8), 11.0, PI, TAU, 12, Color("8a3a2a"), 2.0)
		"crate" when String(data.name).begins_with("Ruby's mine mouth"):
			var b := P(x + 1.0, y + 1.0, h0)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-22, 0), b + Vector2(22, 0), b + Vector2(16, -26), b + Vector2(0, -34), b + Vector2(-16, -26)]), Color("1e1612"))
			draw_polyline(PackedVector2Array([b + Vector2(-22, 0), b + Vector2(-16, -26), b + Vector2(0, -34), b + Vector2(16, -26), b + Vector2(22, 0)]), Color("6a4a30"), 4.0)
		"crate" when data.name == "the requirements board":  # what the summer passage takes, painted up
			var b := P(x + 0.5, y + 0.5, h0)
			for dx in [-26.0, 26.0]:
				draw_line(b + Vector2(dx, 0), b + Vector2(dx, -70), Color("4a3624"), 3.0)
			var bd := Rect2(b + Vector2(-34, -78), Vector2(68, 50))
			draw_rect(bd, Color("2e3e4a"))
			draw_rect(bd, Color("d8c8a0"), false, 1.5)
			var k := 0
			for ln in ["THE SUMMER PASSAGE", "lumber: 200 birch logs", "hardwood: 100 oak (Acorn)", "iron: 50 bars (Ruby)", "starmetal: 5 (Ruby)"]:
				draw_string(ThemeDB.fallback_font, bd.position + Vector2(3, 9 + k * 9), ln, HORIZONTAL_ALIGNMENT_LEFT, 64, 6, Color("f0e6c8"))
				k += 1
		"crate" when data.name == "compost heap":  # a board bay; the heap in layers, green and brown (lasagna)
			var lay: Array = data.get("layers", [])
			for side in [[P(x, y, h0), P(x, y + d, h0), P(x, y + d, h0 + 0.9), P(x, y, h0 + 0.9)]]:
				_flat(side, Color("6e5236"))
			var lh := 0.12
			for i in lay.size():
				var z0 := h0 + i * lh
				var col := Color("6a8a3a") if lay[i] == "g" else Color("7a5a36")
				_flat([P(x + 0.1, y + d, z0), P(x + w, y + d, z0), P(x + w, y + d, z0 + lh), P(x + 0.1, y + d, z0 + lh)], col)
				_flat([P(x + w, y + 0.1, z0), P(x + w, y + d, z0), P(x + w, y + d, z0 + lh), P(x + w, y + 0.1, z0 + lh)], col.darkened(0.2))
			if data.get("ready", false):  # dark, finished compost on top
				var z := h0 + lay.size() * lh
				_flat([P(x + 0.1, y + 0.1, z), P(x + w, y + 0.1, z), P(x + w, y + d, z), P(x + 0.1, y + d, z)], Color("3a2a1e"))
			var bk := [P(x, y, h0), P(x + w, y, h0), P(x + w, y, h0 + 0.9), P(x, y, h0 + 0.9)]
			_frame(bk, Color("4a3624"), 1.5)
			for f in [0.3, 0.6]:  # the front boards, low so the layers show
				draw_line(P(x, y + d, h0 + f * 0.5), P(x + w, y + d, h0 + f * 0.5), Color("5a4030"), 2.0)
		"door":  # a station door: a heavy slab in a frame; broken, it hangs open with sparks
			var fr := [P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x, y + d, h1)]
			_flat(fr, Color("2a3036"))
			_frame(fr, Color("8a949c"), 3.0)
			if String(data.name).ends_with("(broken)"):
				_flat([P(x + 0.1, y + d, h0), P(x + 0.7, y + d, h0 + 0.2), P(x + 0.7, y + d, h1 - 0.3), P(x + 0.1, y + d, h1 - 0.1)], Color("6a7278"))
				draw_circle(P(x + w * 0.8, y + d, h0 + 1.8), 2.0, Color("ffe27a"))
			else:
				_flat([P(x + 0.1, y + d, h0), P(x + w - 0.1, y + d, h0), P(x + w - 0.1, y + d, h1 - 0.1), P(x + 0.1, y + d, h1 - 0.1)], Color("6a7278"))
		"journal":  # a notebook left open on the floor
			var b := P(x + 0.5, y + 0.5, h0)
			_flat([b + Vector2(-9, 0), b + Vector2(0, -4), b + Vector2(9, 0), b + Vector2(0, 4)], Color("f0ead8"))
			draw_line(b + Vector2(0, -4), b + Vector2(0, 4), Color("8a6a46"), 1.0)
			for k in 3:
				draw_line(b + Vector2(-7 + k, -1 + k), b + Vector2(-2, -3 + k), Color("6a6a70"), 0.8)
		"flicker":  # an emergency light on the floor's edge, flickering
			var b := P(x + 0.5, y + 0.5, h0 + 2.6)
			draw_circle(b, 14.0, Color(0.7, 0.85, 1.0, 0.18))
			draw_circle(b, 4.0, Color("d8ecff"))
		"bandage":  # used bandages, dark at the middle
			var b := P(x + 0.5, y + 0.5, h0)
			for k in 3:
				draw_line(b + Vector2(-8 + k * 4, -2 + k), b + Vector2(-2 + k * 4, 2 - k), Color("efe8e0"), 3.0)
			draw_circle(b, 2.0, Color(0.5, 0.25, 0.55, 0.8))
		"crate" when data.name == "the station's door":  # the living room dome's entrance
			var b := P(x + 1.0, y + 0.5, h0)
			_flat([b + Vector2(-16, 0), b + Vector2(16, 0), b + Vector2(16, -30), b + Vector2(-16, -30)], Color("2a3036"))
			_frame([b + Vector2(-16, 0), b + Vector2(16, 0), b + Vector2(16, -30), b + Vector2(-16, -30)], Color("8a949c"), 2.0)
			draw_circle(b + Vector2(10, -16), 2.0, Color("ffe27a"))
		"crate" when data.name == "the lab bench":
			var b := P(x + 0.5, y + 0.5, h0)
			_flat([b + Vector2(-16, -14), b + Vector2(16, -14), b + Vector2(16, 0), b + Vector2(-16, 0)], Color("8a949c"))
			for k in 3:
				draw_circle(b + Vector2(-8 + k * 8, -18), 3.0, [Color("6fa046"), Color("c8402a"), Color("4a8ac8")][k])
		"carcass":  # what a predator left: ribs and a hide, ravens' work
			var b := P(x + 0.5, y + 0.5, h0)
			_blob(b + Vector2(0, -3), 14.0, 6.0, Color("7a5a3e"))
			for k in 5:
				draw_arc(b + Vector2(-8 + k * 4, -3), 5.0, PI, TAU, 6, Color("e8e0d0"), 1.5)
			draw_circle(b + Vector2(-4, 2), 2.0, Color("6a1e18"))
		"snare":  # a wire loop on a peg
			var b := P(x + 0.5, y + 0.5, h0)
			draw_line(b, b + Vector2(0, -10), Color("6a4a30"), 2.0)
			draw_arc(b + Vector2(6, -3), 5.0, 0, TAU, 10, Color("9aa0a4"), 1.2)
		"tilled":  # hoed soil, dark, in furrows
			_flat([P(x, y, h0 + 0.02), P(x + 1, y, h0 + 0.02), P(x + 1, y + 1, h0 + 0.02), P(x, y + 1, h0 + 0.02)], Color("4a3222"))
			for k in 3:
				var v := 0.2 + k * 0.3
				draw_line(P(x + 0.08, y + v, h0 + 0.03), P(x + 0.92, y + v, h0 + 0.03), Color("2e1e14"), 1.5)
		"crate" when data.name == "well":  # a stone ring with a roof on two posts
			var b := P(x + 0.5, y + 0.5, h0)
			for r in [[16.0, 9.0, Color("8c877c")], [12.0, 6.5, Color("2a3a44")]]:
				var pts := PackedVector2Array()
				for i in 16:
					pts.append(b + Vector2(cos(TAU * i / 16.0) * r[0], sin(TAU * i / 16.0) * r[1] - 8.0))
				draw_colored_polygon(pts, r[2])
			draw_line(b + Vector2(-14, -8), b + Vector2(-14, -40), Color("5a4030"), 2.5)
			draw_line(b + Vector2(14, -8), b + Vector2(14, -40), Color("5a4030"), 2.5)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-20, -38), b + Vector2(20, -38), b + Vector2(0, -52)]), Color("6a2f22"))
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
		"npc":  # each person their own colour; nightclothes, pale and striped, the night of the explosion
			var col: Color = PEOPLE_COL.get(data.name, Color("b9a98a"))
			if data.get("pajamas", false):
				col = col.lerp(Color("e8e4dc"), 0.6)
			var bb := P(x + 0.5, y + 0.5, h0)
			var hh2: float = data.h * Iso.LH
			if not data.get("pajamas", false):  # everyone's cape, with patches for their trades
				draw_colored_polygon(PackedVector2Array([bb + Vector2(-7, -hh2 * 0.72), bb + Vector2(7, -hh2 * 0.72), bb + Vector2(9, -hh2 * 0.1), bb + Vector2(-9, -hh2 * 0.1)]), col.darkened(0.35))
			_person(bb, data.h, col)
			if not data.get("pajamas", false):
				var pats: Array = NPC_PATCHES.get(data.name, [])
				for i in pats.size():
					draw_rect(Rect2(bb + Vector2(-6 + i * 4.5, -hh2 * 0.5), Vector2(3.5, 3.5)), pats[i])
			if data.get("pajamas", false):
				var b := P(x + 0.5, y + 0.5, h0)
				for k in 3:
					draw_line(b + Vector2(-5, -data.h * Iso.LH * (0.2 + k * 0.15)), b + Vector2(5, -data.h * Iso.LH * (0.2 + k * 0.15)), col.darkened(0.25), 1.0)
		"boat":
			_poly(left, Color("6a4a2c"))
			_poly(right, Color("5a3c22"))
			_poly(top, Color("8a6a42"))
		_:
			_poly(right, Color("6a5034"))
			_poly(left, Color("5a4228"))
			_poly(top, Color("8a6a46"))


## Their trades' patches (docs/story.md: Bud farms, keeps bees, heals; Lee sails and fishes; ...).
const NPC_PATCHES := {"Bud Early": [Color("6fa046"), Color("a07a4a"), Color("e0a0b0")], "Lee Starbeard": [Color("ffd27a"), Color("c8b89a"), Color("8ab8e0")],
	"Ida Knot": [Color("e0703a"), Color("b8c0c8"), Color("c8a0e0")], "Quinn Tuple": [Color("b8c0c8"), Color("d9534f")],
	"Dale Ease": [Color("d4a73a"), Color("8a6a46")], "Bon Chance": [Color("d9534f"), Color("b8c0c8"), Color("c8b89a")],
	"Hank O'Hare": [Color("a07a4a"), Color("e0a0b0")]}
const PEOPLE_COL := {"Bud Early": Color("8a9a5a"), "Lee Starbeard": Color("5a6a8a"), "Bon Chance": Color("b05a3a"),
	"Quinn Tuple": Color("9a6aa8"), "Ida Knot": Color("7a5a4a"), "Dale Ease": Color("c8a04a"), "Hank O'Hare": Color("a8783a")}


## Buildings (10 Dec 2026). The south face is the gable end with the door; the east face has the
## windows. Cheap: flat polygons and lines, drawn once and cached by the canvas item.
const STYLE := {
	"turf": {"wall": Color("6a5a48"), "board": Color("5a4a3a"), "roof": Color("5f7b46"), "edge": Color("d8d0c0"),
		"trim": Color("e8e0cc"), "win": Vector2(0.6, 0.7), "rise": 1.2},
	"farm": {"wall": Color("c9b48a"), "board": Color("a8946c"), "roof": Color("5a3a2e"), "edge": Color("3e2820"),
		"trim": Color("f0e8d8"), "win": Vector2(0.9, 1.2), "rise": 1.8},
	"capital": {"wall": Color("e4dccb"), "board": Color("cfc4ae"), "roof": Color("5f9a8a"), "edge": Color("3e6a60"),
		"trim": Color("f4efe4"), "win": Vector2(0.7, 1.3), "rise": 2.6},
	"barn": {"wall": Color("8a3a2a"), "board": Color("6e2c20"), "roof": Color("4a4440"), "edge": Color("2e2a28"),
		"trim": Color("f0e8d8"), "win": Vector2(0.8, 0.8), "rise": 2.2},
}


func _building(x: float, y: float, w: float, d: float, h0: float, h1: float) -> void:
	var st: Dictionary = STYLE["barn" if data.style == "budbarn" else data.style]
	var dmg: bool = data.damaged
	var wall: Color = st.wall
	var E := wall.darkened(0.18)  # the east face is in shade
	var barn: bool = data.style == "barn" or data.style == "budbarn"
	var cap: bool = data.style == "capital"
	if cap:  # each facade its own pale colour, as on a Prague or Budapest square
		wall = CAPITAL_FACADES[int(_rnd(11) * CAPITAL_FACADES.size()) % CAPITAL_FACADES.size()]
		E = wall.darkened(0.18)
	# walls
	_flat([P(x + w, y, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x + w, y, h1)], E)
	_flat([P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x, y + d, h1)], wall)
	if data.style == "budbarn":  # Bud's barn (section 14): faded red boards patched with grey salvage
		for k in int(w / 0.4):
			var c: Color = BARN_BOARDS[int(_rnd(k + 300) * BARN_BOARDS.size()) % BARN_BOARDS.size()]
			var x0 := x + k * 0.4
			_flat([P(x0, y + d, h0), P(x0 + 0.4, y + d, h0), P(x0 + 0.4, y + d, h1), P(x0, y + d, h1)], c)
		for k in int(d / 0.4):
			var c: Color = BARN_BOARDS[int(_rnd(k + 400) * BARN_BOARDS.size()) % BARN_BOARDS.size()].darkened(0.18)
			var y0 := y + k * 0.4
			_flat([P(x + w, y0, h0), P(x + w, y0 + 0.4, h0), P(x + w, y0 + 0.4, h1), P(x + w, y0, h1)], c)
	# boards: clapboard runs across; the barn's boards stand upright
	if barn:
		for k in range(1, int(w / 0.5)):
			draw_line(P(x + k * 0.5, y + d, h0), P(x + k * 0.5, y + d, h1), st.board, 1.0)
		for k in range(1, int(d / 0.5)):
			draw_line(P(x + w, y + k * 0.5, h0), P(x + w, y + k * 0.5, h1), st.board.darkened(0.18), 1.0)
	elif cap:  # stone: a string course over the arcade and at each floor, a cornice under the eaves
		for z in [h0 + 3.0, h0 + 5.5, h1 - 0.2]:
			if z < h1:
				draw_line(P(x, y + d, z), P(x + w, y + d, z), wall.darkened(0.25), 1.5)
				draw_line(P(x + w, y, z), P(x + w, y + d, z), E.darkened(0.25), 1.5)
	else:
		var z := h0 + 0.5
		while z < h1:
			draw_line(P(x, y + d, z), P(x + w, y + d, z), st.board, 1.0)
			draw_line(P(x + w, y, z), P(x + w, y + d, z), st.board.darkened(0.18), 1.0)
			z += 0.35
	# a stone footing
	_flat([P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h0 + 0.4), P(x, y + d, h0 + 0.4)], Color("8c877c"))
	_flat([P(x + w, y, h0), P(x + w, y + d, h0), P(x + w, y + d, h0 + 0.4), P(x + w, y, h0 + 0.4)], Color("767268"))
	# the door, in the gable end; the barn's big double doors with their X braces and the hay door above
	var mx := x + w / 2.0
	if cap:
		_capital_faces(x, y, w, d, h0, h1, st)
	elif barn:
		var dw := 1.4
		_flat([P(mx - dw, y + d, h0), P(mx + dw, y + d, h0), P(mx + dw, y + d, h0 + 3.0), P(mx - dw, y + d, h0 + 3.0)], st.board)
		for s0 in [-dw, 0.0]:
			_frame([P(mx + s0, y + d, h0), P(mx + s0 + dw, y + d, h0), P(mx + s0 + dw, y + d, h0 + 3.0), P(mx + s0, y + d, h0 + 3.0)], st.trim)
			draw_line(P(mx + s0, y + d, h0), P(mx + s0 + dw, y + d, h0 + 3.0), st.trim, 1.5)
			draw_line(P(mx + s0, y + d, h0 + 3.0), P(mx + s0 + dw, y + d, h0), st.trim, 1.5)
	else:
		var dw := 0.5
		var door := [P(mx - dw, y + d, h0 + 0.1), P(mx + dw, y + d, h0 + 0.1), P(mx + dw, y + d, h0 + 2.0), P(mx - dw, y + d, h0 + 2.0)]
		_flat(door, Color("3e2c1e") if not dmg else Color("1a1410"))
		# a thick frame (old walls are deep) and, at Good Road, a stoop of stones
		_frame(door, st.trim, 2.5)
	# windows on the east face (small and deep in the cold), and beside the door on wide houses
	var ww: float = st.win.x
	var wh: float = st.win.y
	var wz := h0 + 1.1
	var spots: Array = []
	for f in ([0.3, 0.72] if d >= 4 else [0.5]):
		spots.append(["e", y + d * f])
	if w >= 5 and not barn:
		spots.append(["s", x + w * 0.2])
		spots.append(["s", x + w * 0.8])
	var n := 0
	if cap:
		spots = []
	for sp in spots:
		var q: Array
		if sp[0] == "e":
			q = [P(x + w, sp[1] - ww / 2, wz), P(x + w, sp[1] + ww / 2, wz), P(x + w, sp[1] + ww / 2, wz + wh), P(x + w, sp[1] - ww / 2, wz + wh)]
		else:
			q = [P(sp[1] - ww / 2, y + d, wz), P(sp[1] + ww / 2, y + d, wz), P(sp[1] + ww / 2, y + d, wz + wh), P(sp[1] - ww / 2, y + d, wz + wh)]
		if dmg:  # dark, and every other one boarded up after the blast
			_flat(q, Color("1a1814"))
			_frame(q, st.trim, 2.5)
			if n % 2 == 0:
				draw_line(q[0], q[2], Color("8a6a46"), 3.0)
				draw_line(q[1], q[3], Color("8a6a46"), 3.0)
		else:
			_window(q, st.trim, n)
		n += 1
	# the roof: the ridge runs back to front over the middle
	var rise: float = st.rise
	var o := 0.3  # the eaves overhang
	var r0 := P(mx, y - o, h1 + rise)
	var r1 := P(mx, y + d + o, h1 + rise)
	var eW0 := P(x - o, y - o, h1 - 0.1)
	var eW1 := P(x - o, y + d + o, h1 - 0.1)
	var eE0 := P(x + w + o, y - o, h1 - 0.1)
	var eE1 := P(x + w + o, y + d + o, h1 - 0.1)
	var roof: Color = st.roof
	if barn:  # a gambrel: steep below the break, shallow above
		var b_z := h1 + rise * 0.6
		var bW0 := P(x + w * 0.18, y - o, b_z)
		var bW1 := P(x + w * 0.18, y + d + o, b_z)
		var bE0 := P(x + w * 0.82, y - o, b_z)
		var bE1 := P(x + w * 0.82, y + d + o, b_z)
		_flat([P(x, y + d, h1), P(x + w, y + d, h1), P(x + w * 0.82, y + d, b_z), P(mx, y + d, h1 + rise), P(x + w * 0.18, y + d, b_z)], wall)
		_flat([bW0, bW1, r1, r0], roof.lightened(0.08))
		_flat([eW0, eW1, bW1, bW0], roof)
		_flat([bE0, bE1, r1, r0], roof.darkened(0.12))
		_flat([eE0, eE1, bE1, bE0], roof.darkened(0.2))
		for e in [[eW1, bW1], [bW1, r1], [r1, bE1], [bE1, eE1]]:
			draw_line(e[0], e[1], st.edge, 2.0)
		if data.style == "budbarn":  # tin patches and a tarp on the roof
			for pt in [[0.3, 0.35, Color("9aa0a4")], [0.7, 0.6, Color("a8a0a0")], [0.5, 0.2, Color("3a6a8a")]]:
				var c0: Vector2 = eE0.lerp(eE1, pt[0]).lerp(bE0.lerp(bE1, pt[0]), pt[1])
				_flat([c0, c0 + Vector2(16, -5), c0 + Vector2(18, 6), c0 + Vector2(2, 10)], pt[2])
		var hy := h1 + 0.2  # the hay door, in the gable
		var hq := [P(mx - 0.6, y + d, hy), P(mx + 0.6, y + d, hy), P(mx + 0.6, y + d, hy + 1.1), P(mx - 0.6, y + d, hy + 1.1)]
		_flat(hq, st.board.darkened(0.3))
		_frame(hq, st.trim)
		draw_line(hq[0], hq[2], st.trim, 1.2)
	else:
		_flat([P(x, y + d, h1), P(x + w, y + d, h1), P(mx, y + d, h1 + rise)], wall)  # the gable
		_flat([eW0, eW1, r1, r0], roof.lightened(0.05))
		_flat([eE0, eE1, r1, r0], roof.darkened(0.14))
		if data.style == "turf":  # the birch-bark edge under the sod, and grass hanging at the eaves
			draw_line(eW1, r1, st.edge, 2.5)
			draw_line(r1, eE1, st.edge, 2.5)
			for k in 9:
				var u := (k + 0.5) / 9.0
				var at := eE0.lerp(eE1, u)
				draw_line(at, at + Vector2(-1, 5), Color("7a9a52"), 1.5)
		else:  # shingle courses parallel to the eaves
			for k in range(1, 5):
				var u := k / 5.0
				draw_line(eE0.lerp(r0, u), eE1.lerp(r1, u), roof.darkened(0.3), 1.0)
				draw_line(eW0.lerp(r0, u), eW1.lerp(r1, u), roof.darkened(0.2), 1.0)
			draw_line(eW1, r1, st.edge, 2.0)
			draw_line(r1, eE1, st.edge, 2.0)
		if dmg:  # a hole the blast tore in the roof
			var c := eE0.lerp(eE1, 0.6).lerp(r0.lerp(r1, 0.6), 0.45)
			_flat([c + Vector2(-9, -2), c + Vector2(-2, -7), c + Vector2(8, -3), c + Vector2(6, 5), c + Vector2(-5, 4)], Color("1a1410"))
		# a stone chimney near the back of the ridge
		var cx := mx + 0.35
		var cy := y + 0.9
		var cz0 := h1 + rise * 0.6
		var cz1 := h1 + rise + 0.8
		_flat([P(cx, cy + 0.6, cz0), P(cx + 0.6, cy + 0.6, cz0), P(cx + 0.6, cy + 0.6, cz1), P(cx, cy + 0.6, cz1)], Color("8c877c"))
		_flat([P(cx + 0.6, cy, cz0), P(cx + 0.6, cy + 0.6, cz0), P(cx + 0.6, cy + 0.6, cz1), P(cx + 0.6, cy, cz1)], Color("6e6a62"))
		_flat([P(cx, cy, cz1), P(cx + 0.6, cy, cz1), P(cx + 0.6, cy + 0.6, cz1), P(cx, cy + 0.6, cz1)], Color("3a3630"))


## Good Road (Art-Assets wireframes-rpg.html section 14, towns4.js shackHouse): a run-down fishing
## village, not built to code but built for warmth. Walls of mismatched patched boards with stuffing in
## the gaps, sod banked against the end wall, a salvaged porthole, a boarded window, a crooked door;
## a very thick seaweed thatch, sagging in the middle, held down by a rope and stone weights; a blue tarp
## patch; a leaning chimney with a tin cap and smoke.
const BOARDS := [Color("7a7a72"), Color("8a8a80"), Color("6a6e6a"), Color("9a8a78"), Color("7a8a90"), Color("a07a5a")]


func _rnd(k: int) -> float:
	return float(absi(hash([data.x, data.y, k])) % 1000) / 1000.0


## farm: Bud's farmhouse (section 14, "Bud's farm"): the same salvaged boards and seaweed thatch, but a
## farmhouse's shape: warmer boards, real shuttered windows, a porch, a steeper and bigger roof.
const FARM_BOARDS := [Color("c9b48a"), Color("b8a47c"), Color("a8946c"), Color("9a8a78"), Color("8a8a80"), Color("cfc0a0"), Color("7a8a90")]
const BARN_BOARDS := [Color("8a3a2a"), Color("9a4632"), Color("7a3426"), Color("a0503a"), Color("93402e"), Color("7a7a72"), Color("9a8a78")]


func _shack(x: float, y: float, w: float, d: float, h0: float, h1: float, farm := false) -> void:
	var pal: Array = FARM_BOARDS if farm else BOARDS
	var dmg: bool = data.damaged
	var bw := 0.32  # board width, metres
	# walls: one quad per board, each its own salvaged colour and height
	var nb := int(w / bw)
	for k in nb:
		var c: Color = pal[int(_rnd(k) * pal.size()) % pal.size()]
		var top := h1 - _rnd(k + 50) * 0.15
		var x0 := x + k * bw
		_flat([P(x0, y + d, h0), P(x0 + bw, y + d, h0), P(x0 + bw, y + d, top), P(x0, y + d, top)], c)
		draw_line(P(x0, y + d, h0), P(x0, y + d, top), Color("4a4a44"), 0.8)
		if _rnd(k + 90) < 0.25:  # stuffing poking out of a gap
			draw_circle(P(x0, y + d, h0 + (h1 - h0) * 0.55), 2.2, Color("d8c8a0"))
	var ne := int(d / bw)
	for k in ne:
		var c: Color = pal[int(_rnd(k + 200) * pal.size()) % pal.size()].darkened(0.2)
		var y0 := y + k * bw
		_flat([P(x + w, y0, h0), P(x + w, y0 + bw, h0), P(x + w, y0 + bw, h1), P(x + w, y0, h1)], c)
		draw_line(P(x + w, y0, h0), P(x + w, y0, h1), Color("3a3a34"), 0.8)
	# sod banked against the east (end) wall
	_flat([P(x + w, y, h0), P(x + w, y + d, h0), P(x + w + 0.6, y + d, h0), P(x + w + 0.6, y, h0)], Color("5f6e42"))
	_flat([P(x + w, y, h0), P(x + w, y + d, h0), P(x + w, y + d * 0.9, h0 + (h1 - h0) * 0.45), P(x + w, y + d * 0.1, h0 + (h1 - h0) * 0.4)], Color("6a7a4a"))
	# the crooked door, a salvaged porthole, a boarded window
	var mx := x + w * 0.45
	var lean := (_rnd(7) - 0.5) * 0.3
	_flat([P(mx, y + d, h0), P(mx + 0.8, y + d, h0), P(mx + 0.8 + lean, y + d, h0 + 1.95), P(mx + lean, y + d, h0 + 1.95)], Color("5a4a3a"))
	draw_circle(P(mx + 0.65 + lean * 0.5, y + d, h0 + 1.0), 1.6, Color("c8a04a"))
	var ph := P(x + w * (0.82 if farm else 0.2), y + d, h0 + 1.5)
	draw_circle(ph, 6.0, Color("4a4a44"))
	if data.get("glass", false):
		draw_circle(ph, 4.2, Color("7fc8c0"))
		draw_line(ph + Vector2(-2, -2), ph + Vector2(0, -3), Color(1, 1, 1, 0.7), 1.0)
	else:  # the blast took the glass: a dark hole with a shard left in the rim
		draw_circle(ph, 4.2, Color("1e2428"))
		_flat([ph + Vector2(-4, -1), ph + Vector2(-1, -4), ph + Vector2(-2, 0)], Color(0.75, 0.86, 0.9, 0.6))
	if data.get("shutters", false):  # a hinged deadlight hung open beside the porthole
		draw_circle(ph + Vector2(11, 1), 5.0, Color("4e6460"))
		draw_arc(ph + Vector2(11, 1), 5.0, 0, TAU, 16, Color("2e3a38"), 1.0)
	if data.get("boxes", false):
		_planter(ph + Vector2(-7, 6), ph + Vector2(7, 6), 77)
	if farm:  # real windows with green shutters, lit; a porch of driftwood posts under a plank roof
		for f in [0.25, 0.72]:
			for side in ["s", "e"]:
				var q: Array
				if side == "s":
					if f > 0.5:
						continue
					q = [P(x + w * 0.15, y + d, h0 + 1.0), P(x + w * 0.15 + 0.9, y + d, h0 + 1.0), P(x + w * 0.15 + 0.9, y + d, h0 + 2.1), P(x + w * 0.15, y + d, h0 + 2.1)]
				else:
					var wy0: float = y + d * f
					q = [P(x + w, wy0 - 0.45, h0 + 1.0), P(x + w, wy0 + 0.45, h0 + 1.0), P(x + w, wy0 + 0.45, h0 + 2.1), P(x + w, wy0 - 0.45, h0 + 2.1)]
				draw_line(q[0] + (q[0] - q[1]) * 0.35, q[3] + (q[3] - q[2]) * 0.35, Color("5a7a5a"), 4.0)  # a shutter
				_window(q, Color("efe6d2"), int(f * 10) + (0 if side == "s" else 5))
		var pz := h0 + 2.3
		_flat([P(x + w * 0.3, y + d, pz), P(x + w * 0.85, y + d, pz), P(x + w * 0.85, y + d + 0.9, pz - 0.2), P(x + w * 0.3, y + d + 0.9, pz - 0.2)], Color("8a7a64"))
		for f in [0.32, 0.83]:
			draw_line(P(x + w * f, y + d + 0.85, h0), P(x + w * f, y + d + 0.85, pz - 0.2), Color("a89a82"), 3.0)
	else:
		var wy := y + d * 0.5
		var win := [P(x + w, wy - 0.45, h0 + 1.0), P(x + w, wy + 0.45, h0 + 1.0), P(x + w, wy + 0.45, h0 + 1.8), P(x + w, wy - 0.45, h0 + 1.8)]
		_window(win, Color("3a3a34"), 3)
		if not data.get("glass", false):
			draw_line(win[0], win[2], Color("a07a5a"), 3.5)  # a board nailed across till the glass is in
	# the roof: thick seaweed thatch, sagging in the middle, deep rounded eaves
	var o := 0.55
	var rise := 2.4 if farm else 1.6
	var sag := 0.25 if farm else 0.35
	var r0 := P(x + w / 2, y - o, h1 + rise)
	var rm := P(x + w / 2, y + d / 2, h1 + rise - sag)
	var r1 := P(x + w / 2, y + d + o, h1 + rise)
	var eW0 := P(x - o, y - o, h1 - 0.25)
	var eW1 := P(x - o, y + d + o, h1 - 0.25)
	var eE0 := P(x + w + o, y - o, h1 - 0.25)
	var eE1 := P(x + w + o, y + d + o, h1 - 0.25)
	var thatch := Color("5a5048")
	_flat([P(x, y + d, h1), P(x + w, y + d, h1), P(x + w / 2, y + d, h1 + rise)], pal[2])  # the gable boards
	_flat([eW0, eW1, r1, rm, r0], thatch.lightened(0.06))
	_flat([eE0, eE1, r1, rm, r0], thatch.darkened(0.12))
	var thick := Vector2(0, 7)  # the thatch's depth at the eaves: very thick
	_flat([eW1, r1, r1 + thick, eW1 + thick], thatch.darkened(0.3))
	_flat([r1, eE1, eE1 + thick, r1 + thick], thatch.darkened(0.38))
	for k in 10:  # strands of weed
		var u := (k + 0.5) / 10.0
		var a := eE0.lerp(eE1, u)
		draw_line(a, a.lerp(r0.lerp(r1, u), 0.55), Color("3e3630"), 1.2)
	# the rope over the roof, with stone weights hanging at the eaves
	var ra := eW0.lerp(eW1, 0.5).lerp(rm, 0.2)
	var rb := eE0.lerp(eE1, 0.5).lerp(rm, 0.2)
	draw_polyline(PackedVector2Array([ra, rm + Vector2(0, 3), rb]), Color("c8b89a"), 1.6)
	for e in [eW0.lerp(eW1, 0.5), eE0.lerp(eE1, 0.5)]:
		draw_circle(e + Vector2(0, 8), 4.5, Color("8a8a8a"))
	# a blue tarp patch
	var tp := eE0.lerp(eE1, 0.3).lerp(r0.lerp(r1, 0.3), 0.4)
	_flat([tp, tp + Vector2(14, -4), tp + Vector2(16, 6), tp + Vector2(2, 9)], Color(0.23, 0.42, 0.54, 0.9))
	if dmg:  # the blast tore a hole in the thatch
		var hc := eE0.lerp(eE1, 0.65).lerp(r0.lerp(r1, 0.65), 0.5)
		_flat([hc + Vector2(-8, -2), hc + Vector2(-1, -7), hc + Vector2(7, -2), hc + Vector2(4, 5), hc + Vector2(-5, 4)], Color("1a1410"))
	# a leaning chimney with a tin cap, and smoke
	var cb := P(x + w * 0.62, y + d * 0.3, h1 + rise * 0.7)
	var tilt := Vector2(-5, 0)
	_flat([cb + Vector2(-4, 0), cb + Vector2(4, 0), cb + Vector2(4, -22) + tilt, cb + Vector2(-4, -22) + tilt], Color("7a6a60"))
	_flat([cb + Vector2(-7, -22) + tilt, cb + Vector2(7, -24) + tilt, cb + Vector2(7, -20) + tilt, cb + Vector2(-7, -18) + tilt], Color("9a9aa0"))
	if not dmg:
		draw_polyline(PackedVector2Array([cb + Vector2(-4, -26), cb + Vector2(-10, -36), cb + Vector2(-4, -46), cb + Vector2(-9, -58)]), Color(0.75, 0.75, 0.75, 0.5), 3.0)


## Tarred net sheds: tall, narrow and black, with a dark door (section 14).
## Windows (owner, 10 Dec 2026): the blast broke the glass in every window in Good Road; "Replace the
## glass" mends a whole house's windows at once, and any window can then have a window box of flowers.
## How many panes a house needs (the porthole counts): kept in step with the drawing below.
static func window_count(d: Dictionary) -> int:
	if d.get("kind", "") != "house":
		return 0
	match String(d.get("style", "")):
		"goodroad":
			return 2  # the east window and the porthole
		"budfarm":
			return 4  # two east windows, one south, and the porthole
		"farm", "turf", "barn", "budbarn":
			var barn: bool = d.style == "barn" or d.style == "budbarn"
			return (2 if int(d.d) >= 4 else 1) + (2 if int(d.w) >= 5 and not barn else 0)
	return 0


## One window, q = [bottom left, bottom right, top right, top left] on screen: broken or glazed, and its box.
func _window(q: Array, trim: Color, k: int) -> void:
	if data.get("glass", false):
		_flat(q, Color("e8c878").darkened(0.35))
		draw_line(q[3].lerp(q[2], 0.2) + Vector2(1, 2), q[3].lerp(q[0], 0.3) + Vector2(3, 0), Color(1, 1, 0.9, 0.5), 1.0)  # a glint
	else:  # dark inside, a few shards left in the frame
		_flat(q, Color("1e2428"))
		var glass := Color(0.75, 0.86, 0.9, 0.55)
		_flat([q[3], q[3].lerp(q[2], 0.45), q[3].lerp(q[0], 0.25).lerp(q[2], 0.1)], glass)
		_flat([q[1], q[1].lerp(q[0], 0.3 + _rnd(k + 600) * 0.2), q[1].lerp(q[2], 0.45).lerp(q[0], 0.12)], glass)
	_frame(q, trim, 2.5)
	draw_line((q[0] + q[1]) / 2, (q[2] + q[3]) / 2, trim, 1.2)  # the mullions
	draw_line((q[0] + q[3]) / 2, (q[1] + q[2]) / 2, trim, 1.2)
	if data.get("shutters", false):  # storm shutters, folded open each side: planks and a Z brace
		for side in [[q[0], q[3], q[0] - (q[1] - q[0]) * 0.5, q[3] - (q[2] - q[3]) * 0.5], [q[1], q[2], q[1] + (q[1] - q[0]) * 0.5, q[2] + (q[2] - q[3]) * 0.5]]:
			var sh := [side[0], side[2], side[3], side[1]]
			_flat(sh, Color("4e6460"))
			_frame(sh, Color("2e3a38"), 1.0)
			draw_line(sh[0].lerp(sh[3], 0.15), sh[1].lerp(sh[2], 0.85), Color("2e3a38"), 1.0)
	if data.get("boxes", false):
		_planter(q[0] + (q[0] - q[1]) * 0.1, q[1] + (q[1] - q[0]) * 0.1, k)


const BLOOMS := [Color("d9534f"), Color("e8c040"), Color("e0a0c0"), Color("f4f0e6"), Color("9a6aa8"), Color("e07a3a")]


## A window box hung under the sill from a to b: boards, soil, leaves and flowers.
func _planter(a: Vector2, b: Vector2, k: int) -> void:
	var dn := Vector2(0, 7)
	_flat([a, b, b + dn, a + dn], Color("7a5a3a"))
	draw_line(a, b, Color("5a3e26"), 1.5)
	var n := maxi(3, int(a.distance_to(b) / 5.0))
	for i in n:
		var at := a.lerp(b, (i + 0.5) / n)
		draw_circle(at + Vector2(0, -1.5), 2.6, Color("5a7a3a"))
		draw_circle(at + Vector2(0.5, -3.5), 1.7, BLOOMS[int(_rnd(k * 13 + i + 700) * BLOOMS.size()) % BLOOMS.size()])


## Crystal's A-frames (section 14): bright Norwegian colours, roofs to the ground under snow, a lit
## gable window and a door in the gable end.
func _aframe(x: float, y: float, w: float, d: float, h0: float, h1: float) -> void:
	var paint: Color = data.get("paint", Color("b8362a"))
	var mx := x + w / 2.0
	var o := 0.3
	var eave := h0 + 0.6
	_flat([P(x - o, y - o, eave), P(x - o, y + d + o, eave), P(mx, y + d + o, h1), P(mx, y - o, h1)], Color("dfe6ea"))
	_flat([P(x + w + o, y - o, eave), P(x + w + o, y + d + o, eave), P(mx, y + d + o, h1), P(mx, y - o, h1)], Color("c4ced6"))
	for k in range(1, 4):  # the roof boards showing under the snow
		var u := k / 4.0
		draw_line(P(x + w + o, y - o, eave).lerp(P(mx, y - o, h1), u), P(x + w + o, y + d + o, eave).lerp(P(mx, y + d + o, h1), u), Color("9aa6b0"), 1.0)
	var gable := [P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, eave), P(mx, y + d, h1 - 0.3), P(x, y + d, eave)]
	_flat(gable, paint)
	for k in range(1, int(w / 0.3)):  # vertical cladding
		var gx := x + k * 0.3
		var top := eave + (h1 - 0.3 - eave) * (1.0 - absf(gx - mx) / (w / 2.0))
		draw_line(P(gx, y + d, h0), P(gx, y + d, top), paint.darkened(0.18), 1.0)
	_frame([P(x - o, y + d + o, eave), P(mx, y + d + o, h1), P(x + w + o, y + d + o, eave)], Color("f4f4f0"), 2.0)
	var door := [P(mx - 0.4, y + d, h0), P(mx + 0.4, y + d, h0), P(mx + 0.4, y + d, h0 + 1.9), P(mx - 0.4, y + d, h0 + 1.9)]
	_flat(door, paint.darkened(0.45))
	_frame(door, Color("f4f4f0"), 1.5)
	var wz := h0 + 2.6
	var q := [P(mx - 0.5, y + d, wz), P(mx + 0.5, y + d, wz), P(mx + 0.5, y + d, wz + 1.0), P(mx - 0.5, y + d, wz + 1.0)]
	_window(q, Color("f4f4f0"), 3)
	_flat([P(x - 0.1, y + d, h0), P(x + w + 0.1, y + d, h0), P(x + w + 0.1, y + d, h0 + 0.25), P(x - 0.1, y + d, h0 + 0.25)], Color("f2f6f8"))  # snow banked


const CAPITAL_FACADES := [Color("e4dccb"), Color("e8d4a0"), Color("e6c8bc"), Color("cfdcc4"), Color("efe6d0"), Color("d8c8d8")]
const AWNINGS := [Color("b04a3a"), Color("3a6a8a"), Color("c89a3a"), Color("4a7a4a"), Color("8a4a6a")]


## The Capital's faces: an arcade on the ground floor (round arches on pillars, the stalls under them),
## then two or three floors of tall windows. Carrie Drop's grocery has its sign over the arches.
func _capital_faces(x: float, y: float, w: float, d: float, h0: float, h1: float, st: Dictionary) -> void:
	var bay := 1.6
	var k := 0
	for face in ["s", "e"]:
		var length: float = w if face == "s" else d
		var nb := int(length / bay)
		var off: float = (length - nb * bay) / 2.0
		for i in nb:
			var u0: float = off + i * bay + 0.25
			var u1: float = u0 + bay - 0.5
			var um: float = (u0 + u1) / 2.0
			var at := func(u: float, z: float) -> Vector2:
				return P(x + u, y + d, z) if face == "s" else P(x + w, y + u, z)
			var out := func(u: float, z: float, o: float) -> Vector2:
				return P(x + u, y + d + o, z) if face == "s" else P(x + w + o, y + u, z)
			# the arch: straight sides to the springing, then a half round
			var arch: Array = [at.call(u0, h0), at.call(u1, h0), at.call(u1, h0 + 2.0)]
			for j in range(1, 6):
				var a := PI * j / 6.0
				arch.append(at.call(um + cos(a) * (u1 - um), h0 + 2.0 + sin(a) * (u1 - um)))
			arch.append(at.call(u0, h0 + 2.0))
			_flat(arch, Color("3a332c"))
			var shop := _rnd(k + 800) < 0.6
			if shop:  # a stall in the arch: a striped awning out over a counter of goods
				var col: Color = AWNINGS[int(_rnd(k + 900) * AWNINGS.size()) % AWNINGS.size()]
				var aw := [at.call(u0, h0 + 2.1), at.call(u1, h0 + 2.1), out.call(u1, h0 + 1.7, 0.8), out.call(u0, h0 + 1.7, 0.8)]
				_flat(aw, col)
				for j in range(1, 4):
					var v: float = j / 4.0
					draw_line(aw[0].lerp(aw[1], v), aw[3].lerp(aw[2], v), col.lightened(0.35), 2.0)
				var ct := [out.call(u0 + 0.05, h0 + 0.9, 0.15), out.call(u1 - 0.05, h0 + 0.9, 0.15), out.call(u1 - 0.05, h0 + 0.9, 0.6), out.call(u0 + 0.05, h0 + 0.9, 0.6)]
				_flat([ct[2], ct[3], out.call(u0 + 0.05, h0, 0.6), out.call(u1 - 0.05, h0, 0.6)], Color("8a6a46"))
				_flat(ct, Color("a8845a"))
				for j in 4:  # produce, cloth or candles
					var pc: Color = BLOOMS[int(_rnd(k * 7 + j + 950) * BLOOMS.size()) % BLOOMS.size()]
					draw_circle(ct[0].lerp(ct[2], 0.5).lerp(ct[1].lerp(ct[2], 0.5), (j + 0.5) / 4.0) + Vector2(0, -2), 2.2, pc)
			# the floors above: tall windows over each arch
			var fz := h0 + 3.4
			while fz + 1.4 < h1:
				var q := [at.call(um - 0.35, fz), at.call(um + 0.35, fz), at.call(um + 0.35, fz + 1.4), at.call(um - 0.35, fz + 1.4)]
				_window(q, st.trim, k)
				draw_line(at.call(um - 0.45, fz + 1.55), at.call(um + 0.45, fz + 1.55), st.trim, 2.5)  # a pediment line
				fz += 2.5
			k += 1
	if String(data.name).contains("grocery"):  # the shop sign over the arcade, east face
		var sg := [P(x + w, y + 1.0, h0 + 2.9), P(x + w, y + d - 1.0, h0 + 2.9), P(x + w, y + d - 1.0, h0 + 3.5), P(x + w, y + 1.0, h0 + 3.5)]
		_flat(sg, Color("2e4a3a"))
		_frame(sg, Color("d8b860"), 1.5)
		var mid: Vector2 = (sg[0] + sg[2]) / 2.0
		draw_string(ThemeDB.fallback_font, mid + Vector2(-24, 4), "C. DROP · GROCER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("d8b860"))


func _netshed(x: float, y: float, w: float, d: float, h0: float, h1: float) -> void:
	_flat([P(x + w, y, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x + w, y, h1)], Color("1e1e1e"))
	_flat([P(x, y + d, h0), P(x + w, y + d, h0), P(x + w, y + d, h1), P(x, y + d, h1)], Color("2a2a2a"))
	var mx := x + w / 2
	_flat([P(x, y + d, h1), P(x + w, y + d, h1), P(mx, y + d, h1 + 1.4)], Color("2a2a2a"))
	_flat([P(x - 0.1, y - 0.1, h1), P(x - 0.1, y + d + 0.1, h1), P(mx, y + d + 0.1, h1 + 1.4), P(mx, y - 0.1, h1 + 1.4)], Color("1a1a1a"))
	_flat([P(x + w + 0.1, y - 0.1, h1), P(x + w + 0.1, y + d + 0.1, h1), P(mx, y + d + 0.1, h1 + 1.4), P(mx, y - 0.1, h1 + 1.4)], Color("111111"))
	_flat([P(mx - 0.35, y + d, h0), P(mx + 0.35, y + d, h0), P(mx + 0.35, y + d, h0 + 1.6), P(mx - 0.35, y + d, h0 + 1.6)], Color("3a3030"))


func _flat(p: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(p), c)


func _frame(p: Array, c: Color, wdt := 1.5) -> void:
	var pts := PackedVector2Array(p)
	pts.append(p[0])
	draw_polyline(pts, c, wdt)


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


## The art engine's vegetables as sprites, by stage (assets/crops/<id>/: seedling, young, mature,
## harvest, past). Drawn at twice true size: the crops are the point of a farm, and a 30 cm carrot top
## would be 10 pixels (exaggerated-accurate, owner, 10 Dec 2026).
const CROP_SCALE := 2.6
const CROP_STAGE := {"seedling": "seedling", "growing": "young", "ripe": "mature", "past": "past", "dead": "past"}
static var crop_cache := {}


static func crop_sprite(sp: String, stage: String) -> Array:
	var key := sp + "/" + stage
	if not crop_cache.has(key):
		var idx_path := "res://assets/crops/%s/index.json" % sp
		if not FileAccess.file_exists(idx_path):
			crop_cache[key] = []
		else:
			var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(idx_path))
			var st: Dictionary = idx.stages.get(stage, {})
			crop_cache[key] = [load("res://assets/crops/%s/%s.webp" % [sp, stage]), st] if st else []
	return crop_cache[key]


func _crop_art(b: Vector2, stg: String) -> bool:
	var cs := crop_sprite(data.sp, CROP_STAGE.get(stg, "mature"))
	if cs.is_empty():
		return false
	var st: Dictionary = cs[1]
	var k: float = Iso.LH / (float(st.px_per_cm) * 100.0) * CROP_SCALE
	draw_set_transform(b - Vector2(st.anchor[0], st.anchor[1]) * k, 0.0, Vector2(k, k))
	draw_texture(cs[0], Vector2.ZERO, Color(0.75, 0.62, 0.45) if stg == "dead" else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## Drawn plants (cheap shapes: a few polygons each, no textures). Returns true when drawn, false to use
## the sprite. Leaf clusters with a darker inside, as the art engine's cards and crown darkening.
func _plant_art(b: Vector2) -> bool:
	var stg: String = data.get("stage", "ripe")
	var spd: Dictionary = PlantUse.SPECIES.get(data.sp, {})
	if spd.get("use", "") == "mine":  # a rock with ore in it; rubble when mined out
		if data.get("hidden", false):
			return true  # under the turf: the dip needle shows it
		if stg == "stump":
			for k in 4:
				draw_circle(b + Vector2(-8 + k * 5, -2 - (k % 2) * 2), 3.0, Color("7a766e"))
			return true
		var vein: bool = data.sp == "iron_vein" or data.sp == "bog_iron"
		var rock := Color("6e6a62") if not vein else Color("5f7b46")
		var pts := PackedVector2Array([b + Vector2(-16, 0), b + Vector2(-12, -14), b + Vector2(-2, -20), b + Vector2(11, -15), b + Vector2(16, -2), b + Vector2(6, 5), b + Vector2(-10, 4)])
		if vein:  # a low grassy hump with rust showing where the turf has slipped
			pts = PackedVector2Array([b + Vector2(-16, 0), b + Vector2(-8, -7), b + Vector2(8, -8), b + Vector2(16, -1), b + Vector2(6, 4), b + Vector2(-10, 4)])
		draw_colored_polygon(pts, rock)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-12, -14), b + Vector2(-2, -20), b + Vector2(11, -15), b + Vector2(0, -10)]) if not vein else PackedVector2Array([b + Vector2(-8, -7), b + Vector2(8, -8), b + Vector2(0, -4)]), rock.lightened(0.15))
		var fl: Color = spd.fleck
		for k in 6:
			draw_circle(b + Vector2(-10 + (k * 37) % 20, -3 - (k * 23) % (6 if vein else 14)), 1.8, fl)
		if data.sp == "starmetal_rock":
			for k in 3:
				draw_circle(b + Vector2(-6 + k * 6, -12 + (k % 2) * 4), 3.0, Color(0.8, 0.9, 1.0, 0.35))
		return true
	if _crop_art(b, stg):
		return true
	match data.sp:
		"blueberry":
			_blob(b + Vector2(-6, -7), 9.0, 7.0, Color("3f6332"))
			_blob(b + Vector2(5, -9), 8.0, 7.0, Color("4a6e38"))
			_blob(b + Vector2(0, -13), 7.0, 6.0, Color("527a3e"))
			for k in int(data.get("left", 0)):
				draw_circle(b + Vector2(-9 + k * 3.6, -8 - (k % 3) * 3.0), 1.8, Color("3d4fa8"))
			return true
		"oak":  # a broad old oak: thick furrowed trunk, wide rounded crown
			if stg == "stump":
				draw_rect(Rect2(b.x - 8, b.y - 8, 16, 8), Color("5a4632"))
				draw_circle(b + Vector2(0, -8), 7.0, Color("b89a6a"))
				return true
			var tall: float = data.h * Iso.LH
			_flat([b + Vector2(-7, 0), b + Vector2(7, 0), b + Vector2(5, -tall * 0.5), b + Vector2(-5, -tall * 0.5)], Color("5a4632"))
			for k in 3:
				draw_line(b + Vector2(-3 + k * 3, -4), b + Vector2(-2 + k * 3, -tall * 0.45), Color("3e3022"), 1.0)
			for cl in [[-22, 0.55, 26], [22, 0.58, 26], [0, 0.72, 30], [-14, 0.85, 22], [14, 0.88, 22], [0, 1.0, 20]]:
				_blob(b + Vector2(cl[0], -tall * cl[1]), cl[2], cl[2] * 0.75, Color("4a6e34").darkened(0.08 if cl[1] < 0.7 else 0.0))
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
			var n: int = {"seedling": 2, "growing": 5, "ripe": 7, "past": 7, "dead": 4}[stg]
			var leaf := Color("6fa046") if stg != "past" else Color("a8a046")
			if stg == "dead":
				leaf = Color("6a5a3a")
			for k in n:
				var a := -PI / 2 + (k - (n - 1) / 2.0) * 0.28
				var L := 5.0 if stg == "seedling" else 13.0
				draw_line(b, b + Vector2(cos(a), sin(a)) * L, leaf, 1.6)
			if stg == "ripe" or stg == "past":  # the orange shoulder at the soil
				draw_circle(b + Vector2(0, 1), 3.2, Color("e07a2a"))
			return true
		"pea", "nasturtium" when stg == "dead":
			for k in 4:
				draw_line(b, b + Vector2((k - 1.5) * 3.0, -5.0), Color("6a5a3a"), 1.4)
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
