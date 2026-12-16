extends SceneTree
## The first dogsledding map (scripts/sled_course.gd): three forks, each with a branch that skips an
## obstacle and one that teaches how to deal with it. Runs every lesson done right, then done wrong,
## then the skipping route.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func run_until(c: SledCourse, d: float, limit := 4000) -> void:
	var n := 0
	while c.dist < d and not c.finished and n < limit:
		c.step(0.1)
		n += 1


func _initialize() -> void:
	# 1. every lesson, done right
	var c := SledCourse.new()
	check(c.route() == ["s0", "f1_haw", "s1", "f2_haw", "s2", "f3_gee", "s3"], "untold, the team takes every skipping branch")
	c.command("gee")
	check(not c.choice.has("fork1"), "Gee! far from a fork does nothing yet")
	c.command("hike")
	run_until(c, c.fork_distance("fork1") - 30.0)
	c.command("gee")
	check(c.choice.get("fork1", "") == "gee", "Gee! near fork 1 sends the team right, to the fallen spruce")
	var tree := c.obstacle_ahead()
	check(tree.get("kind", "") == "tree", "the spruce is ahead")
	run_until(c, float(tree["d"]) - 14.0)
	c.command("whoa")
	run_until(c, c.dist + 0.01, 60)
	var n := 0
	while c.speed > 0.0 and n < 200:
		c.step(0.1)
		n += 1
	check(c.speed == 0.0 and c.dist < float(tree["d"]) - 1.0, "Whoa! stops the team before the spruce")
	c.command("clear")
	check(c.cleared.has("f1_gee") and c.health["sled"] == 100, "Clear moves the spruce; no damage")
	c.command("hike")
	run_until(c, c.fork_distance("fork2") - 30.0)
	c.command("gee")
	var ice := c.obstacle_ahead()
	check(ice.get("kind", "") == "ice", "Gee! at fork 2: down to the icy creek")
	run_until(c, float(ice["d"]) - 25.0)
	c.command("easy")
	run_until(c, float(ice["d"]) + 2.0)
	check(c.health["sled"] == 100 and c.health["musher"] == 100, "Easy! across the ice: the sled holds")
	c.command("hike")
	run_until(c, c.fork_distance("fork3") - 30.0)
	c.command("haw")
	var moose := c.obstacle_ahead()
	check(moose.get("kind", "") == "moose", "Haw! at fork 3: past the moose")
	run_until(c, float(moose["d"]) - 20.0)
	c.command("on by")
	run_until(c, float(moose["d"]) + 2.0)
	check(not c.tangled and c.health["team"] == 100, "On by! keeps the team straight past the moose")
	run_until(c, 1e9)
	check(c.finished, "back in Crystal")
	for l in ["hike", "gee", "whoa", "clear", "easy", "haw", "on by"]:
		check(c.learned.has(l), "learned " + l)

	# 2. the same lessons, done wrong
	c = SledCourse.new()
	c.command("hike")
	run_until(c, c.fork_distance("fork1") - 30.0)
	c.command("gee")
	run_until(c, c.fork_distance("fork2") - 30.0)
	check(c.health["sled"] == 75 and c.health["team"] == 90, "no Whoa!: the sled hits the spruce")
	c.command("hike")
	run_until(c, c.fork_distance("fork2") - 30.0)
	c.command("gee")
	var ice2 := c.obstacle_ahead()
	run_until(c, float(ice2["d"]) + 1.0)
	check(c.health["sled"] == 55 and c.health["musher"] == 85, "no Easy!: the sled tips on the ice")
	c.command("hike")
	run_until(c, c.fork_distance("fork3") - 30.0)
	c.command("haw")
	var m2 := c.obstacle_ahead()
	run_until(c, float(m2["d"]) + 1.0)
	check(c.tangled and c.health["team"] == 80, "no On by!: the team veers at the moose and tangles")
	c.command("hike")
	run_until(c, 1e9)
	check(c.finished, "the run still ends in Crystal")

	# 3. skipping every lesson
	c = SledCourse.new()
	c.command("hike")
	run_until(c, 1e9)
	check(c.finished and c.health["sled"] == 100 and c.cleared.is_empty(), "the skipping route has no obstacles")

	# 4. the musher's controls (docs/dogsledding.md, Controls)
	c = SledCourse.new()
	c.command("snow_hook")
	check(c.hook_set, "R sets the snow hook while stopped (the parking brake)")
	c.command("hike")
	run_until(c, 5.0, 30)
	check(c.dist == 0.0, "the team cannot pull the sled off a set snow hook")
	c.command("snow_hook")
	c.command("hike")
	run_until(c, 40.0)
	check(not c.hook_set and c.dist >= 40.0, "pulling the hook (R) lets the team go")
	var bend_d := 0.0
	var d := 40.0
	while d < c.fork_distance("fork1") + 30.0:     # find the first bend (into the haw branch at fork 1)
		var a0 := c.locate(d)
		var a1 := c.locate(d + 8.0)
		if absf(a0["dir"].angle_to(a1["dir"])) > 0.35:
			bend_d = d
			break
		d += 1.0
	var left_turn: bool = c.locate(bend_d)["dir"].cross(c.locate(bend_d + 8.0)["dir"]).y > 0.0
	run_until(c, bend_d - 4.0)
	c.command("runner_left" if left_turn else "runner_right")
	run_until(c, bend_d + 6.0)
	check(c.health["sled"] == 100 and c.learned.has("inside runner"), "on the inside runner the sled carves the turn clean")
	var c2 := SledCourse.new()
	c2.command("hike")
	run_until(c2, bend_d - 4.0)
	c2.command("runner_right" if left_turn else "runner_left")
	run_until(c2, bend_d + 6.0)
	check(c2.health["sled"] == 95, "on the outside runner the sled skids wide (sled -5)")
	c2.command("brake_hook")
	check(c2.brake_down, "W knocks the drag mat off its hook")
	var v0 := c2.speed
	c2.braking = true
	for i in 10:
		c2.step(0.1)
	check(c2.speed < v0 - 2.0, "pressing the drag mat slows the team")
	c2.braking = false
	c2.command("hike")
	for i in 40:
		c2.step(0.1)
	c2.teeth = true
	var v1 := c2.speed
	for i in 5:
		c2.step(0.1)
	check(c2.speed < v1 - 3.5, "the ice teeth stop harder than the mat")
	c2.teeth = false
	c2.command("brake_hook")
	c2.command("hike")
	for i in 30:
		c2.step(0.1)
	c2.command("step_off")
	check(not c2.on_runners, "S with the mat hooked up steps off to run")
	var m0 := c2.meter
	for i in 20:
		c2.command("run")
		c2.step(0.1)
	check(c2.meter < m0 and not c2.on_runners and c2.health["musher"] == 100, "tapping Space runs behind the sled on the sprint meter")
	c2.meter = 0.0
	c2.step(0.1)
	check(c2.on_runners and c2.health["musher"] == 95, "out of breath: the musher stumbles back onto the runners (musher -5)")
	c2.command("toggle")
	check(c2.target == 0.0, "F toggles Hike to Whoa")
	c2.command("stop")
	check(c2.stop_called and c2.target == 0.0, "holding Shift calls a stop")
	var c3 := SledCourse.new()
	c3.events = true
	c3.rng.seed = 3
	c3.command("hike")
	run_until(c3, 70.0)
	var crab := c3.crabbing
	check(crab >= 0, "calm running: a dog starts crabbing")
	var before_partner: int = c3.dog_hp[crab ^ 1]
	c3.dog_hp[crab] = 80
	c3.dog_hp[crab ^ 1] = 80
	c3.correct(crab)
	check(c3.crabbing == -1 and c3.dog_hp[crab] == 90 and c3.dog_hp[crab ^ 1] == 82, "[name], no: the dog swings back (+10 HP), its neighbours +2")
	print("sled: %d failed" % fails)
	quit(1 if fails else 0)
