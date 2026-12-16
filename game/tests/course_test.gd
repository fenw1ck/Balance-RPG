extends SceneTree
## Headless check: godot --headless --path game -s tests/course_test.gd
## Courses as data (16 Dec 2026), and the expert course: the Steps and the Gorge.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	# the tutorial, from its file, is the course it always was
	var before_len := SledCourse.new().total_length()
	var before_ground := SledCourse.ground(-140.0)
	ok(SledCourse.load_course("crystal_tutorial"), "the tutorial loads from data/courses")
	ok(is_equal_approx(SledCourse.new().total_length(), before_len) and is_equal_approx(SledCourse.ground(-140.0), before_ground), "the same course as before")
	# the expert course
	ok(SledCourse.load_course("steps_and_gorge"), "the expert course loads")
	var c := SledCourse.new()
	var climb := 0.0
	for r in SledCourse.RISES:
		climb += absf(float(r[3]) - float(r[2]))
	ok(climb * 3.281 > 1800.0, "about 2000 ft of climb and drop (%d ft)" % int(climb * 3.281))
	ok(c.total_length() > 1300.0 and not SledCourse.TOWN_END and SledCourse.VALLEY_HALF < 30.0, "1.4 km, ending in a narrow gorge, not in town (%.0f m)" % c.total_length())
	ok(SledCourse.ground(-560.0) > 190.0 and SledCourse.ground(-1440.0) < -100.0, "up 200 m, then down below the start")
	# a steep drop: unbraked, the sled runs up on the wheel dogs; braked, it does not
	var steep := -1.0
	for d in range(0, int(c.total_length()), 5):
		if c.hill_at(float(d)) <= -2:
			steep = float(d)
			break
	ok(steep > 0.0, "the steps are steep (from %.0f m)" % steep)
	for braked in [false, true]:
		var t := SledCourse.new()
		t.hazards_on = true
		t.events = false
		t.dist = steep
		t.speed = 8.0
		t.target = SledCourse.HIKE_SPEED
		t.brake_down = braked
		t.braking = braked
		var sled0: int = t.health["sled"]
		for i in 30:
			t.step(0.1)
		if braked:
			ok(t.health["sled"] == sled0, "braked on the drop (drag mat held): no harm")
		else:
			ok(t.health["sled"] < sled0, "unbraked on the drop: the sled runs up on the wheel dogs")
	# a steep climb crawls unless the musher runs behind
	var up := -1.0
	for d in range(0, int(c.total_length()), 5):
		if c.hill_at(float(d)) >= 2:
			up = float(d)
			break
	var t2 := SledCourse.new()
	t2.hazards_on = true
	t2.events = false
	t2.dist = up
	t2.target = SledCourse.HIKE_SPEED
	for i in 40:
		t2.step(0.1)
	ok(t2.speed < SledCourse.HIKE_SPEED * 0.35, "a steep climb riding both runners: a crawl (%.1f m/s)" % t2.speed)
	# the whole course can be run
	var run := SledCourse.new()
	run.hazards_on = false
	run.events = false
	run.target = SledCourse.HIKE_SPEED
	run.choice = {"fork_steps": "gee", "fork_gorge": "gee"}    # the switchback, and the creek bank
	for i in 6000:
		run.step(0.1)
		if run.finished:
			break
	ok(run.finished, "the course can be run to the end (gee at both forks: the switchback, the bank)")
	SledCourse.load_course("crystal_tutorial")
	print("course: %d failed" % fails.size())
	quit(0 if fails.is_empty() else 1)
