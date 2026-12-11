extends SceneTree
## Plant actions at Bud's farm (scripts/plant_use.gd; Art-Assets wireframes section 18): forage keeps
## half and regrows, harvest sweeps a row (pick-again crops go back a stage, one-time crops leave bare
## soil), chop needs the axe and leaves a stump that resprouts, plant uses a seed packet, archive
## records each species once. Also: every usable plant at the farm is in the farm chunk.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var u := PlantUse.new()
	var farm := ChunkData.buds_farm()
	var sps := {}
	for t in farm.things:
		if t.has("sp"):
			sps[t.sp] = sps.get(t.sp, 0) + 1
	check(sps.get("blueberry", 0) == 4 and sps.get("birch", 0) == 5 and sps.has("pea") and sps.has("nasturtium"),
		"Bud's farm has blueberries, birches, a pea and a nasturtium: %s" % sps)

	# forage: 6 berries, picks stop at half; back to full after the regrow days
	var b := Vector2i(60, 36)
	var picked := 0
	while u.action(b, "blueberry", 0) == "Forage" and picked < 20:
		u.use(b, "blueberry", 0)
		picked += 1
	check(picked == 3 and u.left(b, "blueberry", 0) == 3, "forage takes 3 of 6 and keeps half (took %d)" % picked)
	check(u.count("Wild blueberries") == 3, "3 blueberries in the bag")
	check(u.left(b, "blueberry", 4) == 6 and u.action(b, "blueberry", 4) == "Forage", "the patch is full again 4 days later")

	# plant: carrots in a row, ripe after 9 days, one sweep harvests the row and leaves bare soil
	u.give("Carrot seeds", "Crops and forage", 3)
	var row: Array = []
	for x in 3:
		var at := Vector2i(36 + x, 52)
		check(u.plant(at, 0) != "", "planted a carrot at %s" % at)
		row.append(at)
	check(u.count("Carrot seeds") == 0, "the seed packets are used up")
	check(u.stage(row[0], "carrot", 0) == "seedling" and u.stage(row[0], "carrot", 5) == "growing", "carrots grow")
	check(u.action(row[0], "carrot", 9) == "Harvest", "carrots are ripe on day 9")
	var said := u.use(row[0], "carrot", 9, [row[1], row[2]])
	check(u.count("Carrots") == 3 and u.planted.is_empty(), "one sweep: +3 carrots and bare soil (%s)" % said)

	# harvest again: the pea goes back a stage and fruits again; left too long gives less
	var p := Vector2i(50, 44)
	check(u.action(p, "pea", 0) == "Harvest", "Bud's pea is ripe at the start")
	u.use(p, "pea", 0)
	check(u.count("Peas") == 4 and u.stage(p, "pea", 0) == "growing", "+4 peas; the pea goes back to growing")
	check(u.stage(p, "pea", 4) == "ripe" and u.stage(p, "pea", 9) == "past", "ripe again on day 4, past by day 9")
	u.use(p, "pea", 9)
	check(u.count("Peas") == 6, "past peas give half (+2)")

	# cut: needs the axe; three strokes; a stump that resprouts in 28 days
	var t := Vector2i(35, 38)
	check(u.action(t, "birch", 0) == "", "no axe, no Chop")
	u.give("Axe", "Tools", 1)
	check(u.action(t, "birch", 0) == "Chop", "with the axe: Chop")
	for k in 3:
		said = u.use(t, "birch", 0)
	check(said.begins_with("Timber") and u.count("Birch logs") == 3, "three strokes fell it: %s" % said)
	check(u.stage(t, "birch", 10) == "stump" and u.stage(t, "birch", 28) == "ripe", "a stump, grown back in 28 days")

	# archive: once per species, and the ring stops being gold
	check(u.ring(b, "blueberry", 0) == Color("ffd27a"), "unrecorded plants ring gold")
	check(u.sample("blueberry") != "" and u.sample("blueberry") == "", "one sample per species")
	check(u.ring(b, "blueberry", 4) == Color("7fe07a"), "recorded and ripe: green")

	# the storage rule: a plant's state is a few numbers
	var biggest := 0
	for k in u.state:
		biggest = maxi(biggest, var_to_bytes(u.state[k]).size())
	check(biggest <= 128, "each plant's saved state is small (%d bytes at most)" % biggest)

	print("plant actions: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
