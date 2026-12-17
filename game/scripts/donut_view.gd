class_name DonutView
extends Control
## The untangling puzzle on screen (owner, 16 Dec 2026): a first-person look down at the dog in your
## hands (the dog drawn see-through behind), the caught parts as circles and the wraps as rings, the
## puzzle the plainest thing in view. Your left mitten holds the dog; your right takes a running end
## (the bright knob) and drags it round. Arrows show the way off until two tangles are solved.
## Mouse or finger: press on a knob and drag. Controller: the right stick swings the hand round, the
## right trigger holds.

signal event(res: String)

const ROPE := Color("ffd23a")
const ROPE_DIM := Color(1.0, 0.82, 0.23, 0.45)
const PART := {"neck": Color(0.93, 0.86, 0.78, 0.55), "leg": Color(0.86, 0.78, 0.7, 0.5), "line": Color(0.55, 0.62, 0.75, 0.6)}

var donut: Donut = null
var pointer := Vector2.ZERO     # panel coordinates (centre 0, 0)
var pressing := false
var pad_hold := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func centre() -> Vector2:
	return size / 2.0 + Vector2(0, 10)


func _gui_input(e: InputEvent) -> void:
	if donut == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		pointer = e.position - centre()
		_press(e.pressed)
		accept_event()
	elif e is InputEventScreenTouch:
		pointer = e.position - centre()
		_press(e.pressed)
		accept_event()
	elif e is InputEventMouseMotion or e is InputEventScreenDrag:
		pointer = e.position - centre()
		if pressing:
			_emit(donut.drag(pointer))
		accept_event()


func _emit(res: String) -> void:
	if res != "":
		event.emit(res)


func _press(on: bool) -> void:
	pressing = on
	if on:
		donut.grab(pointer)
	else:
		donut.release()


## The controller: the stick swings the hand round the ring in hand (or round the whole puzzle to pick
## a running end); the trigger takes hold and lets go.
func pad(stick: Vector2, hold: bool, dt: float) -> void:
	if donut == null:
		return
	if stick.length() > 0.3:
		if donut.grabbed >= 0:
			pointer = donut.centre(donut.grabbed) + stick.normalized() * donut.radius(donut.grabbed)
			_emit(donut.drag(pointer))
		else:
			pointer += stick * 420.0 * dt
			pointer = pointer.clamp(-size / 2.0, size / 2.0)
	if hold and not pad_hold:
		var best := -1
		var bd := 1e9
		for k in donut.free_rings():         # the trigger takes the running end nearest the hand
			var d := donut.knob(k).distance_to(pointer)
			if d < bd:
				bd = d
				best = k
		if best >= 0:
			pointer = donut.knob(best)
			donut.grab(pointer)
	elif not hold and pad_hold:
		donut.release()
	pad_hold = hold


func _process(_dt: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if donut == null:
		return
	var c := centre()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.28))      # the scene stays in view
	var free := donut.free_rings()
	# the parts, largest first so a small one sits on top
	for k in donut.circles.size():
		var p: Dictionary = donut.circles[k]
		var at: Vector2 = c + (p["pos"] as Vector2) + donut.jerk
		var r: float = p["r"]
		draw_circle(at, r, PART[p["kind"]])
		draw_arc(at, r, 0, TAU, 48, Color(1, 1, 1, 0.75), 2.0)
		if donut.tight == k:
			draw_arc(at, r + 4, 0, TAU, 48, Color("e2534b"), 4.0)
		var lab: String = p["name"]
		var lp := at + Vector2(-90, r + 26 + Donut.GAP * donut.on_circle(k).size())
		draw_string_outline(ThemeDB.fallback_font, lp, lab, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, 5, Color(0.05, 0.04, 0.1, 0.85))
		draw_string(ThemeDB.fallback_font, lp, lab, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color(1, 1, 1, 0.95))
	# the rings, innermost first; the ones you can't reach yet dimmer
	for k in donut.rings.size():
		_ring(k, c, free.has(k))
	# the running ends and the way off
	for k in free:
		var kp := c + donut.knob(k)
		draw_circle(kp, 11.0 if k == donut.grabbed else 9.0, Color("fff1a8"))
		draw_arc(kp, 13.0, 0, TAU, 20, Color(0.2, 0.15, 0.05, 0.9), 2.0)
		if Donut.hints() and donut.grabbed < 0 or (Donut.hints() and k == donut.grabbed):
			_arrow(k, c)
	_mittens(c)
	var tip := "Drag a running end round its circle    [1] steady the dog    hold Space: to a tree"
	draw_string_outline(ThemeDB.fallback_font, Vector2(0, 92), tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 6, Color(0.1, 0.08, 0.2, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(0, 92), tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("ffe27a"))


func _ring(k: int, c: Vector2, reach: bool) -> void:
	var g: Dictionary = donut.rings[k]
	var on: Array = g["on"]
	var col := ROPE if reach else ROPE_DIM
	if g["wrong"]:
		col = Color("e8664f") if reach else Color(0.91, 0.4, 0.31, 0.5)
	var w := 7.0 if k == donut.grabbed else 5.0
	match g["kind"]:
		"single":
			draw_arc(c + donut.centre(k), donut.radius(k), 0, TAU, 56, col, w)
		"shared":     # round both parts: a stadium; looser (dashed) once it has slack
			var a: Vector2 = c + (donut.circles[on[0]]["pos"] as Vector2) + donut.jerk
			var b: Vector2 = c + (donut.circles[on[1]]["pos"] as Vector2) + donut.jerk
			var r := donut.radius(k) - a.distance_to(b) / 2.0
			var n := (b - a).normalized().orthogonal()
			var pts := PackedVector2Array()
			var ang := n.angle()
			for i in 25:
				pts.append(b + Vector2.from_angle(ang - PI * i / 24.0) * r)
			for i in 25:
				pts.append(a + Vector2.from_angle(ang + PI - PI * i / 24.0) * r)
			pts.append(pts[0])
			if g["slack"]:
				for i in range(0, pts.size() - 1, 2):
					draw_line(pts[i], pts[i + 1], col, w)
			else:
				draw_polyline(pts, col, w)
		"fig8":       # round one part and the other, crossing between
			for s in [0, 1]:
				var pc: Vector2 = c + (donut.circles[on[s]]["pos"] as Vector2) + donut.jerk
				var rr: float = float(donut.circles[on[s]]["r"]) + Donut.GAP * (1 + donut.layer(k, on[s]))
				var done_side: bool = s == 0 and int(g["stage"]) == 1
				draw_arc(pc, rr, 0, TAU, 56, Color(col, 0.3) if done_side else col, w)
			var a2: Vector2 = c + (donut.circles[on[0]]["pos"] as Vector2) + donut.jerk
			var b2: Vector2 = c + (donut.circles[on[1]]["pos"] as Vector2) + donut.jerk
			var mid := (a2 + b2) / 2.0
			var up := (b2 - a2).normalized().orthogonal() * 26.0
			draw_line(mid - up - (b2 - a2) * 0.12, mid + up + (b2 - a2) * 0.12, col, w)
			draw_line(mid + up - (b2 - a2) * 0.12, mid - up + (b2 - a2) * 0.12, col, w)


func _arrow(k: int, c: Vector2) -> void:
	# a curved arrow beside the running end, the way it comes off
	var dir := float(donut.unwind_dir(k))
	var cc := c + donut.centre(k)
	var r := donut.radius(k) + 18.0
	var a0: float = float(donut.rings[k]["a0"]) + (donut.swept if k == donut.grabbed else 0.0)
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(cc + Vector2.from_angle(a0 + dir * 0.9 * i / 8.0) * r)
	draw_polyline(pts, Color(0.6, 1.0, 0.6, 0.9), 3.0)
	var tip := pts[pts.size() - 1]
	var along := (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	draw_colored_polygon(PackedVector2Array([tip + along * 10.0, tip + along.orthogonal() * 7.0, tip - along.orthogonal() * 7.0]), Color(0.6, 1.0, 0.6, 0.9))


func _mitten(at: Vector2, s: float, flip: bool, grip: bool) -> void:
	var col := Color("5a3418")
	var cuff := Color("d9cbb2")
	var fx := -1.0 if flip else 1.0
	var hand := PackedVector2Array()
	for i in 20:     # the mitten: a rounded paw shape
		var a := TAU * i / 20.0
		hand.append(at + Vector2(cos(a) * 30.0 * s, sin(a) * (24.0 if grip else 34.0) * s))
	draw_colored_polygon(hand, col)
	var th := PackedVector2Array()
	for i in 12:     # the thumb
		var a := TAU * i / 12.0
		th.append(at + Vector2(fx * 26.0 * s, 8.0 * s) + Vector2(cos(a) * 11.0 * s, sin(a) * 16.0 * s))
	draw_colored_polygon(th, col)
	draw_rect(Rect2(at + Vector2(-30.0 * s, 26.0 * s), Vector2(60.0 * s, 26.0 * s)), cuff)   # the cuff
	draw_arc(at + Vector2(fx * 4.0 * s, -4.0 * s), 18.0 * s, PI * 1.1, PI * 1.9, 10, Color(0.85, 0.7, 0.5, 0.7), 2.0)   # stitching


func _mittens(c: Vector2) -> void:
	_mitten(Vector2(110, size.y - 170), 1.5, true, true)             # the left hand holds the dog
	var hp := c + (donut.knob(donut.grabbed) if donut.grabbed >= 0 else pointer)
	_mitten(hp + Vector2(30, 34), 0.75, false, donut.grabbed >= 0)    # the right takes the running end
