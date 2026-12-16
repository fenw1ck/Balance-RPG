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
		print("bag pad: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
	return false
