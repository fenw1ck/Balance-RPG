extends SceneTree
## Headless check: godot --headless --path game -s tests/ken_yard_test.gd
## Ken's yard (owner, 16 Dec 2026): money for five dogs; five for sale from five litters; names from the
## litter, typed, or the dice (seven at a time), never repeated; Ken's team of ten behind a gate that
## opens once friends with Ken; Ridge, the old dog, follows Ken; walking, meeting and buying in the scene.
var s
var n := 0
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Kennel.path = "user://kennel_test.cfg"
	Kennel.reset(1)
	ok(Kennel.money == GameState.g().money, "Ken's prices are paid in Balance's money (owner)")
	Kennel.money = Kennel.PRICE * 5     # earned on the way (owner: or go and earn a little more)
	# the rules
	ok(Kennel.for_sale.size() == 5, "five for sale")
	var lits := {}
	for d in Kennel.for_sale:
		lits[d["litter"]] = true
		ok(not Kennel.litter(d["litter"]).is_empty(), "%s is a litter" % d["litter"])
	ok(lits.size() == 5, "each from its own litter")
	ok(Kennel.data()["ken_team"].size() == 10, "Ken has ten dogs")
	ok(Kennel.dice(0).size() == 7 and Kennel.dice(1) != Kennel.dice(0), "the dice: seven names, then seven more")
	ok(not Kennel.free_names().has("Snow") and not Kennel.free_names().has("Ridge"), "tutorial and Ken's names are taken")
	ok(Kennel.name_problem("snow") != "", "no repeated names (Snow)")
	ok(Kennel.name_problem("") != "" and Kennel.name_problem("R2D2") != "", "a name, letters only")
	var lit: String = Kennel.for_sale[1]["litter"]
	var first: String = Kennel.litter_names(lit)[0]
	ok(Kennel.buy(1, first) == "", "buy with a litter name (%s)" % first)
	ok(not Kennel.litter_names(lit).has(first), "the name is used up")
	ok(Kennel.buy(2, first) != "", "and cannot be used again")
	ok(Kennel.buy(1, "Tea") != "", "a sold dog cannot be bought again")
	ok(Kennel.buy(2, "biscuit") == "" and Kennel.dogs[1]["name"] == "Biscuit", "a typed name (capitalised)")
	ok(Kennel.buy(3, Kennel.dice(0)[0]) == "", "a name from the dice")
	ok(Kennel.money == Kennel.PRICE * 2, "money spent (%d left)" % Kennel.money)
	ok(Kennel.buy(0, "Toast") == "" and Kennel.buy(4, "Jam") == "", "five dogs bought")
	ok(Kennel.money == 0, "no money left")
	# saved and loaded
	Kennel.ken = 30
	ok(Kennel.remember_run(55, ["Snow", "Shoe"], [72, 44], "crystal_tutorial") == 10 and Kennel.ken == 40, "a new course run: Ken +10")
	ok(Kennel.remember_run(50, ["Snow"], [70], "crystal_tutorial") == 5 and Kennel.ken == 45, "a rerun: Ken +5")
	Kennel.loaded = false
	Kennel.dogs = []
	Kennel.ensure_loaded()
	ok(Kennel.dogs.size() == 5 and Kennel.ken == 45 and int(Kennel.runs["crystal_tutorial"]) == 2, "the kennel is saved and loaded")
	ok(Kennel.training == 55 and int(Kennel.affinity["Snow"]) == 70, "training and affinity kept between runs")
	# the friendship gate
	Kennel.reset(1)
	ok(not Kennel.friends(), "not friends with Ken at first")
	ok(Kennel.talk() and not Kennel.talk() and Kennel.ken == 0, "talking is news, not friendship")
	s = load("res://scenes/ken_yard.tscn").instantiate()
	root.add_child(s)


func _step(sec: float, v := Vector2.ZERO) -> void:
	s.move_in = v
	for i in int(sec * 30):
		s._process(1.0 / 30.0)
	s.move_in = Vector2.ZERO


func _process(_d):
	n += 1
	if n < 3:
		return false
	ok(s.sale.size() == 5 and s.team.size() == 9 and not s.ridge.is_empty(), "five dogs for sale, nine in Ken's back yard, and Ridge")
	ok(s.sale.all(func(d): return d["player"] != null), "every dog is the rigged husky")
	var z0: float = s.pos.z
	_step(1.0, Vector2(0, -1))
	ok(s.pos.z < z0 - 2.5, "walking forward (%.1f m)" % (z0 - s.pos.z))
	# to the third dog for sale
	s.pos = Vector3(0, 0, 8.5)
	_step(0.1)
	ok(s.near.get("kind", "") == "sale" and s.near["i"] == 2, "beside the middle dog's circle")
	ok(s.prompt.text.contains("meet"), "prompt: " + s.prompt.text)
	s._act()
	ok(s.panel.visible, "its panel shows")
	s._act()     # Shift: buy and name it
	ok(s.naming == 2, "naming it")
	s.roll_dice()
	var row: Node = s.panel_body.get_node("DiceNames")
	ok(row.get_child_count() == 7, "the dice shows seven names")
	s.name_edit.text = "Snow"
	ok(s.confirm_name() != "" and s.naming == 2, "Snow is taken: still naming")
	s.name_edit.text = (row.get_child(0) as Button).text
	ok(s.confirm_name() == "" and Kennel.for_sale[2]["sold"], "bought and named %s" % Kennel.for_sale[2]["name"])
	ok(s.sale[2]["label"].text.begins_with("Yours"), "its sign says so")
	# your team for a run, at the shop counter (owner: positions chosen in Ken's yard)
	s.pos = s.SHOP + Vector3(0, 0, 5.6)
	_step(0.1)
	ok(s.near.get("kind", "") == "counter" and s.prompt.text.contains("team"), "at the counter: choose your team")
	s._act()
	ok(s.panel.visible and s.team_pick.size() == 8, "the team panel: eight places")
	ok(s.team_pick[6] == Kennel.for_sale[2]["name"], "your dog goes in at lead by default (%s)" % s.team_pick[6])
	s.team_pick[0] = s.team_pick[6]
	ok(s.run_team() == "twice", "a dog cannot be in two places")
	s.close_panel()
	# Ken, a man of few words (owner): ask him the names question
	s.talk_ken()
	var ask: Button = s.panel_body.get_node_or_null("AskNames")
	ok(s.panel.visible and ask != null, "talking to Ken: his line, and a question to ask")
	if ask:
		ask.pressed.emit()
	var said := ""
	for ch in s.panel_body.get_children():
		if ch is Label:
			said += (ch as Label).text
	ok(said.contains("Of course I know all their names."), "\"Do you know all their names?\" \"Of course I know all their names.\"")
	s.close_panel()
	# Balance's layout (owner): the bag opens with I, the Bag button bottom right, Do it beside it
	var ik := InputEventKey.new()
	ik.keycode = KEY_I
	ik.pressed = true
	s._unhandled_input(ik)
	ok(s.bag.shown and s.bag.uses == GameState.g().uses, "I opens Balance's bag in Ken's yard")
	s._unhandled_input(ik)
	ok(not s.bag.shown, "and closes it")
	var st := InputEventJoypadButton.new()
	st.button_index = JOY_BUTTON_START
	st.pressed = true
	s._unhandled_input(st)
	ok(s.bag.shown, "a controller: Start opens the bag")
	s._unhandled_input(st)
	ok(s.chud.bag_btn.text == "Bag" and s.chud.bag_btn.offset_left == CrystalHud.BAG_AT.position.x, "the Bag button where the main world has it")
	# the gate, shut
	s.pos = Vector3(0, 0, -10.0)
	_step(1.0, Vector2(0, -1))
	ok(s.pos.z > s.FENCE_Z, "the gate is shut before friends with Ken")
	# Ridge follows Ken
	_step(12.0)
	ok(s.ridge["pos"].distance_to(s.ken_pos) < 3.0, "Ridge keeps close to Ken (%.1f m)" % s.ridge["pos"].distance_to(s.ken_pos))
	# friends: the gate opens and the back yard is open
	Kennel.ken = Kennel.FRIENDS
	_step(2.0)
	s.pos = Vector3(0, 0, -10.0)
	_step(1.5, Vector2(0, -1))
	ok(s.pos.z < s.FENCE_Z - 1.0, "friends with Ken: through the gate")
	s.pos = s.team[0]["centre"] + Vector3(0, 0, 2.0)
	_step(0.1)
	ok(s.prompt.text.contains("pat"), "pat Ken's dogs: " + s.prompt.text)
	var walked := 0.0
	var last: Vector3 = s.ken_pos
	for i in 40:
		_step(0.5)
		walked += s.ken_pos.distance_to(last)
		last = s.ken_pos
	ok(walked > 5.0, "Ken walks his yard (%.0f m)" % walked)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Kennel.path))
	print("ken: %d failed" % fails.size())
	quit(0 if fails.is_empty() else 1)
	return true
