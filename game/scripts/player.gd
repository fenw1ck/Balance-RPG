extends Node2D
## The player: walks in tile space (1 tile = 1 m) at 4 tiles a second (the agreed starting speed;
## walking stick upgrades raise it). Moves by joystick or keys, or follows a path after a tap.
## Levels change only on stairs; the sea and solid things block the way.

signal moved

const RADIUS := 0.3

var world: World
var pos := Vector2(13.5, 18.5)  # starts on the Good Road waterfront, chunk (0, 0)  # tile coordinates of the feet
var speed := 8.0                # tiles a second: double while we develop (owner, 9 Dec 2026); the game's pace is measured at 4
var path: PackedVector2Array = []
var astar := AStar2D.new()


func _ready() -> void:
	_place()


static func pid(x: int, y: int) -> int:
	return (x + 4096) * 8192 + (y + 4096)


## The walkable graph over the loaded chunks, for tap to walk. Kept up to date a chunk at a time
## (9 Dec 2026: rebuilding it whole cost a third of a second at every chunk border).
var path_chunks: Array = []
var path_want: Array = []


## Say which chunks the graph should cover; forgotten chunks leave at once, new ones are added by
## build_some() a few rows a frame, or all at once when a tap needs them.
func build_paths(loaded: Array, now := false) -> void:
	path_want = loaded.duplicate()
	for c in path_chunks.duplicate():
		if not loaded.has(c):
			_drop_chunk_paths(c)
	if job_c != NO_JOB and not loaded.has(job_c):  # half built and no longer wanted
		_drop_chunk_paths(job_c)
		job_c = NO_JOB
	if now:
		while build_some():
			pass


## Work on the graph for up to budget_ms (11 Dec 2026, G0: a whole chunk in one frame took 36 ms and
## stalled every walk into a new area). budget_ms < 0 finishes the chunk. Returns false when nothing is missing.
const NO_JOB := Vector2i(-999999, -999999)
var job_c := NO_JOB
var job_links := false
var job_y := 0


func build_some(budget_ms := -1.0) -> bool:
	if job_c == NO_JOB:
		for c in path_want:
			if not path_chunks.has(c):
				job_c = c
				job_links = false
				job_y = c.y * ChunkData.N
				break
		if job_c == NO_JOB:
			return false
	var stop := Time.get_ticks_usec() + int(budget_ms * 1000.0)
	var N := ChunkData.N
	var c := job_c
	while true:
		if not job_links:
			for x in range(c.x * N, c.x * N + N):
				if world.standable(x, job_y):
					astar.add_point(pid(x, job_y), Vector2(x + 0.5, job_y + 0.5))
		else:
			_link_row(c, job_y)
		job_y += 1
		if job_y >= c.y * N + N:
			if job_links:
				path_chunks.append(c)
				job_c = NO_JOB
				return true
			job_links = true
			job_y = c.y * N
		if budget_ms >= 0.0 and Time.get_ticks_usec() >= stop:
			return true
	return true


func _add_chunk_paths(c: Vector2i) -> void:  # the whole chunk at once (tests)
	job_c = c
	job_links = false
	job_y = c.y * ChunkData.N
	build_some()


func _link_row(c: Vector2i, y: int) -> void:
	var N := ChunkData.N
	for x in range(c.x * N, c.x * N + N):
		if not astar.has_point(pid(x, y)):
			continue
		var a := Vector2i(x, y)
		for o in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var b: Vector2i = a + o
			var inside := b.x >= c.x * N and b.x < c.x * N + N and b.y >= c.y * N and b.y < c.y * N + N
			if inside and (o.x < 0 or o.y < 0):
				continue  # inside the chunk, each pair once
			if astar.has_point(pid(b.x, b.y)) and world.can_step(a, b) and world.can_step(b, a):
				astar.connect_points(pid(x, y), pid(b.x, b.y))


func _drop_chunk_paths(c: Vector2i) -> void:
	path_chunks.erase(c)
	var N := ChunkData.N
	for y in range(c.y * N, c.y * N + N):
		for x in range(c.x * N, c.x * N + N):
			if astar.has_point(pid(x, y)):
				astar.remove_point(pid(x, y))


## Walk to a tile by the shortest path (tap to walk).
func walk_to(target: Vector2i) -> void:
	build_paths(path_want, true)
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


## The drawn height: it follows the ground, except up and down walls with Climbing rope, where the
## player climbs hand over hand on a rope (about 1.5 m a second) instead of popping up.
var cape := Color("b8402e")  # chosen at the new-game screen; skill patches will go on it
var vis_h := 0.0
var climbing := false
const CLIMB_SPEED := 1.5


func height() -> float:
	return vis_h


func _process(delta: float) -> void:
	if climbing:
		var target := world.height_at(pos)
		vis_h = move_toward(vis_h, target, CLIMB_SPEED * delta)
		if absf(vis_h - target) < 0.01:
			climbing = false
		queue_redraw()
		moved.emit()


## One frame of walking: dir is in tile space (length up to 1); dir = 0 follows the path, if any.
func step(dir: Vector2, delta: float) -> void:
	if climbing:  # hands on the rope: no walking until the top (or the bottom)
		return
	delta = minf(delta, 0.1)  # a slow frame never throws the player far
	var move := Vector2.ZERO
	if dir.length() > 0.05:
		path = PackedVector2Array()
		move = dir.limit_length(1.0) * speed * delta
	elif path.size() > 0:
		# Follow the path by distance, never past a corner (11 Dec 2026: at a low frame rate a step was
		# longer than the gap for "arrived", so the player overshot and walked back and forth for ever).
		var budget := speed * delta
		var at := pos
		while path.size() > 0 and budget > 0.0:
			var to := path[0] - at
			if to.length() <= budget:
				budget -= to.length()
				at = path[0]
				path = path.slice(1)
			else:
				at += to.normalized() * budget
				budget = 0.0
		move = at - pos
		if move.length() < 0.0001:
			return
	else:
		return
	var h_before := world.height_at(pos)
	var c_before := cell()
	_try(Vector2(move.x, 0))
	_try(Vector2(0, move.y))
	var c_after := cell()
	if c_after != c_before and world.level(c_after.x, c_after.y) != world.level(c_before.x, c_before.y) \
			and world.stair_dir(c_after.x, c_after.y) == Vector2i.ZERO and world.stair_dir(c_before.x, c_before.y) == Vector2i.ZERO:
		climbing = true  # stepped over a wall, not up stairs: climb it
		vis_h = h_before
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
	if not climbing:
		vis_h = world.height_at(pos)
	queue_redraw()


func _draw() -> void:
	var b := Iso.to_screen(pos.x, pos.y, height()) - position
	if climbing:  # the rope, from the wall's top edge down past the player
		var top := Iso.to_screen(pos.x, pos.y, ceilf(world.height_at(pos) if world.height_at(pos) > vis_h else vis_h)) - position
		draw_line(top + Vector2(4, 0), b + Vector2(4, 8), Color("c8b89a"), 2.0)
	var hh := 1.7 * Iso.LH
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(b + Vector2(cos(a) * 6.0, -hh * 0.42 + sin(a) * hh * 0.38))
	var cp := PackedVector2Array([b + Vector2(-7, -hh * 0.72), b + Vector2(7, -hh * 0.72), b + Vector2(9, -hh * 0.1), b + Vector2(-9, -hh * 0.1)])
	draw_colored_polygon(cp, cape)  # the cape, behind
	draw_colored_polygon(body, Color("e6b54a"))
	body.append(body[0])
	draw_polyline(body, Color("120c06"), 1.0, true)
	draw_circle(b + Vector2(0, -hh * 0.88), 5.0, Color("e6b54a"))
	draw_arc(b + Vector2(0, -hh * 0.88), 5.0, 0, TAU, 20, Color("120c06"), 1.0, true)
