extends Node2D
## The first playable test: the Good Road waterfront and the first chunks of the road inland,
## isometric 2D. Chunks load around the player (the view plus one ring) and are forgotten behind.
## Phone: joystick bottom left, tap the ground to walk there, pinch or + and - for the three zoom
## steps, Map button. Browser: WASD or arrows, click to walk, mouse wheel, G for the grid, M for the map.

const ZOOMS := [0.5, 1.0, 2.0]  # far, normal, close (agreed: three steps)
const N := ChunkData.N
## The day's pace (agreed 9 Dec 2026: Stardew is too fast). The Capital is a day's walk: the 20 real
## minutes of walking fill a travelling day from 6 am to 8 pm, so 14 game hours take 20 minutes.
## A whole day (6 am to 2 am) is then about 29 real minutes. The road through the marsh, built once
## the player can afford its Grime, halves the walk to half a day.
const MINUTES_PER_SECOND := 14.0 * 60.0 / (20.0 * 60.0)

var world := World.new()
var grounds := Node2D.new()     # one Ground per loaded chunk, back to front
var things_layer := Node2D.new()  # every thing in the loaded chunks, and the player, back to front
var player := preload("res://scripts/player.gd").new()
var cam := Camera2D.new()
var stick := preload("res://scripts/joystick.gd").new()
var tint := CanvasModulate.new()
var worldmap := preload("res://scripts/worldmap.gd").new()
var zoom_i := 1
var stick_v := Vector2.ZERO
var pinch := {}
var pinch_d0 := 0.0
var info: Label
var clock_label: Label
var things: Array = []
var loaded: Array = []
var show_grid := false  # G shows the tile grid
var minutes := 6.0 * 60.0 + 10.0  # Year 1, Spring 1, 6:10 am: the morning after the explosion
var day := 0
var fps_t := 0.0
var fps_label := Label.new()


## Is box a in front of box b on screen? Footprints that do not overlap are separated along x or y;
## the one further east or further south is nearer the camera. When a is ahead on one axis but
## behind on the other (one is north-east of the other) they cannot cover each other: no order.
static func in_front(a: Rect2, b: Rect2) -> bool:
	var ahead_x := a.position.x >= b.end.x
	var ahead_y := a.position.y >= b.end.y
	var behind_x := a.end.x <= b.position.x
	var behind_y := a.end.y <= b.position.y
	return (ahead_x and not behind_y) or (ahead_y and not behind_x)


static func rect_of(d: Dictionary) -> Rect2:
	return Rect2(d.x, d.y, d.w, d.d)


## The painter's order for things that never move (agreed: the painter's algorithm): a topological
## sort of "is behind", ties broken by how far back the footprint's centre is.
static func back_to_front(list: Array) -> Array:
	var left := list.duplicate()
	var out: Array = []
	while left.size() > 0:
		var best = null
		for d in left:
			var free := true
			for e in left:
				if e != d and in_front(rect_of(d), rect_of(e)):
					free = false
					break
			if free and (best == null or _depth(d) < _depth(best)):
				best = d
		if best == null:
			best = left[0]
		out.append(best)
		left.erase(best)
	return out


static func _depth(d: Dictionary) -> float:
	return d.x + d.w / 2.0 + d.y + d.d / 2.0


func _ready() -> void:
	add_child(tint)
	add_child(grounds)
	add_child(things_layer)
	player.world = world
	player.moved.connect(_on_moved)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	cam.position_smoothing_enabled = true
	add_child(cam)
	_hud()
	add_child(worldmap)
	worldmap.visible = false
	_apply_link_options()
	_load_around(true)
	_on_moved()


## Options in the page address (web) or after -- on the command line, for sharing a view and for
## screenshots: ?x=22&y=45 (where to stand), time=21.5 (hour), zoom=0|1|2, map=1, grid=1, day=300.
func _apply_link_options() -> void:
	var q := ""
	if OS.has_feature("web"):
		q = str(JavaScriptBridge.eval("window.location.search")).trim_prefix("?")
	else:
		q = "&".join(OS.get_cmdline_user_args()).replace("--", "")
	var o := {}
	for part in q.split("&", false):
		var kv := part.split("=")
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if o.has("x") and o.has("y"):
		player.pos = Vector2(float(o.x) + 0.5, float(o.y) + 0.5)
		player._place()
	if o.has("time"):
		minutes = float(o.time) * 60.0
	if o.has("day"):
		day = int(o.day)
	if o.has("zoom"):
		zoom_i = clampi(int(o.zoom), 0, 2)
		cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	if o.get("grid", "0") == "1":
		show_grid = true
	if o.get("map", "0") == "1":
		_toggle_map.call_deferred()
	cam.position_smoothing_enabled = not o.has("x")


## Load the chunks in the ring around the player; forget the rest. Rebuilds drawing and paths.
func _load_around(force := false) -> void:
	var pc := world.chunk_of(player.cell().x, player.cell().y)
	var r := 2 if zoom_i == 0 else 1
	var want: Array = []
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := pc + Vector2i(dx, dy)
			if world.get_chunk(c) != null:
				want.append(c)
	if not force and want == loaded:
		return
	loaded = want
	world.forget_far(want)
	for n in grounds.get_children():
		n.queue_free()
	for n in things_layer.get_children():
		if n != player:
			things_layer.remove_child(n)
			n.queue_free()
	var sorted := want.duplicate()
	sorted.sort_custom(func(a, b): return a.x + a.y < b.x + b.y)
	var all: Array = []
	for c in sorted:
		var ch: ChunkData = world.get_chunk(c)
		var g := preload("res://scripts/ground.gd").new()
		g.setup(ch, c)
		g.show_grid = show_grid
		grounds.add_child(g)
		for d in ch.things:
			var gd: Dictionary = d.duplicate()
			gd.x += c.x * N
			gd.y += c.y * N
			all.append(gd)
	things.clear()
	for d in back_to_front(all):
		var t := preload("res://scripts/thing.gd").new()
		t.setup(d)
		things_layer.add_child(t)
		things.append(t)
	if player.get_parent() == null:
		things_layer.add_child(player)
	player.build_paths(loaded)


func _hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	for i in 2:  # health and energy (agreed: the player has health and gets tired)
		var bar := ProgressBar.new()
		bar.value = 100 if i == 0 else 80
		bar.show_percentage = false
		bar.position = Vector2(16, 16 + i * 22)
		bar.size = Vector2(180, 16)
		bar.modulate = Color("d9534f") if i == 0 else Color("e6b54a")
		root.add_child(bar)
	info = Label.new()
	info.position = Vector2(16, 62)
	info.add_theme_color_override("font_color", Color("fff3d6"))
	root.add_child(info)
	clock_label = Label.new()
	clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_label.position = Vector2(-250, 16)
	clock_label.add_theme_color_override("font_color", Color("fff3d6"))
	root.add_child(clock_label)
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(-90, 44)
	fps_label.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.6))
	root.add_child(fps_label)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position = Vector2(30, -170)
	stick.changed.connect(func(v): stick_v = v)
	root.add_child(stick)
	var zoom_box := VBoxContainer.new()
	zoom_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	zoom_box.position = Vector2(-70, -60)
	for s in ["+", "−"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(48, 48)
		b.pressed.connect(func(): _zoom(1 if s == "+" else -1))
		zoom_box.add_child(b)
	root.add_child(zoom_box)
	var bar_box := HBoxContainer.new()
	bar_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bar_box.position = Vector2(-180, -80)
	for s in ["Map", "Bag"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(72, 48)
		if s == "Map":
			b.pressed.connect(_toggle_map)
		bar_box.add_child(b)
	root.add_child(bar_box)


func _toggle_map() -> void:
	worldmap.visible = not worldmap.visible
	if worldmap.visible:
		worldmap.open(day)


func _zoom(d: int) -> void:
	zoom_i = clampi(zoom_i + d, 0, ZOOMS.size() - 1)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	_load_around()


## A direction on screen (right, down) to a direction in tile space.
func screen_to_tile_dir(v: Vector2) -> Vector2:
	if v.length() < 0.05:
		return Vector2.ZERO
	var t := Vector2(v.x / 32.0 + v.y / 16.0, v.y / 16.0 - v.x / 32.0)
	return t.normalized() * v.length()


func _process(delta: float) -> void:
	_clock(delta)
	fps_t += delta
	if fps_t > 1.0:
		fps_t = 0.0
		print_verbose("fps ", Engine.get_frames_per_second())
		clock_label.tooltip_text = ""
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	if worldmap.visible:
		return
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	k += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var v := stick_v if stick_v.length() > k.length() else k.limit_length(1.0)
	player.step(screen_to_tile_dir(v), delta)


## The day clock and the light: night is dark blue, dawn and dusk are warm.
func _clock(delta: float) -> void:
	minutes += delta * MINUTES_PER_SECOND
	if minutes >= 26.0 * 60.0:  # 2 am: the day ends (as in Stardew Valley), the next starts at 6
		minutes = 6.0 * 60.0
		day += 1
	var h := fmod(minutes / 60.0, 24.0)
	var seasons := ["Spring", "Summer", "Fall", "Winter"]
	var hh := int(h)
	var ampm := "am" if hh < 12 else "pm"
	clock_label.text = "Year %d, %s %d · %d:%02d %s" % [day / 112 + 1, seasons[day % 112 / 28], day % 28 + 1,
		(hh + 11) % 12 + 1, int(fmod(minutes, 60.0)) / 10 * 10, ampm]
	var night := Color(0.42, 0.47, 0.68)
	var warm := Color(1.0, 0.82, 0.68)
	var c := Color.WHITE
	if h < 5.0 or h >= 21.0:
		c = night
	elif h < 7.0:
		c = night.lerp(warm, (h - 5.0)) if h < 6.0 else warm.lerp(Color.WHITE, h - 6.0)
	elif h >= 18.0:
		c = Color.WHITE.lerp(warm, (h - 18.0) / 1.5) if h < 19.5 else warm.lerp(night, (h - 19.5) / 1.5)
	tint.color = c


func _on_moved() -> void:
	_load_around()
	cam.position = Iso.to_screen(player.pos.x, player.pos.y, player.height())
	# Draw order: the player goes after every thing it stands in front of, before the rest.
	var pr := Rect2(player.pos - Vector2(0.01, 0.01), Vector2(0.02, 0.02))
	var idx := 0
	for i in things.size():
		if in_front(pr, rect_of(things[i].data)):
			idx = i + 1
	things_layer.move_child(player, mini(idx, things_layer.get_child_count() - 1))
	# Fade things that stand in front of the player and cover them on screen.
	var pb := Iso.to_screen(player.pos.x, player.pos.y, player.height())
	for t in things:
		var d: Dictionary = t.data
		if not d.hides:
			continue
		var front := in_front(rect_of(d), pr)
		var left := Iso.to_screen(d.x, d.y + d.d, d.level).x
		var right := Iso.to_screen(d.x + d.w, d.y, d.level).x
		var top := Iso.to_screen(d.x, d.y, d.level + d.h + (1.6 if d.kind == "house" else 0.0)).y
		var bottom := Iso.to_screen(d.x + d.w, d.y + d.d, d.level).y
		var covers := pb.x > left - 6 and pb.x < right + 6 and pb.y - 1.7 * Iso.LH < bottom and pb.y > top
		t.set_faded(front and covers)
	var c := player.cell()
	var ch := world.chunk_of(c.x, c.y)
	var cd: ChunkData = world.get_chunk(ch)
	info.text = "chunk %d, %d (%s) · tile %d, %d · level %d · %s" % [ch.x, ch.y, cd.piece if cd else "?", c.x, c.y,
		world.level(c.x, c.y), world.kind(c.x, c.y)]


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_M:
			_toggle_map()
		elif e.keycode == KEY_G:
			show_grid = not show_grid
			for g in grounds.get_children():
				g.show_grid = show_grid
				g.queue_redraw()
	if worldmap.visible:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_tap(get_global_mouse_position())
	if e is InputEventMagnifyGesture:
		_zoom(1 if e.factor > 1.0 else -1)
	if e is InputEventScreenTouch:  # two fingers pinch to zoom
		if e.pressed:
			pinch[e.index] = e.position
		else:
			pinch.erase(e.index)
		if pinch.size() == 2:
			pinch_d0 = pinch.values()[0].distance_to(pinch.values()[1])
	if e is InputEventScreenDrag and pinch.size() == 2 and pinch.has(e.index):
		pinch[e.index] = e.position
		var d: float = pinch.values()[0].distance_to(pinch.values()[1])
		if d > pinch_d0 * 1.4:
			_zoom(1)
			pinch_d0 = d
		elif d < pinch_d0 / 1.4:
			_zoom(-1)
			pinch_d0 = d


## Tap to walk: find the tile under the finger, trying the higher levels first.
func _tap(p: Vector2) -> void:
	for lv in [2, 1, 0]:
		var t := Iso.to_tile(p, lv)
		var c := Vector2i(floori(t.x), floori(t.y))
		if world.level(c.x, c.y) == lv and world.standable(c.x, c.y):
			player.walk_to(c)
			return
