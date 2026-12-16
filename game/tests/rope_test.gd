extends SceneTree
## Headless check: godot --headless --path game -s tests/rope_test.gd
## The rope rig (owner, 16 Dec 2026): a finger drags the running end into the over or under wedge, or
## carries it round the leg, and the loop at hand comes free; a wrong way tightens it.
var s
var n := 0
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	s = load("res://scenes/sled_tutorial.tscn").instantiate()
	root.add_child(s)
	root.size = Vector2i(1280, 720)


func _frames(k: int) -> void:
	for i in k:
		s._process(1.0 / 30.0)


func _setup(kind: String, dir: int) -> int:
	var c = s.course
	c._start_tangle([2, 3], -1)
	c.command("stake")
	c.hold(2)
	var k: int = c.next_crossing(2)
	c.crossings[k]["kind"] = kind
	c.crossings[k]["dir"] = dir
	c.crossings[k]["part"] = 0
	s.rope_for = -1
	_frames(20)
	return k


func _process(_d):
	n += 1
	if n < 4:
		return false
	var c = s.course
	c.by_hand = false
	c.donut_on = false     # the 3D rope on the leg (the donut puzzle has its own tests)
	for i in 9:
		c.command("hookup_next")
	c.command("snow_hook")
	c.dist = 25.0
	var r: RopeRig = s.rope_rig
	# an overhand loop: undone by passing back under, down-left into the under wedge
	var k := _setup("overhand", 1)
	ok(r.visible and r.wedges, "the rope rig shows the loop, with the over/under wedges")
	var end := r._screen(r.pts[RopeRig.N - 1])
	var cx := r._screen(r.cross_at)
	r.press(end)
	ok(r.grab >= RopeRig.N - 5, "a finger takes the running end")
	r.drag(cx + Vector2(0, 5))
	r.drag(cx + Vector2(-60, 40))
	r.release()
	_frames(2)
	ok(c.crossings[k]["done"], "dragged down-left into the under wedge: the overhand loop comes free")
	# an underhand loop: dragged up-left (over) is right; down-left (under) would tighten it
	k = _setup("underhand", 1)
	r.press(r._screen(r.pts[RopeRig.N - 1]))
	cx = r._screen(r.cross_at)
	r.drag(cx)
	r.drag(cx + Vector2(-60, 40))
	r.release()
	_frames(2)
	ok(c.crossings[k]["twisted"], "the wrong wedge tightens it")
	c.command("undo")
	s.rope_for = -1
	_frames(5)
	r.press(r._screen(r.pts[RopeRig.N - 1]))
	cx = r._screen(r.cross_at)
	r.drag(cx)
	r.drag(cx + Vector2(-60, -40))
	r.release()
	_frames(2)
	ok(c.crossings[k]["done"], "undone, then up-left into over: free")
	# a turn: the way it went round on screen, and the way that undoes it
	for dir in [1, -1]:
		k = _setup("turn", dir)
		ok(r.visible and not r.wedges, "a turn (dir %d): no wedges" % dir)
		var centre := r._screen(r.limb_a.lerp(r.limb_b, 0.5))
		var went := 0.0                     # the laid rope's own winding on screen
		var last := (r._screen(r.pts[1]) - centre).angle()
		for i in range(2, RopeRig.N - 3):
			var a := (r._screen(r.pts[i]) - centre).angle()
			went += angle_difference(last, a)
			last = a
		var fix := SledCourse.fix_for(c.crossings[k])
		ok((went > 0.0) == (fix == "turn_ccw"), "a rope wound clockwise on screen is unwound counterclockwise (dir %d, wound %.0f deg, fix %s)" % [dir, rad_to_deg(went), fix])
		r.press(r._screen(r.pts[RopeRig.N - 1]))
		var sgn := -1.0 if went > 0.0 else 1.0     # carry the end round the other way
		var a0 := (r.hand_screen - centre).angle()
		for i in 40:
			r.drag(centre + Vector2.from_angle(a0 + sgn * TAU * (i + 1) / 36.0) * 90.0)
		r.release()
		_frames(2)
		ok(c.crossings[k]["done"], "carried round the leg the opposite way: the turn comes free (dir %d)" % dir)
	print("rope: %d failed" % fails.size())
	quit(0 if fails.is_empty() else 1)
	return true
