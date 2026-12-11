class_name PlantUse
## Using plants (Art-Assets wireframes-rpg.html, section 18, 10 Dec 2026): forage, harvest, cut,
## plant and archive. First built at Bud's farm.
##
## Each usable plant is a thing with a species ("sp"). What it can do comes from SPECIES; what has
## happened to it (picked, harvested, felled, planted) lives in `state`, keyed by its world tile, so it
## survives the chunk being forgotten and made again. A plant's state is a few numbers: a small,
## fixed size per plant, as the storage rule asks.
##
## Stages follow the art engine: seedling, growing, ripe, past (and, for trees, stump).

const SPECIES := {
	"blueberry": {"name": "wild blueberry", "use": "forage", "item": "Wild blueberries", "t": "Crops and forage",
		"max": 6, "regrow": 4},
	"pea": {"name": "garden pea", "use": "harvest", "item": "Peas", "t": "Crops and forage", "again": true,
		"grow": [0, 3, 7], "ripe_for": 5, "yield": 4, "seed": "Pea seeds"},
	"carrot": {"name": "carrot", "use": "harvest", "item": "Carrots", "t": "Crops and forage", "again": false,
		"grow": [0, 4, 9], "ripe_for": 8, "yield": 1, "seed": "Carrot seeds"},
	"nasturtium": {"name": "nasturtium", "use": "harvest", "item": "Nasturtium flowers", "t": "Crops and forage",
		"again": true, "grow": [0, 3, 6], "ripe_for": 10, "yield": 3},
	"birch": {"name": "silver birch", "use": "cut", "item": "Birch logs", "t": "Materials", "tool": "Axe",
		"strokes": 3, "yield": 3, "regrow": 28},
}
const STAGES := ["seedling", "growing", "ripe", "past"]
const ENERGY := {"forage": 1.0, "harvest": 1.0, "cut": 4.0, "plant": 2.0, "sample": 0.5}

var state := {}     # Vector2i (world tile) -> {"day0": planted or reset day, "left": count, "hits": strokes, "cut": day}
var planted := {}   # Vector2i -> species, for crops the player planted (re-added when a chunk loads)
var sampled := {}   # species -> true: the codex
var bag: Array = [] # [{"n": item, "t": type, "c": count}]


func count(item: String) -> int:
	for it in bag:
		if it.n == item:
			return it.c
	return 0


func give(item: String, t: String, n: int) -> void:
	for it in bag:
		if it.n == item:
			it.c += n
			if it.c <= 0:
				bag.erase(it)
			return
	if n > 0:
		bag.append({"n": item, "t": t, "c": n})


## The plant's stage today. Wild forage is always "ripe" while it has berries left above half.
func stage(at: Vector2i, sp: String, day: int) -> String:
	var s: Dictionary = SPECIES[sp]
	var st: Dictionary = state.get(at, {})
	if s.use == "cut":
		return "stump" if st.has("cut") and day - st.cut < s.regrow else "ripe"
	if s.use == "forage":
		return "ripe" if left(at, sp, day) > s.max / 2 else "growing"
	if not st.has("day0"):  # plants placed by the world start ripe
		return "ripe"
	var age := day - int(st.day0)
	if age >= s.grow[2] + s.ripe_for:
		return "past"
	if age >= s.grow[2]:
		return "ripe"
	if age >= s.grow[1]:
		return "growing"
	return "seedling"


func left(at: Vector2i, sp: String, day: int) -> int:
	var s: Dictionary = SPECIES[sp]
	var st: Dictionary = state.get(at, {})
	if not st.has("left"):
		return s.max
	# one berry back every regrow/max days, up to full
	return mini(s.max, st.left + (day - st.day0) * s.max / s.regrow)


## The ring colour the wireframe asks for: gold if the codex wants it, green when ready, grey while it grows.
func ring(at: Vector2i, sp: String, day: int) -> Color:
	if not sampled.has(sp):
		return Color("ffd27a")
	var stg := stage(at, sp, day)
	if stg == "ripe" or stg == "past":
		return Color("7fe07a")
	return Color(1, 1, 1, 0.35)


## What the Use button says for this plant ("" when there is nothing to do yet).
func action(at: Vector2i, sp: String, day: int) -> String:
	var s: Dictionary = SPECIES[sp]
	var stg := stage(at, sp, day)
	match s.use:
		"forage":
			return "Forage" if stg == "ripe" else ""
		"harvest":
			return "Harvest" if stg == "ripe" or stg == "past" else ""
		"cut":
			if stg == "stump":
				return ""
			return "Chop" if count(s.tool) > 0 else ""
	return ""


## Do the plant's action. Returns a short line for the toast ("+1 wild blueberries"), or "".
## `row` is the other ripe crops in the same row, harvested in the same sweep.
func use(at: Vector2i, sp: String, day: int, row: Array = []) -> String:
	var s: Dictionary = SPECIES[sp]
	match action(at, sp, day):
		"Forage":  # one per tap; the patch always keeps half
			var n := left(at, sp, day)
			state[at] = {"left": n - 1, "day0": day}
			give(s.item, s.t, 1)
			return "+1 %s" % s.item.to_lower()
		"Harvest":
			var got := 0
			for p in [at] + row:
				var stg := stage(p, sp, day)
				if stg != "ripe" and stg != "past":
					continue
				got += s.yield if stg == "ripe" else maxi(1, s.yield / 2)  # left too long: less
				if s.again:  # back a stage, to fruit again
					state[p] = {"day0": day - s.grow[1]}
				else:  # one-time crop: bare soil, ready to plant
					state.erase(p)
					planted.erase(p)
			give(s.item, s.t, got)
			return "+%d %s" % [got, s.item.to_lower()]
		"Chop":
			var st: Dictionary = state.get(at, {})
			st.hits = int(st.get("hits", 0)) + 1
			state[at] = st
			if st.hits < s.strokes:
				return "Chop (%d of %d)" % [st.hits, s.strokes]
			state[at] = {"cut": day}  # a stump; it resprouts
			give(s.item, s.t, s.yield)
			return "Timber! +%d %s" % [s.yield, s.item.to_lower()]
	return ""


## Archive: one sample per species (a pressed leaf; no harm to the plant).
func sample(sp: String) -> String:
	if sampled.has(sp):
		return ""
	sampled[sp] = true
	return "Codex: %s recorded" % SPECIES[sp].name


## Plant: the first seed packet in the bag, on an empty field tile.
func seed_in_bag() -> String:
	for sp in SPECIES:
		var s: Dictionary = SPECIES[sp]
		if s.has("seed") and count(s.seed) > 0:
			return sp
	return ""


func plant(at: Vector2i, day: int) -> String:
	var sp := seed_in_bag()
	if sp == "" or planted.has(at):
		return ""
	give(SPECIES[sp].seed, "Crops and forage", -1)
	planted[at] = sp
	state[at] = {"day0": day}
	return "Planted %s" % SPECIES[sp].name
