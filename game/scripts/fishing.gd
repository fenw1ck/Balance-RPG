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
]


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
		var wt: float = f[4] * (1.6 if good_cast and big else 1.0) * (1.5 if boat and big else 1.0)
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
