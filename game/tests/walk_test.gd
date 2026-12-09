extends SceneTree
## Headless checks: godot --headless --path game -s tests/walk_test.gd (tap to walk up the stairs; walls stop the player).
var m
var n := 0
func _initialize():
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
func _process(_d):
	n += 1
	if n < 3:
		return false
	# tap to walk: from the beach-side grass up the stairs onto the raised lane
	m.player.pos = Vector2(13.5, 18.5)
	m.player.walk_to(Vector2i(5, 22))
	print("path points: ", m.player.path.size())
	for i in 600:
		m.player.step(Vector2.ZERO, 1.0 / 60.0)
	var ok1: bool = m.chunk.level(m.player.cell().x, m.player.cell().y) == 1 and m.player.pos.distance_to(Vector2(5.5, 22.5)) < 0.2
	print("arrived at ", m.player.pos, " level ", m.chunk.level(m.player.cell().x, m.player.cell().y), " in ", 600 / 60.0, " s or less")
	# walls: walking straight west into the lane wall must stop at the wall
	m.player.pos = Vector2(12.5, 16.5)
	for i in 120:
		m.player.step(Vector2(-1, 0), 1.0 / 60.0)
	var ok2: bool = m.player.pos.x > 11.0 and m.player.pos.x < 11.5
	print("west into the wall: stopped at ", m.player.pos)
	print("PASS" if ok1 and ok2 else "FAIL")
	quit(0 if ok1 and ok2 else 1)
	return true
