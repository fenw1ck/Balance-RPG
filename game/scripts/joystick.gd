extends Control
## The on-screen joystick for phones (agreed: joystick plus tap to walk). Drag anywhere inside
## its circle; the knob's offset is the walking direction on screen, from 0 to 1.

signal changed(v: Vector2)

const R := 70.0
var value := Vector2.ZERO
var finger := -1


func _ready() -> void:
	custom_minimum_size = Vector2(R * 2, R * 2)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and finger == -1:
			finger = e.index
			_move_knob(e.position)
		elif not e.pressed and e.index == finger:
			finger = -1
			_move_knob(Vector2(R, R))
		accept_event()
	elif e is InputEventScreenDrag and e.index == finger:
		_move_knob(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_move_knob(e.position if e.pressed else Vector2(R, R))
		finger = -2 if e.pressed else -1
		accept_event()
	elif e is InputEventMouseMotion and finger == -2:
		_move_knob(e.position)
		accept_event()


func _move_knob(p: Vector2) -> void:
	value = ((p - Vector2(R, R)) / R).limit_length(1.0)
	changed.emit(value)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(R, R), R, Color(0.08, 0.05, 0.03, 0.45))
	draw_arc(Vector2(R, R), R, 0, TAU, 48, Color("c08a2a"), 2.0, true)
	draw_circle(Vector2(R, R) + value * R * 0.6, R * 0.38, Color(0.75, 0.54, 0.16, 0.85))
