extends SceneTree
## Headless check: godot --headless --path game -s tests/labs_test.gd
## The Research Station, part two (owner, 16 Dec 2026; docs/story.md, docs/mechanics.md): Jen's research
## gives the recipe; the ingredients from the storeroom and the tundra; the Grime tonic mixed (the crab only
## tests it); a grimed worker's barnacles are armour (they can't be hurt until every one is broken, and
## breaking them doesn't cure); a blow can grow a barnacle on you, and ripping it off costs HP; the tonic
## cures (80% health, a week) and Bess's friendship rises by 30.
var fails: Array = []
var s
var f := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Practice.mode = "station:labs"
	s = load("res://scenes/station.tscn").instantiate()
	root.add_child(s)


func _go(p: Vector3) -> void:
	for i in 900:
		var d: Vector3 = p - s.pos
		if Vector2(d.x, d.z).length() < 0.5:
			break
		s.move_in = Vector2(d.x, d.z).normalized()
		s._process(1.0 / 30.0)
	s.move_in = Vector2.ZERO
	s._process(1.0 / 30.0)


func _do(kind: String) -> bool:
	s._process(1.0 / 30.0)
	if s.near.get("kind", "") != kind:
		print("  near: ", s.near)
		return false
	s._act()
	return true


func _process(_d):
	f += 1
	if f != 4:
		return false
	var g = GameState.g()
	var q: Quests = g.quests
	var labs: StationLabs = s.labs
	ok(s.stage == "opened" and s.where == "inside", "Practice › the labs: inside, the door open")
	ok(labs.workers.size() == 6 and labs.workers.all(func(w): return w.barnacles.size() == StationLabs.BARNACLES), "six grimed workers (lab, greenhouse, galley, hangar), %d barnacles each" % StationLabs.BARNACLES)
	s.patches = []                                     # the HP sums here are the barnacles' own (Grime patches lie at random)
	labs.workers[0].pos = Vector3(30, 0, 30)          # out of the way while you gather
	labs.workers[1].pos = Vector3(31, 0, 30)
	labs.workers[3].pos = Vector3(33, 0, 30)
	_go(labs.spots["research"])
	ok(_do("lab_research") and labs.research and q.step["Retake the Research Station"] == 3, "Jen's research: the recipe, the quest moves on")
	_go(labs.spots["eggs"])
	ok(_do("lab_eggs") and g.uses.count("Eggs") == 3, "eggs from the crate")
	_go(labs.spots["crab"])
	ok(_do("lab_crab") and g.uses.count("Horseshoe crab") == 1, "the horseshoe crab")
	_go(labs.spots["bench"])
	s._process(1.0 / 30.0)
	ok(String(s.near.get("text", "")).contains("Dandelion root"), "the bench says what is missing: " + String(s.near.get("text", "")))
	_go(Vector3(0, 0, -3.5))                           # out through the open door
	_go(labs.spots["dandelion"])
	ok(s.where == "outside" and _do("lab_dandelion") and g.uses.count("Dandelion root") == 3, "out on the tundra: dandelion roots")
	_go(labs.spots["blueberries"])
	ok(_do("lab_blueberries") and g.uses.count("Blueberries") == 3 and q.step["Retake the Research Station"] == 4, "blueberries: all the ingredients")
	_go(Vector3(0, 0, -3.5))
	_go(labs.spots["bench"])
	ok(s.where == "inside" and _do("lab_mix") and g.uses.count(StationLabs.TONIC) == 1 and g.uses.count("Horseshoe crab") == 1, "the tonic mixed; the crab kept")
	ok(_do("lab_mix") and g.uses.count(StationLabs.TONIC) == 2 and g.uses.count("Eggs") == 1, "a second tonic")
	# the fight
	var w: Dictionary = labs.workers[0]
	w.pos = s.pos + Vector3(0.9, 0, 0)
	var hp0: float = w.hp
	g.health = 100.0
	for i in 90:
		s._process(1.0 / 30.0)
	ok(g.health < 100.0, "the grimed worker strikes you (%.0f HP)" % g.health)
	labs.on_me = 1
	var h: float = g.health
	var strikes := 0
	for i in StationLabs.BARNACLES:
		w.pos = s.pos + Vector3(0.9, 0, 0)
		if _do("lab_strike"):
			strikes += 1
	ok(strikes == StationLabs.BARNACLES and w.state == "subdued" and w.hp == hp0, "every barnacle broken (%d strikes) before they can be hurt; still grimed" % strikes)
	labs.workers[1].pos = Vector3(31, 0, 30)
	labs.workers[3].pos = Vector3(33, 0, 30)
	s._process(1.0 / 30.0)
	var bess0 := int(g.people.friendship.get("Bess Friend", 0))
	ok(_do("lab_cure") and w.state == "cured" and is_equal_approx(w.hp, StationLabs.WORKER_HP * 0.8), "the tonic cures: 80% of their health")
	ok(int(g.people.friendship.get("Bess Friend", 0)) == bess0 + 30 and q.step["Retake the Research Station"] == 6, "+30 friendship with Bess; on to the greenhouse")
	w.pos = Vector3(30, 0, 29)
	_go(Vector3(0, 0, -9))                             # away from the benches
	ok(_do("lab_rip") and labs.on_me == 0 and is_equal_approx(g.health, h - StationLabs.RIP), "ripping a barnacle off yourself costs %d HP" % StationLabs.RIP)
	# part three (the owner's design, 17 Dec 2026): the greenhouse grows tier I; you work for it
	ok(g.uses.count("Greenhouse code") == 1 and labs.workers[0].name == "Jess Talkinn", "Jess Talkinn, cured, knows the greenhouse code")
	_go(s.gh_door.position + (s.DOME - s.gh_door.position).normalized() * 1.0)
	ok(_do("room:greenhouse") and labs.gh_open, "the greenhouse opened for Bess")
	_go(s.GH + Vector3(0, 0, 1.5))
	ok(s.where == "inside" and s.pos.distance_to(s.GH) < 2.0, "through the corridor into the greenhouse")
	var barry: Dictionary = labs.workers[2]
	var leif: Dictionary = labs.workers[3]
	ok(barry.name == "Barry Busch" and leif.name == "Leif Green", "Barry Busch and Leif Green, grimed in the greenhouse")
	leif.pos = Vector3(40, 0, 40)
	for i in StationLabs.BARNACLES:
		barry.pos = s.pos + Vector3(0.9, 0, 0)
		_do("lab_strike")
	barry.pos = s.pos + Vector3(0.9, 0, 0)
	ok(_do("lab_cure") and barry.state == "cured", "Barry freed with the second tonic")
	barry.pos = Vector3(41, 0, 40)
	g.uses.give("Dandelion root", "Food", 1)
	_go(labs.spots["dandelion_bed"])
	ok(_do("gh_plant:dandelion") and labs.beds["dandelion"].planted, "dandelion planted in the bed")
	ok(_do("gh_water:dandelion") and labs.beds["dandelion"].watered == 1, "watered, day one")
	s._process(1.0 / 30.0)
	ok(String(s.near.get("text", "")).contains("watered today"), "once a day: rest for the night")
	s.rest()
	_go(labs.spots["dandelion_bed"])
	ok(_do("gh_water:dandelion") and labs.beds["dandelion"].watered == 2, "watered, day two")
	var d0: int = g.uses.count("Dandelion root")
	ok(_do("gh_harvest:dandelion") and g.uses.count("Dandelion root") == d0 + 3, "harvested: three roots, and it grows back")
	if g.uses.count("Horseshoe crab") == 0:
		g.uses.give("Horseshoe crab", "Materials", 1)
	_go(labs.spots["tank"])
	ok(_do("gh_tank_in") and labs.tank.crabs == 1, "a horseshoe crab in the tank")
	for i in StationLabs.CRAB_DAYS:
		s.rest()
	ok(labs.tank.crabs == 2, "the tank breeds them (%d)" % labs.tank.crabs)
	# part four: Pete's key opens the galley (Juan), Juan's code the hangar (Ben); Ben's errand: Bird
	var by := {}
	for wo in labs.workers:
		by[wo.name] = wo
	for who in ["Pete Moss", "Juan Daysoon", "Ben Lookin"]:
		var wk: Dictionary = by[who]
		if who == "Juan Daysoon":
			_go(s.GH)                               # back along the greenhouse corridor
			_go(s.gh_b)
			_go(s.gh_a - s.gh_dir * 0.8)
			_go(s.DOME + Vector3(0, 0, -3))
			_go(s.rooms["galley"].door.position + (s.DOME - s.rooms["galley"].door.position).normalized() * 1.0)
			ok(_do("room:galley") and s.rooms["galley"].unlocked, "Pete's key opens the galley")
			var gd2: Dictionary = s.rooms["galley"]
			_go(gd2.a)
			_go(gd2.b)
			_go(s.ROOMS[2].at + Vector3(0, 0, 1.0))
		if who == "Ben Lookin":
			var gd: Dictionary = s.rooms["galley"]
			_go(s.ROOMS[2].at)                      # back along the galley corridor
			_go(gd.b)
			_go(gd.a - gd.dir * 0.8)
			_go(s.DOME + Vector3(0, 0, -3))
			_go(s.rooms["hangar"].door.position + (s.DOME - s.rooms["hangar"].door.position).normalized() * 1.0)
			ok(_do("room:hangar") and s.rooms["hangar"].unlocked, "Juan's code opens the hangar")
			var hd: Dictionary = s.rooms["hangar"]
			_go(hd.a)
			_go(hd.b)
			_go(s.ROOMS[1].at + Vector3(-1.0, 0, 1.0))
		for i in StationLabs.BARNACLES:
			wk.pos = s.pos + Vector3(0.9, 0, 0)
			_do("lab_strike")
		g.uses.give(StationLabs.TONIC, "Key items", 1)
		wk.pos = s.pos + Vector3(0.9, 0, 0)
		ok(_do("lab_cure") and wk.state == "cured", "%s freed (%s)" % [who, s.where])
		wk.pos = Vector3(50, 0, 50)
		s.close_panel()
	ok(g.uses.count("Galley key") == 1 and g.uses.count("Hangar code") == 1, "each cured worker knew the next room")
	ok(q.step.has("Liberate Bird") and int(q.step["Retake the Research Station"]) == -1, "Ben Lookin's errand: Liberate Bird; the station retaken")

	print("labs: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
