extends Node2D
## A wild animal: rabbit, deer, heron, frog, gull or raven (10 Dec 2026). Drawn in a few shapes, it
## idles where it belongs (placed by ChunkData.place_wild), hops or walks to a nearby tile now and then,
## and runs from the player when they come close (shy ones from farther off). Moving changes only its
## position, so it is cheap: nothing is redrawn but a turn.

const KINDS := {
	"rabbit": {"shy": 3.0, "step": 1.5, "every": 3.0, "speed": 5.0},
	"deer": {"shy": 5.0, "step": 1.0, "every": 5.0, "speed": 6.0},
	"heron": {"shy": 4.0, "step": 0.5, "every": 9.0, "speed": 3.0},
	"frog": {"shy": 1.5, "step": 0.8, "every": 4.0, "speed": 3.0},
	"gull": {"shy": 2.5, "step": 1.0, "every": 2.5, "speed": 4.0},
	"raven": {"shy": 3.0, "step": 1.0, "every": 3.5, "speed": 4.0},
	"wolf": {"shy": 0.0, "step": 1.2, "every": 4.0, "speed": 4.5},
	# the Research Station's Grimed (owner, 11 Dec 2026): test animals and contaminated researchers
	"grimed rabbit": {"shy": 0.0, "step": 1.0, "every": 2.0, "speed": 3.5},
	"weasel": {"shy": 0.0, "step": 1.0, "every": 1.5, "speed": 4.0},
	"raccoon": {"shy": 0.0, "step": 1.0, "every": 2.5, "speed": 3.0},
	"monkey": {"shy": 0.0, "step": 1.2, "every": 2.0, "speed": 4.0},
	"wolverine": {"shy": 0.0, "step": 1.0, "every": 3.0, "speed": 3.6},
	"researcher": {"shy": 0.0, "step": 0.8, "every": 3.0, "speed": 2.4},
}
const GRIMED := ["grimed rabbit", "weasel", "raccoon", "monkey", "wolverine", "researcher"]
const LARGE := ["wolf", "wolverine"]  # too big for the air ducts
const BITE := {"wolf": 10.0, "wolverine": 12.0, "researcher": 6.0, "monkey": 6.0, "raccoon": 5.0, "weasel": 4.0, "grimed rabbit": 3.0}
## Hunting (owner, 10 Dec 2026): the walking stick is the default weapon. Prey flees; predators fight back.
## Strokes to bring each down, and what it gives.
const HP := {"rabbit": 1, "deer": 4, "wolf": 5, "grimed rabbit": 1, "weasel": 2, "raccoon": 3, "monkey": 3, "researcher": 4, "wolverine": 7}
const GIVES := {"rabbit": {"Meat": 1}, "deer": {"Meat": 4, "Hide": 2}, "wolf": {"Hide": 2}}
const PREDATORS := ["wolf", "grimed rabbit", "weasel", "raccoon", "monkey", "wolverine", "researcher"]
signal bit(damage: float)

var kind := "rabbit"
var pos := Vector2.ZERO  # in tiles (world)
var goal := Vector2.ZERO
var face := 1.0
var wait := 0.0
var level := 0.0
var player: Node2D
var world: World
var r := RandomNumberGenerator.new()
# Reading animals (10 Dec 2026): what the player's skills let them see and do with this animal
var skills: Skills
var trail: Array = []      # recent footprints (world tiles), drawn with Tracks
var trust := 0             # visits on different days; Taming befriends at 3
var last_visit := -1
var tame := false
var met := false           # Reading animals experience the first time you get close
var hp := 0
var injured := false       # left by a predator: slow, and won't run far (capture or kill)
var bite_wait := 0.0
var wounded := false       # hit: it leaves a blood trail
var knocked := false       # a contaminated researcher, down but not dead (owner: they can't be killed)


func setup(k: String, at: Vector2, w: World, pl: Node2D, seed: int) -> void:
	kind = k
	pos = at
	goal = at
	world = w
	player = pl
	r.seed = seed
	wait = r.randf_range(0.5, KINDS[k].every)
	hp = HP.get(k, 0)
	_place()


func _place() -> void:
	level = float(world.level(int(pos.x), int(pos.y)))
	position = Iso.to_screen(pos.x, pos.y, level)


func _ok(p: Vector2) -> bool:
	var t := world.kind(int(p.x), int(p.y))
	if GRIMED.has(kind) or (kind == "wolf" and (t == "flags" or t == "duct")):  # inside the station
		if t == "duct":
			return not LARGE.has(kind) and world.standable(int(p.x), int(p.y))
		return t == "flags" and world.standable(int(p.x), int(p.y))
	if kind == "frog" or kind == "heron":
		return t == "grass" or t == "sand" or t == "river" or t == "lane"
	return (t == "grass" or t == "lane" or t == "sand" or t == "rise") and world.standable(int(p.x), int(p.y))


func _process(delta: float) -> void:
	if knocked:
		return
	var k: Dictionary = KINDS[kind].duplicate()
	var pp: Vector2 = player.pos
	var away := pos - pp
	if injured:
		k.speed = float(k.speed) * 0.3
		k.shy = float(k.shy) * 0.3
	if PREDATORS.has(kind) and not tame:  # a wolf comes for you, and bites when close
		var dist := away.length()
		if dist < 7.0 and dist > 0.9:
			var g2 := pos - away.normalized() * minf(1.0, dist - 0.8)
			if _ok(g2):
				goal = g2
		bite_wait -= delta
		if dist <= 1.1 and bite_wait <= 0.0:
			bite_wait = 1.5
			bit.emit(BITE.get(kind, 8.0))
	var shy: float = k.shy * (0.5 if skills and skills.has("Reading animals", "Calm") else 1.0)
	if tame:
		shy = 0.0
	if away.length() < shy and goal.distance_to(pos) < 0.05:  # startled: run directly away
		var g: Vector2 = pos + away.normalized() * k.step * 2.5
		if _ok(g):
			goal = g
	elif goal.distance_to(pos) < 0.05:
		wait -= delta
		if wait <= 0.0:
			wait = r.randf_range(k.every * 0.5, k.every * 1.5)
			var g: Vector2 = pos + Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized() * k.step
			if _ok(g):
				goal = g
	if goal.distance_to(pos) >= 0.05:
		var d := goal - pos
		var s := Iso.to_screen(goal.x, goal.y, 0).x - Iso.to_screen(pos.x, pos.y, 0).x
		if signf(s) != 0.0 and signf(s) != face:
			face = signf(s)
			queue_redraw()
		pos += d.limit_length(k.speed * delta)
		if trail.is_empty() or trail[-1].distance_to(pos) > 0.45:
			trail.append(pos)
			if trail.size() > 12:
				trail.pop_front()
		_place()
		if wounded or (skills and skills.has("Reading animals", "Tracks")):
			queue_redraw()


func _draw() -> void:
	var f := face
	if wounded:  # a blood trail to follow, whatever your skill
		for i in trail.size():
			var tp: Vector2 = Iso.to_screen(trail[i].x, trail[i].y, level) - position
			draw_circle(tp, 1.6, Color(0.6, 0.08, 0.06, 0.3 + 0.5 * i / maxf(1.0, trail.size())))
	if skills and skills.has("Reading animals", "Tracks"):  # footprints behind it, fading
		for i in trail.size():
			var tp: Vector2 = Iso.to_screen(trail[i].x, trail[i].y, level) - position
			draw_circle(tp + Vector2(-2, 0), 1.3, Color(0.25, 0.2, 0.12, 0.15 + 0.4 * i / trail.size()))
			draw_circle(tp + Vector2(2, 1), 1.3, Color(0.25, 0.2, 0.12, 0.15 + 0.4 * i / trail.size()))
	if (kind == "gull" or kind == "heron") and skills and skills.has("Reading animals", "Feeding signs"):
		for rr in [10.0, 16.0]:  # rings on the water: fish are feeding here
			draw_arc(Vector2(18, 4), rr, 0, TAU, 20, Color(0.8, 0.95, 1.0, 0.5), 1.2)
	if tame:
		draw_circle(Vector2(0, -22), 3.0, Color("d9534f"))  # a heart: a friend
		draw_circle(Vector2(3, -22), 3.0, Color("d9534f"))
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -21), Vector2(6, -21), Vector2(1.5, -16)]), Color("d9534f"))
	if injured:  # limping: a red mark
		draw_circle(Vector2(0, -6), 2.0, Color("c03a2a"))
	var grime := Color(0.5, 0.25, 0.55, 0.8)
	match kind:
		"researcher":  # a lab coat, Grime blotched; knocked out: lying down
			if knocked:
				draw_colored_polygon(PackedVector2Array([Vector2(-16, -2), Vector2(16, -2), Vector2(16, -9), Vector2(-16, -9)]), Color("e8e8e4"))
				draw_circle(Vector2(19, -6), 4.5, Color("c8a888"))
				draw_circle(Vector2(-4, -6), 3.0, grime)
				return
			draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(5, -30), Vector2(-5, -30)]), Color("e8e8e4"))
			draw_circle(Vector2(0, -35), 5.0, Color("c8a888"))
			for g in [Vector2(-2, -12), Vector2(3, -22), Vector2(-1, -36)]:
				draw_circle(g, 2.5, grime)
			draw_line(Vector2(5, -26), Vector2(11 * f, -20), Color("e8e8e4"), 3.0)  # arms out
		"weasel":
			_ell(Vector2(0, -3), 9.0, 2.6, Color("6a4a2a"))
			_ell(Vector2(9 * f, -4), 3.0, 2.2, Color("6a4a2a"))
			draw_circle(Vector2(-2, -4), 2.0, grime)
		"raccoon":
			_ell(Vector2(0, -6), 8.0, 5.0, Color("7a7a7e"))
			_ell(Vector2(8 * f, -8), 4.0, 3.2, Color("7a7a7e"))
			draw_line(Vector2(6 * f, -9), Vector2(11 * f, -9), Color("1e1e22"), 2.0)  # the mask
			for k2 in 3:
				draw_line(Vector2((-9 - k2 * 3) * f, -6), Vector2((-9 - k2 * 3) * f, -3), Color("2a2a2e"), 2.0)  # the ringed tail
			draw_circle(Vector2(0, -8), 2.5, grime)
		"monkey":
			_ell(Vector2(0, -12), 5.0, 7.0, Color("7a5a3a"))
			draw_circle(Vector2(0, -22), 4.5, Color("7a5a3a"))
			draw_circle(Vector2(1.5 * f, -21), 2.5, Color("d8b898"))
			draw_arc(Vector2(-6 * f, -8), 6.0, 0, PI, 8, Color("6a4a2a"), 2.0)
			draw_circle(Vector2(0, -12), 2.5, grime)
		"wolverine":
			_ell(Vector2(0, -9), 12.0, 6.0, Color("3a2e26"))
			draw_line(Vector2(-10, -11), Vector2(10, -11), Color("b89a6a"), 2.5)  # the pale stripe
			_ell(Vector2(11 * f, -10), 4.5, 3.8, Color("3a2e26"))
			for lx in [-7.0, -3.0, 4.0, 8.0]:
				draw_line(Vector2(lx * f, -5), Vector2(lx * f, 0), Color("2a2018"), 3.0)
			draw_circle(Vector2(0, -12), 3.0, grime)
		"grimed rabbit":
			_ell(Vector2(0, -5), 6.0, 4.2, Color("8a7a8e"))
			_ell(Vector2(5 * f, -9), 3.0, 2.6, Color("8a7a8e"))
			draw_circle(Vector2(0, -5), 2.5, grime)
		"rabbit":
			_ell(Vector2(0, -5), 6.0, 4.2, Color("9a8468"))
			_ell(Vector2(5 * f, -9), 3.0, 2.6, Color("9a8468"))
			draw_line(Vector2(5 * f, -11), Vector2(4 * f, -17), Color("8a7458"), 2.0)
			draw_line(Vector2(6 * f, -11), Vector2(7 * f, -16), Color("8a7458"), 2.0)
			draw_circle(Vector2(-6 * f, -5), 1.8, Color("f0ece0"))  # the white tail
			draw_circle(Vector2(6.2 * f, -9.5), 0.7, Color("1a1410"))
		"deer":
			_ell(Vector2(0, -26), 13.0, 7.0, Color("8a5a36"))
			for lx in [-9.0, -5.0, 7.0, 10.0]:
				draw_line(Vector2(lx * f, -21), Vector2(lx * f, 0), Color("6a4428"), 2.0)
			draw_line(Vector2(10 * f, -28), Vector2(15 * f, -42), Color("8a5a36"), 4.0)
			_ell(Vector2(17 * f, -44), 4.5, 3.0, Color("8a5a36"))
			draw_line(Vector2(15 * f, -47), Vector2(13 * f, -51), Color("8a5a36"), 2.0)  # ears
			draw_circle(Vector2(-12 * f, -27), 2.5, Color("f0ece0"))
		"heron":
			_ell(Vector2(0, -28), 7.0, 5.0, Color("9aa4ac"))
			draw_line(Vector2(-2 * f, -24), Vector2(-3 * f, 0), Color("6a6458"), 1.5)
			draw_line(Vector2(2 * f, -24), Vector2(1 * f, 0), Color("6a6458"), 1.5)
			draw_polyline(PackedVector2Array([Vector2(5 * f, -31), Vector2(9 * f, -38), Vector2(6 * f, -43), Vector2(9 * f, -47)]), Color("c8ccd0"), 2.5)
			draw_line(Vector2(9 * f, -47), Vector2(17 * f, -46), Color("d8a83a"), 1.5)
			draw_line(Vector2(8 * f, -48), Vector2(2 * f, -50), Color("2a2a30"), 1.0)  # the crest plume
		"frog":
			_ell(Vector2(0, -2.5), 3.5, 2.5, Color("5a7a3a"))
			draw_circle(Vector2(2 * f, -4.5), 1.1, Color("d8c858"))
		"gull":
			_ell(Vector2(0, -6), 6.0, 3.6, Color("f4f2ec"))
			draw_colored_polygon(PackedVector2Array([Vector2(-6 * f, -7), Vector2(3 * f, -8), Vector2(-2 * f, -4)]), Color("8a909a"))
			draw_circle(Vector2(5 * f, -9), 2.6, Color("f4f2ec"))
			draw_line(Vector2(7 * f, -9), Vector2(10 * f, -8.5), Color("e0b030"), 1.4)
			draw_line(Vector2(0, -3), Vector2(0, 0), Color("d8a868"), 1.0)
		"wolf":
			_ell(Vector2(0, -14), 11.0, 5.5, Color("7a7470"))
			for lx in [-7.0, -4.0, 5.0, 8.0]:
				draw_line(Vector2(lx * f, -10), Vector2(lx * f, 0), Color("5a5450"), 2.0)
			_ell(Vector2(11 * f, -18), 4.5, 3.5, Color("7a7470"))
			draw_line(Vector2(14 * f, -18), Vector2(18 * f, -16), Color("5a5450"), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(9 * f, -21), Vector2(10 * f, -27), Vector2(12 * f, -21)]), Color("5a5450"))
			draw_line(Vector2(-11 * f, -15), Vector2(-17 * f, -9), Color("6a6460"), 3.0)
			draw_circle(Vector2(12.5 * f, -19), 0.8, Color("e8c040"))
		"raven":
			_ell(Vector2(0, -6), 6.0, 3.8, Color("1e1e24"))
			draw_circle(Vector2(5 * f, -9.5), 2.8, Color("1e1e24"))
			draw_line(Vector2(7 * f, -9.5), Vector2(11 * f, -9), Color("2a2a30"), 2.0)
			draw_line(Vector2(-5 * f, -6), Vector2(-10 * f, -4), Color("1e1e24"), 2.5)
			draw_line(Vector2(0, -3), Vector2(0, 0), Color("2a2a30"), 1.0)


func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(c + Vector2(cos(TAU * i / 14.0) * rx, sin(TAU * i / 14.0) * ry))
	draw_colored_polygon(pts, col)
