class_name QuestHud
extends VBoxContainer
## The tracked quests on screen (owner, 17 Dec 2026): up to three, opposite the minimap (upper right, under
## the health and energy bars), each its title and the step to do now. Tracked from the bag's Quests tab;
## with none tracked, the main quest shows.

var shown := ""


func _init(top := 84.0) -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -300
	offset_right = -16
	offset_top = top
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)


func _process(_dt: float) -> void:
	var q: Quests = GameState.g().quests
	var lines := q.tracked_lines()
	var key := str(lines)
	if key == shown:
		return
	shown = key
	for c in get_children():
		c.queue_free()
	for ln in lines:
		for k in 2:
			var l := Label.new()
			l.text = ln[k]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(284, 0)
			l.add_theme_font_size_override("font_size", 14 if k == 0 else 12)
			l.add_theme_color_override("font_color", Color("ffd27a") if k == 0 else Color(1, 0.96, 0.88, 0.9))
			l.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.15, 0.85))
			l.add_theme_constant_override("outline_size", 4)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(l)
