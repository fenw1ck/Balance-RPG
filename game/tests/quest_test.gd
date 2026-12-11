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
	qr.event("capital")
	check(String(qr.talk("Lee Starbeard")[0][0][1]).contains("What did they say"), "back with news")
	qr.event("talk:Lee Starbeard")
	check(qr.is_done("Capital Idea"), "Capital Idea done")

	# Lee (docs/rules.md): told the Capital doesn't know, he sails for Bird; unheard by Spring 1 of Year 2, he goes and is contaminated
	var ql := Quests.new()
	ql.step = {"Capital Idea": -1}
	check(ql.lee_day(20).contains("Gone to Bird") and ql.where("Lee Starbeard") == "away", "after Capital Idea Lee sails for Bird")
	var ql2 := Quests.new()
	check(ql2.lee_day(111) == "" and ql2.lee_day(112) != "" and ql2.lee == "contaminated", "unheard by Spring 1, Year 2: he goes alone, contaminated")

	print("quests: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
