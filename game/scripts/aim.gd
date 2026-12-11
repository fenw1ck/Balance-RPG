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


func _draw_view() -> void:
	var sz := view.size
	var c := Vector2(sz.x * 0.55, sz.y * 0.5)
	var k := 1.6 if animal == "rabbit" else 3.0
	# the animal, outlined in green, its parts marked
	var col := Color("b8ffb0")
	var body := Rect2(c + Vector2(-40, -20) * k, Vector2(80, 40) * k)
	var head := c + Vector2(55, -35) * k
	view.draw_rect(body, Color(0.7, 1, 0.7, 0.15 if part != "chest" else 0.4))
	view.draw_rect(body, col, false, 2.0)
	view.draw_circle(head, 16.0 * k, Color(0.7, 1, 0.7, 0.15 if part != "head" else 0.4))
	view.draw_arc(head, 16.0 * k, 0, TAU, 24, col, 2.0)
	for lx in [-30.0, -18.0, 18.0, 30.0]:
		var a := c + Vector2(lx, 20) * k
		view.draw_line(a, a + Vector2(0, 30) * k, Color(0.7, 1, 0.7, 0.9 if part == "legs" else 0.5), 4.0)
	for p in [["HEAD", head + Vector2(20, -20) * k], ["CHEST", c + Vector2(-20, -30) * k], ["LEGS", c + Vector2(40, 55) * k]]:
		view.draw_string(ThemeDB.fallback_font, p[1], "%s %d%%" % [p[0], int(odds(String(p[0]).to_lower()) * 100)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	# the draw bar: gold between 70% and 100%
	var bar := Rect2(Vector2(sz.x * 0.3, sz.y - 150), Vector2(sz.x * 0.4, 18))
	view.draw_rect(bar, Color(0.2, 0.25, 0.2))
	view.draw_rect(Rect2(bar.position + Vector2(bar.size.x * 0.7 / 1.2, 0), Vector2(bar.size.x * 0.3 / 1.2, bar.size.y)), Color("c8a04a"))
	view.draw_rect(Rect2(bar.position, Vector2(bar.size.x * drawn / 1.2, bar.size.y)), Color(0.8, 1, 0.8, 0.7))
