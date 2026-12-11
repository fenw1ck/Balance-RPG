extends CanvasLayer
class_name Aim
## Long-range hunting (owner, 11 Dec 2026; docs/hunting.md): the bow, arrows as ammunition, a draw and
## release, and targeting in the spirit of Fallout's V.A.T.S.: the view holds on the animal, its body
## parts outlined, each with the odds of hitting. Odds fall with distance and if it's moving, rise with
## Reading animals. Head: a clean kill, hard to hit. Chest: the usual shot. Legs: it goes lame (capture it,
## or follow the blood). Hold Draw, release in the gold; overdrawn, the aim shakes.

signal shot(part: String, hit: bool)

const BASE := {"head": 0.35, "chest": 0.78, "legs": 0.55}
var animal := ""
var dist := 0.0
var moving := false
var skill := 0
var part := "chest"
var drawing := false
var drawn := 0.0
var root := Control.new()
var view := Control.new()
var info := Label.new()
var parts := HBoxContainer.new()
var draw_btn := Button.new()


func _ready() -> void:
	layer = 13
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.08, 0.06, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.draw.connect(_draw_view)
	root.add_child(view)
	info.position = Vector2(20, 16)
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", Color("b8ffb0"))
	root.add_child(info)
	parts.position = Vector2(20, 60)
	parts.add_theme_constant_override("separation", 8)
	root.add_child(parts)
	for p in ["head", "chest", "legs"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 44)
		b.toggle_mode = true
		b.set_meta("part", p)
		b.pressed.connect(func(): part = p; _refresh())
		parts.add_child(b)
	draw_btn.text = "Draw (hold, release in the gold)"
	draw_btn.custom_minimum_size = Vector2(300, 56)
	draw_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	draw_btn.position = Vector2(-150, -90)
	draw_btn.button_down.connect(func(): drawing = true; drawn = 0.0)
	draw_btn.button_up.connect(_release)
	root.add_child(draw_btn)
	var close := Button.new()
	close.text = "Lower the bow"
	close.custom_minimum_size = Vector2(160, 44)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-180, 16)
	close.pressed.connect(func(): root.visible = false)
	root.add_child(close)
	root.visible = false


func open(kind: String, d: float, mov: bool, sk: int) -> void:
	animal = kind
	dist = d
	moving = mov
	skill = sk
	part = "chest"
	drawn = 0.0
	drawing = false
	root.visible = true
	_refresh()


## The odds of hitting a part, before the draw.
func odds(p: String) -> float:
	var o: float = BASE[p] * clampf(1.15 - dist / 14.0, 0.2, 1.0) + 0.03 * skill - (0.15 if moving else 0.0)
	return clampf(o, 0.05, 0.95)


func _refresh() -> void:
	info.text = "%s, %.0f m%s · choose where to aim, then draw" % [animal.capitalize(), dist * 1.0, ", moving" if moving else ""]
	for b in parts.get_children():
		var p: String = b.get_meta("part")
		b.text = "%s  %d%%" % [p.capitalize(), int(odds(p) * 100)]
		b.button_pressed = p == part
	view.queue_redraw()


func _process(delta: float) -> void:
	if root.visible and drawing:
		drawn = minf(1.2, drawn + delta * 0.9)
		view.queue_redraw()


func _release() -> void:
	if not drawing:
		return
	drawing = false
	var q := 1.0
	if drawn < 0.7:
		q = 0.4 + drawn * 0.6  # a weak draw
	elif drawn > 1.0:
		q = 0.75  # overdrawn: the aim shakes
	var hit := randf() < odds(part) * q
	root.visible = false
	shot.emit(part, hit)


## The animal, side on and large, drawn by kind, its parts outlined in green: the one you aim at bright.
func _draw_view() -> void:
	var sz := view.size
	var c := Vector2(sz.x * 0.5, sz.y * 0.52)
	var green := Color("b8ffb0")
	var hl := func(p: String) -> Color: return Color(0.7, 1.0, 0.7, 0.45) if part == p else Color(0.7, 1.0, 0.7, 0.12)
	var big := animal in ["deer", "wolf", "wolverine"]
	var k := 3.2 if big else 2.2
	var fur: Color = {"deer": Color("8a5a36"), "rabbit": Color("9a8468"), "wolf": Color("7a7470"), "wolverine": Color("3a2e26"),
		"raccoon": Color("7a7a7e"), "monkey": Color("7a5a3a"), "weasel": Color("6a4a2a"), "grimed rabbit": Color("8a7a8e"), "researcher": Color("e8e8e4")}.get(animal, Color("8a6a4a"))
	var body_c := c
	var body_r := Vector2(48, 22) * k if big else Vector2(32, 18) * k
	var head_c := c + (Vector2(62, -46) * k if animal == "deer" else Vector2(48, -18) * k)
	var head_r := (12.0 if animal == "deer" else 13.0) * k
	var leg_top := c + Vector2(0, body_r.y * 0.7)
	var leg_len := (44.0 if animal == "deer" else 22.0) * k
	# legs
	for lx in [-0.7, -0.45, 0.45, 0.7]:
		var a: Vector2 = leg_top + Vector2(lx * body_r.x, 0)
		view.draw_line(a, a + Vector2(0, leg_len), fur.darkened(0.2), 4.0 * k)
	# body
	var pts := PackedVector2Array()
	for i in 24:
		var ang := TAU * i / 24.0
		pts.append(body_c + Vector2(cos(ang) * body_r.x, sin(ang) * body_r.y))
	view.draw_colored_polygon(pts, fur)
	if animal == "deer":  # the neck
		view.draw_line(body_c + Vector2(body_r.x * 0.7, -body_r.y * 0.4), head_c + Vector2(-6, 10) * k, fur, 10.0 * k)
	if animal != "rabbit" and animal != "grimed rabbit":  # a muzzle
		var mz := PackedVector2Array()
		for i in 12:
			var ang := TAU * i / 12.0
			mz.append(head_c + Vector2(head_r * 0.9, head_r * 0.25) + Vector2(cos(ang) * head_r * 0.7, sin(ang) * head_r * 0.45))
		view.draw_colored_polygon(mz, fur.lightened(0.1))
		view.draw_circle(head_c + Vector2(head_r * 1.5, head_r * 0.2), 2.5 * k, Color("1a1410"))
	if animal == "rabbit" or animal == "grimed rabbit":  # long ears
		for e in [-4.0, 4.0]:
			view.draw_line(head_c + Vector2(e, -head_r * 0.6), head_c + Vector2(e + 3, -head_r * 2.0), fur, 4.0 * k)
	else:  # pricked ears
		for e in [-0.5, 0.4]:
			view.draw_colored_polygon(PackedVector2Array([head_c + Vector2(e * head_r, -head_r * 0.6), head_c + Vector2(e * head_r + 6 * k, -head_r * 1.5), head_c + Vector2(e * head_r + 10 * k, -head_r * 0.6)]), fur.darkened(0.15))
	view.draw_circle(head_c, head_r, fur)
	view.draw_circle(head_c + Vector2(head_r * 0.45, -head_r * 0.15), 2.0 * k, Color("1a1410"))
	if animal == "deer":
		view.draw_circle(body_c + Vector2(-body_r.x * 0.95, -body_r.y * 0.3), 6.0 * k, Color("f0ece0"))  # the white tail
	# the parts, outlined and marked with their odds
	var chest_c := body_c + Vector2(body_r.x * 0.35, 0)
	view.draw_circle(chest_c, body_r.y * 0.85, hl.call("chest"))
	view.draw_arc(chest_c, body_r.y * 0.85, 0, TAU, 32, green, 2.0)
	view.draw_circle(head_c, head_r * 1.1, hl.call("head"))
	view.draw_arc(head_c, head_r * 1.1, 0, TAU, 32, green, 2.0)
	view.draw_rect(Rect2(leg_top + Vector2(-body_r.x * 0.8, leg_len * 0.25), Vector2(body_r.x * 1.6, leg_len * 0.75)), hl.call("legs"))
	view.draw_rect(Rect2(leg_top + Vector2(-body_r.x * 0.8, leg_len * 0.25), Vector2(body_r.x * 1.6, leg_len * 0.75)), green, false, 2.0)
	for p in [["HEAD", head_c + Vector2(head_r * 1.2, -head_r)], ["CHEST", chest_c + Vector2(-20, -body_r.y - 14)], ["LEGS", leg_top + Vector2(body_r.x * 0.85, leg_len)]]:
		view.draw_string(ThemeDB.fallback_font, p[1], "%s %d%%" % [p[0], int(odds(String(p[0]).to_lower()) * 100)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, green)
	# the draw bar: gold between 70% and 100%
	var bar := Rect2(Vector2(sz.x * 0.3, sz.y - 150), Vector2(sz.x * 0.4, 18))
	view.draw_rect(bar, Color(0.2, 0.25, 0.2))
	view.draw_rect(Rect2(bar.position + Vector2(bar.size.x * 0.7 / 1.2, 0), Vector2(bar.size.x * 0.3 / 1.2, bar.size.y)), Color("c8a04a"))
	view.draw_rect(Rect2(bar.position, Vector2(bar.size.x * drawn / 1.2, bar.size.y)), Color(0.8, 1, 0.8, 0.7))
