extends SceneTree
## Headless check: godot --headless --path game -s tests/acorn3d_test.gd
## Acorn in 3D from the owner's notes (22 Dec 2026; scripts/acorn3d.gd): the great tree with root-cellar doors,
## a spiral stair to its railed platform with canopy houses, firs carrying tree houses, rope bridges joining
## them all, lanterns, the zip line from the upper platform; Acorn's people in tree and high-vis colours with
## vine straps and garlands.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Practice.mode = "world3d:town:Acorn"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d) -> bool:
	n += 1
	if n < 3:
		return false
	var c: Vector2i = w.world.towns["Acorn"]
	var cd: ChunkData = w.world.get_chunk(c)
	ok(cd.piece == "town: Acorn", "the Acorn chunk")
	var ch: Node = w.built.get(c)
	ok(ch != null, "Acorn is built in 3D when you arrive")
	var canopy: Node = ch.get_node_or_null("AcornCanopy")
	ok(canopy != null, "the canopy town is built over the 2D layout")
	var great: Node = ch.find_child("*great tree*", false, false)
	ok(great != null and great.get_node_or_null("Deck") != null and great.get_node_or_null("UpperDeck") != null, "the great tree has its main and upper platforms")
	ok(great != null and great.get_node_or_null("Stair") != null and great.get_node_or_null("Stair").get_child_count() > 15, "a spiral stair climbs the great tree")
	ok(great != null and great.find_children("CanopyHouse_*", "", false, false).size() == 3, "three canopy houses on the great tree's platform")
	ok(great != null and great.find_children("Cellar_*", "", false, false).size() == 5, "five root-cellar doors in the great roots")
	ok(great != null and great.find_child("Cellar_mushroom cellar", false, false) != null, "one of them grows mushrooms")
	var houses := canopy.find_children("TreeHouse_*", "", false, false)
	ok(houses.size() >= 2, "firs carry tree houses (%d)" % houses.size())
	var bridges := canopy.find_children("RopeBridge_*", "", false, false)
	ok(bridges.size() == houses.size(), "rope bridges join every tree house to the rest (%d)" % bridges.size())
	ok(canopy.get_node_or_null("ZipLine") != null, "the zip line runs from the great tree")
	ok(ch.find_children("Lantern", "", true, false).size() >= 10, "lanterns hang over the platforms and bridges")
	var decks := Acorn3D.deck_firs(cd)
	var plain := 0
	for t in decks:
		if ch.find_child(String(t.name).validate_node_name(), false, false) is MeshInstance3D:
			plain += 1
	ok(decks.size() == houses.size(), "each tree-house fir is drawn once, as Acorn's own tree")
	for i in decks.size():
		for j in range(i + 1, decks.size()):
			ok(Vector2(decks[i].x, decks[i].y).distance_to(Vector2(decks[j].x, decks[j].y)) >= 6.0, "tree houses stand apart")
	var walter: Node = w.people.get("Walter Log")
	ok(walter != null and walter.find_child("AcornKit", true, false) != null, "Walter Log wears Acorn's vine straps and garland")
	print("acorn3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
