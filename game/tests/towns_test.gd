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
	ok(_has(ru, "cliff") > 20 and _has(ru, "tube") == 3, "Ruby: the cone's wall and three open lava tubes")
	ok(_has(ru, "house", "", "ruby") >= 3 and _has(ru, "ladder", "the old mine") == 1 and _has(ru, "npc", "Philip Tank") == 1, "Ruby: ledge homes, the mine mouth, Philip Tank")
	ok(ru.standable(ChunkData.PATH_X, 0) and ru.standable(ChunkData.PATH_X, ChunkData.PATH_Y), "Ruby: the road in reaches the floor")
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
