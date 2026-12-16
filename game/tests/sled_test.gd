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
	for i in 6:
		c.command("clear")
	check(c.cleared.has("f1_gee") and c.health["sled"] == 100, "six ax strikes clear the spruce; no damage")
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
	var crab := c3.crabbing if c3.crabbing >= 0 else c3.nipping
	check(crab >= 0, "calm running: a dog starts crabbing or nipping")
	c3.dog_hp[crab] = 80
	c3.dog_hp[crab ^ 1] = 80
	c3.correct(crab)
	check(c3.crabbing == -1 and c3.nipping == -1 and c3.dog_hp[crab] == 90 and c3.dog_hp[crab ^ 1] == 82, "[name], no: the dog straightens up (+10 HP), its neighbours +2")

	# 5. the trail's hazards, hills and upgrades (hazards on, as in the tutorial)
	var h := SledCourse.new()
	h.hazards_on = true
	h.command("hike")
	var lb := h.hazard_d(SledCourse.HAZARDS[0])
	run_until(h, lb - 5.0)
	check(h.prompt() == "[C] duck", "a low branch ahead: the prompt says C, duck")
	h.command("duck")
	run_until(h, lb + 1.0)
	check(h.health["musher"] == 100 and h.learned.has("duck"), "ducking under the low branch: no harm")
	var h2 := SledCourse.new()
	h2.hazards_on = true
	h2.command("hike")
	run_until(h2, lb + 1.0)
	check(h2.health["musher"] == 90, "not ducking: the branch catches the musher (-10)")
	var up_d := h2.segment_start("s1") + h2.seg_length("s1") * 0.15
	run_until(h2, up_d)
	check(h2.hill == 1 and h2.speed < SledCourse.HIKE_SPEED * 0.75, "uphill the team slows")
	var both_v := h2.speed
	h2.command("runner_left")
	for i in 30:
		h2.step(0.1)
	check(h2.speed > both_v + 0.4, "uphill, riding one runner cuts the drag: faster than on both")
	h2.command("runner_left")
	h2.command("step_off")
	for i in 15:
		h2.command("run")
		h2.step(0.1)
	check(h2.speed > SledCourse.HIKE_SPEED * 0.55, "running up the hill takes weight off: faster")
	h2.command("runner_left")
	run_until(h2, h2.hazard_d(SledCourse.HAZARDS[2]) + 1.0)
	check(h2.health["sled"] <= 100 - 13, "fast over branches and rocks: the sled bucks and is gouged")
	var lg_d := h2.hazard_d(SledCourse.HAZARDS[4])
	run_until(h2, lg_d + 3.0, 600)
	check(h2.dist <= lg_d - 1.0 + 0.01 and h2.speed == 0.0 and h2.health["sled"] <= 67, "into the low log at speed: the sled jams (sled -20)")
	h2.command("tip")
	check(h2.tipped, "T tips the sled on its side, stopped at the log")
	h2.command("hike")
	run_until(h2, lg_d + 3.0, 600)
	check(h2.passed.has("h4"), "on its side the sled slides under the log")
	h2.command("tip")
	check(not h2.tipped, "T rights the sled")
	var h3 := SledCourse.new()
	h3.hazards_on = true
	h3.command("hike")
	run_until(h3, h3.fork_distance("fork1") - 30.0)
	h3.command("gee")
	var t3 := h3.obstacle_ahead()
	run_until(h3, float(t3["d"]) - 14.0)
	h3.command("whoa")
	var n3 := 0
	while h3.speed > 0.0 and n3 < 200:
		h3.step(0.1)
		n3 += 1
	for i in 6:
		h3.command("clear")
	h3.command("hike")
	run_until(h3, h3.fork_distance("fork2") - 5.0)
	check(h3.bag["booties"] == 4, "the ideal path (the lesson branch) has booties on it")
	# 6. the cook stop
	var k := SledCourse.new()
	k.command("hike")
	run_until(k, 20.0)
	k.dog_hp = [20, 20, 20, 20, 20, 20, 20, 20]
	k.command("stop")
	check(k.cook == "hook" and k.prompt().begins_with("hold [S]"), "calling a stop: the prompt is to brake")
	var n4 := 0
	while k.speed > 0.0 and n4 < 300:
		k.step(0.1)
		n4 += 1
	k.command("snow_hook")
	check(k.cook == "tie", "the snow hook set: tie the dogs off next")
	k.command("cook")
	k.command("cook")
	for i in 6:
		k.command("shovel")
	check(k.cook == "meat", "fire lit, six shovels of snow: the meat next")
	k.choose_food(3)
	for i in 3:
		k.command("shovel")
	k.command("cook")
	check(k.dog_hp[0] == 100 and k.sleeping, "rancid slop: +100 HP a dog (20 to 100), and they curl up to sleep")
	k.dog_hp[0] = 50
	k.command("cook")
	check(k.dog_hp[0] == 60 and k.cook == "done", "an hour's sleep: +10 HP")
	k.command("snow_hook")
	k.command("hike")
	check(k.cook == "" and k.target > 0.0, "pull the hook and Hike!: on the trail again")

	# 7. hooking up (owner): dogs out one at a time, untie the post, pull the hook before they notice
	var u := SledCourse.new()
	u.start_hookup()
	u.command("hike")
	check(u.target == 0.0, "no Hike! until the team is hooked up")
	for i in 8:
		u.command("hookup_next")
	check(u.hooked.count(true) == 8 and u.stage == "untie", "eight dogs hooked, leaders first")
	u.command("hookup_next")
	check(u.stage == "pull" and not u.post_tied, "Enter unties the post: only the hook holds them")
	u.command("snow_hook")
	check(u.stage == "" and u.target > 0.0 and u.health["sled"] == 100, "pull the hook in time: a clean start")
	var u2 := SledCourse.new()
	u2.start_hookup()
	for i in 9:
		u2.command("hookup_next")
	for i in 80:
		u2.step(0.1)
	check(u2.health["sled"] == 90 and u2.health["musher"] == 90 and u2.target > 0.0, "too slow: they rip the hook out and bolt (sled -10, musher -10)")
	var u3 := SledCourse.new()
	u3.affinity = [100, 100, 100, 100, 100, 100, 100, 100]
	u3.start_hookup()
	for i in 9:
		u3.command("hookup_next")
	check(u3.notice > 4.9 and u3.notice <= 5.0, "high-affinity dogs notice later: up to 5 s to pull the hook (tutorial 3 to 5)")
	# 8. the team's feelings: positions, On by against training, an angry dog ignores On by
	var f := SledCourse.new()
	f.names = ["Snow", "Shoe", "Pot", "Pie", "Mac", "Cheese", "Spark", "Plug"]
	f.load_dogs({"Spark": {"traits": ["Loyal", "Adventurous"], "affinity": 90}, "Pot": {"traits": ["Friendly"], "affinity": 85}})
	check(f.position_bonus("lead") == 2 and f.position_bonus("team") == 1 and f.position_bonus("wheel") == 0, "position bonuses from the preferred traits (both: doubled)")
	var g := SledCourse.new()
	g.training = 10
	g.command("hike")
	run_until(g, g.fork_distance("fork3") - 30.0)
	g.command("haw")
	var gm := g.obstacle_ahead()
	run_until(g, float(gm["d"]) - 20.0)
	g.command("on by")
	run_until(g, float(gm["d"]) + 1.0)
	check(g.tangled, "a green team (training 10) cannot hold On by past a moose")
	var a := SledCourse.new()
	a.mood[3] = "angry"
	a.command("hike")
	run_until(a, a.fork_distance("fork3") - 30.0)
	a.command("haw")
	var am := a.obstacle_ahead()
	run_until(a, float(am["d"]) - 20.0)
	a.command("on by")
	run_until(a, float(am["d"]) + 1.0)
	check(a.tangled, "an angry dog ignores On by")
	# 9. the tangle puzzle: stake the leader, hold one dog at a time, over or under, undo a wrong twist
	var t := SledCourse.new()
	t.puzzle_on = true
	t.rng.seed = 11
	t._start_tangle([2, 3], 3)
	check(t.tangled and t.down == 3 and t.prompt().begins_with("[K]"), "a fight: lines tangled, Pie down with the line round its neck; stake first")
	var wraps := t.crossings.filter(func(x): return x["dog"] < 0).size()
	t.command("stake")
	check(wraps == 2 and t.crossings.filter(func(x): return x["dog"] < 0).is_empty(), "staking the lead dog takes the main line's own wraps away")
	t.hold(3)
	var k0 := t.next_crossing(3)
	var right: String = SledCourse.fix_for(t.crossings[k0])
	var wrong := "over" if right != "over" else "under"
	t.command(wrong)
	check(t.crossings[k0]["twisted"], "a wrong move tightens the bind")
	t.command(right)
	check(not t.crossings[k0]["done"], "while twisted, nothing else works")
	t.command("undo")
	t.command(right)
	check(t.crossings[k0]["done"], "undo the twist, then the reverse move frees it")
	check(SledCourse.fix_for({"kind": "overhand", "dir": 1}) == "under" and SledCourse.fix_for({"kind": "underhand", "dir": 1}) == "over", "an overhand loop is undone under, an underhand over")
	check(SledCourse.fix_for({"kind": "turn", "dir": 1}) == "turn_ccw" and SledCourse.fix_for({"kind": "turn", "dir": -1}) == "turn_cw", "a turn is unwound the opposite way")
	t.line_at = 0.0
	t.walk_line(1.2)
	check(t.pair_here() == 1, "walking the line to the next pair")
	t.command("select")
	check(t.held == 2 or t.held == 3, "Space holds the dog beside you (%d)" % t.held)
	var guard := 0
	while not t.crossings.is_empty() and guard < 60:
		guard += 1
		var nxt := -1
		for cr in t.crossings:
			if not cr["done"]:
				nxt = cr["dog"]
				break
		t.hold(nxt)
		var kk := t.next_crossing(nxt)
		t.command(SledCourse.fix_for(t.crossings[kk]))
	check(not t.tangled and t.crossings.is_empty() and t.down == -1, "every crossing worked: the lines are straight")
	var r := SledCourse.new()
	r.puzzle_on = true
	r.load_dogs({"Pot": {"traits": ["Friendly", "Loyal"]}})
	r._start_tangle([2, 3], -1)
	r.hold(2)
	r.command("release")
	check(not r.loose[2], "a Friendly and Loyal dog let go waits by the sled")
	r.hold(3)
	r.command("lead")
	check(r.walking == 3 and r.to_tree >= 0, "Space held: the dog is unclipped and walked to a tree")
	for i in 80:
		r.walk_step(Vector2.from_angle(r.pull_angle + r.pull_spin * 0.1 + PI), 0.1)
	check(r.tied_off[3] and r.mood[3] == "" and r.tree_of.has(3) and r.bag["tree lines"] == 5, "clipped to the tree with a short tree line: out of the fight")

	# 10. hooking up by hand, the cinched knot, ax and pickaxe, an angry dog ignores you
	var hb := SledCourse.new()
	hb.by_hand = true
	hb.rng.seed = 5
	hb.start_hookup()
	hb.command("hookup_next")
	check(hb.walking == 6, "by hand: the first leader is walked out")
	for i in 40:
		hb.walk_step(Vector2.ZERO, 0.1)
	check(not hb.hooked[6] and hb.walk_progress < 1.0, "letting the dog pull: you don't get it to the line")
	var p0 := hb.pull_angle
	hb.walk_step(Vector2.ZERO, 0.1)
	check(absf(angle_difference(hb.pull_angle, p0)) < 0.2, "the pull swings round smoothly, no jumps")
	check(is_equal_approx(hb.lean_tolerance(6), 8.0 + 0.3 * hb.affinity[6]), "the lean zone: 8 degrees, wider with affinity")
	hb.pull_time = 9.0
	hb.walk_step(Vector2.from_angle(hb.pull_angle + hb.pull_spin * 0.1 + PI + deg_to_rad(hb.lean_tolerance(6) + 3.0)), 0.1)
	check(not hb.leaning, "a lean outside the zone does not count")
	hb.walk_time = 0.0
	for i in 60:
		hb.walk_step(Vector2.from_angle(hb.pull_angle + hb.pull_spin * 0.1 + PI + deg_to_rad(hb.lean_tolerance(6) - 2.0)), 0.1)
	check(hb.hooked[6] and hb.walking < 0 and hb.catching < 0, "a lean within the zone walks the dog to the line, and it is clipped in: no clip-on step (owner)")
	var fa := SledCourse.new()
	fa.by_hand = true
	fa.start_hookup()
	fa.affinity[6] = 100
	fa.command("hookup_next")
	check(fa.hooked[6] and fa.walking < 0 and fa.catching < 0, "full affinity: no minigame, straight onto the line")
	hb.command("hookup_next")
	check(hb.walking == 7, "the next leader")
	for i in 130:
		hb.walk_step(Vector2.ZERO, 0.1)
	check(hb.catching == 7 and hb.walking < 0, "the bar not filled in time (%.1f s): the dog gets loose" % hb.walk_limit(7))
	hb.command("hookup_next")
	check(hb.walking < 0, "no next dog while one is loose")
	check(not hb.catch_try(hb.loop_pos + Vector2(0.6, 0.6)), "missing the loose dog")
	check(hb.catch_try(hb.loop_pos) and hb.walking == 7 and not hb.hooked[7], "caught by the collar: back to walking it to the line")
	var kt := SledCourse.new()
	kt.start_hookup()
	for i in 8:
		kt.command("hookup_next")
	kt.command("snow_hook")
	check(kt.knot_tight and kt.post_tied, "snow hook first: the team cinches the knot tight")
	for i in 4:
		kt.command("hookup_next")
	check(kt.post_tied, "a cinched knot takes work to free")
	kt.command("hookup_next")
	check(not kt.post_tied and kt.health["musher"] == 95, "it gives at last and the team bolts (musher -5)")
	var ax := SledCourse.new()
	ax.bag["ax"] = 0
	ax.command("hike")
	run_until(ax, ax.fork_distance("fork1") - 30.0)
	ax.command("gee")
	var tr := ax.obstacle_ahead()
	run_until(ax, float(tr["d"]) - 14.0)
	ax.command("whoa")
	var nn := 0
	while ax.speed > 0.0 and nn < 200:
		ax.step(0.1)
		nn += 1
	for i in 6:
		ax.command("clear")
	check(not ax.cleared.has("f1_gee"), "no ax: the spruce can't be cleared")
	var pk := SledCourse.new()
	pk.hazards_on = true
	pk.command("hike")
	var rd := pk.hazard_d(SledCourse.HAZARDS[2])
	run_until(pk, rd - 12.0)
	pk.command("whoa")
	pk.teeth = true
	var n5 := 0
	while pk.speed > 0.0 and n5 < 200:
		pk.step(0.1)
		n5 += 1
	pk.teeth = false
	for i in 6:
		pk.command("clear")
	check(pk.passed.has("h2"), "six pickaxe strikes clear the stones")
	var an := SledCourse.new()
	an.mood[4] = "angry"
	an.crabbing = 4
	an.correct(4)
	check(an.crabbing == 4, "an angry dog ignores [name], no")
	# knot tying (owner, 16 Dec 2026): the slipped clove hitch from its terms, at the start of hook-up
	var kn := Knot.new("slipped_clove_hitch")
	check(kn.steps().size() == 7 and kn.next_move() == "standing", "the slipped clove hitch: seven moves, the standing part first")
	check(not kn.move("bight") and kn.step == 0 and kn.mistakes == 1, "a wrong move: the rope slips, nothing gained")
	for m in ["standing", "running", "turn_cw", "over", "turn_cw", "bight", "under"]:
		kn.move(m)
	check(kn.done, "standing part, running end, turn, over, turn, bight, under: tied")
	var ty := SledCourse.new()
	ty.by_hand = true
	ty.tie_knot = true
	ty.start_hookup()
	check(ty.stage == "tie" and not ty.post_tied, "hook-up starts with the snub line to tie")
	ty.command("hookup_next")
	check(ty.knot_open, "Shift opens the knot close-up")
	for m in ["standing", "running", "turn_cw", "over", "turn_cw", "bight", "under"]:
		ty.knot_move(m)
	check(ty.post_tied and ty.stage == "hookup" and not ty.knot_open, "tied to the post: on to the dogs")
	var qk := SledCourse.new()
	qk.tie_knot = true
	qk.start_hookup()
	qk.command("hookup_next")
	check(qk.stage != "tie" and qk.post_tied, "the quick path ties it at once")
	# tree lines: an angry dog may chew through its line; the rest come back to the bag
	var tl := SledCourse.new()
	tl.puzzle_on = true
	tl.speed = 5.0
	tl.mood[3] = "angry"
	tl._start_tangle([2, 3], -1)
	tl.command("stake")
	tl.hold(3)
	tl.command("lead")
	for i in 80:
		tl.walk_step(Vector2.from_angle(tl.pull_angle + tl.pull_spin * 0.1 + PI), 0.1)
	check(tl.bag["tree lines"] == 5 and tl.tree_angry.get(3, false), "one tree line out, on an angry dog")
	tl.rng.seed = 3
	for x in tl.crossings:
		x["done"] = true
	tl._check_untangled()
	check(tl.bag["tree lines"] == 5 or tl.bag["tree lines"] == 6, "untangled: the tree line back, or chewed through (%d)" % tl.bag["tree lines"])
	# knot tying, step three: the tree line's hitch, and a square lashing on the sled
	Knot.SAVE = "user://knots_test.cfg"
	Knot.tied = {}
	Knot._loaded = true
	var tk := SledCourse.new()
	tk.puzzle_on = true
	tk.tie_knot = true
	tk.speed = 5.0
	tk.mood[3] = "angry"
	tk._start_tangle([2, 3], -1)
	tk.command("stake")
	tk.hold(3)
	tk.command("lead")
	for i in 80:
		tk.walk_step(Vector2.from_angle(tk.pull_angle + tk.pull_spin * 0.1 + PI), 0.1)
	check(tk.knot_open and tk.knot_goal == "tree" and not tk.tied_off[3], "at the tree: the tree line's hitch to tie first")
	for st in tk.knot.steps():
		tk.knot_move(st[0])
	check(tk.tied_off[3] and tk.tree_of.has(3) and not tk.knot_open, "a round turn and two half hitches: the dog is clipped on")
	var ls := SledCourse.new()
	ls.tie_knot = true
	ls.health["sled"] = 60
	ls.speed = 0.0
	check(ls.can_lash() and ls.prompt().contains("square lashing"), "a cracked stanchion when stopped: lash a splint")
	ls.command("clear")
	check(ls.knot_open and ls.knot_goal == "lash" and ls.knot.steps().size() == 12, "Shift: the square lashing, twelve moves")
	for st in ls.knot.steps():
		ls.knot_move(st[0])
	check(ls.health["sled"] == 80 and ls.lashed and not ls.can_lash(), "lashed: sled +20, once a run")
	check(Knot.times_tied("square_lashing") == 1 and not Knot.known("square_lashing"), "tied once: not known yet")
	var l2 := Knot.new("square_lashing")
	for st in l2.steps():
		l2.move(st[0])
	check(Knot.known("square_lashing"), "tied twice: known, and the hints go")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Knot.SAVE))
	# praise and scolding (owner, 16 Dec 2026): 1 praise, 2 scold
	var ps := SledCourse.new()
	ps.crabbing = 4
	var a4: int = ps.affinity[4]
	check(ps.scold() == 4 and ps.crabbing == -1, "2: scolds the dog misbehaving (the crabber), back on the line")
	check(ps.praise() == 4 and ps.affinity[4] == mini(100, a4 + 5), "1 right after: praises it, affinity +5")
	ps.clock += 20.0
	var a0: int = ps.affinity[0]
	check(ps.praise() == -2 and ps.affinity[0] == mini(100, a0 + 1), "1 with nothing just done: Good dogs!, +1 each")
	var a1: int = ps.affinity[1]
	check(ps.scold() == -2 and ps.affinity[1] == a1 - 1, "2 with nobody misbehaving: the whole team flinches, -1 each")
	ps.picked = 2
	ps.clock += 20.0
	var a2: int = ps.affinity[2]
	check(ps.praise() == 2 and ps.affinity[2] == mini(100, a2 + 2), "a picked dog: praise goes to it (+2)")
	# Ken's words (owner, 16 Dec 2026; data/ken.json): few, at the moments that call for them
	var kq1 := SledCourse.new()
	kq1.start_hookup()
	check(kq1.messages.any(func(m): return m.contains("Been a long time since anyone wanted to learn how to run dogs.")), "Ken greets a new musher")
	kq1.mood[3] = "angry"
	kq1.puzzle_on = true
	kq1._start_tangle([2, 3], -1)
	check(kq1.messages.any(func(m): return m.contains("Good for nothing curs!") or m.contains("Knock it off!")), "a fight: Good for nothing curs! (or Knock it off!)")
	var kq2 := SledCourse.new()
	kq2.puzzle_on = true
	kq2._start_tangle([2, 3], -1)
	check(kq2.messages.any(func(m): return m.contains("There they go tying knots again.")), "a tangle: There they go tying knots again.")
	var kq3 := SledCourse.new()
	kq3.health["musher"] = 40
	kq3.step(0.1)
	check(kq3.messages.any(func(m): return m.contains("What do you need 10 toes for?")), "the musher hurt by cold: What do you need 10 toes for?")
	var kq4 := SledCourse.new()
	kq4.hook_set = true
	kq4.command("snow_hook")
	check(kq4.messages.any(func(m): return m.contains("LET'S GO!")), "the start: LET'S GO!")
	print("sled: %d failed" % fails)
	quit(1 if fails else 0)
