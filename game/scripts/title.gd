extends CanvasLayer
## The title page and the new-game screen (Art-Assets wireframe section 8). Continue (shown only when a
## save exists, with where and when), New game (name the character, family name, cape colour), Load
## game (the Saves screen). New game leads into the Start quest. (Crystal is reached in the game, by its ring;
## for testing, the bag's Practice tab opens every part of it.) Formerly: Crystal: dog sledding opened the first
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
var look := Appearance.default_look()      # the character creator (owner, 16 Dec 2026)
var preview_model: Node3D = null
var preview_vp: SubViewport = null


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
	menu.visible = true
	_button(menu, "Load game", func(): visible = false; load_game.emit())
	# the main world's move to 3D, first step (owner, 22 Dec 2026): one click from the title page
	_button(menu, "The main world in 3D", func(): visible = false; Practice.start(get_tree(), "world3d:waterfront"))
	_centre.call_deferred(menu, 0.62)


## The character creator's rows (owner, 17 Dec 2026: on the new figures): body, hair, beard, town clothes,
## and the colours: ten skin tones, hair, eyes, clothes, trousers.
func _look_rows(parent: Control) -> void:
	for f in ["body", "hair_style", "beard", "outfit"]:
		if f == "beard" and not String(look.get("body", "")).begins_with("m"):
			continue
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = {"body": "Body", "hair_style": "Hair", "beard": "Beard", "outfit": "Clothes"}[f]
		l.custom_minimum_size = Vector2(80, 0)
		row.add_child(l)
		var ob := OptionButton.new()
		ob.name = "Look " + f
		var opts: Array = Appearance.OPTIONS[f]
		for o in opts:
			ob.add_item(Appearance.label(f, o))
		ob.select(maxi(0, opts.find(look.get(f, opts[0]))))
		ob.item_selected.connect(func(k): look[f] = opts[k]; _restyle(f == "body"))
		row.add_child(ob)
		parent.add_child(row)
	for c in [["skin", "Skin", Appearance.SKIN], ["hair", "Hair colour", Appearance.HAIR], ["eyes", "Eyes", Appearance.EYES],
			["clothes", "Clothes colour", Appearance.CLOTHES], ["trousers", "Trousers", Appearance.TROUSERS]]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = c[1]
		l.custom_minimum_size = Vector2(80, 0)
		row.add_child(l)
		var key: String = c[0]
		var cols: Array = c[2]
		for i in cols.size():
			var b := Button.new()
			b.custom_minimum_size = Vector2(22, 22)
			b.name = "Swatch %s %d" % [key, i]
			var st := StyleBoxFlat.new()
			st.bg_color = cols[i]
			st.set_border_width_all(3 if int(look.get(key, 0)) == i else 0)
			st.border_color = Color("fff3d6")
			for nm in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(nm, st)
			b.pressed.connect(func(): look[key] = i; _build_form())
			row.add_child(b)
		parent.add_child(row)


## The preview: your figure in its own little 3D world, turning slowly, the face close.
func _preview() -> Control:
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(300, 380)
	box.stretch = true
	preview_vp = SubViewport.new()
	preview_vp.own_world_3d = true
	preview_vp.transparent_bg = true
	box.add_child(preview_vp)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.transform = Transform3D(Basis(), Vector3(0, 1.45, -2.6)).looking_at(Vector3(0, 1.3, 0), Vector3.UP)   # the head and the clothes
	preview_vp.add_child(cam)
	var sun := DirectionalLight3D.new()           # the flattering light: a warm key on the face, fill and rim
	sun.rotation_degrees = Vector3(-35, 160, 0)
	sun.light_color = Color(1.0, 0.93, 0.85)
	preview_vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	preview_vp.add_child(env)
	var lights := Node3D.new()
	preview_vp.add_child(lights)
	FlatteringLight.apply(lights, env.environment, sun)
	preview_model = Appearance.make(look)
	preview_vp.add_child(preview_model)
	return box


## A new body is a new model; everything else is shown or tinted on the one there.
func _restyle(new_body := false) -> void:
	if not preview_model:
		return
	if new_body and preview_vp:
		preview_model.queue_free()
		preview_model = Appearance.make(look)
		preview_vp.add_child(preview_model)
		_build_form()
	else:
		Appearance.apply(preview_model, look)


func _process(delta: float) -> void:
	if preview_model and is_instance_valid(preview_model) and form.visible:
		preview_model.rotation.y = sin(Time.get_ticks_msec() / 1800.0) * 0.6     # turning, to see the profile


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
			form.remove_child(c)           # out now, so the form's new size is right when it is centred
			c.queue_free()
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	form.add_child(cols)
	var left := VBoxContainer.new()
	cols.add_child(left)
	cols.add_child(_preview())
	var h := Label.new()
	h.text = "Who are you?"
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", Color("ffd27a"))
	left.add_child(h)
	first.placeholder_text = "first name"
	first.text = "Wren"
	family.placeholder_text = "family name"
	family.text = "Assan"
	left.add_theme_constant_override("separation", 3)
	var names := HBoxContainer.new()            # both names on one line, to leave room for the look
	left.add_child(names)
	for e in [first, family]:
		e.custom_minimum_size = Vector2(170, 36)
		if e.get_parent():
			e.get_parent().remove_child(e)
		names.add_child(e)
	_look_rows(left)
	var l := Label.new()
	l.text = "Your cape's colour (patches will show your skills)"
	left.add_child(l)
	var row := HBoxContainer.new()
	swatches = []
	for i in CAPES.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(30, 30)
		var st := StyleBoxFlat.new()
		st.bg_color = CAPES[i]
		st.set_border_width_all(3 if i == cape else 0)
		st.border_color = Color("fff3d6")
		for nm in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(nm, st)
		b.pressed.connect(func(): cape = i; _build_form())
		row.add_child(b)
	left.add_child(row)
	_button(left, "Begin", func():
		visible = false
		GameState.g().look = look.duplicate()
		new_game.emit(first.text.strip_edges() if first.text.strip_edges() != "" else "Wren", family.text.strip_edges(), CAPES[cape]))
	_centre.call_deferred(form, 0.6)
