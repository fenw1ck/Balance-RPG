class_name Town
## The town level (owner, 10 Dec 2026; the Seedlings quest is its tutorial). Each town has a mood, made
## of what you can see: homes mended, glass back in the windows, window boxes, the road, how well you
## know people, and whether their needs are met (Bud's summer seeds). A happy town works harder: while
## Good Road is happy its shipping pays 10% more. Only Good Road is built so far.

const GOOD_ROAD := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]  # the waterfront, inland, Bud's farm
const PEOPLE := ["Bud Early", "Lee Starbeard", "Ida Knot", "Quinn Tuple", "Dale Ease", "Bon Chance", "Hank O'Hare"]
const HAPPY := 60  # at or above: the production bonus
const BONUS := 0.10
const N := 32
## Every town, for Bag › Towns: only Good Road is built; the Capital's square is; the rest are to come.
const ALL := ["Good Road", "the Capital", "Cotyledon", "Basket", "Crystal", "Acorn", "Bird", "Tidal", "Ruby", "Pirate's Cove", "Coldspot"]
const FOLK := {"Good Road": PEOPLE, "the Capital": ["Carrie Drop"]}


## Good Road's buildings with windows: [{key, name, panes, damaged, glass, boxes}].
static func homes(world: World, repaired: Dictionary) -> Array:
	var out: Array = []
	for c in GOOD_ROAD:
		var ch: ChunkData = world.get_chunk(c)
		if ch == null:
			continue
		for d in ch.things:
			var n := Thing.window_count(d)
			if n == 0:
				continue
			var key := "%s@%d,%d" % [d.name, int(d.x) + c.x * N, int(d.y) + c.y * N]
			out.append({"key": key, "name": d.name, "panes": n, "damaged": d.damaged and not repaired.has(key),
				"glass": repaired.has("glass:" + key), "boxes": repaired.has("boxes:" + key),
				"shutters": repaired.has("shutters:" + key)})
	return out


## The mood and why: {happiness 0-100, word, lines [[text, points]]}.
static func report(world: World, repaired: Dictionary, people: People, quests: Quests, day: int) -> Dictionary:
	var lines: Array = []
	var hs := homes(world, repaired)
	var broken := hs.filter(func(h): return h.damaged).size()
	var glazed := hs.filter(func(h): return h.glass and not h.damaged).size()
	var boxed := hs.filter(func(h): return h.boxes).size()
	lines.append(["The night of the explosion still hangs over everyone", 30])
	if broken:
		lines.append(["%d buildings still damaged" % broken, -2 * broken])
	lines.append(["Glass back in %d of %d buildings" % [glazed, hs.size()], 3 * glazed])
	if boxed:
		lines.append(["Window boxes on %d" % boxed, 2 * boxed])
	var fixed := 0
	for i in ChunkData.DAMAGE.size():
		if repaired.has("road:%d" % i):
			fixed += 1
	if fixed:
		lines.append(["The road mended in %d of %d places" % [fixed, ChunkData.DAMAGE.size()], 2 * fixed])
	if people:
		var hearts := 0
		for p in PEOPLE:
			hearts += people.hearts(p)
		if hearts:
			lines.append(["Friends: %d hearts among %d people" % [hearts, PEOPLE.size()], mini(20, hearts / 2)])
	match quests.bud if quests else "":
		"pleased":
			lines.append(["Bud got his summer seeds in time", 8])
		"let down":
			lines.append(["Bud missed planting the summer field", -10])
		"made up":
			lines.append(["Bud missed summer, but you made it up to him", 4])
		_:
			if quests and int(quests.step.get("Seedlings", -1)) == 0 and day % 112 >= 21:
				lines.append(["Bud is fretting about his summer seeds", -5])
	var h := 0
	for l in lines:
		h += int(l[1])
	h = clampi(h, 0, 100)
	var word := "gloomy" if h < 35 else "uneasy" if h < 50 else "content" if h < HAPPY else "happy"
	return {"happiness": h, "word": word, "lines": lines, "homes": hs}


static func bonus(rep: Dictionary) -> float:
	return BONUS if int(rep.happiness) >= HAPPY else 0.0
