extends Node2D
## The first playable test: the Good Road waterfront chunk (32 by 32 tiles), isometric 2D.
## Phone: joystick bottom left, tap the ground to walk there, pinch or the + and - buttons for the
## three zoom steps. Browser: WASD or arrow keys, click to walk, mouse wheel to zoom, G for the grid.

const ZOOMS := [0.5, 1.0, 2.0]  # far, normal, close (agreed: three steps)

var chunk := ChunkData.good_road_waterfront()
var ground := preload("res://scripts/ground.gd").new()
var world := Node2D.new()      # Y-sorted: things and the player
var player := preload("res://scripts/player.gd").new()
var cam := Camera2D.new()
var stick := preload("res://scripts/joystick.gd").new()
var zoom_i := 1
var stick_v := Vector2.ZERO
var pinch := {}
var pinch_d0 := 0.0
var info: Label
var things: Array = []
var clock := Clock.new()
var date: Label
var tint := CanvasModulate.new()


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
static func _back_to_front(list: Array) -> Array:
	var left := list.duplicate()
	var out: Array = []
	while left.size() > 0:
		var best = null
		for d in left:
			var free := true
			for e in left:
				if e != d and in_front(rect_of(d), rect_of(e)):
					free = false  # d must wait until everything behind it is drawn
					break
			if free and (best == null or _depth(d) < _depth(best)):
				best = d
		if best == null:  # a cycle (should not happen for footprints that do not overlap)
			best = left[0]
		out.append(best)
		left.erase(best)
	return out


static func _depth(d: Dictionary) -> float:
	return d.x + d.w / 2.0 + d.y + d.d / 2.0


func _ready() -> void:
	ground.chunk = chunk
	add_child(ground)
	add_child(world)
	for d in _back_to_front(chunk.things):
		var t := preload("res://scripts/thing.gd").new()
		t.setup(d)
		world.add_child(t)
	player.chunk = chunk
	player.build_paths()
	world.add_child(player)
	player.moved.connect(_on_moved)
	things = world.get_children().filter(func(n): return n != player)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	cam.position_smoothing_enabled = true
	add_child(cam)
	add_child(tint)
	_hud()
	_on_moved()


func _hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	# health and energy (agreed: the player has health and gets tired)
	for i in 2:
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
	date = Label.new()
	date.text = clock.text()
	date.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	date.position = Vector2(-220, 16)
	date.add_theme_color_override("font_color", Color("fff3d6"))
	root.add_child(date)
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
	var bag := Button.new()
	bag.text = "Bag"
	bag.custom_minimum_size = Vector2(72, 48)
	bag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bag.position = Vector2(-100, -80)
	root.add_child(bag)


func _zoom(d: int) -> void:
	zoom_i = clampi(zoom_i + d, 0, ZOOMS.size() - 1)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]


## A direction on screen (right, down) to a direction in tile space.
func screen_to_tile_dir(v: Vector2) -> Vector2:
	if v.length() < 0.05:
		return Vector2.ZERO
	var t := Vector2(v.x / 32.0 + v.y / 16.0, v.y / 16.0 - v.x / 32.0)
	return t.normalized() * v.length()


func _process(delta: float) -> void:
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	k += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var v := stick_v if stick_v.length() > k.length() else k.limit_length(1.0)
	player.step(screen_to_tile_dir(v), delta)
	clock.tick(delta)
	date.text = clock.text()
	tint.color = Clock.light(clock.minute)


func _on_moved() -> void:
	cam.position = Iso.to_screen(player.pos.x, player.pos.y, player.height())
	# Draw order: the player goes after every thing it stands in front of, before the rest.
	var pr := Rect2(player.pos - Vector2(0.01, 0.01), Vector2(0.02, 0.02))  # the feet: walls keep them clear of footprints
	var idx := 0
	for i in things.size():
		if in_front(pr, rect_of(things[i].data)):
			idx = i + 1
	world.move_child(player, idx)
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
	info.text = "tile %d, %d · level %d · %s" % [c.x, c.y, chunk.level(c.x, c.y), chunk.kind(c.x, c.y)]


func Player_RADIUS() -> float:
	return player.RADIUS


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_G:
		ground.show_grid = not ground.show_grid
		ground.queue_redraw()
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


## Tap to walk: find the tile under the finger, trying the higher level first.
func _tap(p: Vector2) -> void:
	for lv in [1, 0]:
		var t := Iso.to_tile(p, lv)
		var c := Vector2i(int(floor(t.x)), int(floor(t.y)))
		if chunk.inside(c.x, c.y) and chunk.level(c.x, c.y) == lv:
			player.walk_to(c)
			return
