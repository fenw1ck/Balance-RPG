extends SceneTree
## Headless check: godot --headless --path game -s tests/practice_test.gd
## The bag's Practice tab (owner, 16 Dec 2026): every entry opens its part of the game in the right state.
var fails: Array = []
var queue: Array = []
var s
var n := 0
var cur := ""


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Kennel.path = "user://kennel_practice_test.cfg"
	Kennel.reset(1)
	Kennel.money = Kennel.PRICE       # earned on the way
	Kennel.buy(0, "Toast")
	Kennel.team = ["Snow", "Shoe", "Pot", "Pie", "Mac", "Cheese", "Toast", "Plug"]
	Knot.SAVE = "user://knots_practice_test.cfg"
	Knot.tied = {}
	Knot._loaded = true
	for sec in Practice.ENTRIES:
		for e in sec[1]:
			if not String(e[0]).begins_with("ken"):
				queue.append(e[0])
	ok(queue.size() >= 8, "the Practice tab lists the rope puzzles and the sled parts (%d)" % queue.size())
	_next()


func _next() -> void:
	if s:
		s.queue_free()
		s = null
	if queue.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Knot.SAVE))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Kennel.path))
		print("practice: %d failed" % fails.size())
		quit(0 if fails.is_empty() else 1)
		return
	cur = queue.pop_front()
	Practice.mode = cur
	s = load("res://scenes/sled_tutorial.tscn").instantiate()
	root.add_child(s)
	n = 0


func _process(_d):
	if s == null:
		return false
	n += 1
	if n < 6:
		return false
	var c = s.course
	match cur.get_slice(":", 0):
		"knot":
			ok(c.knot_open and c.knot.recipe == cur.get_slice(":", 1) and c.knot_goal == "practice", cur + ": the knot is ready to tie")
			ok(s.rope_rig.visible and s.knot_target != Vector3.ZERO, cur + ": the rope in 3D, at its rod")
			if cur == "knot:slipped_clove_hitch":     # by hand: hold the standing part, take the end, go round the post
				var r: RopeRig = s.rope_rig
				r.press(r._screen(r.pts[3]))
				for i in 6:
					r.drag(r._screen(r.pts[3]), 0.1)
				r.release()
				ok(c.knot.step == 2, "by hand: taking hold (the standing part and the running end) is the first two moves")
				s._process(0.03)
				r.press(r._screen(r.pts[RopeRig.N - 1]))
				r.release()
				ok(c.knot.step == 2, "by hand: clicking the end again changes nothing")
				s._process(0.03)
				var centre := r._screen(r.limb_a.lerp(r.limb_b, 0.5))
				r.press(r._screen(r.pts[RopeRig.N - 1]))
				var a0 := (r.hand_screen - centre).angle()
				for i in 40:
					r.drag(centre + Vector2.from_angle(a0 + TAU * (i + 1) / 36.0) * 120.0)
				r.release()
				ok(c.knot.step == 3, "by hand: round the post clockwise is the turn (step %d)" % c.knot.step)
				s._process(0.03)
			for st in c.knot.steps():
				c.knot_move(st[0])
			ok(not c.knot_open, cur + ": tied")
			s._do_enter()
			ok(c.knot_open and c.knot.step == 0, cur + ": Shift ties it again")
		"tangle":
			ok(c.held == 2 and c.donut != null and not c.donut.rings.is_empty(), cur + ": Pot held, the tangle as rings round circles")
			ok(s.donut_view.visible and not s.rope_rig.visible and not s.musher.visible, cur + ": first person, the puzzle on screen")
			var nr: int = c.donut.rings.size()
			var safety := 0
			while c.donut != null and safety < 40:     # solve it: the outermost free ring, the right way
				safety += 1
				var dd: Donut = c.donut
				var fr: Array = dd.free_rings()
				var k: int = fr[fr.size() - 1]
				var cc: Vector2 = dd.centre(k)
				var r: float = dd.radius(k)
				var a: float = float(dd.rings[k]["a0"])
				dd.grab(cc + Vector2.from_angle(a) * r)
				var way := float(dd.unwind_dir(k))
				for i in 40:
					a += way * TAU / 32.0
					var res := dd.drag(dd.centre(k) + Vector2.from_angle(a) * r)
					if res != "":
						c.donut_event(res)
						break
				if c.donut != null:
					dd.release()
			ok(c.donut == null and c.next_crossing(2) < 0, cur + ": untangled (%d rings), Pot free of the lines" % nr)
		"sled":
			match cur:
				"sled:hookup":
					ok(c.stage == "hookup" and c.by_hand, cur + ": the yard, by hand")
				"sled:fight":
					for i in 400:
						c.step(0.1)
						if c.fought:
							break
					ok(c.fought and not c.crossings.is_empty(), cur + ": the staged fight comes up")
				"sled:run":
					ok(c.stage == "tie" and c.lesson_fight, cur + ": the tutorial from the yard (the knot first)")
				"sled:team":
					ok(c.names.size() == 8 and c.names[6] == "Toast", cur + ": your team, Toast in lead")
					ok(s._coat_for(6) == int(Kennel.dogs[0]["coat"]), cur + ": Toast keeps the coat it had in Ken's yard")
	_next()
	return false
