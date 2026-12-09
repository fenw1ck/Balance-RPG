extends Node2D
## The player: walks in tile space (1 tile = 1 m) at 4 tiles a second (the agreed starting speed;
## walking stick upgrades raise it). Moves by joystick or keys, or follows a path after a tap.
## Levels change only on stairs; the sea and solid things block the way.

signal moved

const RADIUS := 0.3

var world: World
var pos := Vector2(13.5, 18.5)  # starts on the Good Road waterfront, chunk (0, 0)  # tile coordinates of the feet
var speed := 4.0                # tiles a second
var path: PackedVector2Array = []
var astar := AStar2D.new()


func _ready() -> void:
	_place()


static func pid(x: int, y: int) -> int:
	return (x + 4096) * 8192 + (y + 4096)


## The walkable graph over the loaded chunks, for tap to walk (rebuilt when chunks load).
func build_paths(loaded: Array) -> void:
	astar.clear()
	var N := ChunkData.N
	for c in loaded:
		for y in range(c.y * N, c.y * N + N):
			for x in range(c.x * N, c.x * N + N):
				if world.standable(x, y):
					astar.add_point(pid(x, y), Vector2(x + 0.5, y + 0.5))
	for c in loaded:
		for y in range(c.y * N, c.y * N + N):
			for x in range(c.x * N, c.x * N + N):
				if not astar.has_point(pid(x, y)):
					continue
				for o in [Vector2i(1, 0), Vector2i(0, 1)]:
					var b: Vector2i = Vector2i(x, y) + o
					if astar.has_point(pid(b.x, b.y)) and world.can_step(Vector2i(x, y), b) and world.can_step(b, Vector2i(x, y)):
						astar.connect_points(pid(x, y), pid(b.x, b.y))


## Walk to a tile by the shortest path (tap to walk).
func walk_to(target: Vector2i) -> void:
	if not astar.has_point(pid(target.x, target.y)):
		return
	var here := cell()
	if not astar.has_point(pid(here.x, here.y)):
		return
	var p := astar.get_point_path(pid(here.x, here.y), pid(target.x, target.y))
	if p.size() > 0:
		path = p.slice(1)


func cell() -> Vector2i:
	return Vector2i(int(floor(pos.x)), int(floor(pos.y)))


func height() -> float:
	return world.height_at(pos)


## One frame of walking: dir is in tile space (length up to 1); dir = 0 follows the path, if any.
func step(dir: Vector2, delta: float) -> void:
	if dir.length() > 0.05:
		path = PackedVector2Array()
	elif path.size() > 0:
		var to := path[0] - pos
		if to.length() < 0.08:
			path = path.slice(1)
			return
		dir = to.normalized()
	else:
		return
	var move := dir.limit_length(1.0) * speed * delta
	_try(Vector2(move.x, 0))
	_try(Vector2(0, move.y))
	_place()
	moved.emit()


func _try(m: Vector2) -> void:
	var n := pos + m
	var probe := n + m.sign() * RADIUS
	var a := cell()
	var b := Vector2i(int(floor(probe.x)), int(floor(probe.y)))
	if b == a or world.can_step(a, b):
		var c := Vector2i(int(floor(n.x)), int(floor(n.y)))
		if c == a or world.can_step(a, c):
			pos = n


func _place() -> void:
	# The node sits at the front corner of the player's footprint, for Y-sorting with the things.
	position = Iso.to_screen(pos.x + RADIUS, pos.y + RADIUS, 0)
	queue_redraw()


func _draw() -> void:
	var b := Iso.to_screen(pos.x, pos.y, height()) - position
	var hh := 1.7 * Iso.LH
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(b + Vector2(cos(a) * 6.0, -hh * 0.42 + sin(a) * hh * 0.38))
	draw_colored_polygon(body, Color("e6b54a"))
	body.append(body[0])
	draw_polyline(body, Color("120c06"), 1.0, true)
	draw_circle(b + Vector2(0, -hh * 0.88), 5.0, Color("e6b54a"))
	draw_arc(b + Vector2(0, -hh * 0.88), 5.0, 0, TAU, 20, Color("120c06"), 1.0, true)
