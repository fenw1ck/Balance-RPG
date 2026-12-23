extends CanvasLayer
## The Saves screen (Art-Assets wireframe section 9, Load game): saves newest first, each with a picture
## of the last place, where, the date and weather, play time, money and allies, and how far the Grime has
## spread with the date it reaches Good Road. Load, Save here, and Delete (asks twice). Esc opens it.

signal load_slot(slot: String)
signal save_slot(slot: String)
signal closed                     # Back pressed: the game returns to where the screen was opened from

const GOLD := Color("ffd27a")
const INK := Color("fff3d6")
var bg := ColorRect.new()
var list := VBoxContainer.new()
var shown := false
var arm := {}  # delete asks twice


func _ready() -> void:
	layer = 10
	bg.color = Color(0.06, 0.07, 0.09, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.position = Vector2(20, 14)
	bg.add_child(top)
	var back := Button.new()
	back.text = "‹ Back"
	back.custom_minimum_size = Vector2(90, 40)
	back.pressed.connect(func(): show_screen(false); closed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "   Saves, newest first"
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_font_size_override("font_size", 20)
	top.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(20, 66)
	scroll.size = Vector2(900, 620)
	bg.add_child(scroll)
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	show_screen(false)


func show_screen(on: bool) -> void:
	shown = on
	bg.visible = on
	arm = {}
	if on:
		build()


func build() -> void:
	for c in list.get_children():
		c.queue_free()
	var slots: Array = Save.SLOTS.duplicate()
	slots.sort_custom(func(a, b): return float(Save.read(a).get("saved_at", 0)) > float(Save.read(b).get("saved_at", 0)))
	for s in slots:
		list.add_child(_row(s))


func _row(slot: String) -> Control:
	var d := Save.read(slot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(192, 108)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = Save.picture(slot)
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(192, 108)
	frame.add_child(pic)
	row.add_child(frame)
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(460, 0)
	row.add_child(info)
	var name := "Autosave" if slot == "auto" else "Slot " + slot
	if d.is_empty():
		_line(info, name + " · empty", INK.darkened(0.4), 15)
	else:
		var day := int(d.day)
		var h := fmod(float(d.minutes) / 60.0, 24.0)
		_line(info, "%s · %s · %s" % [name, " ".join(d.get("name", ["Wren", ""])).strip_edges(), d.get("place", "?")], GOLD, 16)
		_line(info, "%s · %d:%02d %s · %s" % [Save.date(day), (int(h) + 11) % 12 + 1, int(fmod(float(d.minutes), 60.0)), "am" if h < 12 else "pm", d.get("weather", "")], INK, 13)
		var pt := int(d.get("play_time", 0))
		_line(info, "play time %d h %02d m · $ %d · %d allies" % [pt / 3600, pt / 60 % 60, int(d.get("money", 0)), int(d.get("allies", 0))], INK, 13)
		var g := Save.grime(day)
		var gl := HBoxContainer.new()
		var pb := ProgressBar.new()  # how far the Grime has spread
		pb.value = g[0] * 100.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(90, 12)
		pb.modulate = Color("c050d0")
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gl.add_child(pb)
		var gt := Label.new()
		gt.text = " Grime %d%% · reaches Good Road: %s" % [int(g[0] * 100), Save.date(g[1])]
		gt.add_theme_color_override("font_color", Color("d070e0"))
		gt.add_theme_font_size_override("font_size", 13)
		gl.add_child(gt)
		info.add_child(gl)
	var acts := VBoxContainer.new()
	row.add_child(acts)
	if not d.is_empty():
		var lb := Button.new()
		lb.text = "Load"
		lb.custom_minimum_size = Vector2(110, 34)
		lb.pressed.connect(func(): load_slot.emit(slot); show_screen(false))
		acts.add_child(lb)
	if slot != "auto":
		var sb := Button.new()
		sb.text = "Save here"
		sb.custom_minimum_size = Vector2(110, 34)
		sb.pressed.connect(func(): save_slot.emit(slot); build())
		acts.add_child(sb)
	if not d.is_empty():
		var db := Button.new()
		db.text = "Delete" if not arm.has(slot) else "Delete? (tap again)"
		db.custom_minimum_size = Vector2(110, 30)
		db.pressed.connect(func():
			if arm.has(slot):
				Save.delete(slot)
				arm.erase(slot)
			else:
				arm[slot] = true
			build())
		acts.add_child(db)
	return row


func _line(box: VBoxContainer, t: String, c: Color, sz: int) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_size_override("font_size", sz)
	box.add_child(l)
