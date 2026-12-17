extends SceneTree
## Headless check: godot --headless --path game -s tests/bag_pad_test.gd
## The bag on a controller (owner, 16 Dec 2026): LB / RB change tabs, the D-pad moves focus between
## buttons, A presses the focused one, B closes.
var fails: Array = []
var b
var frames := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	b = load("res://scripts/bag.gd").new()
	root.add_child(b)


func _process(_d):
	frames += 1
	if frames == 2:
		b.toggle()
		ok(b.shown and b.tab == "Bag", "Start opens the bag")
		b.tab = "Settings"
		b._build()
	if frames == 4:
		var f: Control = root.get_viewport().gui_get_focus_owner()
		ok(f != null and b.body.is_ancestor_of(f), "a button of the page has focus, for the D-pad")
		ok(b.pad(JOY_BUTTON_RIGHT_SHOULDER) and b.tab == "Credits", "RB: the next tab")
		ok(b.pad(JOY_BUTTON_RIGHT_SHOULDER) and b.tab == "Bag", "RB wraps round")
		ok(b.pad(JOY_BUTTON_LEFT_SHOULDER) and b.tab == "Credits", "LB: the tab before")
		b.tab = "Practice"
		b._build()
	if frames == 6:
		var f: Control = root.get_viewport().gui_get_focus_owner()
		ok(f is Button and (f as Button).text.length() > 0, "Practice: the first entry focused (%s)" % ((f as Button).text if f is Button else "none"))
		ok(b.pad(JOY_BUTTON_B) and not b.shown, "B closes")
		ok(not b.pad(JOY_BUTTON_B), "closed: the buttons go back to the game")
		# Characters (owner): everyone, filtered and sorted by city
		var all: Array = b.character_rows()
		ok(all.size() > 100, "Characters: everyone in Balance (%d)" % all.size())
		b.char_city = "Crystal"
		var cr: Array = b.character_rows()
		ok(cr.size() >= 8 and cr.all(func(c): return c["home"] == "Crystal") and cr.any(func(c): return c["name"] == "Ken Nell"), "filtered by city: Crystal's %d, Ken among them" % cr.size())
		b.char_city = "All"
		b.char_by = "City"
		var bc: Array = b.character_rows()
		ok(String(bc[0]["home"]) <= String(bc[bc.size() - 1]["home"]), "sorted by city")
		b.char_where = "best"
		b.char_city = "Research Station"
		ok(b.character_rows().any(func(c): return c["name"] == "Jen Errator"), "by where they would thrive: Jen at the Research Station")
		# Practice: the trash hides a tested chunk; it can be shown again (owner)
		GameSettings.hidden = {}
		b.tab = "Practice"
		b.show_hidden = false
		b._build()
		var tr: Button = b.body.find_child("Trash tangle_leg", true, false)
		ok(tr != null, "each Practice entry has a trash button")
		if tr:
			tr.pressed.emit()
		var live: Array = b.body.get_children().filter(func(n): return not n.is_queued_for_deletion())
		var still: Array = []
		for n in live:
			still += n.find_children("Try tangle_leg", "", true, false)
		ok(GameSettings.hidden.has("tangle:leg") and still.is_empty(), "trashed: hidden from the list")
		b.show_hidden = true
		b._build()
		var backs: Array = []
		for n in b.body.get_children().filter(func(n): return not n.is_queued_for_deletion()):
			backs += n.find_children("Trash tangle_leg", "", true, false)
		var back: Button = backs[0] if not backs.is_empty() else null
		if back:
			back.pressed.emit()
		ok(not GameSettings.hidden.has("tangle:leg"), "and shown again")
		# tester mode: every prerequisite met
		Kennel.path = "user://kennel_tester_test.cfg"
		Expedition.path = "user://passage_tester_test.cfg"
		Kennel.reset(1)
		Expedition.reset()
		Practice.meet_prerequisites()
		ok(Kennel.dogs.size() == 5 and Kennel.sled_repaired and Kennel.team.size() == 8 and Expedition.ready(), "tester mode: dogs bought, sled repaired, a trained team, outfitted: ready for the passage")
		print("bag pad: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
	return false
