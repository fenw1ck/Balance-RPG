extends Control
## The timing bar (skills.md: technique minigames; Timing widens the sweet spot): a marker runs back
## and forth; strike while it is in the gold zone. Used for chopping (10 Dec 2026).

signal struck(good: bool)

var t := 0.0
var sweet := 0.18      # the gold zone's width, a share of the bar (the Timing ability widens it)
var centre := 0.5
var period := 1.1      # seconds for one pass
var running := false


func _ready() -> void:
	custom_minimum_size = Vector2(300, 26)
	size = custom_minimum_size
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func start(seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	centre = r.randf_range(0.3, 0.7)
	t = 0.0
	running = true
	visible = true


func marker() -> float:
	var u := fmod(t / period, 2.0)
	return u if u < 1.0 else 2.0 - u


func strike() -> void:
	if not running:
		return
	running = false
	visible = false
	struck.emit(absf(marker() - centre) <= sweet / 2.0)


func _process(delta: float) -> void:
	if running:
		t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(0, 0, w, size.y), Color(0.07, 0.05, 0.03, 0.85))
	draw_rect(Rect2((centre - sweet / 2.0) * w, 2, sweet * w, size.y - 4), Color("c08a2a"))
	draw_rect(Rect2(0, 0, w, size.y), Color("c08a2a"), false, 2.0)
	var x := marker() * w
	draw_line(Vector2(x, -4), Vector2(x, size.y + 4), Color("fff3d6"), 3.0)
