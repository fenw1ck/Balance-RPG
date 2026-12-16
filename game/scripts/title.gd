extends CanvasLayer
## The title page and the new-game screen (Art-Assets wireframe section 8). Continue (shown only when a
## save exists, with where and when), New game (name the character, family name, cape colour), Load
## game (the Saves screen). New game leads into the Start quest. Crystal: dog sledding opens the first
## dogsledding map (scripts/sled_tutorial.gd).

signal continue_game
signal new_game(first: String, family: String, cape: Color)
signal load_game

const CAPES := [Color("b8402e"), Color("2f6a9a"), Color("4a8a3a"), Color("c08a2a"), Color("6a5aa8"), Color("2a2a2e")]
var bg := Control.new()
var menu := VBoxContainer.new()
var form := VBoxContainer.new()
var first := LineEdit.new()
var family := LineEdit.new()
var cape := 0
var swatches: Array = []


func _ready() -> void:
	layer = 11
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.draw.connect(_art)
	add_child(bg)
	for c in [menu, form]:
		c.add_theme_constant_override("separation", 10)
		bg.add_child(c)
	form.visible = false


## Good Road at night, the glow over the sea (the wireframe's art note).
func _art() -> void:
	var sz := bg.size
	var hy := sz.y * 0.58
	for k in 20:
		bg.draw_rect(Rect2(0, hy * k / 20.0, sz.x, hy / 20.0 + 1), Color("0d1830").lerp(Color("1a2a48"), k / 20.0))
	bg.draw_rect(Rect2(0, hy, sz.x, sz.y - hy), Color("08101e"))
	for k in 10:
		bg.draw_circle(Vector2(sz.x * 0.7, hy), 40.0 + k * 26.0, Color(0.45, 0.9, 0.8, 0.05 * (1.0 - k / 10.0)))
	bg.draw_circle(Vector2(sz.x * 0.7, hy), 30.0, Color(0.85, 1.0, 0.95, 0.85))
	bg.draw_rect(Rect2(0, hy, sz.x, sz.y - hy), Color("08101e"))
	for k in 10:
		bg.draw_rect(Rect2(sz.x * 0.7 - 40 + sin(k) * 6, hy + 5 + k * 7, 80 - k * 4, 2), Color(0.7, 1.0, 0.9, 0.45 - k * 0.04))
	# the village's roofs, dark against the sky, a few lit windows
	for k in 7:
		var x := 60.0 + k * 90.0
		var w := 70.0
		var h := 40.0 + (k % 3) * 10.0
		bg.draw_colored_polygon(PackedVector2Array([Vector2(x, hy), Vector2(x, hy - h), Vector2(x + w / 2, hy - h - 30), Vector2(x + w, hy - h), Vector2(x + w, hy)]), Color("05080f"))
		if k % 2 == 0:
			bg.draw_rect(Rect2(x + 26, hy - h + 12, 10, 10), Color("e8c878"))
	bg.draw_string(ThemeDB.fallback_font, Vector2(sz.x / 2 - 150, sz.y * 0.22), "BALANCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color("fff3d6"))


func show_title(latest: String) -> void:
	visible = true
	for c in menu.get_children():
		c.queue_free()
	if latest != "":
		_button(menu, "Continue", func(): visible = false; continue_game.emit())
		var l := Label.new()
		l.text = "latest save: " + latest
		l.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.7))
		menu.add_child(l)
	_button(menu, "New game", func(): menu.visible = false; form.visible = true; _build_form())
	# straight to Crystal's dogsledding tutorial (owner, 15 Dec 2026; scripts/sled_tutorial.gd)
	_button(menu, "Crystal: dog sledding", func():    # owner: Ken's old sled repaired first, in his yard
		Kennel.ensure_loaded()
		get_tree().change_scene_to_file("res://scenes/sled_tutorial.tscn" if Kennel.sled_repaired else "res://scenes/ken_yard.tscn"))
	menu.visible = true
	_button(menu, "Load game", func(): visible = false; load_game.emit())
	_centre.call_deferred(menu, 0.62)


func _centre(c: Control, at_y: float) -> void:
	c.reset_size()
	var vs := get_viewport().get_visible_rect().size
	c.position = Vector2((vs.x - c.size.x) / 2.0, vs.y * at_y - c.size.y / 2.0)


func _button(box: Container, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(240, 44)
	b.pressed.connect(f)
	box.add_child(b)
	return b


func _build_form() -> void:
	for c in form.get_children():
		if c != first and c != family:
			c.queue_free()
	var h := Label.new()
	h.text = "Who are you?"
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", Color("ffd27a"))
	form.add_child(h)
	first.placeholder_text = "first name"
	first.text = "Wren"
	family.placeholder_text = "family name"
	family.text = "Assan"
	for e in [first, family]:
		e.custom_minimum_size = Vector2(280, 40)
		if e.get_parent():
			e.get_parent().remove_child(e)
		form.add_child(e)
	var l := Label.new()
	l.text = "Your cape's colour (patches will show your skills)"
	form.add_child(l)
	var row := HBoxContainer.new()
	swatches = []
	for i in CAPES.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(40, 40)
		var st := StyleBoxFlat.new()
		st.bg_color = CAPES[i]
		st.set_border_width_all(3 if i == cape else 0)
		st.border_color = Color("fff3d6")
		for nm in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(nm, st)
		b.pressed.connect(func(): cape = i; _build_form())
		row.add_child(b)
	form.add_child(row)
	_button(form, "Begin", func():
		visible = false
		new_game.emit(first.text.strip_edges() if first.text.strip_edges() != "" else "Wren", family.text.strip_edges(), CAPES[cape]))
	_centre.call_deferred(form, 0.6)
