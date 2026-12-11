class_name Dogs
## The dog team (owner, 10 Dec 2026; docs/summer-passage.md). Puppies come from Ken Nell, the handler at
## Crystal's dog yard. A puppy starts at 80 HP; a dog can grow to 300; 200 is the least that may run the
## summer passage. Eight in a team is recommended, four the minimum. Fed twice a day a dog is happy, once
## a day healthy, not at all unhappy. Ken feeds the team from his store of dog food twice a day and is
## paid $ 100 a season for their care until the team is disbanded.

const PUPPY_HP := 80
const CAP := 300
const RUN_MIN := 200
const TEAM_MAX := 8
const TEAM_MIN := 4
const PUPPY_PRICE := 200   # proposed
const CARE := 100          # Ken's fee, a season
const GROW := 1            # a happy puppy grows 1 HP a day, up to RUN_MIN; training takes it beyond
const FOODS := ["Slop", "Meat", "Rancid meat", "Rancid fish"]  # and any fish
## Ken Nell's store (owner): everyone's storage holds STACK of an item a slot; Ken starts with 10 more
## than anyone else and reaches 99 a slot at full friendship.
const STACK := 20          # proposed
const KEN_FULL := 99

var team: Array = []        # [{name, hp, fed, mood}]
var store := {}             # Ken's dog food: item -> count
var paid_season := -1       # the last season Ken was paid for
var passed: Array = []      # Ken's courses passed (indexes into Sled.COURSES)
var passage := {"cleared": {}, "known": 0, "gate": false, "crossed": false, "tries": 0}
var achievements: Array = []
var side := "Crystal"       # where the team is kept: Crystal, or the Research Station once across
const NAMES := ["Juniper", "Tok", "Birch", "Sable", "Kodiak", "Moss", "Flint", "Aurora"]


static func is_food(item: String) -> bool:
	return FOODS.has(item) or Economy.is_fish(item)


static func ken_cap(hearts: int) -> int:
	return STACK + 10 + (KEN_FULL - STACK - 10) * clampi(hearts, 0, 10) / 10


## Buy a puppy from Ken; returns its name, or "" when the yard is full.
func adopt() -> String:
	if team.size() >= TEAM_MAX:
		return ""
	var nm: String = NAMES[team.size() % NAMES.size()]
	team.append({"name": nm, "hp": PUPPY_HP, "fed": 0, "mood": "healthy"})
	return nm


## Leave dog food with Ken: as much as his slot holds. Returns how many he took.
func deposit(item: String, n: int, hearts: int) -> int:
	var room: int = ken_cap(hearts) - int(store.get(item, 0))
	var k := clampi(n, 0, room)
	if k > 0:
		store[item] = int(store.get(item, 0)) + k
	return k


func _take_food() -> bool:
	for item in ["Slop", "Meat", "Rancid meat"] + store.keys():
		if int(store.get(item, 0)) > 0:
			store[item] = int(store[item]) - 1
			if int(store[item]) <= 0:
				store.erase(item)
			return true
	return false


## Feed every dog once from your own food (at the yard). Returns how many were fed.
func feed_from(u: PlantUse) -> int:
	var n := 0
	for d in team:
		if int(d.fed) >= 2:
			continue
		var food := ""
		for it in u.bag:
			if is_food(it.n) and int(it.c) > 0:
				food = it.n
				break
		if food == "":
			break
		u.give(food, "", -1)
		d.fed = int(d.fed) + 1
		n += 1
	return n


## The end of a day: Ken feeds from his store up to twice; moods; happy puppies grow; the season's fee.
## Returns lines for the toast.
func night(day: int) -> Array:
	var said: Array = []
	var short := false
	for d in team:
		while int(d.fed) < 2 and _take_food():
			d.fed = int(d.fed) + 1
		if int(d.fed) < 2:
			short = true
		d.mood = "happy" if int(d.fed) >= 2 else ("healthy" if int(d.fed) == 1 else "unhappy")
		if d.mood == "happy" and int(d.hp) < RUN_MIN:
			d.hp = mini(RUN_MIN, int(d.hp) + GROW)
		d.fed = 0
	if short and not team.is_empty():
		said.append("Ken Nell: \"The dogs went short today. Leave me more food.\"")
	return said


## Ken's fee, once a season while there is a team. Returns the amount due (0 if already paid).
func fee_due(day: int) -> int:
	var season := day / 28
	if team.is_empty() or season == paid_season:
		return 0
	paid_season = season
	return CARE


## Train: a dog that reruns a course it has passed gains HP for good (owner), up to CAP.
func rerun(d: Dictionary, gain := 5) -> void:
	d.hp = mini(CAP, int(d.hp) + gain)


func ready_to_run() -> Array:
	return team.filter(func(d): return int(d.hp) >= RUN_MIN)


func pack() -> Dictionary:
	return {"team": team, "store": store, "paid_season": paid_season, "passed": passed, "passage": passage,
		"achievements": achievements, "side": side}


func unpack(d: Dictionary) -> void:
	team = d.get("team", [])
	for x in team:
		x.hp = int(x.hp)
		x.fed = int(x.fed)
	store = {}
	for k in d.get("store", {}):
		store[k] = int(d.store[k])
	paid_season = int(d.get("paid_season", -1))
	passed = d.get("passed", []).map(func(v): return int(v))
	passage = d.get("passage", passage)
	passage.known = int(passage.get("known", 0))
	achievements = d.get("achievements", [])
	side = d.get("side", "Crystal")


## After a training run: the first pass opens the next course; a rerun of a passed course makes every dog
## that ran stronger for good (owner).
func trained(course: int, ok: bool) -> String:
	if not ok:
		return "Not this time. Run it again."
	if passed.has(course):
		for d in team:
			rerun(d)
		return "A rerun of a course they know: every dog +5 HP (up to %d)" % CAP
	passed.append(course)
	return "Course passed! The next one is open." if course + 1 < 6 else "Every course passed. Ken: \"They're ready when you are.\""
