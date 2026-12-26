extends SceneTree
## Headless check: godot --headless --path game -s tests/east_test.gd
## The eastern continent and the islands on the map (owner, 23 Dec 2026): the roads beyond the summer passage
## (Research Station to Basket, Basket to Bird and to Tidal, Tidal to Coldspot), Pirate's Cove on its island,
## the strait between the continents as sea, the passage's ice not crossable on foot, and every new town
## walkable from where its road comes in to its ring (fast travel), Bird's ledges by their stairs included.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func reach(w: World, from: Vector2i, to: Vector2i, chunk: Vector2i) -> bool:
	var lo := chunk * ChunkData.N
	var seen := {from: true}
	var q := [from]
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		if p == to:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if n.x < lo.x or n.y < lo.y or n.x >= lo.x + ChunkData.N or n.y >= lo.y + ChunkData.N or seen.has(n):
				continue
			if w.can_step(p, n):
				seen[n] = true
				q.append(n)
	return false


func _initialize():
	var w := World.new()
	for t in ["Research Station", "Basket", "Bird", "Tidal", "Coldspot", "Pirate's Cove"]:
		ok(w.towns.has(t), "%s is on the map" % t)
	for r in ["Research Station to Basket", "Basket to Bird", "Basket to Tidal", "Tidal to Coldspot"]:
		ok(w.routes.has(r) and w.routes[r].size() > 5, "the road %s" % r)
	for t in ["Basket", "Bird", "Tidal", "Coldspot", "Research Station"]:
		var c: Vector2i = w.towns[t]
		var ring := c * ChunkData.N + ChunkData.RING_AT + Vector2i(0, -1)
		for d in w.town_exits(c):
			var e: Vector2i = c * ChunkData.N + ChunkData.edge_point(d)
			ok(reach(w, e, ring, c), "%s: from its road %s to its ring on foot" % [t, d])
	var pc: Vector2i = w.towns["Pirate's Cove"]
	ok(w.town_exits(pc).is_empty(), "Pirate's Cove: no road (by sea only)")
	var sea := 0
	for x in range(14, 30, 3):
		var cd: ChunkData = w.get_chunk(Vector2i(x, 80))
		sea += 1 if cd != null and cd.piece == "sea" else 0
	ok(sea >= 3, "the strait between the continents is sea (%d of 6 chunks)" % sea)
	var cr: Vector2i = w.towns["Crystal"]
	var st: Vector2i = w.towns["Research Station"]
	var ice := 0
	for x in range(cr.x + 3, st.x - 2):
		var cd: ChunkData = w.get_chunk(Vector2i(x, cr.y))
		ice += 1 if cd != null and cd.piece == "the passage ice" else 0
	ok(ice > 0, "the summer passage's ice between Crystal and the station (%d chunks)" % ice)
	var bd: ChunkData = w.get_chunk(w.towns["Bird"])
	ok(bd.things.filter(func(t): return t.kind == "flat").size() == 6, "Bird: six homes carved into the cliff")
	ok(bd.things.filter(func(t): return t.kind == "house" and t.get("style", "") == "moor").size() == 4, "Bird: four moor houses")
	ok(bd.levels[6][4] > bd.levels[22][4], "Bird: the moor stands above the dock")
	var bc: Vector2i = w.towns["Bird"]
	ok(reach(w, bc * ChunkData.N + ChunkData.RING_AT + Vector2i(0, -1), bc * ChunkData.N + Vector2i(14, 23), bc), "Bird: down the stairs from the ring to the dock")
	ok(reach(w, bc * ChunkData.N + Vector2i(14, 23), bc * ChunkData.N + Vector2i(10, 8), bc), "Bird: up from the dock to the moor")
	print("east: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
