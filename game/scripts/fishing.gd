class_name Fishing
## Fishing (10 Dec 2026, owner: anywhere there is enough water to cast a line). From the shore, a pier,
## a bridge or the ford, a cast reaches up to 3 tiles; the spot must have open water around it (at
## least 6 water tiles in the 3 x 3 around where the line lands), so a puddle-thin edge won't do.
## Cast (timing bar), wait for a bite (sooner where gulls and herons show fish feeding), strike in
## time, reel (timing bar). What bites depends on the water, the season and the hour.

const WATER := ["sea", "river", "pond"]
const REACH := 3

## The fish (subarctic coast and rivers; sources: Alaska Department of Fish and Game species pages).
## [name, water, seasons (0 spring .. 3 winter), hours ("day", "night", "any"), weight, size class]
const FISH := [
	["Pacific cod", "sea", [0, 1, 2, 3], "any", 3.0, "large"],
	["Walleye pollock", "sea", [0, 1, 2, 3], "any", 2.5, "medium"],
	["Pacific herring", "sea", [0], "day", 3.0, "small"],
	["Black rockfish", "sea", [1, 2], "day", 2.0, "medium"],
	["Great sculpin", "sea", [0, 1, 2, 3], "any", 2.0, "small"],
	["Pacific halibut", "sea", [1], "day", 0.4, "huge"],
	["Lingcod", "boat", [0, 1, 2, 3], "any", 2.0, "large"],
	["Yelloweye rockfish", "boat", [1, 2], "any", 1.5, "medium"],
	["King salmon", "boat", [0, 1], "any", 1.0, "huge"],
	["Dolly Varden", "river", [0, 1, 2], "any", 3.0, "medium"],
	["Rainbow trout", "river", [0, 1, 2], "day", 2.5, "medium"],
	["Arctic grayling", "river", [1], "day", 2.0, "small"],
	["Sockeye salmon", "river", [1], "any", 2.0, "large"],
	["Coho salmon", "river", [2], "any", 1.5, "large"],
	["Burbot", "river", [2, 3], "night", 1.5, "medium"],
	["Northern pike", "pond", [0, 1, 2], "day", 2.5, "large"],
	["Arctic char", "pond", [0, 1, 2, 3], "any", 2.0, "medium"],
	["Eulachon", "river", [0], "any", 3.0, "small"],
	["Dungeness crab", "sea", [0, 1, 2, 3], "any", 2.0, "medium"],
]

## The minigame's fishing (owner, 17 Dec 2026; docs/mechanics.md): each fish wants a tool (rod, net or trap)
## of at least a quality tier; the harder fish can't be caught at all until the upgrade that reaches them.
## [tool, tier, colour for its picture]
const NEEDS := {
	"Pacific cod": ["rod", 0, "8a8468"], "Walleye pollock": ["rod", 0, "7f7a5c"], "Pacific herring": ["net", 0, "8fa8b8"],
	"Black rockfish": ["rod", 0, "3a3a40"], "Great sculpin": ["trap", 0, "6a5a3a"], "Pacific halibut": ["rod", 2, "6a604a"],
	"Lingcod": ["rod", 1, "6a7048"], "Yelloweye rockfish": ["rod", 1, "d8743a"], "King salmon": ["rod", 2, "9aa0a8"],
	"Dolly Varden": ["rod", 0, "7a8a6a"], "Rainbow trout": ["rod", 0, "a88a7a"], "Arctic grayling": ["rod", 1, "7a7090"],
	"Sockeye salmon": ["net", 1, "c8403a"], "Coho salmon": ["rod", 1, "a8b0b8"], "Burbot": ["trap", 0, "5a5030"],
	"Northern pike": ["rod", 1, "6a7a40"], "Arctic char": ["rod", 0, "c86a4a"], "Eulachon": ["net", 0, "b8c0c8"],
	"Dungeness crab": ["trap", 1, "b0603a"],
}
## The tools and their upgrades, lowest first (an item in the bag; the best one held counts).
const TOOLS := {"rod": ["Fishing rod", "Ash rod", "Steel-guide rod"], "net": ["Dip net", "Cast net"], "trap": ["Fish trap", "Crab pot"]}
const KG := {"small": [0.1, 0.6], "medium": [0.5, 3.0], "large": [2.0, 10.0], "huge": [8.0, 60.0]}
const TRASH := ["Old boot", "Tangled line", "Driftwood"]


## The best tier of a tool type in the bag, or -1 without one.
static func tier(uses: PlantUse, tool: String) -> int:
	var best := -1
	for i in TOOLS[tool].size():
		if uses.count(TOOLS[tool][i]) > 0:
			best = i
	return best


static func info(n: String) -> Array:
	for f in FISH:
		if f[0] == n:
			return f
	return []


## What comes up on a line: 1 in 10 trash, 1 in 15 a treasure chest, 1 in 15 a geode; otherwise a fish
## the tool reaches (bite(), filtered by tool and tier), or "" when nothing here will take it.
static func catch(water: String, day: int, hour: float, r: RandomNumberGenerator, good_cast: bool, tool: String, t: int, boat := false) -> Dictionary:
	var x := r.randf()
	if x < 1.0 / 10.0:
		return {"kind": "trash", "name": TRASH[r.randi() % TRASH.size()]}
	if x < 1.0 / 10.0 + 1.0 / 15.0:
		return {"kind": "chest", "name": "Treasure chest"}
	if x < 1.0 / 10.0 + 2.0 / 15.0:
		return {"kind": "geode", "name": "Geode"}
	for tries in 12:
		var n := bite(water, day, hour, r, good_cast, boat)
		if n == "":
			return {}
		var need: Array = NEEDS.get(n, ["rod", 0, "888888"])
		if need[0] == tool and t >= int(need[1]):
			var f := info(n)
			var kg: Array = KG[f[5]]
			return {"kind": "fish", "name": n, "kg": snappedf(r.randf_range(kg[0], kg[1]), 0.01)}
	return {}


## Where a cast from `from` would land: out over open water, as far as the reach allows (the most
## open water, then the farthest), or {} when there is no water with enough room.
static func spot(w: World, from: Vector2i) -> Dictionary:
	var best := {}
	var best_score := -1.0
	for dy in range(-REACH, REACH + 1):
		for dx in range(-REACH, REACH + 1):
			var p := from + Vector2i(dx, dy)
			var k := w.kind(p.x, p.y)
			if not WATER.has(k):
				continue
			var open := 0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					if WATER.has(w.kind(p.x + ox, p.y + oy)):
						open += 1
			var d := Vector2(dx, dy).length()
			var score := open * 10.0 + d
			if open >= 6 and d >= 1.5 and score > best_score:
				best_score = score
				best = {"at": p, "water": k, "open": open}
	return best


## What bites. good_cast: a fine cast reaches better water (bigger fish more likely).
## boat: from a boat, out on open water: better luck (bites come sooner, big fish likelier) and fish that
## keep off the shore (lingcod, yelloweye, king salmon).
static func bite(water: String, day: int, hour: float, r: RandomNumberGenerator, good_cast: bool, boat := false) -> String:
	var season := day % 112 / 28
	var night := hour < 6.0 or hour >= 21.0
	var pool: Array = []
	var total := 0.0
	for f in FISH:
		if (f[1] != water and not (boat and f[1] == "boat")) or not f[2].has(season):
			continue
		if (f[3] == "day" and night) or (f[3] == "night" and not night):
			continue
		var big: bool = f[5] == "large" or f[5] == "huge"
		var wt: float = f[4] * (1.6 if good_cast and big else 1.0) * (1.5 if boat and big else 1.0) * Ecology.abundance(Ecology.here, f[0])
		pool.append([f[0], wt])
		total += wt
	if pool.is_empty():
		return ""
	var x := r.randf() * total
	for p in pool:
		x -= p[1]
		if x <= 0.0:
			return p[0]
	return pool[-1][0]
