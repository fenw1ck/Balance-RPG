extends SceneTree
## Headless check: godot --headless --path game -s tests/donut_test.gd
## The donut untangling game (owner, 16 Dec 2026): rings round circles, the right way off, the wrong way
## on (and hurt), a shared ring's slack frees what is under it, a figure-eight one way then the other.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


## Grab ring k's running end and carry it round its centre `turns` times in direction dir (+1 clockwise).
func turn(d: Donut, k: int, dir: int, turns: float) -> String:
	var c := d.centre(k)
	var r := d.radius(k)
	var a: float = float(d.rings[k]["a0"])
	if not d.grab(c + Vector2.from_angle(a) * r):
		return "no grab"
	var out := ""
	var n := int(turns * 32.0)
	for i in n:
		a += float(dir) * TAU / 32.0
		var res := d.drag(d.centre(k) + Vector2.from_angle(a) * r if d.grabbed >= 0 else Vector2.ZERO)
		if res != "":
			out = res
			break
	d.release()
	return out


func _initialize():
	var names := ["Snow", "Shoe", "Pot", "Pie"]
	var d := Donut.new()
	d.practice("neck", names)
	ok(d.circles[0]["r"] > d.circles[1]["r"], "a neck is larger than a leg")
	ok(d.free_rings() == [2], "only the shared outer ring is free at first")
	ok(not d.grab(d.knob(0)), "an inner ring's end can't be taken")
	ok(turn(d, 2, -int(d.rings[2]["dir"]), 0.6) == "slack", "half a turn the right way: the shared ring gives slack")
	ok(d.free_rings().has(1) and d.free_rings().has(0), "the slack frees the rings under it")
	ok(d.neck_bound() == 2, "a ring on the neck: it chokes")
	ok(turn(d, 1, -int(d.rings[1]["dir"]), 1.1) == "free", "the neck first: a full turn the right way takes it off")
	ok(d.neck_bound() < 0, "the neck is clear")
	ok(turn(d, 0, -int(d.rings[0]["dir"]), 1.1) == "free", "then the leg's ring")
	ok(turn(d, 0, -int(d.rings[0]["dir"]), 0.6) == "solved", "and the shared ring's last half turn: untangled")
	# the wrong way: another ring on, hurt; three on one part: too tight
	var w := Donut.new()
	w.practice("leg", names)
	var k := w.rings.size() - 1
	ok(turn(w, k, int(w.rings[k]["dir"]), 1.1) == "wrong" and w.rings.size() == 3 and w.hurt == 1, "the wrong way: another ring, and the dog is hurt")
	k = w.rings.size() - 1
	turn(w, k, int(w.rings[k]["dir"]), 1.1)
	k = w.rings.size() - 1
	ok(turn(w, k, int(w.rings[k]["dir"]), 1.1) == "tight" and w.tight == 0, "three wrong-way rings: too tight to work by hand")
	# the figure-eight: one way round the first circle, the other way round the second
	var f := Donut.new()
	f.practice("figure8", names)
	ok(f.free_rings() == [1], "the line's ring is outside the figure-eight")
	turn(f, 1, -int(f.rings[1]["dir"]), 1.1)
	var dir := int(f.rings[0]["dir"])
	ok(turn(f, 0, -dir, 1.1) == "half", "the figure-eight: round the first circle against its wrap")
	ok(turn(f, 0, -dir, 1.1) == "wrong", "the same way round the second circle is wrong")
	var top := f.rings.size() - 1
	turn(f, top, -int(f.rings[top]["dir"]), 1.1)
	ok(turn(f, 0, dir, 1.1) == "solved", "the other way round the second: off, and untangled")
	# an angry dog pulls the rope from your hand; praise steadies it
	var a := Donut.new()
	a.practice("leg", names)
	var slipped := 0
	for i in 400:
		a.grab(a.knob(1))
		if a.step(0.1, true) == "slipped":
			slipped += 1
	var calm := Donut.new()
	calm.practice("leg", names)
	var cs := 0
	for i in 400:
		calm.praise()
		calm.grab(calm.knob(1))
		if calm.step(0.1, true) == "slipped":
			cs += 1
	ok(slipped > 3 and cs == 0, "an angry dog jerks the rope from your hand (%d times); praised, it holds still" % slipped)
	# built from the sled game's catches: a figure-eight and a shared ring from the start
	var b := Donut.new()
	b.build([{"dog": 2, "part": 2, "kind": "turn", "dir": 1}, {"dog": 2, "part": 0, "kind": "overhand"}, {"dog": 3, "part": 1, "kind": "underhand"}], names)
	ok(b.circles.size() == 3 and b.rings.any(func(g): return g["kind"] == "fig8") and b.rings[-1]["kind"] == "shared", "from a tangle: a figure-eight and a shared outer ring from the start")
	ok((b.rings[-1]["on"] as Array).has(0), "the shared ring includes the neck (neck first)")
	# a controller alone (owner: test with an emulated controller): the trigger takes the nearest end, the
	# right stick carries it round the way off
	var pv := DonutView.new()
	pv.size = Vector2(1280, 720)
	var pd := Donut.new()
	pd.practice("leg", names)
	pv.donut = pd
	var got := []
	pv.event.connect(func(r): got.append(r))
	var k2 := pd.rings.size() - 1
	pv.pointer = pd.knob(k2) + Vector2(5, 5)
	pv.pad(Vector2.ZERO, true, 0.016)
	ok(pd.grabbed == k2, "the right trigger takes the running end nearest the hand")
	var ang: float = float(pd.rings[k2]["a0"])
	var way := float(pd.unwind_dir(k2))
	for i in 40:
		ang += way * TAU / 32.0
		pv.pad(Vector2.from_angle(ang), true, 0.016)
		if not got.is_empty():
			break
	ok(got.has("free") and pd.rings.size() == 1, "the right stick swung round the way off: a ring comes off")
	pv.free()
	print("donut: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
