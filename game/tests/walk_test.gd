extends SceneTree
## Headless checks: godot --headless --path game -s tests/walk_test.gd
## Tap to walk up the stairs, walls stop the player, the road into the next chunk climbs the switchback.
var m
var n := 0
func _initialize():
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)

func walk(target: Vector2i, secs := 30.0) -> void:
	m.player.walk_to(target)
	for i in int(secs * 60):
		m.player.step(Vector2.ZERO, 1.0 / 60.0)
		if m.player.path.size() == 0:
			break

func _process(_d):
	n += 1
	if n < 3:
		return false
	var ok := true
	m.player.pos = Vector2(13.5, 18.5)
	m._on_moved()
	walk(Vector2i(5, 22))
	var a: bool = m.world.level(m.player.cell().x, m.player.cell().y) == 1 and m.player.pos.distance_to(Vector2(5.5, 22.5)) < 0.2
	print("up the stairs onto the lane: ", m.player.pos, " ", a)
	m.player.pos = Vector2(12.5, 16.5)
	for i in 120:
		m.player.step(Vector2(-1, 0), 1.0 / 60.0)
	var b: bool = m.player.pos.x > 11.0 and m.player.pos.x < 11.5
	print("west into the lane wall stops at the wall: ", m.player.pos, " ", b)
	m.player.pos = Vector2(22.5, 30.5)
	m._on_moved()
	walk(Vector2i(22, 32 + 13))
	var c: bool = m.world.level(m.player.cell().x, m.player.cell().y) == 1 and m.player.cell() == Vector2i(22, 45)
	print("up the switchback in the next chunk: ", m.player.pos, " ", c, " loaded ", m.loaded.size(), " chunks")
	walk(Vector2i(22, 32 + 26))
	m._on_moved()
	var d: bool = m.player.cell() == Vector2i(22, 58) and m.world.level(22, 58) == 0
	print("over the ridge and down again: ", m.player.pos, " ", d)
	ok = a and b and c and d
	print("PASS" if ok else "FAIL")
	quit(0 if ok else 1)
	return true
