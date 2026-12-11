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
		"max": 6, "regrow": 4, "seasons": [1, 2]},
	"pea": {"name": "garden pea", "use": "harvest", "item": "Peas", "t": "Crops and forage", "again": true,
		"grow": [0, 3, 7], "ripe_for": 5, "yield": 4, "seed": "Pea seeds", "seasons": [0, 2]},
	# the art engine's vegetables (Art-Assets engine/habits/vegetable.py; sprites in assets/crops/<id>/,
	# the harvest sprite is the item's picture). Cool-season brassicas grow in spring and fall; broccoli
	# sends up side shoots after the main head is cut, so it can be picked again.
	"carrot": {"name": "carrot", "use": "harvest", "item": "Carrot", "t": "Crops and forage", "again": false,
		"grow": [0, 4, 9], "ripe_for": 8, "yield": 1, "seed": "Carrot seeds", "seasons": [0, 1, 2]},
	"parsnip": {"name": "parsnip", "use": "harvest", "item": "Parsnip", "t": "Crops and forage", "again": false,
		"grow": [0, 6, 14], "ripe_for": 14, "yield": 1, "seed": "Parsnip seeds", "seasons": [0, 1, 2]},
	"kohlrabi": {"name": "kohlrabi", "use": "harvest", "item": "Kohlrabi", "t": "Crops and forage", "again": false,
		"grow": [0, 3, 7], "ripe_for": 5, "yield": 1, "seed": "Kohlrabi seeds", "seasons": [0, 2]},
	"celeriac": {"name": "celeriac", "use": "harvest", "item": "Celeriac", "t": "Crops and forage", "again": false,
		"grow": [0, 6, 13], "ripe_for": 10, "yield": 1, "seed": "Celeriac seeds", "seasons": [0, 1]},
	"cauliflower": {"name": "cauliflower", "use": "harvest", "item": "Cauliflower", "t": "Crops and forage", "again": false,
		"grow": [0, 5, 11], "ripe_for": 4, "yield": 1, "seed": "Cauliflower seeds", "seasons": [0, 2]},
	"broccoli": {"name": "broccoli", "use": "harvest", "item": "Broccoli", "t": "Crops and forage", "again": true,
		"grow": [0, 4, 9], "ripe_for": 4, "yield": 1, "seed": "Broccoli seeds", "seasons": [0, 2]},
	"romanesco": {"name": "romanesco", "use": "harvest", "item": "Romanesco", "t": "Crops and forage", "again": false,
		"grow": [0, 5, 12], "ripe_for": 5, "yield": 1, "seed": "Romanesco seeds", "seasons": [0, 2]},
	"nasturtium": {"name": "nasturtium", "use": "harvest", "item": "Nasturtium flowers", "t": "Crops and forage",
		"again": true, "grow": [0, 3, 6], "ripe_for": 10, "yield": 3, "seasons": [1, 2]},
	# rocks with ore (10 Dec 2026): mined with a pickaxe, a few strokes, back after a while (fresh faces
	# weather out). What lies where follows the land (docs/world.md, Geology): around Good Road, coal and
	# copper in the old mine and the crags, bog iron where the ground is wet, iron veins under the turf
	# that only Navigation › Dip needle shows.
	"copper_rock": {"name": "copper-stained rock", "use": "mine", "item": "Copper ore", "t": "Materials", "tool": "Pickaxe",
		"strokes": 4, "yield": 2, "regrow": 14, "fleck": Color("4fa88a")},
	"iron_rock": {"name": "rust-stained rock", "use": "mine", "item": "Iron ore", "t": "Materials", "tool": "Pickaxe",
		"strokes": 4, "yield": 2, "regrow": 14, "fleck": Color("b0582e")},
	"coal_rock": {"name": "coal seam", "use": "mine", "item": "Coal", "t": "Materials", "tool": "Pickaxe",
		"strokes": 3, "yield": 3, "regrow": 14, "fleck": Color("1e1e22")},
	"iron_vein": {"name": "iron vein (dip needle)", "use": "mine", "item": "Iron ore", "t": "Materials", "tool": "Pickaxe",
		"strokes": 5, "yield": 4, "regrow": 28, "fleck": Color("b0582e"), "hidden": "Navigation › Dip needle"},
	"bog_iron": {"name": "bog iron", "use": "mine", "item": "Iron ore", "t": "Materials", "tool": "Pickaxe",
		"strokes": 2, "yield": 1, "regrow": 21, "fleck": Color("9a5a2a")},
	# starmetal only at Ruby (owner, 10 Dec 2026): not placed near Good Road
	"starmetal_rock": {"name": "starmetal-flecked stone", "use": "mine", "item": "Starmetal", "t": "Materials", "tool": "Pickaxe",
		"strokes": 6, "yield": 1, "regrow": 56, "fleck": Color("c8d8ff")},
	"birch": {"name": "silver birch", "use": "cut", "item": "Birch logs", "t": "Materials", "tool": "Axe",
		"strokes": 3, "yield": 3, "regrow": 28},
	# Acorn's oaks (owner: hardwood for the summer passage): slow to fell, slow to come back
	"oak": {"name": "oak", "use": "cut", "item": "Oak logs", "t": "Materials", "tool": "Axe",
		"strokes": 6, "yield": 2, "regrow": 56},
}
const STAGES := ["seedling", "growing", "ripe", "past"]
const ENERGY := {"forage": 1.0, "harvest": 1.0, "cut": 4.0, "plant": 2.0, "sample": 0.5, "water": 0.5}
## Seasons (28 days each, day 0 = Spring 1): 0 spring, 1 summer, 2 fall, 3 winter. "seasons" lists when a
## plant grows and fruits: peas are a cool-season crop (spring and fall), blueberries ripen in summer and
## fall, carrots go spring to fall. Planted crops die in winter. A planted crop grows only on days it was
## watered (a can, or rain when weather comes).
const SEASON_NAMES := ["spring", "summer", "fall", "winter"]


static func season(day: int) -> int:
	return day % 112 / 28

var state := {}     # Vector2i (world tile) -> {"day0": planted or reset day, "left": count, "hits": strokes, "cut": day}
var planted := {}   # Vector2i -> species, for crops the player planted (re-added when a chunk loads)
var tilled := {}    # Vector2i -> true: field tiles hoed and ready to plant (owner: till, then plant)
var sampled := {}   # species -> true: the codex
var bag: Array = [] # [{"n": item, "t": type, "c": count}]
var edge_bonus := 0  # Edges › Strop and hone: one fewer stroke to fell a tree


func count(item: String) -> int:
	for it in bag:
		if it.n == item:
			return it.c
	return 0


## Add (or, with n < 0, take) items. Perishables carry "left": the days they keep (Icebox); a stack keeps
## as long as its oldest item.
func give(item: String, t: String, n: int, left := -1) -> void:
	if left < 0:
		left = Icebox.keeps(item)
	for it in bag:
		if it.n == item:
			it.c += n
			if n > 0 and left >= 0:
				it.left = mini(int(it.get("left", left)), left)
			if it.c <= 0:
				bag.erase(it)
			return
	if n > 0:
		var it := {"n": item, "t": t, "c": n}
		if left >= 0:
			it.left = left
		bag.append(it)


## The plant's stage today. Wild forage is always "ripe" while it has berries left above half.
func stage(at: Vector2i, sp: String, day: int) -> String:
	var s: Dictionary = SPECIES[sp]
	var st: Dictionary = state.get(at, {})
	if s.use == "cut" or s.use == "mine":
		return "stump" if st.has("cut") and day - st.cut < s.regrow else "ripe"
	if s.use == "forage":
		if not s.seasons.has(season(day)):
			return "growing"  # out of season: leaves, no fruit
		return "ripe" if left(at, sp, day) > s.max / 2 else "growing"
	if planted.has(at):  # the player's crops grow by watered days
		if season(day) == 3 and season(int(st.get("sown", day))) != 3:
			return "dead"  # frost
		var g := int(st.get("grown", 0))
		if g >= s.grow[2] + s.ripe_for:
			return "past"
		if g >= s.grow[2]:
			return "ripe"
		return "growing" if g >= s.grow[1] else "seedling"
	if not st.has("day0"):  # plants placed by the world start ripe
		return "ripe" if s.seasons.has(season(day)) else "growing"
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
			if stg == "ripe" or stg == "past":
				return "Harvest"
			if stg == "dead":
				return "Clear"
			if planted.has(at) and int(state.get(at, {}).get("watered", -1)) != day and not Weather.of(day).rain and Smithy.can_reach(self) > 0:
				return "Water"
			return ""
		"cut":
			if stg == "stump":
				return ""
			return "Chop" if Smithy.axe_tier(self) >= 0 else ""
		"mine":
			if stg == "stump":
				return ""
			return "Mine" if count("Pickaxe") > 0 else ""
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
		"Water":
			state[at].watered = day
			return "Watered"
		"Clear":
			state.erase(at)
			planted.erase(at)
			tilled.erase(at)
			return "Cleared the dead crop"
		"Harvest":
			var got := 0
			for p in [at] + row:
				var stg := stage(p, sp, day)
				if stg != "ripe" and stg != "past":
					continue
				got += s.yield if stg == "ripe" else maxi(1, s.yield / 2)  # left too long: less
				if s.again and planted.has(p):  # back a stage, to fruit again
					state[p].grown = s.grow[1]
				elif s.again:
					state[p] = {"day0": day - s.grow[1]}
				else:  # one-time crop: bare soil, ready to plant
					state.erase(p)
					planted.erase(p)
					tilled.erase(p)  # the ground settles: till again to replant
			give(s.item, s.t, got)
			return "+%d %s" % [got, s.item.to_lower()]
		"Mine":  # each stroke chips; the last one breaks the ore free
			var st: Dictionary = state.get(at, {})
			st.hits = int(st.get("hits", 0)) + 1
			state[at] = st
			if st.hits < s.strokes:
				return "Mine (%d of %d)" % [st.hits, s.strokes]
			state[at] = {"cut": day}
			give(s.item, s.t, s.yield)
			return "+%d %s" % [s.yield, s.item.to_lower()]
		"Chop":
			var st: Dictionary = state.get(at, {})
			st.hits = int(st.get("hits", 0)) + 1
			state[at] = st
			var need: int = maxi(1, s.strokes - edge_bonus - maxi(0, Smithy.axe_tier(self)))
			if st.hits < need:
				return "Chop (%d of %d)" % [st.hits, need]
			state[at] = {"cut": day}  # a stump; it resprouts
			give(s.item, s.t, s.yield)
			return "Timber! +%d %s" % [s.yield, s.item.to_lower()]
	return ""


## A new day: every planted crop watered yesterday grows a day.
func new_day(day: int) -> void:
	var rained: bool = Weather.of(day - 1).rain  # rain waters everything
	for at in planted:
		var st: Dictionary = state[at]
		if int(st.get("watered", -1)) == day - 1 or rained:
			st.grown = int(st.get("grown", 0)) + 1


## Archive: one sample per species (a pressed leaf; no harm to the plant).
func sample(sp: String) -> String:
	if sampled.has(sp):
		return ""
	sampled[sp] = true
	return "Codex: %s recorded" % SPECIES[sp].name


var seed_pick := ""  # the seed packet chosen to plant (the Seed button cycles through them)


## Every seed packet in the bag, by species.
func seeds_in_bag() -> Array:
	var out: Array = []
	for sp in SPECIES:
		var s: Dictionary = SPECIES[sp]
		if s.has("seed") and count(s.seed) > 0:
			out.append(sp)
	return out


## Plant: the chosen seed packet (or the first one), on an empty field tile.
func seed_in_bag() -> String:
	var all := seeds_in_bag()
	if all.has(seed_pick):
		return seed_pick
	return all[0] if all else ""


func next_seed() -> String:
	var all := seeds_in_bag()
	if all.is_empty():
		return ""
	seed_pick = all[(all.find(seed_in_bag()) + 1) % all.size()]
	return seed_pick


## Till a field tile with the hoe (owner): ready to plant, and one time in six a sack of good soil.
const SOIL_CHANCE := 1.0 / 6.0


func till(at: Vector2i, roll: float) -> String:
	tilled[at] = true
	if roll < SOIL_CHANCE:
		give("Soil", "Crops and forage", 1)
		return "Tilled. You turn up a good sack of soil"
	return "Tilled"


func plant(at: Vector2i, day: int) -> String:
	var sp := seed_in_bag()
	if sp == "" or planted.has(at):
		return ""
	if not SPECIES[sp].seasons.has(season(day)):
		return "%s won't grow in %s" % [SPECIES[sp].name.capitalize(), SEASON_NAMES[season(day)]]
	give(SPECIES[sp].seed, "Crops and forage", -1)
	planted[at] = sp
	state[at] = {"sown": day, "grown": 0, "watered": -1}
	return "Planted %s" % SPECIES[sp].name
