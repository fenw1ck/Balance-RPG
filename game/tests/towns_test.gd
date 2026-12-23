extends SceneTree
## Headless check: godot --headless --path game -s tests/towns_test.gd
## Cotyledon, Acorn and Ruby from their notes (owner, 17 Dec 2026; docs/world.md, Buildings), and Crystal's
## supplies that send you there: ash runners from Acorn's carpenter, a steel brake claw from Ruby's smith.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _has(c: ChunkData, kind: String, name := "", style := "") -> int:
	var n := 0
	for t in c.things:
		if t.kind == kind and (name == "" or String(t.name).contains(name)) and (style == "" or t.get("style", "") == style):
			n += 1
	return n


func _initialize():
	var ex := [Vector2i(0, -1), Vector2i(0, 1)]
	var co := ChunkData.town("Cotyledon", 11, ex)
	ok(_has(co, "house", "", "cotyledon") >= 3, "Cotyledon: hanging-garden houses (%d)" % _has(co, "house", "", "cotyledon"))
	var fields := 0
	for row in co.tiles:
		fields += row.count("field")
	ok(fields > 60, "Cotyledon: its fields (%d tiles)" % fields)
	var ac := ChunkData.town("Acorn", 12, [Vector2i(0, 1)])
	ok(_has(ac, "bigtree") == 1 and _has(ac, "npc", "Walter Log") == 1, "Acorn: the great tree and Walter Log, the carpenter")
	ok(_has(ac, "tree", "old-growth") > 10, "Acorn: old-growth forest round it")
	var ru := ChunkData.town("Ruby", 13, ex)
	ok(_has(ru, "cliff") > 20 and _has(ru, "tube", "open to everyone") == 3 and _has(ru, "tube", "boarded") == 3, "Ruby: the cone's wall, three open lava tubes and three boarded")
	# Ruby for 3D (owner, 22 Dec 2026): homes on three heights of the inner wall, steep lanes up, sections
	var heights := {}
	for t in ru.things:
		if t.kind == "house" and t.name == "ledge home":
			heights[int(t.level)] = true
	ok(heights.has(1) and heights.has(2) and heights.has(3), "Ruby: ledge homes on all three heights of the inner wall")
	ok(ru.stairs.size() >= 8, "Ruby: steep lanes of stairs up the ledges (%d steps)" % ru.stairs.size())
	ok(_has(ru, "rock", "stalagmite") >= 10, "Ruby: stalagmites break the village into sections")
	ok(ru.kind(1, 1) == "gravel" and ru.kind(16, 16) != "gravel", "Ruby: gravel outside, stone inside")
	ok(_has(ru, "house", "", "ruby") >= 3 and _has(ru, "ladder", "the old mine") == 1 and _has(ru, "npc", "Philip Tank") == 1, "Ruby: ledge homes, the mine mouth, Philip Tank")
	ok(ru.standable(ChunkData.PATH_X, 0) and ru.standable(ChunkData.PATH_X, ChunkData.PATH_Y), "Ruby: the road in reaches the floor")
	# the rings and the rides
	ok(_has(co, "ring") == 1 and _has(ac, "ring") == 1 and _has(ru, "ring") == 1, "a ring in each town (fast travel arrives there)")
	var lands := true
	for t in ru.things + ac.things:
		if t.kind in ["tube", "zipline"] and not t.get("closed", false):
			var go: Array = t.go
			var c: ChunkData = ru if t.kind == "tube" else ac
			if not c.standable(int(t.x + go[0]), int(t.y + go[1])):
				print("  no landing: ", t.kind, " at ", t.x + go[0], ",", t.y + go[1], " tile ", c.tiles[int(t.y + go[1])][int(t.x + go[0])])
				lands = false
	ok(lands and _has(ac, "zipline") == 1, "the lava tubes and the zip line land on open ground")
	var built: Array = load("res://scripts/worldmap.gd").BUILT
	ok(built.has("Ruby") and built.has("Acorn") and built.has("Cotyledon"), "the map offers their rings")
	# the supplies
	var g = GameState.g()
	Expedition.reset()
	g.money = 500
	ok(Expedition.build_sled().contains("Ash runners"), "the sled needs ash runners and a brake claw")
	g.quests.start(Supplies.QUEST)
	ok(Supplies.talk("Walter Log")[1][0][1] == "buy:Walter Log", "Walter Log offers the runners")
	ok(Supplies.buy("Walter Log") == "" and Expedition.count("Ash runners") == 2 and g.money == 410, "ash runners bought (2 for $ 90)")
	ok(Supplies.buy("Philip Tank") == "" and Expedition.count("Steel brake claw") == 1, "the brake claw forged")
	ok(int(g.quests.step[Supplies.QUEST]) == 2, "the quest: on to Ken's workbench")
	Expedition.add("Birch poles", 6)
	Expedition.add("Rawhide lashing", 4)
	ok(Expedition.build_sled() == "" and g.quests.is_done(Supplies.QUEST), "the sled built: supplies quest done")
	Expedition.reset()
	print("towns: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
