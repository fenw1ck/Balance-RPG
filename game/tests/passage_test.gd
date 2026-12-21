extends SceneTree
## Headless check: godot --headless --path game -s tests/passage_test.gd
## The summer passage (owner, 16 Dec 2026): build a sled from gathered materials, train the dogs (each
## dog's training grows by name, run by run), gather food or medicine and winter gear for yourself and
## the team, then the booth: Ken comes along, the last word gives the time in real minutes; the far side
## opens on a vista with an alpaca.
var fails: Array = []
var frames := 0
var y
var v


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Kennel.path = "user://kennel_passage_test.cfg"
	Expedition.path = "user://passage_test.cfg"
	Kennel.reset(1)
	Expedition.reset()
	# Ken's dogs: no names that sound like commands (owner)
	var kn: Array = Kennel.data()["ken_team"].map(func(d): return d["name"])
	ok(not kn.has("Out") and not kn.has("Over") and not kn.has("Back"), "Ken's team: no Out, Over or Back")
	ok(kn.has("Cliff") and kn.has("Swamp") and kn.has("Bail"), "Cliff, Swamp and Bail in Ken's team")
	# training by name
	Kennel.money = 0     # the five dogs bought
	Kennel.remember_run(40, ["Mac", "Snow"], [60, 70], "crystal_tutorial")
	ok(int(Kennel.trained["Mac"]) == 12 and int(Kennel.trained["Snow"]) == 8, "a new course trains each dog by name (+8; Mac, a Quick Learner, +12)")
	Kennel.remember_run(40, ["Mac", "Snow"], [60, 70], "crystal_tutorial")
	ok(int(Kennel.trained["Snow"]) == 12, "a rerun: +4")
	ok(Kennel.level("Mac") == (18 + 60) / 20, "a dog's level: its training and affinity together (Mac %d)" % Kennel.level("Mac"))
	ok(Kennel.money == 120, "the freight runs paid (60 each, %d)" % Kennel.money)
	# the checklist, in order
	ok(not Expedition.ready() and Expedition.next_step().begins_with("Build a sled"), "first: build a sled")
	ok(Expedition.build_sled() != "", "no sled without the materials")
	for k in 3:
		ok(Expedition.cut_pole(k) and Expedition.cut_pole(k), "two poles from birch %d" % k)
	ok(not Expedition.cut_pole(0), "a cut birch gives no more")
	for k in 4:
		Expedition.buy("Rawhide lashing")
	ok(Expedition.count("Rawhide lashing") == 4 and Kennel.money == 80, "lashing from Ken's counter")
	ok(Expedition.build_sled().contains("Ash runners"), "and the runners and brake claw from Acorn and Ruby (Crystal has no hardwood or forge)")
	Expedition.add("Ash runners", 2)          # bought from Walter Log and Philip Tank (tests/towns_test.gd)
	Expedition.add("Steel brake claw", 1)
	ok(Expedition.build_sled() == "" and Expedition.sled_built and Expedition.count("Birch poles") == 0, "the sled built")
	ok(Expedition.next_step().begins_with("Train the dogs"), "next: train the dogs")
	ok(Expedition.buy("Mukluks") == "" and Expedition.buy("Beaver mitts") != "", "mukluks bought; then the money runs out")
	Kennel.team = ["Snow", "Shoe", "Pot", "Pie", "Mac", "Cheese", "Spark", "Plug"]
	for n in Kennel.team:
		Kennel.trained[n] = 100
	ok(Expedition.next_step().begins_with("Food"), "trained: next, food and medicine")
	Expedition.outfit_all()
	ok(Expedition.ready() and Expedition.hp() >= 300, "outfitted and trained: ready (%d HP packed)" % Expedition.hp())
	ok(Expedition.minutes() == 4, "the passage takes at least %d minutes (real time)" % Expedition.minutes())
	# healing food (owner): faster than resting; eaten from the bag
	ok(Economy.heal("Pemmican") == 30 and Economy.heal("Trail cake") == 40 and Economy.heal("Salve") == 50, "pemmican, Trail cake and Salve heal")
	var gs := GameState.g()
	gs.health = 40.0
	gs.uses.give("Pemmican", "Food", 1)
	var hud := CrystalHud.new()
	hud._ate("Pemmican")
	ok(gs.health == 70.0 and gs.uses.count("Pemmican") == 0, "eaten from the bag: +30 HP")
	hud.free()
	# Ken's beaver mitts (owner): one in a dog house in each yard; both back to Ken, +30, and they're yours
	var k0 := Kennel.ken
	var m0 := Expedition.count("Beaver mitts")
	ok(Kennel.find_mitt("sales") and not Kennel.find_mitt("sales"), "a mitt in the sales yard's dog house (once)")
	ok(not Kennel.return_mitts(), "one mitt isn't the pair")
	ok(Kennel.find_mitt("yard") and Kennel.return_mitts() and Kennel.ken == k0 + 30, "both back to Ken: +30 friendship")
	ok(Expedition.count("Beaver mitts") == m0 + 1, "and his mitts count as your winter gear")
	# the booth
	Expedition.reset()
	y = load("res://scenes/ken_yard.tscn").instantiate()
	root.add_child(y)


func _process(_d):
	frames += 1
	if frames == 3:
		y.at_booth()
		var txt := _texts(y.panel_body)
		ok(txt.contains("Not ready") and not y.ken_booth, "the booth, not ready: the barrier stays down and says why")
		y.close_panel()
		y.pos = y.BIRCHES[3]
		y._process(0.016)
		ok(y.near.get("kind", "") == "birch", "at a birch by the road: Shift cuts a pole")
		y._act()
		ok(Expedition.count("Birch poles") == 1, "a pole cut in the yard")
		Expedition.outfit_all()
		y.at_booth()
		txt = _texts(y.panel_body)
		var q: Quests = GameState.g().quests
		ok(q.step.has("Summer Passage"), "the booth: Chance Encounter gives the Summer Passage quest (the quests map)")
		ok(int(q.step["Summer Passage"]) == 2, "outfitted and Ken along: the next step is to cross")
		ok(y.ken_booth and txt.contains("It's too dangerous to go alone. You've barely started training. I'm coming with you."), "ready: Ken comes over, and comes along")
		var go: Button = y.panel_body.get_node("GoOn")
		go.pressed.emit()
		txt = _texts(y.panel_body)
		ok(txt.contains("Are you sure you are ready to leave? The summer passage is extremely dangerous and takes at least 4 minutes to complete."), "the last word: at least 4 minutes")
		ok(_find(y.panel_body, "Leave") != null, "Leave, or Not yet")
		# Ken's old brushbow sled (owner): repaired before the first run
		Kennel.sled_repaired = false
		y.repair_step = 0
		y.show_team()
		ok(y.run_team() == "no sled", "no run before the old sled is repaired")
		y.close_panel()
		for i in 3:
			y.old_sled()
		ok(Kennel.sled_repaired and y.old_crack.rotation.z == 0.0, "three steps: a new stanchion, lashed, tightened; the sled repaired")
		y.queue_free()
	if frames == 6:
		v = load("res://scenes/vista.tscn").instantiate()
		root.add_child(v)
	if frames == 8:
		ok(v.alpaca.visible and not v.done, "the vista: an alpaca grazing")
		var p0: Vector3 = v.alpaca.position
		v.advance(11.0)
		ok(v.alpaca.position.y > p0.y + 2.0, "it scampers up the slope (%.1f m higher)" % (v.alpaca.position.y - p0.y))
		v.advance(10.0)
		ok(v.done and not v.alpaca.visible and v.caption.text.contains("I see the station"), "the cut scene ends on the snowy slopes and the research station")
		ok(Practice.ENTRIES.any(func(g): return g[0] == "The summer passage"), "the passage in the bag's Practice tab")
		print("passage: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
	return false


func _texts(n: Node) -> String:
	var t := ""
	for c in n.get_children():
		if c is Label:
			t += (c as Label).text + "\n"
		t += _texts(c)
	return t


func _find(n: Node, nm: String) -> Node:
	for c in n.get_children():
		if c.name == nm:
			return c
		var f := _find(c, nm)
		if f:
			return f
	return null
