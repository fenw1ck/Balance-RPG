extends SceneTree
## Headless check: godot --headless --path game -s tests/controls_test.gd
## Controller and touch (owner, 16 Dec 2026): the pad's buttons drive the sled, the knots and the tangle;
## the touch bar has the Shift action, a brake, and in a tangle the walk and hold buttons.
var s
var n := 0
var fails: Array = []
var phase := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Knot.SAVE = "user://knots_controls_test.cfg"
	Knot.tied = {}
	Knot._loaded = true
	Practice.mode = "knot:slipped_clove_hitch"
	s = load("res://scenes/sled_tutorial.tscn").instantiate()
	root.add_child(s)


func _process(_d):
	n += 1
	if n < 6:
		return false
	var c = s.course
	if phase == 0:
		# a knot on the pad: the D-pad does over, under and the turns
		ok(c.knot_open, "a knot open")
		c.knot_move("standing")
		c.knot_move("running")
		ok(s._pad(JOY_BUTTON_DPAD_RIGHT) and c.knot.step == 3, "D-pad right: a turn clockwise round the post")
		ok(s._pad(JOY_BUTTON_DPAD_UP) and c.knot.step == 4, "D-pad up: over")
		s._pad(JOY_BUTTON_DPAD_DOWN)
		ok(c.knot.step == 4 and c.knot.mistakes == 1, "D-pad down (under) is the wrong move here: the rope slips")
		c.knot_open = false
		s._quick_hookup()
		phase = 1
		return false
	if phase == 1:
		# driving on the pad
		var hook_before: bool = c.hook_set
		s._pad(JOY_BUTTON_X)
		ok(c.hook_set != hook_before, "X: the snow hook")
		s._pad(JOY_BUTTON_A)
		ok(c.target > 0.0, "A: hike")
		s._pad(JOY_BUTTON_LEFT_SHOULDER)
		ok(c.runner == "left", "LB: the left runner (%s)" % c.runner)
		s._pad(JOY_BUTTON_DPAD_DOWN)
		ok(c.brake_down, "D-pad down: the drag mat off its hook")
		ok(s.drive_buttons.size() >= 9 and s.tangle_buttons.size() == 3, "touch: the driving bar with Do it and Brake; the tangle's walk and hold")
		# a tangle: the touch bar changes, A holds the dog beside you
		c.speed = 0.0
		c.target = 0.0
		c.dist = 25.0
		c._start_tangle([2, 3], -1)
		c.command("stake")
		s._touch_bar()
		ok(s.tangle_buttons.all(func(b): return b.visible) and not s.drive_buttons[0].visible, "in a tangle: < Sled, Leaders >, Hold dog")
		c.walk_line(1.0)
		s.touch_hold = true
		s._tangle_keys(0.1)
		s.touch_hold = false
		s._tangle_keys(0.1)
		ok(c.held == 2 or c.held == 3, "Hold dog (a tap): the dog beside you (%d)" % c.held)
		var k: int = c.next_crossing(c.held)
		var fix: String = SledCourse.fix_for(c.crossings[k])
		var pad: int = {"over": JOY_BUTTON_DPAD_UP, "under": JOY_BUTTON_DPAD_DOWN, "turn_ccw": JOY_BUTTON_DPAD_LEFT, "turn_cw": JOY_BUTTON_DPAD_RIGHT}[fix]
		s._pad(pad)
		ok(c.crossings[k]["done"], "the D-pad's reverse move frees the loop (%s)" % fix)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Knot.SAVE))
		print("controls: %d failed" % fails.size())
		quit(0 if fails.is_empty() else 1)
	return false
