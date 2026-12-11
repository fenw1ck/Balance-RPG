extends SceneTree
## The opening quests (scripts/quests.gd), as the owner set them (10 Dec 2026): Start ends when you tell
## Lee "Go now" and goes straight into Closer Look (in his boat that night: "Can we go closer?", "I think
## I see something", accepting the road, the spare rod, a fish, "Can we go back?"); Fix the Road follows.
## Budding Friendship starts with Bud's "come to the farm".

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var q := Quests.new()
	q.start("Start")
	check(q.where("Bud Early") == "Good Road waterfront" and q.where("Ida Knot") == "Good Road waterfront", "the night of the explosion: everyone is on the shore")
	for e in ["moved", "zoom", "bag", "shore"]:
		q.event(e)
	check(q.current("Start").begins_with("Talk to Lee"), "tutorial done; now Lee")
	var lee: Array = q.talk("Lee Starbeard")
	check(lee[1][0][0] == "Ready to go now" and lee[1][1][0].begins_with("Check on"), "Lee: Ready to go now, or check on the others")
	check(str(q.talk("Bud Early")[0]).contains("come to the farm"), "Bud on the dock: come to the farm")
	var said := q.event("gonow")
	check(q.is_done("Start") and int(q.step["Closer Look"]) == 0, "Go now: Start ends, Closer Look begins (%s)" % [said])
	lee = q.talk("Lee Starbeard")
	check(lee[0][0][1] == "I still can't see what caused the explosion." and lee[1][0][0] == "Can we go closer?" and lee[1][1][0].begins_with("I think I see"), "in the boat: Lee's line and the choices")
	q.event("something")
	check(String(q.talk("Lee Starbeard")[0][0][1]).begins_with("We have to find out what happened"), "after the silhouette: the Capital, the road")
	q.event("accept")
	q.start("Fix the Road")
	check(str(Quests.ACCEPTED).contains("I always bring a spare"), "the spare rod")
	q.event("fished")
	check(q.talk("Lee Starbeard")[1][0][0] == "Can we go back?", "after a fish: ask to go back")
	q.event("back")
	check(q.is_done("Closer Look") and q.tracker().begins_with("Fix the Road"), "Closer Look done; Fix the Road is the main quest")
	for i in 5:
		q.event("fixed:%d" % i)
	check(q.is_done("Fix the Road"), "five places mended: the road is fixed")
	q.start("Budding Friendship")
	var kit: Array = q.talk("Bud Early")
	check(String(kit[0][1][1]).contains("You don't even own an ax?") and kit[1][0][1] == "kit", "Bud's lines (the owner's) and the kit")
	q.event("talk:Bud Early")
	q.event("planted")
	check(q.is_done("Budding Friendship"), "Budding Friendship: talk to Bud, plant something")
	var q2 := Quests.new()
	q2.unpack(JSON.parse_string(JSON.stringify(q.pack())))
	check(q2.is_done("Closer Look") and q2.is_done("Fix the Road"), "quests save and load")
	# the road's damage: five places on the first road chunks, in a story game only
	var w := World.new()
	w.road_damage_on = true
	var n := 0
	for c in w.road_list.slice(0, 5):
		for t in w.get_chunk(c).things:
			if t.kind == "damage":
				n += 1
	check(n == 5, "five damaged places on the road (%d)" % n)
	var w2 := World.new()
	var m := 0
	for c in w2.road_list.slice(0, 5):
		for t in w2.get_chunk(c).things:
			if t.kind == "damage":
				m += 1
	check(m == 0, "none outside a story game (shared views, tests)")
	# gifts: everyone likes fish; each loves one far-away thing; one gift a day
	var pp := People.new()
	var r1 := pp.give("Lee Starbeard", "Pacific cod", 3)
	check(r1[0] == People.LIKED and not pp.can_gift("Lee Starbeard", 3) and pp.can_gift("Lee Starbeard", 4), "a fish: liked; one gift a day")
	var r2 := pp.give("Hank O'Hare", "Bird cliff-goat cashmere", 3)
	check(r2[0] == People.LOVED and String(r2[1]).contains("hair"), "Hank's love, in his own words (%s)" % r2[1])
	check(pp.give("Ida Knot", "Carrot", 3)[0] == People.NEUTRAL, "a carrot: kindly received")
	check(pp.give("Bon Chance", "Wild blueberries", 3)[0] == People.DISLIKED and pp.learned("Bon Chance", "disliked") == ["Wild blueberries"] and pp.learned("Hank O'Hare", "loved").size() == 1 and pp.learned("Ida Knot", "loved").is_empty(), "reactions are learned by giving, and only then shown")
	pp.chat("Bud Early", 5)
	check(pp.give("Bon Chance", "Wild blueberries", 3)[0] == People.DISLIKED and pp.learned("Bon Chance", "disliked") == ["Wild blueberries"] and pp.learned("Hank O'Hare", "loved").size() == 1 and pp.learned("Ida Knot", "loved").is_empty(), "reactions are learned by giving, and only then shown")
	pp.chat("Bud Early", 5)
	check(int(pp.friendship["Bud Early"]) == 2, "a chat a day: +2, once")

	# the mine: each level's ladder down can be walked to from where you arrive; ore by depth; the lift every 5
	var wm := World.new()
	var ok_paths := true
	for lvl in [1, 2, 5, 9, 15, 23]:
		var cd: ChunkData = wm.get_chunk(World.mine_chunk(lvl))
		var down := Vector2i(-1, -1)
		var lift := false
		for t in cd.things:
			if t.name == "the ladder down":
				down = Vector2i(t.x, t.y)
			if t.name == "the lift":
				lift = true
		var seen := {Vector2i(16, 16): true}
		var todo: Array = [Vector2i(16, 16)]
		while todo:
			var p: Vector2i = todo.pop_back()
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n2: Vector2i = p + o
				if not seen.has(n2) and cd.standable(n2.x, n2.y):
					seen[n2] = true
					todo.append(n2)
		if not seen.has(down) or lift != (lvl % 5 == 0):
			ok_paths = false
			print("  level ", lvl, ": down ", down, " reachable ", seen.has(down), " lift ", lift)
	check(ok_paths, "every mine level: the ladder down is reachable; a lift on every 5th level")
	check(World.mine_level_at(World.mine_chunk(7)) == 7 and World.mine_level_at(World.mine_chunk(7) + Vector2i(1, 0)) == -1 and World.mine_level_at(Vector2i(0, 3)) == 0, "levels are kept apart by solid rock")

	# Earning our Reputation: Lee offers it after Closer Look; the Capital; back to Lee
	var qr := Quests.new()
	qr.step = {"Start": -1, "Closer Look": -1, "Fix the Road": -1}
	var offer: Array = qr.talk("Lee Starbeard")
	check(offer[1][0][1] == "reputation", "Capital Idea: Lee offers $500 to find out what the Capital knows")
	qr.start("Capital Idea")
	check(String(qr.talk("Carrie Drop")[0][1][1]).contains("not one of them knows") and String(qr.talk("Carrie Drop")[0][2][1]).contains("Crystal"), "Carrie Drop: the Capital doesn't know; try Crystal")
	qr.event("talk:Carrie Drop")
	check(String(qr.talk("Lee Starbeard")[0][0][1]).contains("What did they say"), "back with news")
	qr.event("talk:Lee Starbeard")
	check(qr.is_done("Capital Idea") and int(qr.step.get("Crystal Clarity", -1)) == 0, "Capital Idea done; Crystal Clarity begins")
	check(String(qr.talk("Carrie Drop")[0][0][1]).contains("Chance Encounter"), "Carrie names Chance Encounter")
	var b1: Array = qr.talk("Chance Encounter")
	check(String(b1[0][2][1]).contains("too dangerous") and b1[1][0][1] == "where", "Chance: too dangerous; ask him where the passage is")
	qr.event("talk:Chance Encounter")
	qr.event("where")
	qr.event("gate")
	check(qr.is_done("Crystal Clarity") and int(qr.step.get("Summer Passage", -1)) == 0, "the gate found: Crystal Clarity done, Summer Passage begins")
	check(qr.where("Bon Chance") == "Good Road waterfront", "Bon stays in Good Road")

	# Lee (docs/rules.md): told the Capital doesn't know, he sails for Bird; unheard by Spring 1 of Year 2, he goes and is contaminated
	var ql := Quests.new()
	ql.step = {"Capital Idea": -1}
	check(ql.lee_day(20).contains("Gone to Bird") and ql.where("Lee Starbeard") == "away", "after Capital Idea Lee sails for Bird")
	var ql2 := Quests.new()
	check(ql2.lee_day(111) == "" and ql2.lee_day(112) != "" and ql2.lee == "contaminated", "unheard by Spring 1, Year 2: he goes alone, contaminated")

	# Seedlings (owner): Bud's line after Budding Friendship; summer seeds before Summer 1, or he's let down
	var qs := Quests.new()
	qs.step = {"Start": -1, "Budding Friendship": -1}
	qs.day_now = 5
	var bud: Array = qs.talk("Bud Early")
	check(String(bud[0][0][1]).begins_with("Farming is all about planning") and String(bud[0][1][1]).contains("before the 1st of summer") and bud[1][0][1] == "seedlings", "Bud: summer seeds before the 1st of summer")
	qs.start("Seedlings")
	check(qs.talk("Dale Ease")[1].any(func(c): return c[1] == "buy:Summer seed stock:120") and qs.talk("Dale Ease")[1][0][1] == "buy:Window glass:100", "Dale sells window glass ($ 100) and the next season's seed")
	check(Quests.seed_stock(5) == "Summer seed stock" and Quests.seed_stock(100) == "Spring seed stock", "Bud plans a season ahead")
	qs.seed_in_bag = true
	check(qs.talk("Bud Early")[1][0][1] == "seeds", "with summer seed in the bag: give it to Bud")
	qs.event("seeds")
	check(qs.is_done("Seedlings") and qs.bud == "pleased", "in time: Bud is pleased")
	var qs2 := Quests.new()
	qs2.step = {"Seedlings": 0}
	check(qs2.seed_day(27) == "" and qs2.seed_day(28) != "" and qs2.bud == "let down" and int(qs2.step.get("Make It Up to Bud", -1)) == 0, "Summer 1 first: Bud is let down; Make It Up to Bud begins")
	qs2.step["Budding Friendship"] = -1
	qs2.day_now = 30
	check(qs2.talk("Bud Early")[1].is_empty(), "nothing to make it up with yet")
	qs2.seed_in_bag = true
	qs2.bud_gift = "Cod"
	var mk: Array = qs2.talk("Bud Early")
	check(mk[1][0][1] == "makeup" and String(mk[1][0][0]).contains("fall seed stock"), "a liked gift and fall seed: make it up")
	qs2.event("makeup")
	check(qs2.bud == "made up" and qs2.is_done("Seedlings") and qs2.is_done("Make It Up to Bud"), "made up: Seedlings counts as done")
	qs2.day_now = 60
	check(qs2.talk("Bud Early")[1][0][1] == "budseed", "every season Bud wants the next season's seed")
	qs2.bud_seasons.append(Quests.season_key(60))
	check(qs2.talk("Bud Early")[1][0][1] != "budseed", "once a season")
	var pr := People.new()
	check(pr.reaction("Bud Early", "Cotyledon dates") == "loved" and pr.reaction("Bud Early", Fishing.FISH[0][0]) == "liked" and pr.reaction("Bud Early", "Coal") == "disliked", "reactions without giving")

	# The town level: Good Road's mood from windows, the road, friends and Bud; a happy town ships for 10% more
	var tw := World.new()
	var tq := Quests.new()
	var tp := People.new()
	var rep: Dictionary = Town.report(tw, {}, tp, tq, 0)
	var hs: Array = rep.homes
	check(hs.size() >= 8 and hs.all(func(h): return not h.glass and int(h.panes) > 0), "every Good Road building starts with broken glass (%d buildings)" % hs.size())
	var fixed := {}
	for h in hs:
		fixed[h.key] = true
		fixed["glass:" + h.key] = true
		fixed["boxes:" + h.key] = true
	var rep2: Dictionary = Town.report(tw, fixed, tp, tq, 0)
	check(int(rep2.happiness) > int(rep.happiness) and Town.bonus(rep2) > 0.0 and Town.bonus(rep) == 0.0, "glass and window boxes everywhere: Good Road is happy (%d → %d)" % [rep.happiness, rep2.happiness])
	tq.bud = "let down"
	check(int(Town.report(tw, fixed, tp, tq, 0).happiness) < int(rep2.happiness), "a let-down Bud lowers the town")
	check(Thing.window_count({"kind": "house", "style": "goodroad"}) == 2 and Thing.window_count({"kind": "house", "style": "netshed"}) == 0, "panes per building")

	# The Capital, through the outer gate: the inner wall, the square of flags, Carrie Drop's grocery
	var cw := World.new()
	var sq: ChunkData = cw.get_chunk(cw.road_list[-1] + Vector2i(0, 1))
	check(sq != null and sq.piece == "the Capital" and sq.things.any(func(t): return t.name == "Carrie Drop") and sq.things.any(func(t): return t.name == "Carrie Drop's grocery" and t.style == "capital"), "the Capital's square past the gate, with Carrie Drop")
	var reach := {Vector2i(ChunkData.PATH_X, 0): true}
	var todo2: Array = [Vector2i(ChunkData.PATH_X, 0)]
	while not todo2.is_empty():
		var p2: Vector2i = todo2.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n3: Vector2i = p2 + o
			if not reach.has(n3) and sq.standable(n3.x, n3.y):
				reach[n3] = true
				todo2.append(n3)
	check(reach.has(Vector2i(7, 22)) and reach.has(Vector2i(16, 20)), "from the gate, through the inner gate, to Carrie's stall")

	# Beyond the Capital: the north road to Crystal, splitting first west to Acorn, then to Ruby (owner)
	var bw := World.new()
	var sq0: Vector2i = bw.capital_square()
	var ja: ChunkData = bw.get_chunk(sq0 + Vector2i(0, 1 + World.ACORN_AT))
	var jr: ChunkData = bw.get_chunk(sq0 + Vector2i(0, 1 + World.RUBY_AT))
	check(ja.piece == "the Acorn road junction" and jr.piece == "the Ruby road junction" and ja.kind(0, ChunkData.PATH_Y) == "path" and jr.kind(0, ChunkData.PATH_Y) == "path", "Acorn's turning, then Ruby's, both west")
	var ac: ChunkData = bw.get_chunk(sq0 + Vector2i(-World.ACORN_LEN - 1, 1 + World.ACORN_AT))
	var rb: ChunkData = bw.get_chunk(sq0 + Vector2i(-World.RUBY_LEN - 1, 1 + World.RUBY_AT))
	check(ac.piece == "Acorn" and ac.things.any(func(t): return t.get("sp", "") == "oak") and rb.piece == "Ruby" and rb.things.any(func(t): return t.get("sp", "") == "starmetal_rock"), "Acorn's oaks and Ruby's starmetal at the ends of their roads")
	var rr := {Vector2i(ChunkData.N - 1, ChunkData.PATH_Y): true}
	var rt: Array = [Vector2i(ChunkData.N - 1, ChunkData.PATH_Y)]
	while not rt.is_empty():
		var p5: Vector2i = rt.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n5: Vector2i = p5 + o
			if not rr.has(n5) and rb.standable(n5.x, n5.y) and rb.level(n5.x, n5.y) == 0:
				rr[n5] = true
				rt.append(n5)
	check(rr.has(Vector2i(18, 20)) and rr.has(Vector2i(10, 15)), "into Ruby's crater through the blown-out side, to the starmetal")
	var pu2 := PlantUse.new()
	pu2.give("Iron ore", "Materials", 6)
	pu2.give("Coal", "Materials", 2)
	Smithy.smelt(pu2)
	check(pu2.count("Iron bars") == 1 and pu2.count("Iron ore") == 3, "smelting: 3 ore and a coal, a bar")
	var st: ChunkData = bw.get_chunk(bw.station)
	var sy: ChunkData = bw.get_chunk(bw.station + Vector2i(1, 0))
	check(st.things.filter(func(t): return t.kind == "dome").size() == 10 and not st.grime.is_empty() and sy.things.filter(func(t): return t.kind == "dogcircle").size() == 8, "the Research Station: ten domes, Grime, a dog yard")
	var cy: Array = bw.get_chunk(bw.crystal_street()).things.filter(func(t): return t.kind == "dogcircle")
	var apart := true
	for a2 in cy:
		for b2 in cy:
			if a2 != b2 and Vector2(a2.x, a2.y).distance_to(Vector2(b2.x, b2.y)) < 3.0:
				apart = false
	check(cy.size() == 8 and apart, "Crystal's dog yard: eight circles that don't overlap")
	check(bw.get_chunk(sq0 + Vector2i(0, 1 + World.MOUNTAINS_AT)).piece == "the foot of the mountains" and bw.get_chunk(sq0 + Vector2i(0, World.CRYSTAL_ROWS)).piece == "the edge of Crystal", "the mountains' foot, then Crystal")
	var ok_road := true
	for k in range(1, World.CRYSTAL_ROWS + 1):
		var ch2: ChunkData = bw.get_chunk(sq0 + Vector2i(0, k))
		if ch2 == null or not ch2.standable(ChunkData.PATH_X, 0) or not ch2.standable(ChunkData.PATH_X, ChunkData.PATH_Y):
			ok_road = false
			print("  road row ", k, " ", ch2.piece if ch2 else "null")
	check(ok_road, "the north road can be walked all the way")
	var cs: ChunkData = bw.get_chunk(bw.crystal_street())
	var gt: ChunkData = bw.get_chunk(bw.crystal_street() + Vector2i(1, 0))
	check(cs.piece == "Crystal" and cs.things.any(func(t): return t.name == "Chance Encounter") and cs.things.any(func(t): return t.get("style", "") == "aframe"), "Crystal: A-frames along the flood wall, and the bards")
	check(gt.piece == "the summer passage gate" and gt.things.any(func(t): return t.name == "the requirements board") and gt.standable(23, ChunkData.PATH_Y) and not gt.standable(24, ChunkData.PATH_Y), "the summer passage gate at the east end, the board, the gate shut")
	var reach2 := {Vector2i(ChunkData.PATH_X, 0): true}
	var todo3: Array = [Vector2i(ChunkData.PATH_X, 0)]
	while not todo3.is_empty():
		var p3: Vector2i = todo3.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n4: Vector2i = p3 + o
			if not reach2.has(n4) and cs.standable(n4.x, n4.y):
				reach2[n4] = true
				todo3.append(n4)
	check(reach2.has(Vector2i(ChunkData.N - 1, ChunkData.PATH_Y)) and reach2.has(Vector2i(15, 14)), "into Crystal, past the bards, out east to the gate")
	var qc := Quests.new()
	check(qc.sand_price() == 70, "glass sand: $ 70 while the summer passage is shut")
	qc.step["Cross the summer passage"] = -1
	check(qc.sand_price() == 40, "$ 40 with the passage open")
	qc.step["Reopen the portals"] = -1
	check(qc.sand_price() == 10, "$ 10 when the main mission is done")
	var pu := PlantUse.new()
	pu.till(Vector2i(1, 1), 0.9)
	pu.till(Vector2i(2, 1), 0.1)
	check(pu.tilled.size() == 2 and pu.count("Soil") == 1, "tilling: ready to plant; one time in six, soil")
	var hl: Dictionary = Town.health(bw, {"Carrot": 3, "Peas": 5}, {}, 10)
	check(int(hl.health) > 0 and str(hl.lines).contains("2 different foods"), "health: the town eats what you ship (%d)" % hl.health)

	# The dog team (owner): puppies at 80 HP, grow when fed twice a day, 200 to run, 300 at most; Ken's store
	var dg := Dogs.new()
	check(dg.adopt() == "Juniper" and int(dg.team[0].hp) == 80, "a puppy at 80 HP")
	check(Dogs.ken_cap(0) == Dogs.STACK + 10 and Dogs.ken_cap(10) == 99, "Ken keeps 10 more a slot than anyone, 99 at full friendship")
	check(dg.deposit("Slop", 100, 0) == Dogs.STACK + 10, "Ken's slot fills")
	dg.night(0)
	check(dg.team[0].mood == "happy" and int(dg.team[0].hp) == 81, "Ken feeds twice: happy, and the pup grows")
	dg.store = {}
	dg.night(1)
	check(dg.team[0].mood == "unhappy", "no food: unhappy")
	for k in 400:
		dg.rerun(dg.team[0])
	check(int(dg.team[0].hp) == Dogs.CAP and dg.ready_to_run().size() == 1, "training to 300; 200 or more may run")
	check(dg.fee_due(3) == 100 and dg.fee_due(5) == 0 and dg.fee_due(30) == 100, "Ken's care: $ 100 a season")
	var stk: Array = [{"n": Fishing.FISH[0][0], "t": "Food", "c": 2, "left": 1}]
	Icebox.age(stk)
	check(stk.size() == 1 and stk[0].n == "Rancid fish", "spoiled fish goes rancid: dog food")
	var rbw := World.new()
	var rp: ChunkData = rbw.get_chunk(rbw.ruby_chunk() + Vector2i(0, -1))
	check(rp.piece == "the mountains round Ruby" and rp.kind(8, World.N - 8) == "stairs" or rp.stairs.size() >= 4, "terraces and stairs round Ruby")
	var stn: ChunkData = rbw.get_chunk(rbw.station)
	check(stn.things.filter(func(t): return t.name == "a dwelling").size() == 6 and stn.things.any(func(t): return t.name == "the living room") and stn.things.any(func(t): return t.name == "the kitchen") and stn.things.any(func(t): return t.name == "the supply room") and stn.things.any(func(t): return t.name == "the workshop"), "the station: six dwellings round the living room; kitchen, workshop, supply room")

	# Ken's courses and the crossing (Sled): a run's logic without the screen
	check(Sled.COURSES.size() == 6 and Sled.COURSES[0].name == "The flat loop" and Sled.COURSES[5].name == "The sled flip", "six courses, the flat loop first, the sled flip last")
	var cr: Dictionary = Sled.crossing()
	check(cr.whiteout and cr.sections.size() >= 80 and cr.sections.any(func(x): return x[0] is Array and x[0].has("crevasse")), "the crossing: a whiteout, long, with crevasses")
	var dgt := Dogs.new()
	dgt.adopt()
	check(dgt.trained(0, true).contains("passed") and int(dgt.team[0].hp) == 80, "first pass of a course: the next opens, no HP yet")
	check(dgt.trained(0, true).contains("+5") and int(dgt.team[0].hp) == 85, "a rerun: +5 HP a dog")
	check(Economy.passage_hp("Pemmican") == 600 and Economy.passage_hp("Fish stew") == 450, "the arctic recipes give 600 on the passage; other food ten times its energy")
	# Favours from professions
	var fv := Favours.new()
	var f1: Dictionary = fv.offer("Bud Early", 1, 5)
	check(f1.kind == "Supply" and not fv.can_ask("Bud Early", 5), "under 4 hearts: a Supply favour; one open at a time")
	fv.done("Bud Early", 5)
	check(not fv.can_ask("Bud Early", 6) and fv.can_ask("Bud Early", 8), "a few days between asks")
	var f2: Dictionary = fv.offer("Hank O'Hare", 6, 9)
	check(f2.kind == "Collection" and f2.pts == 80, "6 hearts: a Collection")
	var f3: Dictionary = fv.offer("Quinn Tuple", 6, 9)
	check(f3.kind != "Collection", "no Collection that can't be done yet (Quinn's instruments)")
	var f4: Dictionary = fv.offer("Ida Knot", 9, 9)
	check(f4.kind == "Combo" and f4.has("gift"), "8 hearts and up: a Combo, ending in a gift")

	# Partial logs, the passage's season, the owner's favour lines
	check(Sled.COURSES[3].sections.any(func(x): return x[0] is String and (x[0] == "logL" or x[0] == "logR")), "downed-tree course has partial logs to swerve past")
	check(not preload("res://scripts/main.gd").passage_open(18) and preload("res://scripts/main.gd").passage_open(19) and preload("res://scripts/main.gd").passage_open(65) and not preload("res://scripts/main.gd").passage_open(66), "the passage: Spring 20 to Fall 10")
	var fv2 := Favours.new()
	var sp: Dictionary = fv2.offer("Lee Starbeard", 1, 1)
	check(String(sp.text).begins_with("I know you're busy but if you happen to see"), "the owner's Supply line")
	var pdata: Dictionary = People.new().data.people
	var kinds := {}
	for k in 12:
		fv2.open.erase("Dale Ease")
		fv2.count["Dale Ease"] = k
		kinds[fv2.offer("Dale Ease", 5, 1, pdata).kind] = true
	check(kinds.has("Gift advice") and kinds.has("Tool") and kinds.has("Delivery"), "at 4-5 hearts: tools, gift advice, deliveries (%s)" % [kinds.keys()])
	fv2.open.erase("Hank O'Hare")
	fv2.count["Hank O'Hare"] = 2
	check(String(fv2.offer("Hank O'Hare", 1, 1).text).begins_with("Rabbits are true escape artists"), "Hank's own ask")
	fv2.open.erase("Bud Early")
	fv2.count["Bud Early"] = 2
	var bp: Dictionary = fv2.offer("Bud Early", 1, 1)
	var pu3 := PlantUse.new()
	pu3.give("Carrot", "Crops and forage", 1)
	check(bp.to == "Lee Starbeard" and fv2.delivery_for("Lee Starbeard", pu3) == "Bud Early", "Bud's vegetables for Lee")
	var sw := World.new()
	check(sw.get_chunk(sw.station + Vector2i(0, 2)) != null and sw.get_chunk(sw.station + Vector2i(0, 2)).piece.begins_with("the taiga"), "taiga round the station, to forage")

	# Inside the Research Station (owner): rooms reached from the door; ducts the big ones can't use
	var si := ChunkData.station_inside()
	var rs := {Vector2i(22, 29): true}
	var rq: Array = [Vector2i(22, 29)]
	while not rq.is_empty():
		var p6: Vector2i = rq.pop_back()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n6: Vector2i = p6 + o
			if not rs.has(n6) and si.standable(n6.x, n6.y):
				rs[n6] = true
				rq.append(n6)
	var all_rooms := true
	for room in ChunkData.STATION_ROOMS:
		var rc: Rect2i = ChunkData.STATION_ROOMS[room]
		if not rs.has(rc.position + rc.size / 2):
			all_rooms = false
			print("  unreached: ", room)
	check(all_rooms, "every room in the station can be reached from the door")
	var ducts := 0
	for y in ChunkData.N:
		for x in ChunkData.N:
			if si.kind(x, y) == "duct":
				ducts += 1
	check(ducts > 40 and si.things.filter(func(t): return t.kind == "journal").size() == 6 and si.animals.filter(func(a): return a[0] == "weasel").all(func(a): return si.kind(a[1], a[2]) == "duct"), "ducts, six journals, the weasels in the ducts")
	check(si.animals.filter(func(a): return a[0] == "researcher").size() == 3 and si.things.any(func(t): return t.name == "Petra Dish"), "three contaminated researchers; Petra and Ty in the supply room")
	var qs3 := Quests.new()
	qs3.step = {"Summer Passage": 1}
	qs3.event("crossed")
	for e in ["dwellings", "inside", "talk:Petra Dish", "doors", "cleared"]:
		qs3.event(e)
	check(qs3.current("Retake the Research Station").contains("slapdash"), "retake: dwellings, inside, survivors, doors, cleared, then the cure")
	qs3.start("Remediation")
	qs3.event("slapdash")
	check(qs3.is_done("Retake the Research Station") and qs3.current("Remediation").contains("every day"), "the cure secures the station and starts the daily doses")

	# The game scripts compile (a parse error in main.gd would otherwise only show when the game runs)
	for sc in ["main", "bag", "thing", "town", "quests", "people", "smithy", "dogs", "save", "sled", "favours", "animal", "aim"]:
		var res: GDScript = load("res://scripts/%s.gd" % sc)
		check(res != null and res.can_instantiate(), "%s.gd compiles" % sc)

	print("quests: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
