extends SceneTree
## Headless check: godot --headless --path game -s tests/station_test.gd
## The Research Station, part one (owner, 16 Dec 2026): Bess runs to you, her story, food for HP before the
## first door, the vent (she won't), the dark dome, the door opened for her (+10 friendship), the quest.
var fails: Array = []
var s
var f := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	s = load("res://scenes/station.tscn").instantiate()
	root.add_child(s)


func _walk_to(p: Vector3) -> void:
	for i in 600:
		var d: Vector3 = p - s.pos
		if Vector2(d.x, d.z).length() < 0.4:
			break
		s.move_in = Vector2(d.x, d.z).normalized()
		s._process(1.0 / 30.0)
	s.move_in = Vector2.ZERO
	s._process(1.0 / 30.0)


func _process(_d):
	f += 1
	if f != 3:
		return false
	var g = GameState.g()
	var q: Quests = g.quests
	ok(q.step.has("Retake the Research Station"), "arriving: Retake the Research Station begins")
	for i in 120:          # Bess runs to you
		s._process(1.0 / 30.0)
	ok(s.pos.distance_to(s.bess_pos) < 18.0, "Bess comes running from her camp")
	_walk_to(s.bess_pos + Vector3(0, 0, 1.5))
	ok(s.near.get("kind", "") == "bess", "beside her: Shift to talk")
	var pa := InputEventJoypadButton.new()
	pa.button_index = JOY_BUTTON_A
	pa.pressed = true
	s._unhandled_input(pa)          # a controller: A does it
	ok(s.panel.visible and _texts().contains("You've got to help me! They're sick- we have to get inside."), "her first words (the owner's)")
	(s.panel_body.get_node("WhatHappened") as Button).pressed.emit()
	var told := _texts()
	var pages := 1
	for i in 12:                    # the story in short pages (owner, 17 Dec 2026)
		var last = _live("GetInside")
		if last:
			break
		(_live("Next") as Button).pressed.emit()
		told += _texts()
		pages += 1
	ok(told.contains("excited looks a lot like scared") and pages >= 3, "her story (the owner's words), in %d short pages" % pages)
	(_live("GetInside") as Button).pressed.emit()
	ok(int(q.step["Retake the Research Station"]) == 1 and s.stage == "to_door", "met: next, the first door")
	var food0: int = g.uses.count("Pemmican")
	_walk_to(s.DOOR + Vector3(0, 0, 1.0))
	ok(s.near.get("kind", "") == "door", "at the first dome's door")
	s._act()
	ok(_texts().contains("The door is locked! There must be another way in."), "the door checked: the owner's line")
	ok(g.uses.count("Pemmican") == food0 + 1, "before the first door Bess gives you food for HP")
	s.close_panel()
	for i in 120:                   # she steps aside from the door
		s._process(1.0 / 30.0)
	_walk_to(s.bess_pos + Vector3(1.2, 0, 0.8))
	s._act()
	if not s.say_label.text.contains("another way"):
		print("  near ", s.near, " d ", s.pos.distance_to(s.bess_pos), " say ", s.say_label.text)
	ok(s.say_label.text.contains("There must be another way in"), "Bess, spoken to again: \"There must be another way in.\"")
	_walk_to(s.VENT + Vector3(1.0, 0, 0.9))
	ok(s.near.get("kind", "") == "vent", "the vent: Bess won't, you climb in")
	s._act()
	ok(s.where == "tunnel", "in the vent (first person, a crawl)")
	_walk_to(s.TUNNEL + Vector3(0, 0, -s.TUNNEL_LEN + 1.0))
	ok(s.near.get("kind", "") == "drop", "the end of the duct")
	s._act()
	ok(s.where == "inside", "into the dark first dome")
	var fwd := Vector3(-sin(s.cam_yaw), 0, -cos(s.cam_yaw))
	ok(fwd.dot((s.DOOR - s.pos).normalized()) > 0.9, "the view turns to the door as you drop in")
	var hp0: float = g.health
	ok(s.patches.size() > 10, "the Grime patches are known (%d)" % s.patches.size())
	_walk_to(s.DOOR + Vector3(0, 0, -1.4))
	ok(s.near.get("kind", "") == "unlock", "the door, from the inside")
	s._act()
	ok(s.stage == "opened" and int(g.people.friendship.get("Bess Friend", 0)) >= 10, "unlocked for Bess: +10 friendship")
	ok(int(q.step["Retake the Research Station"]) == 2, "the quest: on to the labs")
	# the other domes are solid; the purple hurts, and below a quarter of your HP the Grime takes hold
	var other: Array = s.solids[0]
	ok(s._blocked(other[0] + Vector3(float(other[1]) - 0.5, 0, 0)), "the other domes are solid")
	s.where = "outside"
	var pt: Array = s.patches[0]
	s.pos = pt[0]
	g.health = 20.0
	var b0: int = s.labs.on_me
	for i in 120:
		s._grime(1.0 / 30.0)
	ok(g.health < 20.0 and s.labs.on_me > b0, "the purple patch: HP lost (%.1f), and under 25%% a barnacle grows (%d)" % [g.health, s.labs.on_me])
	print("station: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return false


func _live(n: String) -> Node:
	for c in s.panel_body.get_children():
		if c.name == n and not c.is_queued_for_deletion():
			return c
	return null


func _texts() -> String:
	var t := ""
	for c in s.panel_body.find_children("*", "Label", true, false):
		if not c.is_queued_for_deletion():
			t += (c as Label).text + "\n"
	return t
