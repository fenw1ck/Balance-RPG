class_name Save
## Saving and loading (10 Dec 2026). One save, user://save.json: the calendar and clock, where you
## stand, energy, the bag, every crop and picked plant, the codex, skills (experience, levels, points,
## learned skills), animal friends and the land you've walked. The game saves itself each night (at 2 am,
## as the day ends) and when you close it; F5 saves now; it loads on start unless the link sets a place.

const PATH := "user://save.json"
const VERSION := 1


static func _vk(v: Vector2i) -> String:
	return "%d,%d" % [v.x, v.y]


static func _kv(s: String) -> Vector2i:
	var p := s.split(",")
	return Vector2i(int(p[0]), int(p[1]))


static func pack(g: Node) -> Dictionary:
	var u: PlantUse = g.uses
	var st := {}
	for at in u.state:
		st[_vk(at)] = u.state[at]
	var pl := {}
	for at in u.planted:
		pl[_vk(at)] = u.planted[at]
	var walked: Array = []
	for c in g.walked:
		walked.append(_vk(c))
	return {"version": VERSION, "day": g.day, "minutes": g.minutes, "pos": [g.player.pos.x, g.player.pos.y],
		"energy": g.energy_bar.value if g.energy_bar else 80.0,
		"bag": u.bag, "state": st, "planted": pl, "sampled": u.sampled.keys(), "seed_pick": u.seed_pick,
		"skills": {"xp": g.skills.xp, "level": g.skills.level, "spent": g.skills.spent, "have": g.skills.have.keys()},
		"friends": g.friends.keys(), "walked": walked, "money": g.money, "shipping": g.shipping, "repaired": g.repaired.keys()}


static func unpack(g: Node, d: Dictionary) -> void:
	g.day = int(d.day)
	g.minutes = float(d.minutes)
	g.player.pos = Vector2(d.pos[0], d.pos[1])
	if g.energy_bar:
		g.energy_bar.value = float(d.energy)
	var u: PlantUse = g.uses
	u.bag = d.bag
	for it in u.bag:
		it.c = int(it.c)
	u.state = {}
	for k in d.state:
		var s: Dictionary = d.state[k]
		for f in s:
			s[f] = int(s[f])
		u.state[_kv(k)] = s
	u.planted = {}
	for k in d.planted:
		u.planted[_kv(k)] = d.planted[k]
	u.sampled = {}
	for sp in d.sampled:
		u.sampled[sp] = true
	u.seed_pick = d.get("seed_pick", "")
	var sk: Skills = g.skills
	sk.xp = {}
	sk.level = {}
	sk.spent = {}
	for t in d.skills.xp:
		sk.xp[t] = int(d.skills.xp[t])
	for t in d.skills.level:
		sk.level[t] = int(d.skills.level[t])
	for t in d.skills.spent:
		sk.spent[t] = int(d.skills.spent[t])
	sk.have = {}
	for h in d.skills.have:
		sk.have[h] = true
	g.friends = {}
	for f in d.friends:
		g.friends[f] = true
	g.money = int(d.get("money", 0))
	g.repaired = {}
	for r in d.get("repaired", []):
		g.repaired[r] = true
	g.shipping = d.get("shipping", [])
	g.walked = {}
	for c in d.walked:
		g.walked[_kv(c)] = true


static func write(g: Node) -> bool:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(pack(g)))
	return true


static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary and int(d.get("version", 0)) == VERSION else {}
