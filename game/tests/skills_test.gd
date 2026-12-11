extends SceneTree
## Skills (scripts/skills.gd, data/techniques.json): levels from use, one point a level, skills in
## branch order, cross-technique needs, the level cap; and the first skills that work in the game.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var s := Skills.new()
	check(s.techniques().size() == 14, "14 techniques loaded")
	var n := 0
	for t in s.techniques():
		for b in s.data.techniques[t].branches:
			n += s.branch(t, b).size()
	check(n >= 190, "about 200 skills (%d)" % n)
	check(s.blocked("Navigation", "By magnetism", 0) == "no Navigation points", "no points at first")
	check(s.gain("Navigation", 9) == "" and s.gain("Navigation", 1).begins_with("Navigation level 1"), "10 experience: level 1")
	check(s.blocked("Navigation", "By magnetism", 1).begins_with("learn Lodestone"), "skills unlock in branch order")
	check(s.learn("Navigation", "By magnetism", 0) and s.has("Navigation", "Lodestone needle"), "learned the lodestone needle")
	check(s.points("Navigation") == 0, "the point is spent")
	s.gain("Navigation", 20)
	check(s.blocked("Navigation", "By magnetism", 1).begins_with("needs Fire and heat"), "the compass needs Fire and heat › Forge heat")
	for k in 500:
		s.gain("Navigation", 50)
	check(int(s.level.Navigation) == Skills.MAX_LEVEL, "level stops at 10")
	# the first working skills
	var u := PlantUse.new()
	u.give("Axe", "Tools", 1)
	var t := Vector2i(35, 38)
	u.edge_bonus = 1
	u.use(t, "birch", 0)
	check(u.use(t, "birch", 0).begins_with("Timber"), "Strop and hone: a birch falls in two strokes")
	# Climbing rope: up a one-level wall without stairs (Good Road's waterfront lane is level 1 at x <= 10)
	var w := World.new()
	var lo := Vector2i(11, 16)
	var hi := Vector2i(10, 16)
	check(w.level(hi.x, hi.y) == 1 and w.level(lo.x, lo.y) == 0, "a one-level wall at the waterfront")
	check(not w.can_step(lo, hi), "no climbing without the rope")
	w.climb = true
	check(w.can_step(lo, hi) and w.can_step(hi, lo), "Climbing rope: up and down the wall")
	check(not w.can_step(lo, Vector2i(10, 15)), "not diagonally")

	# climbing on a rope: stepping over the wall starts a climb; the drawn height rises at 1.5 m/s
	var pl = load("res://scripts/player.gd").new()
	pl.world = w
	pl.pos = Vector2(11.5, 16.5)
	pl._place()
	for k in 40:
		pl.step(Vector2(-1, 0), 1.0 / 60.0)
		if pl.climbing:
			break
	check(pl.climbing and pl.cell() == Vector2i(10, 16), "walking west into the wall with a rope starts a climb")
	pl._process(0.3)
	check(pl.vis_h > 0.3 and pl.vis_h < 1.0, "half way up after 0.3 s (%.2f m)" % pl.vis_h)
	pl._process(1.0)
	check(not pl.climbing and absf(pl.vis_h - 1.0) < 0.01, "at the top")
	pl.free()
	# crags: some wild chunks have a cache on a ledge with no stairs
	var crags := 0
	for cy in range(2, 30):
		var cd: ChunkData = w.get_chunk(Vector2i(0, cy))
		if cd:
			for th in cd.things:
				if String(th.name).begins_with("an old cache"):
					crags += 1
	check(crags > 0, "crags with caches along the road (%d)" % crags)

	print("skills: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
