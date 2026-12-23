extends SceneTree
## Headless check: godot --headless --path game -s tests/towns3d_more_test.gd
## Good Road, Crystal and Bird in 3D from the owner's notes (docs/world.md): Good Road's run-down, well-insulated
## homes (seaweed thatch weighed with stones, stuffing in the gaps) and tarred net sheds roofed with upturned
## boats; Crystal's A-frames in a row on the flood wall; Bird's six carved apartments, four moor houses, the
## dock's fish shop with four boats, and the one ladder to the waterline; Tidal's ships on stilts; Basket's porch
## houses far apart and its store street.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var c := ChunkData.town("Crystal", 3, [Vector2i(0, 1)])
	var aframes := c.things.filter(func(t): return t.kind == "house" and t.get("style", "") == "aframe")
	ok(aframes.size() >= 5, "Crystal: a row of A-frames (%d)" % aframes.size())
	ok(aframes.all(func(t): return t.y == ChunkData.CRYSTAL_QUAY + 3), "Crystal: all in one row along the flood wall")
	ok(c.tiles[0][4] == "sea" and c.tiles[ChunkData.CRYSTAL_QUAY][4] == "stones", "Crystal: the sea, then the wall's top")
	ok(c.things.any(func(t): return t.kind == "way"), "Crystal: the way into Ken's yard")
	var shack := GoodRoad3D.shack(8.0, 7.0, 3.6, 4, true)
	var stones := 0
	var stuffing := 0
	for m in shack.get_children():
		if m is MeshInstance3D and m.mesh is SphereMesh:
			var col: Color = (m as MeshInstance3D).material_override.albedo_color
			if col.is_equal_approx(GoodRoad3D.STONE):
				stones += 1
			elif col.is_equal_approx(GoodRoad3D.STUFFING):
				stuffing += 1
	ok(shack.get_node_or_null("Walls") != null, "Good Road: a home")
	ok(stones >= 6, "Good Road: rope over the thatch weighed with stones (%d)" % stones)
	ok(stuffing >= 6, "Good Road: stuffing poking from the gaps (%d)" % stuffing)
	ok(GoodRoad3D.net_shed(4.0, 4.0, 3.4, 1).get_node_or_null("Walls") != null, "Good Road: a tarred net shed")
	var bird := Bird3D.town()
	var flats := 0
	var moor := 0
	for k in bird.get_children():
		if String(k.name).begins_with("Apartment"):
			flats += 1
		if String(k.name).begins_with("Moor house"):
			moor += 1
	ok(flats == 6, "Bird: six apartments carved into the cliff (%d)" % flats)
	ok(moor == 4, "Bird: four houses on the moor (%d)" % moor)
	ok(bird.find_child("Tourist stairs", true, false) != null, "Bird: the tourist stairs")
	bird.free()
	var tidal := Tidal3D.town()
	var ships := tidal.get_children().filter(func(k): return String(k.name).begins_with("Ship home"))
	ok(ships.size() == 5, "Tidal: ships lived in over the estuary (%d)" % ships.size())
	ok(ships.all(func(s): return s.get_node("Walls").position.y >= Tidal3D.STILTS), "Tidal: every hull up on stilts (floods pass underneath)")
	tidal.free()
	var basket := Basket3D.town()
	var porch := basket.get_children().filter(func(k): return String(k.name).begins_with("Porch house"))
	ok(porch.size() == 4, "Basket: porch houses far apart (%d)" % porch.size())
	var far := 1e9
	for i in porch.size():
		for j in range(i + 1, porch.size()):
			far = minf(far, (porch[i] as Node3D).position.distance_to((porch[j] as Node3D).position))
	ok(far > 30.0, "Basket: neighbours a long walk apart (nearest %.0f m)" % far)
	var street := basket.get_node_or_null("Store street")
	ok(street != null and street.get_children().filter(func(k): return k.find_child("Walls", false, false) != null).size() >= 4, "Basket: the store street's false fronts")
	basket.free()
	shack.free()
	Practice.mode = "world3d:town:Crystal"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d) -> bool:
	n += 1
	if n < 3:
		return false
	var cc: Vector2i = w.world.towns["Crystal"]
	var ch: Node = w.built.get(cc)
	ok(ch != null and ch.get_node_or_null("CrystalTown/FloodWall") != null, "Crystal in 3D: the flood wall")
	ok(ch != null and ch.get_node_or_null("Crystal home 1") != null, "Crystal in 3D: an A-frame")
	print("towns3d_more: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
