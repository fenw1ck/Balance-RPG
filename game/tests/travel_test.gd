extends SceneTree
## Headless check: godot --headless --path game -s tests/travel_test.gd
## Crystal is part of Balance (owner, 16 Dec 2026): one bag and one money; the rings are fast travel points
## (click a built town on the map, yes, arrive at its ring); Balance's saves keep Crystal; coming back by a
## ring brings the world back as you left it while the bag and money stay as they are now.
var fails: Array = []
var m
var y
var f := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Kennel.path = "user://kennel_travel_test.cfg"
	Expedition.path = "user://passage_travel_test.cfg"
	Kennel.reset(1)
	Expedition.reset()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _process(_d):
	f += 1
	if f == 4:
		var g := GameState.g()
		g.money = 300
		ok(Kennel.money == 300, "Ken's prices in Balance's money")
		Kennel.sled_repaired = true
		ok(Save.write(m, "travel_test"), "a Balance save")
		var d := Save.read("travel_test")
		ok(d.has("crystal") and bool(d.crystal.kennel.sled_repaired), "Balance's save keeps Crystal (Ken's old sled repaired)")
		Kennel.sled_repaired = false
		Save.unpack(m, d)
		ok(Kennel.sled_repaired, "and loading it brings Crystal back")
		# back by a ring: the world as it was, the bag and money as they are now
		m.day = 7
		Save.write(m, "travel_test")
		g.uses.give("Mukluks", "Key items", 1)
		g.money = 40
		m.day = 99
		Save.unpack(m, Save.read("travel_test"), false)
		ok(m.day == 7 and g.uses.count("Mukluks") == 1 and g.money == 40, "by a ring: the day comes back; the bag and money stay live")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path("travel_test")))
		# the map: a built town's ring offers fast travel
		GameSettings.tester = false
		var wm0 = m.worldmap
		wm0.offer("Crystal")
		ok(wm0.ask_label.text.contains("dark") and not (wm0.ask.find_child("Yes", true, false) as Button).visible, "a real game: the rings are dark until the finale (owner)")
		GameSettings.tester = true
		var wm = m.worldmap
		wm.visible = true
		wm.canvas.size = Vector2(1280, 720)
		var at: Vector2 = wm._view() * wm.to_px(wm.towns.cities["Crystal"][0], wm.towns.cities["Crystal"][1])
		ok(wm.click(at) == "Crystal" and wm.ask.visible and wm.ask_label.text.contains("Fast travel to Crystal?"), "click Crystal on the map: Fast travel to Crystal?")
		var cap: Vector2 = wm._view() * wm.to_px(wm.towns.cities["Capital"][0], wm.towns.cities["Capital"][1])
		wm.ask.visible = false
		ok(wm.click(cap) == "" and not wm.ask.visible, "a town not built yet: no ring to travel to")
		m.queue_free()
	if f == 7:
		GameState.g().arrive = "Crystal"
		y = load("res://scenes/ken_yard.tscn").instantiate()
		root.add_child(y)
	if f == 10:
		ok(y.pos.distance_to(y.RING) < 3.0 and GameState.g().arrive == "", "arrived out of Crystal's ring")
		y.pos = y.RING + Vector3(0, 0, 1.0)
		y._process(0.016)
		ok(y.near.get("kind", "") == "ring", "at the ring, Shift opens the map (tester mode)")
		GameSettings.tester = false
		print("travel: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
	return false
