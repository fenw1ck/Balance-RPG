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
	while u.action(b, "blueberry", 30) == "Forage" and picked < 20:
		u.use(b, "blueberry", 30)
		picked += 1
	check(picked == 3 and u.left(b, "blueberry", 30) == 3, "forage (summer) takes 3 of 6 and keeps half (took %d)" % picked)
	check(u.count("Wild blueberries") == 3, "3 blueberries in the bag")
	check(u.left(b, "blueberry", 34) == 6 and u.action(b, "blueberry", 34) == "Forage", "the patch is full again 4 days later")

	# plant: carrots in a row, ripe after 9 days, one sweep harvests the row and leaves bare soil
	u.give("Carrot seeds", "Crops and forage", 3)
	var row: Array = []
	for x in 3:
		var at := Vector2i(36 + x, 52)
		check(u.plant(at, 0) != "", "planted a carrot at %s" % at)
		row.append(at)
	check(u.count("Carrot seeds") == 0, "the seed packets are used up")
	check(u.action(row[0], "carrot", 0) == "", "no watering can: nothing to do")
	u.give("Watering can", "Tools", 1)
	check(u.action(row[0], "carrot", 0) == "Water", "with a can: Water")
	# water every day but day 3: nine watered days by day 10
	for dday in range(0, 11):
		if dday != 3:
			for at in row:
				if u.action(at, "carrot", dday) == "Water":
					u.use(at, "carrot", dday)
		u.new_day(dday + 1)
		if dday == 5:
			check(u.stage(row[0], "carrot", dday + 1) == "growing", "carrots grow on watered days")
	check(u.action(row[0], "carrot", 10) == "Harvest", "ripe after nine watered days (a dry day costs a day)")
	var said := u.use(row[0], "carrot", 10, [row[1], row[2]])
	check(u.count("Carrots") == 3 and u.planted.is_empty(), "one sweep: +3 carrots and bare soil (%s)" % said)

	# seasons: no peas in summer; blueberries only in summer and fall; crops die at the first winter day
	u.give("Pea seeds", "Crops and forage", 1)
	check(u.plant(Vector2i(40, 52), 30).contains("won't grow in summer"), "peas won't sow in summer")
	check(u.plant(Vector2i(40, 52), 60) == "Planted garden pea", "peas sow in fall")
	check(u.stage(Vector2i(40, 52), "pea", 84) == "dead" and u.action(Vector2i(40, 52), "pea", 84) == "Clear", "winter kills it; Clear")
	u.use(Vector2i(40, 52), "pea", 84)
	check(not u.planted.has(Vector2i(40, 52)), "cleared")
	var b2 := Vector2i(61, 37)
	check(u.action(b2, "blueberry", 0) == "" and u.action(b2, "blueberry", 30) == "Forage", "blueberries: none in spring, ripe in summer")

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
	check(u.ring(b, "blueberry", 34) == Color("7fe07a"), "recorded and ripe: green")

	# the storage rule: a plant's state is a few numbers
	var biggest := 0
	for k in u.state:
		biggest = maxi(biggest, var_to_bytes(u.state[k]).size())
	check(biggest <= 128, "each plant's saved state is small (%d bytes at most)" % biggest)

	# the timing bar: a strike in the gold zone is good, outside it is a glancing blow
	var tb = load("res://scripts/timing_bar.gd").new()
	var got: Array = []
	tb.struck.connect(func(g): got.append(g))
	tb.start(1)
	tb.t = tb.centre * tb.period  # the marker at the zone's centre
	tb.strike()
	tb.start(1)
	tb.t = fmod(tb.centre + 0.3, 1.0) * tb.period
	tb.strike()
	check(got == [true, false], "timing bar: gold is a stroke, elsewhere a glancing blow (%s)" % [got])
	tb.free()

	# weather: the same day gives the same weather; rain waters planted crops overnight
	check(Weather.say(40) == Weather.say(40), "weather is the same for a day every time")
	var wet := -1
	for dd in range(1, 112):
		if Weather.of(dd).rain:
			wet = dd
			break
	var u2 := PlantUse.new()
	u2.give("Carrot seeds", "Crops and forage", 1)
	var c2 := Vector2i(36, 60)
	u2.plant(c2, wet)
	u2.new_day(wet + 1)
	check(int(u2.state[c2].grown) == 1 and u2.action(c2, "carrot", wet) == "", "rain on day %d waters the crop (no Water needed)" % wet)
	var snowy := 0
	var rainy := 0
	for dd in range(0, 112):
		if Weather.of(dd).snow:
			snowy += 1
		if Weather.of(dd).rain:
			rainy += 1
	check(snowy > 0 and rainy > 15 and Weather.of(90).frost, "a year has rain, winter snow and frost (%d rain days, %d snow days)" % [rainy, snowy])

	print("plant actions: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
