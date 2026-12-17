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
	ok(_texts().contains("excited looks a lot like scared"), "her story (the owner's words)")
	(s.panel_body.find_child("GetInside", true, false) as Button).pressed.emit()
	ok(int(q.step["Retake the Research Station"]) == 1 and s.stage == "to_door", "met: next, the first door")
	var food0: int = g.uses.count("Pemmican")
	_walk_to(s.DOOR + Vector3(0, 0, 1.0))
	ok(s.near.get("kind", "") == "door", "at the first dome's door")
	s._act()
	ok(g.uses.count("Pemmican") == food0 + 1, "before the first door Bess gives you food for HP")
	s.close_panel()
	_walk_to(s.VENT + Vector3(1.0, 0, 0.9))
	ok(s.near.get("kind", "") == "vent", "the vent: Bess won't, you climb in")
	s._act()
	ok(s.where == "tunnel", "in the vent (first person, a crawl)")
	_walk_to(s.TUNNEL + Vector3(0, 0, -s.TUNNEL_LEN + 1.0))
	ok(s.near.get("kind", "") == "drop", "the end of the duct")
	s._act()
	ok(s.where == "inside", "into the dark first dome")
	_walk_to(s.DOOR + Vector3(0, 0, -1.4))
	ok(s.near.get("kind", "") == "unlock", "the door, from the inside")
	s._act()
	ok(s.stage == "opened" and int(g.people.friendship.get("Bess Friend", 0)) >= 10, "unlocked for Bess: +10 friendship")
	ok(int(q.step["Retake the Research Station"]) == 2, "the quest: on to the labs")
	print("station: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return false


func _texts() -> String:
	var t := ""
	for c in s.panel_body.find_children("*", "Label", true, false):
		t += (c as Label).text + "\n"
	return t
