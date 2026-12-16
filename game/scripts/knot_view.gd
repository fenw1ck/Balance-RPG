class_name KnotView
extends Control
## The knot close-up (owner, 16 Dec 2026): a post and the rope, drawn step by step as the knot is
## tied. The strand on top is whole; the strand beneath is broken where it passes under, and the part
## behind the post is dim, as knot diagrams do. The standing part, the running end and the bight are
## labelled when they matter. The moves and their keys are listed underneath.

var knot: Knot
var show_hint := true
var flash := 0.0               # a wrong move: the rope slips (red flash)
var strip := false             # tied by hand in 3D: only the title, the step and the keys

const ROPE := Color("e9d7a6")
const BACK := Color(0.62, 0.55, 0.42)
const POST := Color("7a5236")
const INK := Color("f4efe4")
const GOLD := Color("f3d27a")


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	queue_redraw()


func wrong() -> void:
	flash = 0.5


func _seg(a: Vector2, b: Vector2, col: Color, w := 9.0) -> void:
	draw_line(a, b, col.darkened(0.45), w + 4.0, true)
	draw_line(a, b, col, w, true)


func _under(a: Vector2, b: Vector2, at: float, col: Color) -> void:
	# a strand broken where another passes over it (at: 0..1 along a->b)
	var g := 0.09
	_seg(a, a.lerp(b, maxf(0.0, at - g)), col)
	_seg(a.lerp(b, minf(1.0, at + g)), b, col)


func _label(t: String, at: Vector2, col := INK, sz := 15) -> void:
	draw_string(get_theme_default_font(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw() -> void:
	if knot == null:
		return
	if strip:
		_card()
		return
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.07, 0.16, 0.8 if strip else 1.0))
	draw_rect(Rect2(Vector2.ZERO, sz), GOLD, false, 2.0)
	var c := Vector2(sz.x * 0.5, 190.0)
	var s := 1.15
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	var n := knot.step
	var col := ROPE if flash <= 0.0 else Color("e2534b")
	_label(knot.title(), Vector2(16, 28), GOLD, 18)
	if strip:
		_label("Take the rope: grab the running end, go round the rod for a turn, into the wedge for over or under, pull the middle for a bight, hold the standing part.", Vector2(16, 48), INK, 12)
		_footer(sz, n)
		return
	_label("It " + String(Knot.RECIPES[knot.recipe]["use"]) + ".", Vector2(16, 50), INK, 13)
	if knot.recipe != "slipped_clove_hitch":
		_generic(p, s, n, col)
		_footer(sz, n)
		return
	# parts behind the post first (dim), then the post, then the front
	if n >= 3:
		_seg(p.call(16, -40), p.call(-16, -28), BACK, 8.0)          # the first turn, round the back
	if n >= 5:
		_seg(p.call(16, -74), p.call(-16, 4), BACK, 8.0)            # the second turn, round the back
	draw_rect(Rect2(p.call(-16, -120), Vector2(32, 230) * s), POST)
	draw_rect(Rect2(p.call(-16, -120), Vector2(9, 230) * s), POST.lightened(0.18))
	# the standing part, from the sled on the left
	_seg(p.call(-150, -80), p.call(-16, -80), GOLD if n == 0 else col)
	if n <= 2:
		_seg(p.call(-16, -80), p.call(-2, -80), GOLD if n == 1 else col)   # the running end, free
	if n >= 1 and n <= 2:
		_label("running end", p.call(-20, -96), GOLD)
	if n == 0:
		_label("standing part (to the sled)", p.call(-150, -96), GOLD)
	if n >= 3:   # turn one: across the front, down to the right
		if n >= 4:
			_under(p.call(-16, -80), p.call(16, -40), 0.5, col)          # the X: crossed over by the next pass
		else:
			_seg(p.call(-16, -80), p.call(16, -40), col)
	if n >= 4:   # over: across the front, up, over the first turn
		_seg(p.call(-16, -28), p.call(16, -74), col)
	if n >= 5:   # turn two, below: across the front
		_seg(p.call(-16, 4), p.call(16, 24), col)
	if n >= 6:   # the bight: the running end folded back on itself
		var b0: Vector2 = p.call(16, 24)
		var pts := PackedVector2Array()
		for k in 13:
			var a := -PI / 2.0 + PI * k / 12.0
			pts.append(p.call(46 + cos(a) * 12.0, 30 + sin(a) * 12.0))
		_seg(b0, pts[0], col)
		for k in 12:
			_seg(pts[k], pts[k + 1], col)
		_label("bight", p.call(64, 34), GOLD)
		if n == 6:
			_seg(pts[12], pts[12] + Vector2(-18, -10) * s, col)
	if n >= 7:   # tucked under the X: the bight's tip under the crossing
		_under(p.call(46, 42), p.call(-4, -58), 0.62, col)
		_label("pull the bight to undo", p.call(30, 70), GOLD, 14)
	_footer(sz, n)


func _generic(p: Callable, s: float, n: int, col: Color) -> void:
	# any knot: its rods (a trunk, or an upright and a crossbar), and the rope built move by move: each
	# turn a wrap across the front (its back half dim), each over or under a crossing of the standing
	# part (the strand beneath broken), a bight a fold
	var rods: int = int(Knot.RECIPES[knot.recipe].get("rods", 1))
	var steps_done: Array = knot.steps().slice(0, n)
	var turns := 0
	for st in steps_done:
		if String(st[0]).begins_with("turn"):
			var y0 := -70.0 + turns * 22.0
			_seg(p.call(16, y0 + 14), p.call(-16, y0 + 24), BACK, 8.0)
			turns += 1
	if rods == 2:
		draw_rect(Rect2(p.call(-130, -40), Vector2(260, 30) * s), POST.darkened(0.15))
	var w := 44.0 if knot.recipe.begins_with("round_turn") else 32.0
	draw_rect(Rect2(p.call(-w / 2.0, -120), Vector2(w, 230) * s), POST)
	draw_rect(Rect2(p.call(-w / 2.0, -120), Vector2(w * 0.28, 230) * s), POST.lightened(0.18))
	_seg(p.call(-150, -80), p.call(-w / 2.0, -80), GOLD if n == 0 else col)
	if n == 0:
		_label("standing part", p.call(-150, -96), GOLD)
	var end: Vector2 = p.call(-w / 2.0, -80)
	turns = 0
	var hitches := 0
	for k in steps_done.size():
		var mv: String = steps_done[k][0]
		if mv.begins_with("turn"):
			var y0 := -70.0 + turns * 22.0
			var dir := 1.0 if mv == "turn_cw" else -1.0
			var a: Vector2 = p.call(-w / 2.0 * dir, y0)
			var b: Vector2 = p.call(w / 2.0 * dir, y0 + 14)
			_seg(a, b, col)
			end = b
			turns += 1
		elif mv == "over" or mv == "under":
			var x0 := 40.0 + hitches * 26.0
			var cr: Vector2 = p.call(-90 + hitches * 30, -80)
			var from_e := end
			var tip: Vector2 = cr + Vector2(0, 26) * s
			if mv == "over":
				_seg(from_e, cr, col)
				_seg(cr + Vector2(-10, -4) * s, cr + Vector2(10, 4) * s, col.lightened(0.15))
			else:
				_under(cr + Vector2(-14, 0) * s, cr + Vector2(14, 0) * s, 0.5, GOLD.darkened(0.3))
				_seg(cr, tip, col)
				hitches += 1
			end = tip if mv == "under" else cr
			x0 = x0
		elif mv == "bight":
			var c0 := end
			var pts := PackedVector2Array()
			for q in 13:
				var a2 := -PI / 2.0 + PI * q / 12.0
				pts.append(c0 + Vector2(30 + cos(a2) * 12.0, sin(a2) * 12.0) * s)
			for q in 12:
				_seg(pts[q], pts[q + 1], col)
			_label("bight", pts[6] + Vector2(10, 4), GOLD)
	if n >= 1 and not knot.done:
		draw_circle(end, 7.0, GOLD)
		_label("running end", end + Vector2(10, -8), GOLD)


func _footer(sz: Vector2, n: int) -> void:
	# steps and keys
	var y := 66.0 if strip else 352.0
	if show_hint and not knot.done:
		_label("Step %d of %d: %s" % [n + 1, knot.steps().size(), knot.hint()], Vector2(16, y), INK, 15)
	elif not knot.done:
		_label("Step %d of %d: you know this one (tied %d times)." % [n + 1, knot.steps().size(), Knot.times_tied(knot.recipe)], Vector2(16, y), INK, 15)
	elif knot.done:
		_label("Tied.", Vector2(16, y), Color("bff5c4"), 17)
	if knot.last_wrong != "":
		_label("Not that (%s): the rope slips back." % Knot.MOVES[knot.last_wrong][1], Vector2(16, y + 22), Color("ff9b8a"), 14)
	var x := 16.0
	var row := y + (24.0 if strip else 56.0)
	for m in ["standing", "running", "turn_cw", "turn_ccw", "over", "under", "bight"]:
		var t := "[%s] %s" % [Knot.MOVES[m][0], m.replace("_ccw", " ccw").replace("_cw", " cw")]
		var w := get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		if x + w > sz.x - 16.0:
			x = 16.0
			row += 22.0
		_label(t, Vector2(x, row), GOLD if (show_hint and m == knot.next_move()) else INK, 14)
		x += w + 18.0
	if not strip:
		_label("Esc: put the rope down", Vector2(16, sz.y - 14.0), Color(1, 1, 1, 0.5), 12)


## Tied by hand (owner, 16 Dec 2026): one step at a time, in a card beside the rod, not across the
## middle: the step, what to do, and its key, large. A knot known shows only its keys.
func _card() -> void:
	var sz := size
	var f := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.07, 0.16, 0.82))
	draw_rect(Rect2(Vector2.ZERO, sz), GOLD if flash <= 0.0 else Color("e2534b"), false, 2.0)
	draw_string(f, Vector2(14, 24), knot.title(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 15, GOLD)
	if knot.done:
		draw_string(f, Vector2(14, 60), "Tied.", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("bff5c4"))
		if Knot.times_tied(knot.recipe) == 1:     # owner: after the movements, the combo is taught
			draw_string(f, Vector2(14, 92), "Next time, as one combo:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
			draw_string(f, Vector2(14, 122), knot.combo(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 20, GOLD)
		draw_string(f, Vector2(14, sz.y - 10), "Shift: tie it again", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		return
	var m := knot.next_move()
	var holding := m in ["standing", "running"]
	draw_string(f, Vector2(14, 46), "Step %d of %d" % [knot.step + 1, knot.steps().size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	if knot.learning() == "combo":                # the second tie: the keys as one, the next one lit
		draw_string(f, Vector2(14, 72), "The combo (take the end, then):", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
		var keys := knot.combo_keys("A/D")
		var done_keys := knot.step - 2 if knot.step >= 2 else -1
		var x := 14.0
		for i in keys.size():
			var col := Color(1, 1, 1, 0.35) if i < done_keys else (GOLD if i == maxi(done_keys, 0) and knot.step >= 2 else INK)
			draw_string(f, Vector2(x, 112), keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
			x += f.get_string_size(keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 16.0
		if knot.last_wrong != "":
			draw_string(f, Vector2(14, sz.y - 6), "Not that: the rope slipped back.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ff9b8a"))
		return
	if show_hint:
		draw_multiline_string(f, Vector2(14, 74), knot.hint(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 18, 3, INK)
	else:
		draw_string(f, Vector2(14, 74), "You know this one: " + knot.combo(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 28, 17, INK)
	# the key, large, and what it does
	var key: String = "click the end" if holding else String(Knot.MOVES[m][0])
	var verb: String = "take the running end in your right hand" if holding else String(Knot.MOVES[m][1])
	if show_hint:
		var kw := f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 22.0
		var ky := sz.y - 46.0
		draw_rect(Rect2(Vector2(14, ky), Vector2(kw, 34)), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(Vector2(14, ky), Vector2(kw, 34)), GOLD, false, 2.0)
		draw_string(f, Vector2(25, ky + 25), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
		draw_multiline_string(f, Vector2(kw + 26, ky + 14), verb, HORIZONTAL_ALIGNMENT_LEFT, sz.x - kw - 40, 14, 2, INK)
	if knot.last_wrong != "":
		draw_string(f, Vector2(14, sz.y - 6), "Not that: the rope slipped back.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ff9b8a"))
