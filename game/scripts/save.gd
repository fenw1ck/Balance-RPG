class_name Save
## Saving and loading (10 Dec 2026). Slots in user://saves/: "auto" (each night and on closing) and
## 1, 2, 3 (saved from the Saves screen, wireframe section 9), each with a picture of the last place.
## A save holds the calendar and clock, where you
## stand, energy, the bag, every crop and picked plant, the codex, skills (experience, levels, points,
## learned skills), animal friends and the land you've walked. The game saves itself each night (at 2 am,
## as the day ends) and when you close it; F5 saves now; it loads on start unless the link sets a place.

const DIR := "user://saves"
const SLOTS := ["auto", "1", "2", "3"]
const OLD := "user://save.json"  # the first single save: loaded as the autosave
const VERSION := 1


static func _vk(v: Vector2i) -> String:
	return "%d,%d" % [v.x, v.y]


static func _kv(s: String) -> Vector2i:
	var p := s.split(",")
	return Vector2i(int(p[0]), int(p[1]))


static func pack(g: Node) -> Dictionary:
	Kennel.ensure_loaded()
	Expedition.ensure_loaded()
	Donut.hints()               # reads the tangles solved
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
	var allies := 0
	for p in g.people.friendship:
		if int(g.people.friendship[p]) >= 20:
			allies += 1
	return {"version": VERSION, "day": g.day, "allies": allies, "minutes": g.minutes, "pos": [g.player.pos.x, g.player.pos.y],
		"energy": g.energy_bar.value if g.energy_bar else 80.0,
		"bag": u.bag, "state": st, "planted": pl, "sampled": u.sampled.keys(), "seed_pick": u.seed_pick,
		"skills": {"xp": g.skills.xp, "level": g.skills.level, "spent": g.skills.spent, "have": g.skills.have.keys()},
		"place": g.place_name(), "play_time": g.play_time, "weather": Weather.say(g.day).split(",")[0],
		"friends": g.friends.keys(), "walked": walked, "money": g.money, "shipping": g.shipping, "repaired": g.repaired.keys(), "iceboxes": g.iceboxes, "quests": g.quests.pack(), "name": [g.quests.PLAYER, g.family_name], "cape": g.player.cape.to_html(), "people": g.people.pack(), "mine_reached": g.mine_reached,
		"look": GameState.g().look, "wear": GameState.g().wear, "ecology": Ecology.pack(), "fishing": Fishdex.pack(), "traps": g.traps, "crystal": {"kennel": Kennel.pack(), "passage": Expedition.pack(), "tangles": Donut.solved}}


## live: false when arriving back by a ring (fast travel): the world comes back (the day, the place, the
## fields) but not what you carry and know (the bag, money, skills, quests, people, Crystal), which are live.
static func unpack(g: Node, d: Dictionary, live := true) -> void:
	g.day = int(d.day)
	g.minutes = float(d.minutes)
	g.player.pos = Vector2(d.pos[0], d.pos[1])
	if not live:
		_unpack_world(g, d)
		return
	if d.has("look"):
		GameState.g().look = d.look
	GameState.g().wear = d.get("wear", {"owned": [], "worn": {}})
	if d.has("ecology"):
		Ecology.unpack(d.ecology)
	if d.has("crystal"):        # Crystal's kennel, the passage and the tangles solved
		Kennel.unpack(d.crystal.get("kennel", {}))
		Expedition.unpack(d.crystal.get("passage", {}))
		Donut.solved = int(d.crystal.get("tangles", 0))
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
	g.play_time = float(d.get("play_time", 0.0))
	g.money = int(d.get("money", 0))
	g.quests.unpack(d.get("quests", {}))
	if d.has("name"):
		g.quests.PLAYER = d.name[0]
		g.family_name = d.name[1]
	g.people.unpack(d.get("people", {}))
	g.mine_reached = int(d.get("mine_reached", 0))
	Fishdex.unpack(d.get("fishing", {}))
	g.traps = d.get("traps", {}).duplicate()
	if d.has("cape"):
		g.player.cape = Color(d.cape)
	g.iceboxes = d.get("iceboxes", {})
	for k in g.iceboxes:
		g.iceboxes[k].tier = int(g.iceboxes[k].tier)
		for it in g.iceboxes[k].items:
			it.c = int(it.c)
			it.left = int(it.left)
	for it in g.uses.bag:
		if it.has("left"):
			it.left = int(it.left)
	g.repaired = {}
	for r in d.get("repaired", []):
		g.repaired[r] = true
	g.shipping = d.get("shipping", [])
	g.walked = {}
	for c in d.walked:
		g.walked[_kv(c)] = true


static func _unpack_world(g: Node, d: Dictionary) -> void:
	var u: PlantUse = g.uses
	u.state = {}
	for k in d.state:
		var s: Dictionary = d.state[k]
		for f in s:
			s[f] = int(s[f])
		u.state[_kv(k)] = s
	u.planted = {}
	for k in d.planted:
		u.planted[_kv(k)] = d.planted[k]
	g.friends = {}
	for f in d.friends:
		g.friends[f] = true
	g.play_time = float(d.get("play_time", 0.0))
	if d.has("name"):
		g.family_name = d.name[1]
	if d.has("cape"):
		g.player.cape = Color(d.cape)
	g.iceboxes = d.get("iceboxes", {})
	for k in g.iceboxes:
		g.iceboxes[k].tier = int(g.iceboxes[k].tier)
		for it in g.iceboxes[k].items:
			it.c = int(it.c)
			it.left = int(it.left)
	g.repaired = {}
	for r in d.get("repaired", []):
		g.repaired[r] = true
	g.shipping = d.get("shipping", [])
	g.walked = {}
	for c in d.walked:
		g.walked[_kv(c)] = true


static func path(slot: String) -> String:
	return "%s/%s.json" % [DIR, slot]


static func write(g: Node, slot := "auto", shot: Image = null) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path(slot), FileAccess.WRITE)
	if not f:
		return false
	var d := pack(g)
	d["saved_at"] = Time.get_unix_time_from_system()
	f.store_string(JSON.stringify(d))
	f.close()
	if shot:
		var im := shot.duplicate()
		im.resize(320, 180)
		im.save_png("%s/%s.png" % [DIR, slot])
	return true


static func read(slot := "auto") -> Dictionary:
	var p := path(slot)
	if not FileAccess.file_exists(p):
		if slot == "auto" and FileAccess.file_exists(OLD):
			p = OLD
		else:
			return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary and int(d.get("version", 0)) == VERSION else {}


static func picture(slot: String) -> Texture2D:
	var p := "%s/%s.png" % [DIR, slot]
	if not FileAccess.file_exists(p):
		return null
	return ImageTexture.create_from_image(Image.load_from_file(p))


static func delete(slot: String) -> void:
	DirAccess.remove_absolute(path(slot))
	DirAccess.remove_absolute("%s/%s.png" % [DIR, slot])


## The slot saved most recently ("" when there are none).
static func newest() -> String:
	var best := ""
	var t := -1.0
	for s in SLOTS:
		var d := read(s)
		if not d.is_empty() and float(d.get("saved_at", 0)) > t:
			t = float(d.get("saved_at", 0))
			best = s
	return best


## How far the Grime has spread (the share of towns it has reached) and when it reaches Good Road,
## from the world map's model (assets/worldmap/towns.json).
static func grime(day: int) -> Array:
	var towns: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/worldmap/towns.json"))
	var n := 0
	var hit := 0
	for t in towns.grime_days:
		var v = towns.grime_days[t]
		if v == null:
			continue
		n += 1
		if int(v) <= day:
			hit += 1
	return [float(hit) / max(n, 1), int(towns.grime_days["Good Road"])]


static func date(day: int) -> String:
	var seasons := ["Spring", "Summer", "Fall", "Winter"]
	return "%s %d, Year %d" % [seasons[day % 112 / 28], day % 28 + 1, day / 112 + 1]
