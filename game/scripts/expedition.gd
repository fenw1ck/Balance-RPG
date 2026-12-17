class_name Expedition
extends RefCounted
## Outfitting for the summer passage (owner, 16 Dec 2026; data/expedition.json). In order: build a sled
## from gathered materials (birch poles cut by the road, rawhide lashing from Ken's counter), train the
## dogs (every dog of your team of eight at the level asked), gather enough HP-restoring food or medicine,
## winter gear for yourself and for the team, then go to the booth at the start of the passage. There
## Ken checks it all and comes along: "It's too dangerous to go alone." Saved to user://expedition.cfg.
## The supplies are in Balance's bag (Game.uses), the same bag as the main world's (owner, 16 Dec 2026).

static var path := "user://expedition.cfg"
static var loaded := false
static var cut := {}           # birch index -> poles cut from it
static var sled_built := false
static var crossed := false    # the passage crossed: the Research Station's side
static var _d: Dictionary = {}

const POLES_PER_BIRCH := 2


static func data() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://data/expedition.json"))
	return _d


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	var c := ConfigFile.new()
	if c.load(path) != OK:
		reset()
		return
	cut = c.get_value("passage", "cut", {})
	sled_built = bool(c.get_value("passage", "sled_built", false))
	crossed = bool(c.get_value("passage", "crossed", false))


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("passage", "cut", cut)
	c.set_value("passage", "sled_built", sled_built)
	c.set_value("passage", "crossed", crossed)
	c.save(path)


static func pack() -> Dictionary:
	return {"cut": cut, "sled_built": sled_built, "crossed": crossed}


static func unpack(d: Dictionary) -> void:
	loaded = true
	cut = d.get("cut", {})
	sled_built = bool(d.get("sled_built", false))
	crossed = bool(d.get("crossed", false))


static func reset() -> void:
	loaded = true
	for it in all_items():            # the passage's supplies out of the bag
		GameState.uses().give(it, "", -count(it))
	cut = {}
	sled_built = false
	crossed = false


static func count(item: String) -> int:
	return GameState.uses().count(item)


## The bag's tab for a supply.
static func kind(item: String) -> String:
	var d := data()
	if d["food"].has(item):
		return "Food"
	if d["sled"].has(item):
		return "Materials"
	return "Key items"


static func add(item: String, n := 1) -> void:
	GameState.uses().give(item, kind(item), n)


static func all_items() -> Array:
	var d := data()
	return d["sled"].keys() + d["food"].keys() + d["gear_self"].keys() + d["gear_team"].keys()


## The freight run's pay for a course (proposed): how money comes in once the dogs are bought.
static func pay(course: String) -> int:
	return int(data().get("pay", {}).get(course, 0))


## What an item costs at Ken's counter, or -1 when it is not sold there.
static func price(item: String) -> int:
	var d := data()
	if item == "Rawhide lashing":
		return int(d["lashing_price"])
	if d["food"].has(item):
		return int(d["food"][item]["price"])
	if d["gear_self"].has(item):
		return int(d["gear_self"][item])
	if d["gear_team"].has(item):
		return int(d["gear_team"][item])
	return -1


## Buy one: "" when done, or why not.
static func buy(item: String) -> String:
	var p := price(item)
	if p < 0:
		return "Ken doesn't sell that."
	if Kennel.money < p:
		return "Not enough money (%d of %d)." % [Kennel.money, p]
	Kennel.money -= p
	add(item)
	Kennel.save()
	save()
	return ""


## Cut a pole from birch k by the road: true when one was cut.
static func cut_pole(k: int) -> bool:
	if int(cut.get(k, 0)) >= POLES_PER_BIRCH:
		return false
	cut[k] = int(cut.get(k, 0)) + 1
	add("Birch poles")
	save()
	return true


## Build the sled: "" when built, or what is missing.
static func build_sled() -> String:
	if sled_built:
		return "The sled is built."
	var need: Dictionary = data()["sled"]
	var short: Array = []
	for it in need:
		if count(it) < int(need[it]):
			short.append("%s %d of %d" % [it, count(it), int(need[it])])
	if not short.is_empty():
		return "Not yet: " + ", ".join(short) + "."
	for it in need:
		add(it, -int(need[it]))
	sled_built = true
	save()
	GameState.g().quests.event("sled_built")
	return ""


## HP restored by the food and medicine packed.
static func hp() -> int:
	var t := 0
	var f: Dictionary = data()["food"]
	for it in f:
		t += count(it) * int(f[it]["hp"])
	return t


## The team for the passage: the eight chosen in Ken's yard.
static func team() -> Array:
	return Kennel.team if Kennel.team.size() == 8 else []


## The checklist, in the owner's order: [what, done, detail].
static func checklist() -> Array:
	var d := data()
	var out: Array = []
	var sd: Array = []
	for it in d["sled"]:
		sd.append("%s %d/%d" % [it.to_lower(), count(it), int(d["sled"][it])])
	out.append(["Build a sled", sled_built, "built" if sled_built else ", ".join(sd) + "; build it at the workbench"])
	var lv := int(d["dog_level"])
	var t := team()
	var low: Array = []
	for n in t:
		if Kennel.level(n) < lv:
			low.append("%s %d" % [n, Kennel.level(n)])
	var dogs_ok := t.size() == 8 and low.is_empty()
	var dd := "choose your team at the counter" if t.is_empty() else ("all eight at level %d+" % lv if low.is_empty() else "level %d each; still training: %s" % [lv, ", ".join(low)])
	out.append(["Train the dogs", dogs_ok, dd])
	out.append(["Food and medicine", hp() >= int(d["hp_needed"]), "%d of %d HP packed" % [hp(), int(d["hp_needed"])]])
	var sm: Array = []
	for it in d["gear_self"]:
		if count(it) < 1:
			sm.append(it.to_lower())
	out.append(["Winter gear for yourself", sm.is_empty(), "packed" if sm.is_empty() else "still to get: " + ", ".join(sm)])
	var n := int(d["team_size"])
	var tm: Array = []
	for it in d["gear_team"]:
		if count(it) < n:
			tm.append("%s %d/%d" % [it.to_lower(), count(it), n])
	out.append(["Winter gear for the team", tm.is_empty(), "packed" if tm.is_empty() else ", ".join(tm)])
	return out


static func ready() -> bool:
	for row in checklist():
		if not row[1]:
			return false
	return true


## The next thing to do, for the yard's tracker line.
static func next_step() -> String:
	for row in checklist():
		if not row[1]:
			return "%s (%s)" % [row[0], row[2]]
	return "Go to the booth at the start of the passage"


## Everything for the passage at once (Practice: the booth, ready to leave).
static func outfit_all() -> void:
	var d := data()
	sled_built = true
	for it in data()["sled"]:
		add(it, maxi(0, int(data()["sled"][it]) - count(it)) if it in ["Ash runners", "Steel brake claw"] else 0)
	add("Dried salmon", maxi(0, int(ceil(float(d["hp_needed"]) / float(d["food"]["Dried salmon"]["hp"]))) - count("Dried salmon")))
	for it in d["gear_self"]:
		add(it, maxi(0, 1 - count(it)))
	for it in d["gear_team"]:
		add(it, maxi(0, int(d["team_size"]) - count(it)))
	save()


## The estimated speed-run time of the passage, in real-world minutes (owner: "at least n").
static func minutes() -> int:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/courses/%s.json" % data()["course"]))
	return int(ceil(float(c.get("speedrun_time", c.get("expected_time", 360.0))) / 60.0))
