extends SceneTree
## Headless checks: godot --headless --path game -s tests/walk_test.gd
## Tap to walk up the stairs, walls stop the player, the road climbs the switchback, the road joins up
## chunk to chunk all the way to the Capital's gate, and the lane reaches Bud's farm.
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
	m.player.pos = Vector2(22.5, 62.5)
	m._on_moved()
	walk(Vector2i(22, 64 + 13))
	var c: bool = m.world.level(m.player.cell().x, m.player.cell().y) == 1 and m.player.cell() == Vector2i(22, 77)
	print("up the switchback in the next chunk: ", m.player.pos, " ", c, " loaded ", m.loaded.size(), " chunks")
	walk(Vector2i(22, 64 + 26))
	m._on_moved()
	var d: bool = m.player.cell() == Vector2i(22, 90) and m.world.level(22, 90) == 0
	print("over the ridge and down again: ", m.player.pos, " ", d)
	# the road: every chunk's exit meets the next chunk's entry, and both edge tiles can be stood on
	var w: World = m.world
	var joined := true
	var tiles := 0
	for k in w.road_list.size():
		var cc: Vector2i = w.road_list[k]
		var r: Dictionary = w.road[cc]
		var ch: ChunkData = w.get_chunk(cc)
		for y in ChunkData.N:
			for x in ChunkData.N:
				if ch.tiles[y][x] in ["path", "stairs", "bridge", "stones"]:
					tiles += 1
		var pin := ChunkData.edge_point(r.in)
		if not ch.standable(pin.x, pin.y):
			joined = false
			print("  blocked entry at ", cc, " ", r.piece)
		if r.out != Vector2i.ZERO and k + 1 == w.road_list.size():
			if w.towns.get("Capital") != cc + r.out:      # the gate opens onto the Capital's square
				joined = false
				print("  the gate leads nowhere at ", cc)
		elif r.out != Vector2i.ZERO:
			var nxt: Vector2i = w.road_list[k + 1]
			if nxt != cc + r.out or w.road[nxt].in != -r.out:
				joined = false
				print("  break after ", cc)
			var pout := ChunkData.edge_point(r.out)
			if not ch.standable(pout.x, pout.y):
				joined = false
				print("  blocked exit at ", cc, " ", r.piece)
	var last: ChunkData = w.get_chunk(w.road_list[-1])
	var e: bool = joined and last.piece == "the Capital's outer gate"
	print("road joined to the Capital's gate: ", w.road_list.size(), " chunks, about ", tiles, " tiles of road: ", e)
	w.forget_far([])
	m.player.pos = Vector2(22.5, 40.5)
	m._on_moved()
	walk(Vector2i(32 + 13, 32 + 7), 60.0)
	var f: bool = m.player.cell() == Vector2i(45, 39)
	print("the lane to Bud's farm: ", m.player.pos, " ", f)
	# at 2 frames a second a tapped walk still arrives and stops (11 Dec 2026: it used to overshoot each
	# corner and walk back and forth for ever)
	m.player.walk_to(Vector2i(22, 40))
	for i in 40:
		m.player.step(Vector2.ZERO, 0.5)
	var g: bool = m.player.path.size() == 0 and m.player.pos.distance_to(Vector2(22.5, 40.5)) < 0.05
	print("a tapped walk at 2 fps arrives and stops: ", m.player.pos, " ", g)
	ok = a and b and c and d and e and f and g
	print("PASS" if ok else "FAIL")
	quit(0 if ok else 1)
	return true
