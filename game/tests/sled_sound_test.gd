extends SceneTree
## Headless check: godot --headless --path game -s tests/sled_sound_test.gd
## The ears, the sounds and the tutorial's staged fight (owner, 16 Dec 2026): every dog has its ears;
## the leaders' ears go forward to a command; the loops play; the staged fight on s1 growls, yelps,
## tangles the lines and opens the text box, which walks through untangling to Hike!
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


## Heard: playing and not faded out (loops fade rather than cut, so the browser never restarts them).
func _audible(n: String) -> bool:
	var pl = s.loops[n]
	return pl.playing and pl.volume_db > -40.0


func _run(sec: float) -> void:
	for i in int(sec * 10):
		s.course.step(0.1)
		s.clock += 0.1
		s._ear_notes()
		s._sound(0.1)
		s._lesson()
		for dg in s.dogs:
			s._animate(dg)


func _process(_d):
	n += 1
	if n == 3:
		s.course.by_hand = false
		for i in 9:
			s.course.command("hookup_next")
	if n < 10:
		return false
	var c = s.course
	c.donut_on = false     # the W/S/Q/E path (the donut puzzle has its own tests)
	ok(s.sfx.size() == 9, "nine sounds loaded (%d)" % s.sfx.size())
	ok(s.sfx["screaming"].resource_path.contains("team_screaming"), "the screaming is the assembled one (commercial-safe)")
	ok(s.sfx["runner_hiss"].resource_path.contains("mixkit/runners") and s.sfx["panting"].resource_path.contains("team_panting_run"), "the runners and the panting are the owner's Mixkit picks")
	ok(s.sfx["howl"].resource_path.contains("team_howl") and s.sfx["howl"].loop_mode == AudioStreamWAV.LOOP_DISABLED, "the howl is the six-voice chorus, played once")
	for k in ["runner_hiss", "panting", "panting_rest", "screaming"]:
		ok(s.sfx.has(k) and s.sfx[k].loop_mode != AudioStreamWAV.LOOP_DISABLED, k + " loops")
	ok(s.dogs.all(func(d): return d["ears"] != null), "every dog has its ears")
	ok(s.angry_voices.size() == 2, "the owner's Mixkit growl and bark load for an angry dog")
	ok(s.whimper_voices.size() == 3 and s.sfx["yelp"].resource_path.contains("freesound/yelp"), "the recorded whimpers and yelp load")
	var cr = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
	ok(cr != null and JSON.stringify(cr).contains("be-steele") and JSON.stringify(cr).contains("Mixkit"), "the credits list the recordings")
	_run(0.5)
	ok(s.loops["screaming"].playing, "the hooked-up team screams to go")
	ok(int(s.loop_starts.get("screaming", 0)) == 1 and s.sounds_paused == false, "the screaming plays through: started once, not set again every frame (the passage's buzz)")
	ok(s.dogs[6]["ears"].want == "ears_focused", "a waiting leader's ears are forward (%s)" % s.dogs[6]["ears"].want)
	c.command("snow_hook")
	c.command("hike")
	_run(0.3)
	ok(s.dogs[6]["ears"].want in ["ear_twitch", "ears_focused"], "the leaders' ears go to Hike! (%s)" % s.dogs[6]["ears"].want)
	_run(8.0)
	ok(s.loops["runner_hiss"].playing, "the runners hiss")
	ok(s.loops["panting"].playing, "the team pants")
	ok(s.comic.log.has("shhhhhh") or s.comic.log.has("sssshhh"), "the runners' hiss written out")
	ok(s.comic.log.any(func(w): return w.begins_with("YIP") or w.begins_with("YAP") or w.begins_with("AROO") or w.begins_with("WOO")), "the screaming written out at hook-up")
	ok(not _audible("screaming"), "no screaming once running")
	ok(not _audible("panting_rest"), "running: the hard panting, not the slowing")
	c.braking = true
	_run(0.5)
	ok(_audible("panting_rest") and not _audible("panting"), "on the brakes: the slowing panting (the running pant fades out)")
	c.braking = false
	var log0: int = s.sfx_log.size()
	c.speed = 0.0
	c.target = 0.0
	c.command("whoa")
	c.command("snow_hook")
	_run(1.0)
	ok(s.sfx_log.slice(log0).has("stop"), "coming to a stop: the stop panting, once")
	c.command("snow_hook")
	c.command("hike")
	c.correct(3)
	_run(0.2)
	ok(s.dogs[3]["ears"].want == "ears_back", "\"Mac, no\": ears back")
	# run on to the staged fight (s1, 0.55), dealing with the course on the way
	var fight_at: float = c.hazard_d({"seg": "s1", "at": 0.55})
	c.hazards_on = false
	c.events = true
	c.nipping = -1
	c.crabbing = -1
	c.next_event = 1e9
	var guard := 0
	while c.crossings.is_empty() and guard < 900:
		guard += 1
		c.dist = maxf(c.dist, fight_at - 2.0) if guard > 30 else c.dist
		c.speed = maxf(c.speed, 5.0)
		c.target = maxf(c.target, 5.0)
		_run(0.1)
	ok(c.fought and not c.crossings.is_empty(), "the staged fight tangles the lines")
	ok(s.sfx_log.has("growl_bark"), "angry growling barks")
	ok(s.sfx_log.has("yelp"), "a yelp")
	ok(s.comic.log.any(func(w): return w.begins_with("GRR")), "the growl written out round the angry dog")
	var mk: Dictionary = s.comic.visible_marks()
	ok(mk.get(s.dogs[0]["node"], "") == "anger" and mk.get(s.dogs[1]["node"], "") == "anger", "the zigzag anger mark over both fighters")
	_run(3.0)
	ok(s.sfx_log.has("whimper"), "the dog down whimpers")
	var l: Array = c.untangle_lesson()
	ok(s.lesson_box.visible and l[0].contains("1 of 5"), "box: stake the lead dog")
	c.command("stake")
	ok(c.untangle_lesson()[0].contains("2 of 5") and c.untangle_lesson()[1].contains("Snow"), "box: walk to Snow and hold it first (it is down)")
	var steps := 0
	while not c.crossings.is_empty() and steps < 60:
		steps += 1
		var d := -1
		if c.down >= 0:
			d = c.down
		else:
			for x in c.crossings:
				if not x["done"] and int(x["dog"]) >= 0:
					d = int(x["dog"])
					break
		if d < 0:
			break
		c.hold(d)
		var k: int = c.next_crossing(d)
		if k < 0:
			continue
		ok(c.untangle_lesson()[0].contains("3 of 5"), "box: over or under") if steps == 1 else null
		var right: String = SledCourse.fix_for(c.crossings[k])
		if steps == 1:     # one wrong move, to see the twist step
			c.command("over" if right != "over" else "under")
			ok(c.untangle_lesson()[0].contains("undo"), "box: undo the twist")
			c.command("undo")
		c.command(right)
	ok(c.crossings.is_empty(), "untangled")
	ok(c.untangle_lesson()[0].contains("Hike"), "box: Hike!")
	c.command("hike")
	ok(c.untangle_lesson().is_empty(), "box gone after Hike!")
	print("sound: %d failed" % fails.size())
	quit(0 if fails.is_empty() else 1)
	return true
