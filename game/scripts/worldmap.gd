extends CanvasLayer
## The world map screen (from the Art-Assets wireframe, section 12): a travel map over the true
## geography, with the roads and their walking times, ships and Bird's pilots, the towns, where the
## Grime has reached by today, fog over what has not been seen, and "you are here".
## Opened with M or the Map button; drag to pan, wheel, pinch or + and - to zoom.

const X0 := 20.0
const Y0 := 30.0
const PX := 1200.0 / 640.0  # map image pixels per map unit

var canvas := Control.new()
var tex := load("res://assets/worldmap/world-physical.jpg") as Texture2D
var grime_src: Image
var grime_tex: ImageTexture
var routes: Dictionary
var towns: Dictionary
var zoom := 1.0
var center := Vector2(600, 375)
var drag_from = null
var today := 0
var here := 0.0  # how far along the road to the Capital the player is (0 to 1)
var surveyed := false  # Navigation › Survey: the road you have walked is drawn in
var seen := ["Good Road"]  # towns the player has been to (the fog clears around them)
## Fast travel (owner, 16 Dec 2026): every town has a ring in it. Click a built town on the map and, when
## you say yes, you arrive at its ring. Built so far: Good Road (the main world) and Crystal (Ken's yard).
const BUILT := ["Good Road", "Crystal", "Cotyledon", "Acorn", "Ruby", "Research Station", "Basket", "Bird",
	"Tidal", "Coldspot", "Pirate's Cove"]   # each with its ring (Cotyledon, Acorn, Ruby: 17 Dec 2026)
signal travel(city: String)
var press_at = null
var ask := PanelContainer.new()
var ask_label := Label.new()
var ask_city := ""


func _ready() -> void:
	layer = 10
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.12, 0.2, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_map)
	canvas.gui_input.connect(_input_map)
	add_child(canvas)
	var close := Button.new()
	close.text = "Close (M)"
	close.position = Vector2(16, 16)
	close.pressed.connect(func(): visible = false)
	add_child(close)
	for s in ["+", "−"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(48, 48)
		b.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		b.position = Vector2(-70, -56 if s == "+" else 4)
		b.pressed.connect(func(): _zoom(1.6 if s == "+" else 1 / 1.6, canvas.size / 2))
		add_child(b)
	routes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/worldmap/routes.json"))
	towns = JSON.parse_string(FileAccess.get_file_as_string("res://assets/worldmap/towns.json"))
	grime_src = (load("res://assets/worldmap/grime.png") as Texture2D).get_image()
	ask.set_anchors_preset(Control.PRESET_CENTER)
	ask.position = Vector2(-170, -60)
	ask.visible = false
	var col := VBoxContainer.new()
	ask.add_child(col)
	ask_label.add_theme_font_size_override("font_size", 18)
	col.add_child(ask_label)
	var row := HBoxContainer.new()
	col.add_child(row)
	for yes in [true, false]:
		var b := Button.new()
		b.text = "Yes, travel" if yes else "No"
		b.name = "Yes" if yes else "No"
		b.custom_minimum_size = Vector2(120, 44)
		b.pressed.connect(func():
			ask.visible = false
			if yes:
				visible = false
				travel.emit(ask_city))
		row.add_child(b)
	add_child(ask)


func open(day: int, along := 0.0) -> void:
	today = day
	here = along
	# the Grime by today: grime.png holds the arrival day / 4 for every land cell (255: never)
	var img := Image.create(grime_src.get_width(), grime_src.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var v := int(round(grime_src.get_pixel(x, y).r * 255.0))
			if v < 255 and v * 4 <= today:
				img.set_pixel(x, y, Color(0.38, 0.16, 0.44, 0.6))
	grime_tex = ImageTexture.create_from_image(img)
	canvas.queue_redraw()


func to_px(x: float, y: float) -> Vector2:
	return Vector2((x - X0) * PX, (y - Y0) * PX)


func _view() -> Transform2D:
	var fit: float = min(canvas.size.x / 1200.0, canvas.size.y / 750.0) * zoom
	return Transform2D(0.0, Vector2(fit, fit), 0.0, canvas.size / 2 - center * fit)


func _draw_map() -> void:
	var tr := _view()
	var s: float = tr.get_scale().x
	canvas.draw_set_transform_matrix(tr)
	canvas.draw_texture_rect(tex, Rect2(0, 0, 1200, 750), false)
	if grime_tex:
		canvas.draw_texture_rect(grime_tex, Rect2(0, 0, 1200, 750), false)
	var font := ThemeDB.fallback_font
	var summer := (today % 112) / 28 == 1
	for r in routes.get("roads", []):
		var pts := PackedVector2Array()
		for p in r.pts:
			pts.append(to_px(p[0], p[1]))
		var passage: bool = r.kind == "summer passage"
		var col := (Color("6fb7ff") if summer else Color("b8c4d0")) if passage else Color("f2c46a")
		canvas.draw_polyline(pts, col, 2.5 / s, true)
		var mid := pts[pts.size() / 2]
		var label: String = ("passage open · " if summer else "passage frozen · ") if passage else ""
		canvas.draw_string(font, mid + Vector2(4, -2) / s, "%s%d min" % [label, r.minutes], HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 / s) + 1, col)
	for r in routes.get("sky", []):
		var a := to_px(towns.cities[r.a][0], towns.cities[r.a][1])
		var b := to_px(towns.cities[r.b][0], towns.cities[r.b][1])
		canvas.draw_dashed_line(a, b, Color(0.47, 0.9, 0.55, 0.8), 1.5 / s, 8 / s)
	# fog: everything but the towns seen (and a little around them) is dimmed
	for name in towns.cities:
		var p := to_px(towns.cities[name][0], towns.cities[name][1])
		var known: bool = seen.has(name)
		var hit = towns.grime_days.get(name)
		var col := Color("c050d0") if hit != null and hit <= today else Color("fff3d6")
		canvas.draw_circle(p, (6 if known else 4) / s, col)
		if BUILT.has(name):           # its ring: a fast travel point
			canvas.draw_arc(p, 10 / s, 0, TAU, 24, Color("ffd27a"), 2 / s)
		canvas.draw_string(font, p + Vector2(7, -5) / s, name if known or BUILT.has(name) else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 / s) + 1, Color.WHITE)
	if surveyed and here > 0.0:  # the stretch of road you have walked, surveyed
		var sp := PackedVector2Array()
		for k in 41:
			sp.append(_along_road(here * k / 40.0))
		canvas.draw_polyline(sp, Color("ffd27a"), 5.0 / s, true)
		canvas.draw_string(font, sp[sp.size() / 2] + Vector2(6, 14) / s, "surveyed", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 / s) + 1, Color("ffd27a"))
	var gr := _along_road(here)
	canvas.draw_arc(gr, 12 / s, 0, TAU, 32, Color("ffd27a"), 2 / s)
	canvas.draw_string(font, gr + Vector2(-30, 26) / s, "you are here", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 / s) + 1, Color("ffd27a"))
	canvas.draw_set_transform_matrix(Transform2D())
	canvas.draw_rect(Rect2(120, 18, 640, 32), Color(0.06, 0.12, 0.2, 0.85))
	var seasons := ["Spring", "Summer", "Fall", "Winter"]
	canvas.draw_string(font, Vector2(130, 40), "Year %d, %s %d · roads in minutes of walking · Grime in purple" % [today / 112 + 1, seasons[today % 112 / 28], today % 28 + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff3d6"))


func _zoom(f: float, at: Vector2) -> void:
	var before := _view().affine_inverse() * at
	zoom = clampf(zoom * f, 1.0, 6.0)
	var after := _view().affine_inverse() * at
	center += before - after
	canvas.queue_redraw()


func _input_map(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom(1.25, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom(0.8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			drag_from = e.position if e.pressed else null
			if e.pressed:
				press_at = e.position
			elif press_at != null and (e.position - press_at).length() < 6.0:
				click(e.position)       # a click, not a drag: a town's ring?
				press_at = null
	elif e is InputEventMouseMotion and drag_from != null:
		center -= (e.position - drag_from) / _view().get_scale().x
		drag_from = e.position
		canvas.queue_redraw()
	elif e is InputEventMagnifyGesture:
		_zoom(e.factor, e.position)


## A click on the map at screen point p: a built town asks whether to fast travel to its ring.
func click(p: Vector2) -> String:
	var tr := _view()
	for name in BUILT:
		if not towns.cities.has(name):
			continue
		var at: Vector2 = tr * to_px(towns.cities[name][0], towns.cities[name][1])
		if at.distance_to(p) < 18.0:
			offer(name)
			return name
	return ""


func offer(name: String) -> void:
	GameSettings.ensure_loaded()
	ask_city = name
	var yes := ask.find_child("Yes", true, false) as Button
	if not GameSettings.tester:     # owner: fast travel is earned at the finale (the broken ring, the codes, the Grime)
		ask_label.text = "%s's ring is dark.\nThe rings wake when the portals do." % name
		if yes:
			yes.visible = false
	else:
		ask_label.text = "Fast travel to %s?\nYou arrive at its ring. (Tester mode)" % name
		if yes:
			yes.visible = true
	ask.visible = true


## The point a fraction t of the way along the Good Road to Capital road, in map pixels.
func _along_road(t: float) -> Vector2:
	var pts: Array = []
	for r in routes.get("roads", []):
		if r.a == "Good Road" and r.b == "Capital":
			pts = r.pts
	if pts.size() < 2 or t <= 0.0:
		return to_px(towns.cities["Good Road"][0], towns.cities["Good Road"][1])
	var total := 0.0
	for k in pts.size() - 1:
		total += Vector2(pts[k][0], pts[k][1]).distance_to(Vector2(pts[k + 1][0], pts[k + 1][1]))
	var want := total * clampf(t, 0.0, 1.0)
	for k in pts.size() - 1:
		var a := Vector2(pts[k][0], pts[k][1])
		var b := Vector2(pts[k + 1][0], pts[k + 1][1])
		var l := a.distance_to(b)
		if want <= l:
			var p := a.lerp(b, want / maxf(l, 0.0001))
			return to_px(p.x, p.y)
		want -= l
	return to_px(pts[-1][0], pts[-1][1])
