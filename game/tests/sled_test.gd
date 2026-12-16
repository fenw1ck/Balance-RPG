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
	print("sled: %d failed" % fails)
	quit(1 if fails else 0)
