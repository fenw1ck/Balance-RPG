extends CanvasLayer
## The talk box (10 Dec 2026): a speaker's name and line along the bottom; the Next button, Space or E for
## the next line; choices as buttons at the end. chosen(event) reports the choice. The button says "Next"
## in words, with the key beside it on a keyboard (11 Dec 2026: the "▸" alone didn't say what to press).

signal chosen(event: String)
signal finished

var panel := PanelContainer.new()
var who := Label.new()
var text := Label.new()
var row := HBoxContainer.new()
var hint := Label.new()
var lines: Array = []
var choices: Array = []
var i := 0
var open := false


func _ready() -> void:
	layer = 8
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.06, 0.05, 0.92)
	st.border_color = Color("c08a2a")
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-380, -200)
	panel.custom_minimum_size = Vector2(760, 130)
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	who.add_theme_color_override("font_color", Color("ffd27a"))
	who.add_theme_font_size_override("font_size", 16)
	v.add_child(who)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(730, 50)
	text.add_theme_color_override("font_color", Color("fff3d6"))
	text.add_theme_font_size_override("font_size", 16)
	v.add_child(text)
	v.add_child(row)
	hint.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.55))
	hint.add_theme_font_size_override("font_size", 13)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.visible = false


func say(l: Array, c: Array = []) -> void:
	lines = l
	choices = c
	i = 0
	open = true
	panel.visible = true
	_show()


func _show() -> void:
	who.text = lines[i][0]
	text.text = lines[i][1]
	for b in row.get_children():
		if b != hint:
			b.queue_free()
	if hint.get_parent():
		row.remove_child(hint)
	var last := i == lines.size() - 1
	if last and choices:
		for ch in choices:
			var b := Button.new()
			b.text = ch[0]
			b.custom_minimum_size = Vector2(0, 36)
			b.pressed.connect(func(): _close(); chosen.emit(ch[1]))
			row.add_child(b)
	else:
		var b := Button.new()
		b.text = "Next" if not last else "Close"
		b.custom_minimum_size = Vector2(110, 36)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(next)
		row.add_child(b)
		if not DisplayServer.is_touchscreen_available():  # a keyboard: say which key does the same
			hint.text = "or press Space"
			if hint.get_parent():
				hint.get_parent().remove_child(hint)
			row.add_child(hint)


func next() -> void:
	if i < lines.size() - 1:
		i += 1
		_show()
	elif not choices:
		_close()


func _close() -> void:
	open = false
	panel.visible = false
	finished.emit()
