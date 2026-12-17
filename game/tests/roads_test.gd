extends SceneTree
## Headless check: godot --headless --path game -s tests/roads_test.gd
## Getting there by land (owner, 16 Dec 2026): past the Capital the roads run as the world map draws them,
## to Cotyledon and on to Acorn, and to Ruby and on to Crystal (whose supplies send you to Acorn and Ruby).
## Each town has a square where its roads meet; Crystal's leads into Ken's yard.
var fails: Array = []
var m
var f := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var w := World.new()
	ok(["Capital", "Cotyledon", "Acorn", "Ruby", "Crystal"].all(func(t): return w.towns.has(t)), "a square for the Capital, Cotyledon, Acorn, Ruby and Crystal")
	for r in w.routes:
		var cells: Array = w.routes[r]
		var linked := true
		for i in range(1, cells.size()):
			if (cells[i] - cells[i - 1]).length_squared() != 1:
				linked = false
		for i in range(1, cells.size() - 1):
			var c: Vector2i = cells[i]
			if w.road[c].in != cells[i - 1] - c or w.road[c].out != cells[i + 1] - c:
				linked = false
		var ends: Array = String(r).split(" to ")
		ok(linked and cells[0] == w.towns[ends[0]] and cells[cells.size() - 1] == w.towns[ends[1]], "%s: %d chunks, unbroken from square to square" % [r, cells.size()])
	# the road's path runs on across each chunk edge
	var cells: Array = w.routes["Ruby to Crystal"]
	var joined := true
	for i in range(1, cells.size() - 2):
		var a := w.get_chunk(cells[i])
		var b := w.get_chunk(cells[i + 1])
		var d: Vector2i = cells[i + 1] - cells[i]
		var pa := ChunkData.edge_point(d)
		var pb := ChunkData.edge_point(-d)
		if a.kind(pa.x, pa.y) != "path" or b.kind(pb.x, pb.y) != "path":
			joined = false
	ok(joined, "the path runs on from chunk to chunk all the way to Crystal")
	var cr := w.get_chunk(w.towns["Crystal"])
	ok(cr.things.any(func(t): return t.kind == "way"), "Crystal's square has the way into Ken's yard")
	ok(w.get_chunk(w.towns["Capital"]).things.any(func(t): return t.kind == "rock" and String(t.name).contains("Cotyledon")), "the Capital's signpost names its roads")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _process(_d):
	f += 1
	if f == 4:
		var c: Vector2i = m.world.towns["Crystal"]
		var way: Dictionary = m.world.get_chunk(c).things.filter(func(t): return t.kind == "way")[0]
		m.player.pos = Vector2(c.x * ChunkData.N + way.x + 0.5, c.y * ChunkData.N + way.y + 1.5)
		m.player._place()
		m._on_moved()
	if f == 8:
		m._find_target()
		ok(m.worldmap.seen.has("Crystal"), "reaching Crystal by land clears it on the map")
		ok(m.use_btn.text == "Go into Crystal", "by the arch: Go into Crystal (%s)" % m.use_btn.text)
		print("roads: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
	return false
