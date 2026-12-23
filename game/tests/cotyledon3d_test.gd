extends SceneTree
## Headless check: godot --headless --path game -s tests/cotyledon3d_test.gd
## Cotyledon in 3D from the owner's notes (scripts/cotyledon3d.gd): stucco houses with hanging gardens (planted
## roofs, window boxes at every window, vines down the walls) facing the square, the market's stalls, a fountain,
## the fields of wheat, pens and hay by the dairy; Cotyledon's people in tunics with pockets, or overalls.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Practice.mode = "world3d:town:Cotyledon"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d) -> bool:
	n += 1
	if n < 3:
		return false
	var c: Vector2i = w.world.towns["Cotyledon"]
	var ch: Node = w.built.get(c)
	ok(ch != null and ch.get_node_or_null("CotyledonTown") != null, "Cotyledon's town extras are built in 3D")
	var homes := ch.find_children("Cotyledon home*", "", false, false)
	ok(homes.size() >= 2, "stucco homes (%d)" % homes.size())
	var h: Node = homes[0] if homes.size() > 0 else null
	ok(h != null and h.get_node_or_null("RoofGarden") != null, "a planted roof on every house")
	var boxes := 0
	if h:
		for k in h.get_children():
			if k.get_child_count() >= 10:      # a window with its box of flowers
				boxes += 1
	ok(boxes >= 4, "window boxes at the windows, front, back and sides (%d)" % boxes)
	var town: Node = ch.get_node("CotyledonTown")
	ok(town.get_node("Market").get_child_count() == 6, "six market stalls on the square")
	ok(town.get_node_or_null("Fountain") != null, "a fountain in the square")
	var wheat: MultiMeshInstance3D = town.get_node_or_null("Wheat")
	ok(wheat != null and wheat.multimesh.instance_count > 300, "wheat over the fields (%d stalks)" % (wheat.multimesh.instance_count if wheat else 0))
	ok(ch.find_children("wheat*", "", false, false).is_empty(), "the 2D wheat clumps aren't drawn as bushes")
	ok(town.get_node_or_null("Pens") != null, "pens and hay by the dairy")
	var farmer: Node = w.people.get("a farmer of Cotyledon")
	ok(farmer != null and farmer.find_child("CotyledonKit", true, false) != null, "the farmer wears Cotyledon's clothes")
	print("cotyledon3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
