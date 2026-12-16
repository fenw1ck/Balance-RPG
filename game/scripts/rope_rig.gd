class_name RopeRig
extends Node3D
## A rope you can take hold of (owner, 16 Dec 2026): best with a finger or a stick, fine with a mouse.
## The rope is a chain of points that keep their spacing (Verlet), hangs under gravity (or lies flat as a
## diagram, a Settings choice), and wraps round the dog's leg (a capsule) instead of passing through it.
##
## What the hand does becomes the moves of knot tying (scripts/knot.gd), so tangles and knots keep their
## move lists and the keys stay a shortcut:
## - take the rope near the gangline end: the standing part; near the free end: the running end; take it
##   in the middle and pull: a bight;
## - carry the running end round the leg: a turn, clockwise or counterclockwise as you went round;
## - at the crossing, two wedges open to the left (owner): drag up-left into "over" or down-left into
##   "under", and the rope goes over or under there.

signal moved(m: String)

const N := 34
const ITER := 12

var pts := PackedVector3Array()
var prev := PackedVector3Array()
var seg := 0.04
var bend := PackedFloat32Array()     # rest distance from each point to the one two along: the rope's stiffness
var anchor := Vector3.ZERO          # the standing part's end (pinned)
var limb_a := Vector3.ZERO           # the leg (or post) the rope is caught on: a capsule a-b, radius r
var limb_b := Vector3.UP
var limb_r := 0.05
var cross_at := Vector3.ZERO         # where the wedges open (the loop's crossing)
var wedges := false                  # the next move is over or under: show the wedges there
var cross_i := -1                    # the rope point at the crossing: the wedges follow it as the rope hangs
var gravity := true
var colour := Color("ffd23a")
var cam: Camera3D

var grab := -1                       # the point the hand holds, or -1
var hand := Vector3.ZERO
var hand_screen := Vector2.ZERO
var grabbed_at := Vector2.ZERO
var wind := 0.0                      # how far the hand has gone round the leg, radians (screen)
var last_ang := 0.0
var wedge_armed := true
var standing_time := 0.0
var bight_sent := false

var mesh := ImmediateMesh.new()
var view := MeshInstance3D.new()
var overlay := Control.new()


func _ready() -> void:
	view.mesh = mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.75
	m.no_depth_test = true          # the rope shows through the dog: the knot can always be read
	m.render_priority = 6
	view.material_override = m
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	layer.add_child(overlay)


## Lay the rope: from the standing end, along the given path (a wrap round the leg), to a free end.
func lay(path: Array, standing: Vector3) -> void:
	anchor = standing
	var full: Array = [standing] + path
	var length := 0.0
	for k in full.size() - 1:
		length += (full[k + 1] as Vector3).distance_to(full[k])
	seg = maxf(0.01, length / (N - 1))
	pts.resize(N)
	prev.resize(N)
	var k := 0
	var acc := 0.0
	for i in N:
		var want := i * seg
		while k < full.size() - 2 and acc + (full[k + 1] as Vector3).distance_to(full[k]) < want:
			acc += (full[k + 1] as Vector3).distance_to(full[k])
			k += 1
		var a: Vector3 = full[k]
		var b: Vector3 = full[k + 1]
		var d := maxf(0.0001, a.distance_to(b))
		pts[i] = a.lerp(b, clampf((want - acc) / d, 0.0, 1.0))
		prev[i] = pts[i]
	cross_i = -1
	if wedges:
		var bd := 99.0
		for i in range(N / 3, N):
			if pts[i].distance_to(cross_at) < bd:
				bd = pts[i].distance_to(cross_at)
				cross_i = i
	bend.resize(N)
	for i in N - 2:
		bend[i] = pts[i].distance_to(pts[i + 2])
	grab = -1
	wind = 0.0
	wedge_armed = true
	bight_sent = false


func _closest_on_limb(p: Vector3) -> Vector3:
	var ab := limb_b - limb_a
	var t := clampf((p - limb_a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return limb_a + ab * t


func step(dt: float) -> void:
	if pts.size() != N:
		return
	var g := Vector3(0, -2.2, 0) if gravity else Vector3.ZERO
	for i in N:
		if i == 0 or i == grab:
			continue
		var v := (pts[i] - prev[i]) * 0.97
		prev[i] = pts[i]
		pts[i] += v + g * dt * dt
	for it in ITER:
		pts[0] = anchor
		if grab >= 0:
			pts[grab] = hand
		for i in N - 1:
			var d := pts[i + 1] - pts[i]
			var l := d.length()
			if l < 1e-6:
				continue
			var corr := d * (1.0 - seg / l) * 0.5
			var w0 := 0.0 if i == 0 or i == grab else 1.0
			var w1 := 0.0 if i + 1 == grab else 1.0
			var tot := w0 + w1
			if tot <= 0.0:
				continue
			pts[i] += corr * (2.0 * w0 / tot)
			pts[i + 1] -= corr * (2.0 * w1 / tot)
		for i in N - 2:                     # stiffness: a rope keeps some of its curve (a loop stays a loop)
			var d2 := pts[i + 2] - pts[i]
			var l2 := d2.length()
			if l2 < 1e-6 or bend.size() != N:
				continue
			var c2 := d2 * (1.0 - bend[i] / l2) * 0.12
			if i != 0 and i != grab:
				pts[i] += c2
			if i + 2 != grab:
				pts[i + 2] -= c2
		for i in range(1, N):               # round the leg, not through it; and above the snow
			var c := _closest_on_limb(pts[i])
			var off := pts[i] - c
			var r := limb_r + 0.016
			if off.length() < r:
				pts[i] = c + (off.normalized() if off.length() > 1e-5 else Vector3.UP) * r
			if pts[i].y < 0.01:
				pts[i].y = 0.01
	for i in range(1, N):                   # friction: where the rope bears on the rod it grips (wraps hold)
		if i == grab:
			continue
		if pts[i].distance_to(_closest_on_limb(pts[i])) < limb_r + 0.03:
			prev[i] = pts[i].lerp(prev[i], 0.08)


func _process(delta: float) -> void:
	if not visible:
		return
	step(minf(delta, 1.0 / 30.0))
	if wedges and cross_i >= 0 and grab < 0:
		cross_at = pts[cross_i]
	_draw_rope()
	overlay.queue_redraw()


# ---- the hand ----

func _screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) if cam else Vector2.ZERO


## The hand at a screen point: put on the plane through the leg, facing the camera; depth lifts it toward
## the camera (over) or away (under).
func _hand_at(sp: Vector2, depth: float) -> Vector3:
	if cam == null:
		return hand
	var o := cam.project_ray_origin(sp)
	var dir := cam.project_ray_normal(sp)
	var n := cam.global_basis.z
	var plane := Plane(n, cross_at if wedges else limb_a.lerp(limb_b, 0.5))
	var hit = plane.intersects_ray(o, dir)
	var p: Vector3 = hit if hit != null else hand
	return p + n * depth


func press(sp: Vector2) -> void:
	var best := -1
	var bd := 70.0                       # a generous reach: the end is easy to take
	for i in range(1, N):
		var d := _screen(pts[i]).distance_to(sp)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return
	grab = best
	grabbed_at = sp
	hand_screen = sp
	hand = pts[best]
	standing_time = 0.0
	bight_sent = false
	var c := _screen(limb_a.lerp(limb_b, 0.5))
	last_ang = (sp - c).angle()
	wind = 0.0
	if best >= N - 5:
		moved.emit("running")


func drag(sp: Vector2, dt := 0.016) -> void:
	if grab < 0:
		return
	hand_screen = sp
	var depth := 0.0
	if wedges:
		var v := sp - _screen(cross_at)
		if v.length() > 34.0 and v.x < -12.0:          # owner: up-left over, down-left under
			depth = 0.07 if v.y < 0.0 else -0.07
			if wedge_armed:
				wedge_armed = false
				moved.emit("over" if v.y < 0.0 else "under")
		elif v.length() < 20.0:
			wedge_armed = true
	hand = _hand_at(sp, depth)
	if grab >= N - 5:                                    # the running end: going round the leg is a turn
		var c := _screen(limb_a.lerp(limb_b, 0.5))
		var a := (sp - c).angle()
		wind += angle_difference(last_ang, a)
		last_ang = a
		if absf(wind) >= deg_to_rad(320.0):
			moved.emit("turn_cw" if wind > 0.0 else "turn_ccw")    # screen y points down: positive is clockwise
			wind = 0.0
	elif grab <= N / 4:                                  # holding the standing part still
		standing_time += dt
		if standing_time > 0.35 and standing_time - dt <= 0.35:
			moved.emit("standing")
	elif not bight_sent and sp.distance_to(grabbed_at) > 60.0:   # a middle pulled out: a bight
		bight_sent = true
		moved.emit("bight")


func release() -> void:
	grab = -1


func _unhandled_input(e: InputEvent) -> void:
	if not visible or cam == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press(e.position)
		else:
			release()
	elif e is InputEventMouseMotion and grab >= 0:
		drag(e.position)
	elif e is InputEventScreenTouch:
		if e.pressed:
			press(e.position)
		else:
			release()
	elif e is InputEventScreenDrag:
		drag(e.position)


## A controller: the left stick moves the hand, the right trigger (or A) takes hold.
func stick(v: Vector2, hold: bool, dt: float) -> void:
	if cam == null:
		return
	if hand_screen == Vector2.ZERO:
		hand_screen = _screen(pts[N - 1]) if pts.size() == N else Vector2(640, 360)
	hand_screen += v * 520.0 * dt
	if hold and grab < 0:
		press(hand_screen)
	elif not hold and grab >= 0:
		release()
	if grab >= 0:
		drag(hand_screen, dt)


# ---- drawing ----

func _draw_rope() -> void:
	mesh.clear_surfaces()
	if pts.size() != N:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.022
	for i in N - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP)
		if u.length() < 0.1:
			u = d.cross(Vector3.RIGHT)
		u = u.normalized() * r
		var w := d.cross(u).normalized() * r
		var col := colour.lerp(Color("b8a77c"), 0.5) if i < N / 4 else colour   # the standing part paler
		var ring := [u, w, -u, -w]
		for k in 4:
			var p0: Vector3 = ring[k]
			var p1: Vector3 = ring[(k + 1) % 4]
			for v in [a + p0, b + p0, b + p1, a + p0, b + p1, a + p1]:
				mesh.surface_set_color(col)
				mesh.surface_set_normal(((v as Vector3) - (a + b) * 0.5).normalized())
				mesh.surface_add_vertex(v)
	mesh.surface_end()


func _draw_overlay() -> void:
	if cam == null or pts.size() != N:
		return
	var f := overlay.get_theme_default_font()
	var end := _screen(pts[N - 1])
	overlay.draw_circle(end, 9.0, Color(1, 0.85, 0.3, 0.8))               # the running end: take it here
	overlay.draw_string(f, end + Vector2(12, -8), "running end", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffe27a"))
	if grab >= 0:
		overlay.draw_circle(hand_screen, 14.0, Color(1, 1, 1, 0.35))         # the hand
	if wedges:
		var c := _screen(cross_at)
		for over in [true, false]:
			var poly := PackedVector2Array([c])
			for k in 9:
				var a := PI + (-1.0 if over else 1.0) * deg_to_rad(8.0 + 52.0 * k / 8.0)
				poly.append(c + Vector2.from_angle(a) * 110.0)
			var on: bool = grab >= 0 and (hand_screen - c).length() > 34.0 and hand_screen.x - c.x < -12.0 and ((hand_screen.y < c.y) == over)
			overlay.draw_colored_polygon(poly, Color(0.5, 0.83, 0.42, 0.45 if on else 0.18) if over else Color(0.45, 0.6, 0.95, 0.45 if on else 0.18))
			overlay.draw_string(f, c + Vector2(-112, -46 if over else 58), "over" if over else "under", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
