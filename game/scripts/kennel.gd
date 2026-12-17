class_name Kennel
extends RefCounted
## The player's dogs and Ken's yard (owner, 16 Dec 2026). The player starts with money for five dogs;
## Ken has five for sale, each from a litter (data/litters.json). A bought dog is named from its litter's
## names, by typing, or with the dice, which shows seven of the free names at a time. No name is used
## twice. Ken's own team of ten (a challenging-terrain theme) is behind his home, open once the player
## is friends with Ken (+10 friendship for each new course run, +5 for a rerun). The team's training and each dog's affinity are kept between runs.
## Saved to user://kennel.cfg.

const PRICE := 120
const START_MONEY := PRICE * 5         # Practice's purse: enough for five dogs (testing only)
const FRIENDS := 40                    # friendship with Ken (0-100, ten a heart) that opens his back yard
const NEW_COURSE := 10                 # owner: friendship with Ken +10 for a new course run
const RERUN := 5                       # and +5 for a course run again
const PAGE := 7                        # the dice: seven names at a time (owner)
const SALE_LITTERS := ["curling", "warm beverages", "ice climbing", "hygge", "heating"]
const TRAITS := {
	"Friendly": "can be patted by anyone; levels faster with Ken",
	"Loyal": "never runs off; keeps its affinity through missed meals and injury",
	"Adventurous": "tires half as fast on new courses; loves being taken on a run",
	"Housepet": "does not mind being left home",
	"High Energy": "tires half as fast, but grows angry or escapes when not run",
	"Quick Learner": "gains from training at 1.5x",
	"Freight": "hauls 1.5x the weight",
	"Clever": "learns lead fast, but may pick its own way at a fork",
	"Steady": "ignores the first distraction or nip on a run",
	"Peacemaker": "never starts a nip; calms fights beside it",
}

static var path := "user://kennel.cfg"
static var loaded := false
## Balance's money (owner, 16 Dec 2026): the dogs are paid for with what you earned on the way, or go
## and earn a little more; paying for dogs, then training them, is part of the race against the Grime.
static var money: int:
	get:
		return GameState.g().money
	set(v):
		GameState.g().money = v
static var dogs: Array = []            # the player's: {name, litter, coat, traits, affinity}
static var for_sale: Array = []        # Ken's five: {litter, coat, traits, affinity, sold, name}
static var ken := 0                    # friendship with Ken
static var training := 40              # the team's training, kept between runs
static var affinity := {}              # dog name -> affinity, kept between runs
static var trained := {}               # dog name -> training (0-100), grown run by run (owner, 16 Dec 2026)
static var talked := false             # talked with Ken this visit (not saved)
static var team: Array = []            # the eight for a run, chosen in Ken's yard: lead pair first, wheel pair last
static var runs := {}                  # course -> times run
static var mitts := {}                 # owner: Ken's beaver mitts, one in a dog house in each yard: "sales", "yard"
static var mitts_back := false         # returned to Ken (+30 friendship; he lets you keep them)
static var sled_repaired := false      # owner: Ken's old brushbow sled, repaired before the first run
static var _lit: Dictionary = {}


static func data() -> Dictionary:
	if _lit.is_empty():
		_lit = JSON.parse_string(FileAccess.get_file_as_string("res://data/litters.json"))
	return _lit


static func litter(theme: String) -> Dictionary:
	for l in data()["litters"]:
		if l["theme"] == theme:
			return l
	return {}


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	var c := ConfigFile.new()
	if c.load(path) != OK:
		reset()
		return
	dogs = c.get_value("kennel", "dogs", [])
	for_sale = c.get_value("kennel", "for_sale", [])
	ken = int(c.get_value("kennel", "ken", 0))
	training = int(c.get_value("kennel", "training", 40))
	affinity = c.get_value("kennel", "affinity", {})
	trained = c.get_value("kennel", "trained", {})
	runs = c.get_value("kennel", "runs", {})
	team = c.get_value("kennel", "team", [])
	mitts = c.get_value("kennel", "mitts", {})
	mitts_back = bool(c.get_value("kennel", "mitts_back", false))
	sled_repaired = bool(c.get_value("kennel", "sled_repaired", false))
	if for_sale.size() != 5:
		_stock(1)


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("kennel", "dogs", dogs)
	c.set_value("kennel", "for_sale", for_sale)
	c.set_value("kennel", "ken", ken)
	c.set_value("kennel", "training", training)
	c.set_value("kennel", "affinity", affinity)
	c.set_value("kennel", "trained", trained)
	c.set_value("kennel", "runs", runs)
	c.set_value("kennel", "team", team)
	c.set_value("kennel", "mitts", mitts)
	c.set_value("kennel", "mitts_back", mitts_back)
	c.set_value("kennel", "sled_repaired", sled_repaired)
	c.save(path)


## A new game: the starting money, no dogs, Ken's five for sale.
static func reset(seed := 1) -> void:
	loaded = true
	dogs = []
	ken = 0
	training = 40
	affinity = {}
	trained = {}
	runs = {}
	team = []
	mitts = {}
	mitts_back = false
	sled_repaired = false
	talked = false
	_stock(seed)


static func _stock(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var coats := [1, 6, 3, 9, 5, 0, 2, 4, 7, 8]       # Ken's team and the tutorial's use some; mix them
	var names := TRAITS.keys()
	for_sale = []
	for k in SALE_LITTERS.size():
		var t: Array = []
		while t.size() < 2:
			var tr: String = names[rng.randi() % names.size()]
			if not t.has(tr):
				t.append(tr)
		for_sale.append({"litter": SALE_LITTERS[k], "coat": coats[(k * 3 + seed) % coats.size()],
			"traits": t, "affinity": 30 + rng.randi() % 31, "sold": false, "name": ""})


## Every name in use: the tutorial team, Ken's team, and the player's dogs (owner: no repeated names).
static func taken() -> Dictionary:
	var out := {}
	for n in data().get("tutorial_team", []):
		out[n] = true
	for d in data().get("ken_team", []):
		out[d["name"]] = true
	for d in dogs:
		out[d["name"]] = true
	return out


## This litter's names still free.
static func litter_names(theme: String) -> Array:
	var t := taken()
	return litter(theme).get("names", []).filter(func(n): return not t.has(n))


## Every litter's free names, in a fixed shuffled order (the dice walks through them).
static func free_names() -> Array:
	var t := taken()
	var out: Array = []
	for l in data()["litters"]:
		for n in l["names"]:
			if not t.has(n):
				out.append(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = out[i]
		out[i] = out[j]
		out[j] = x
	return out


## The dice's page: seven free names, the next seven each roll (wrapping round).
static func dice(page: int) -> Array:
	var all := free_names()
	if all.is_empty():
		return []
	var out: Array = []
	for k in mini(PAGE, all.size()):
		out.append(all[(page * PAGE + k) % all.size()])
	return out


## "" when the name can be used, or why not.
static func name_problem(n: String) -> String:
	n = n.strip_edges()
	if n.is_empty():
		return "Give the dog a name."
	if n.length() > 12:
		return "A shorter name: twelve letters at most."
	for c in n:
		if not (c.to_lower() != c.to_upper() or c in [" ", "-", "'"]):
			return "Letters only."
	for t in taken():
		if String(t).to_lower() == n.to_lower():
			return "%s is already a dog's name." % t
	return ""


static func can_buy(i: int) -> bool:
	return i >= 0 and i < for_sale.size() and not for_sale[i]["sold"] and money >= PRICE


## Buy dog i and name it: "" when done, or why not.
static func buy(i: int, n: String) -> String:
	if i < 0 or i >= for_sale.size() or for_sale[i]["sold"]:
		return "That dog is not for sale."
	if money < PRICE:
		return "Not enough money (%d of %d)." % [money, PRICE]
	n = n.strip_edges()
	var why := name_problem(n)
	if why != "":
		return why
	n = n.substr(0, 1).to_upper() + n.substr(1)
	var d: Dictionary = for_sale[i]
	money -= PRICE
	d["sold"] = true
	d["name"] = n
	dogs.append({"name": n, "litter": d["litter"], "coat": d["coat"], "traits": d["traits"], "affinity": d["affinity"]})
	affinity[n] = d["affinity"]
	save()
	return ""


const MITTS := 30          # owner: finding Ken's beaver mitts is worth 30 friendship


## Search a dog house for a mitt ("sales" or "yard"): true when one was found there.
static func find_mitt(where: String) -> bool:
	if mitts.get(where, false) or mitts_back:
		return false
	mitts[where] = true
	save()
	return true


## Both mitts back to Ken: +30 friendship, and they're yours. True when given back now.
static func return_mitts() -> bool:
	if mitts_back or not (mitts.get("sales", false) and mitts.get("yard", false)):
		return false
	mitts_back = true
	ken = mini(100, ken + MITTS)
	Expedition.ensure_loaded()
	Expedition.add("Beaver mitts")     # the passage's winter gear: his mitts count
	Expedition.save()
	save()
	return true


## Crystal's kennel in Balance's save slots (Save.pack): everything but the money (that is Balance's).
static func pack() -> Dictionary:
	return {"dogs": dogs, "for_sale": for_sale, "ken": ken, "training": training, "affinity": affinity,
		"trained": trained, "runs": runs, "team": team, "mitts": mitts, "mitts_back": mitts_back,
		"sled_repaired": sled_repaired}


static func unpack(d: Dictionary) -> void:
	loaded = true
	dogs = d.get("dogs", [])
	for_sale = d.get("for_sale", [])
	ken = int(d.get("ken", 0))
	training = int(d.get("training", 40))
	affinity = d.get("affinity", {})
	trained = d.get("trained", {})
	runs = d.get("runs", {})
	team = d.get("team", [])
	mitts = d.get("mitts", {})
	mitts_back = bool(d.get("mitts_back", false))
	sled_repaired = bool(d.get("sled_repaired", false))
	if for_sale.size() != 5:
		_stock(1)


static func hearts() -> int:
	return ken / 10


static func friends() -> bool:
	return ken >= FRIENDS


## A talk with Ken: news of the dogs; friendship comes from running courses (below).
static func talk() -> bool:
	var first := not talked
	talked = true
	return first


const TRAIN_NEW := 8      # each dog's training for a course run the first time
const TRAIN_RERUN := 4    # and for a rerun (Quick Learner x1.5)


## A dog's traits, wherever it lives: yours, Crystal's team, Ken's team.
static func traits_of(n: String) -> Array:
	for d in dogs:
		if d["name"] == n:
			return d["traits"]
	var td: Dictionary = data().get("tutorial_dogs", {})
	if td.has(n):
		return td[n].get("traits", [])
	for d in data().get("ken_team", []):
		if d["name"] == n:
			return d["traits"]
	return []


## A dog's affinity: saved, else where it started.
static func affinity_of(n: String) -> int:
	if affinity.has(n):
		return int(affinity[n])
	for d in dogs:
		if d["name"] == n:
			return int(d["affinity"])
	return int(data().get("tutorial_dogs", {}).get(n, {}).get("affinity", 50))


## A dog's level, 0 to 10: its training and its affinity together (owner: dogs leveled for the passage).
static func level(n: String) -> int:
	return clampi((int(trained.get(n, 0)) + affinity_of(n)) / 20, 0, 10)


## After a run: the team's training and the dogs' affinity, kept for the next; Ken's friendship
## +10 for a course run the first time, +5 for a rerun (owner, 16 Dec 2026). Returns the friendship gained.
static func remember_run(train: int, names: Array, aff: Array, course := "") -> int:
	training = maxi(training, train)
	for i in mini(names.size(), aff.size()):
		affinity[names[i]] = int(aff[i])
	var got := 0
	if course != "":
		var fresh := int(runs.get(course, 0)) == 0
		for n in names:     # each dog on the run trains, by name
			var g := float(TRAIN_NEW if fresh else TRAIN_RERUN)
			if traits_of(n).has("Quick Learner"):
				g *= 1.5
			trained[n] = mini(100, int(trained.get(n, 0)) + int(round(g)))
		money += Expedition.pay(course)     # the freight run pays (proposed)
		got = NEW_COURSE if fresh else RERUN
		runs[course] = int(runs.get(course, 0)) + 1
		ken = mini(100, ken + got)
	save()
	return got
