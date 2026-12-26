class_name Ecology
## The world's ecosystems at work (owner, 22 and 23 Dec 2026; docs/ecosystems.md). Every wild species of the
## sheet's Ecology tab (data/ecology.json) has a count in each zone it lives in, starting at its baseline (the
## rule of ten). Each day, two loops move every count (the owner's):
## - reproduction: births come from the animals there are (fewer parents, fewer young; more, more), cut by
##   hunger when the food falls below half (the hunger limit, owner-approved);
## - predator and prey: deaths come from predation (more predators, more deaths) and crowding (more of
##   yourself, more deaths). A species that nothing eats dies of age at its usual rate instead.
## At the baseline, with its food and predators at theirs, births and deaths cancel; kill half the wolves and
## their prey settle higher, eat their plants down, and so on along the web.
## Stream temperature comes from the shade of the bank plants; warm water cuts the river fish's births.
## Pollinators work the same way as food for the plants they pollinate: below half, fewer seeds.
## The player hunts, fishes and forages counts away (take); encounters follow what's left (weight).

const DATA := "res://data/ecology.json"
const RARITY := {"common": 1.0, "uncommon": 0.3, "rare": 0.08, "legendary": 0.01}
## Births a day per head at the baseline, by lifespan (short lives turn over fast); predators slower (APEX_PACE).
const RATE := {"1 year or less": 0.06, "2-4 years": 0.045, "5-9 years": 0.035, "10-19 years": 0.03,
	"20-29 years": 0.025, "30-49 years": 0.02, "50-99 years": 0.015, "100+": 0.012}
const PREDATION := 0.6      # of deaths at balance, the share from predators (the rest crowding and age)
const APEX_PACE := 0.35     # predators (level 2.75 and up) breed this much slower than their prey
const WATER_BASE := 10.0     # °C with full shade on the banks
const WATER_RISE := 15.0     # °C more with none
## Each town's zone (the Cities tab, Ecosystem Zone).
const TOWN_ZONE := {"Good Road": "S Arctic", "Coldspot": "S Arctic", "Cotyledon": "Temperate Prairie",
	"Basket": "Temperate Prairie", "Capital": "Marshland", "Acorn": "Temperate Old Growth",
	"Ruby": "Temperate Mountainous", "Crystal": "N Arctic", "Research Station": "N Arctic",
	"Bird": "Coastal heath and cliffs", "Tidal": "Estuary", "Pirate's Cove": "Tropical Monsoon Forest"}

static var species := {}     # zone -> {name: {row, prey: [names], preds: [names]}}
static var counts := {}      # zone -> {name: float}
static var loaded := false
static var here := "S Arctic"   # the zone the player is in (main sets it as they walk)


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	species = {}
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null:
		return
	var rows: Array = JSON.parse_string(f.get_as_text()).species
	for row in rows:
		for z in row.zones:
			if not species.has(z):
				species[z] = {}
			species[z][row.name.to_lower()] = {"row": row, "prey": [], "preds": [], "pollinators": []}
	for z in species:          # the web inside each zone: only species that live there and are wild
		for key in species[z]:
			var s: Dictionary = species[z][key]
			for n in s.row.eats:
				if _wild(z, n.to_lower()):
					s.prey.append(n.to_lower())
			for n in s.row.eaten_by:
				if _wild(z, n.to_lower()):
					s.preds.append(n.to_lower())
	for z in species:          # pollinators: a plant whose pollinators thin out sets less seed
		for key in species[z]:
			var s: Dictionary = species[z][key]
			if String(s.row.role).to_lower().contains("pollinat") and int(s.row.base) > 0:
				for p in s.prey:
					species[z][p].pollinators.append(key)
	reset()


static func _wild(z: String, key: String) -> bool:
	return species[z].has(key) and int(species[z][key].row.base) > 0


## Every count back to its baseline (a new game).
static func reset() -> void:
	counts = {}
	for z in species:
		counts[z] = {}
		for key in species[z]:
			if int(species[z][key].row.base) > 0:
				counts[z][key] = float(species[z][key].row.base)


static func zones() -> Array:
	ensure_loaded()
	return species.keys()


static func base(zone: String, name: String) -> float:
	ensure_loaded()
	var s: Dictionary = species.get(zone, {}).get(name.to_lower(), {})
	return float(s.row.base) if not s.is_empty() else 0.0


static func count(zone: String, name: String) -> float:
	ensure_loaded()
	return float(counts.get(zone, {}).get(name.to_lower(), 0.0))


## How many there are against the baseline (1 at balance; 1 too for anything the web doesn't track).
static func abundance(zone: String, name: String) -> float:
	var b := base(zone, name)
	return count(zone, name) / b if b > 0.0 else 1.0


## The chance weight of meeting it: its rarity times how many are left (none once they're gone).
static func weight(zone: String, name: String) -> float:
	ensure_loaded()
	var s: Dictionary = species.get(zone, {}).get(name.to_lower(), {})
	var rar: float = RARITY.get(String(s.row.rarity) if not s.is_empty() else "common", 1.0)
	return rar * abundance(zone, name)


## The player takes some away: hunted, fished, foraged (a bush counts as one).
static func take(zone: String, name: String, n := 1.0) -> void:
	ensure_loaded()
	var key := name.to_lower()
	if counts.get(zone, {}).has(key):
		counts[zone][key] = maxf(0.0, counts[zone][key] - n)


## Put some back (planted willows, released fish).
static func add(zone: String, name: String, n := 1.0) -> void:
	ensure_loaded()
	var key := name.to_lower()
	if counts.get(zone, {}).has(key):
		counts[zone][key] += n


static func _bank(s: Dictionary) -> bool:
	var h := String(s.row.habitat)
	var n := String(s.row.name).to_lower()
	return s.row["class"] == "Plant" and (h.contains("riverbank") or h.contains("stream bank") or n.contains("willow") or n.contains("alder"))


static func _river_fish(s: Dictionary) -> bool:
	var h := String(s.row.habitat)
	return s.row["class"] == "Fish" and (h.contains("river") or h.contains("stream") or h.contains("lake") or h.contains("pond"))


## The shade on the zone's banks, 0 to 1, and the water temperature from it.
static func shade(zone: String) -> float:
	ensure_loaded()
	var have := 0.0
	var want := 0.0
	for key in counts.get(zone, {}):
		var s: Dictionary = species[zone][key]
		if _bank(s):
			have += counts[zone][key]
			want += float(s.row.base)
	return clampf(have / want, 0.0, 1.0) if want > 0.0 else 1.0


static func water_temp(zone: String) -> float:
	return WATER_BASE + WATER_RISE * (1.0 - shade(zone))


## How warm water holds back the river fish: 1 at 10 °C, 0.75 at 14 °C, 0 at 26 °C.
static func warm_water(zone: String) -> float:
	return clampf(1.0 - (water_temp(zone) - WATER_BASE) / 16.0, 0.0, 1.0)


static func _ratio(zone: String, keys: Array) -> float:
	var sum := 0.0
	for k in keys:          # each eater or food counts the same, however many of it there are
		sum += counts[zone][k] / float(species[zone][k].row.base)
	return sum / keys.size()


## One day for every zone: the two loops (reproduction, predator and prey), with the hunger limit.
static func step(days := 1) -> void:
	ensure_loaded()
	for d in days:
		for zone in counts:
			var tf := warm_water(zone)
			var next := {}
			for key in counts[zone]:
				var s: Dictionary = species[zone][key]
				var n: float = counts[zone][key]
				var b := float(s.row.base)
				var r: float = RATE.get(String(s.row.lifespan), 0.03) * (APEX_PACE if float(s.row.level) >= 2.75 and s.row["class"] != "Fish" else 1.0)
				var food := _ratio(zone, s.prey) if not s.prey.is_empty() else 1.0
				var pred := _ratio(zone, s.preds) if not s.preds.is_empty() else 1.0
				var births := r * n * minf(1.0, 2.0 * food)            # hunger only below half the food
				if _river_fish(s):
					births *= tf
				if not s.pollinators.is_empty():                       # too few pollinators, too little seed
					births *= minf(1.0, 2.0 * _ratio(zone, s.pollinators))
				var deaths := r * n * (PREDATION * pred + (1.0 - PREDATION) * n / b)
				var m := n + births - deaths
				next[key] = m if m >= 0.5 else 0.0                    # gone is gone (until put back)
			counts[zone] = next


## A weighted pick among names (the ones that can be shown here): "" when none are left.
static func pick(zone: String, names: Array, r: RandomNumberGenerator) -> String:
	var total := 0.0
	var ws: Array = []
	for n in names:
		var w := weight(zone, n)
		ws.append(w)
		total += w
	if total <= 0.0:
		return ""
	var x := r.randf() * total
	for i in names.size():
		x -= ws[i]
		if x <= 0.0:
			return names[i]
	return names[-1]


## What each zone's wild animals of the 2D map stand for (the 2D map draws rabbits, deer, herons, frogs, gulls
## and ravens): their chance follows that species' count.
const STAND_FOR := {
	"deer": {"S Arctic": "Huemul", "Temperate Prairie": "Pampas Deer", "Marshland": "white tail deer",
		"Temperate Mountainous": "red deer", "Temperate Old Growth": "Roosevelt elk", "N Arctic": "Caribou",
		"Coastal heath and cliffs": "deer"},
	"rabbit": {"Coastal heath and cliffs": "Rabbit", "Marshland": "marsh rabbit", "Temperate Prairie": "Black tailed rabbit",
		"N Arctic": "Arctic hare"},
	"heron": {"Marshland": "great blue heron", "Estuary": "great blue heron"},
	"frog": {"Marshland": "tree frog"},
	"gull": {"N Arctic": "Gull"},
	"raven": {"Coastal heath and cliffs": "Raven"},
}
## Species with a 3D model in the game, and the model (RiggedAnimal): they appear in their zones' wild land,
## picked by how many are left (owner, 22 Dec 2026: each finished art asset joins its zone).
const MODELS := {"Huemul": "huemul", "Guanaco": "guanaco", "Darwin's fox": "darwins_fox", "Weddell seal": "seal",
 "Gray wolf": "wolf", "Moose": "moose",
	"Red fox": "fox", "Arctic fox": "fox", "Swift fox": "fox", "Pampas Deer": "deer", "white tail deer": "deer",
	"red deer": "stag", "deer": "deer", "Penguin": "penguin", "Albatross": "albatross_standing", "Skua": "skua"}
## Where a modelled animal is placed: "shore" ones on the sand, the rest on open land.
const PLACE := {"Penguin": "shore", "Skua": "shore", "Albatross": "shore", "Weddell seal": "shore"}
## Small things at life size (insects): one may be met by the road in a chunk, as well as the bigger animals,
## so they never take a larger animal's place. Model names are RiggedAnimal's.
const CRITTERS := {"Longhorn beetle": "longhorn_beetle", "flightless midge": "flightless_midge", "springtail": "springtail"}
## Birds met on a snag by the road, as well as the rest (they never take a larger animal's place).
const PERCHERS := {"Magellanic woodpecker": "woodpecker"}
## In the water near a shore, a swarm at life size: [model, how many].
const SWIMMERS := {"Krill": ["krill", 14], "Zooplankton": ["copepod", 24], "Phytoplankton": ["diatom", 24]}
## Flyers: their flying model, and how often one is met in the air (circling over the coast) rather than standing.
const FLYING := {"Albatross": ["albatross", 0.6], "Skua": ["skua_flying", 0.3]}


## The chance multiplier for one of the 2D map's animals in a zone (1 when it stands for nothing there).
static func stand_in(kind: String, zone: String) -> float:
	var n: String = STAND_FOR.get(kind, {}).get(zone, "")
	return abundance(zone, n) if n != "" else 1.0


static func place(name: String) -> String:
	return PLACE.get(name, "land")


## The modelled birds on snags in a zone.
static func perchers(zone: String) -> Array:
	ensure_loaded()
	return PERCHERS.keys().filter(func(n): return species.get(zone, {}).has(n.to_lower()))


## The modelled swarms of the water in a zone (krill and plankton).
static func swimmers(zone: String) -> Array:
	ensure_loaded()
	return SWIMMERS.keys().filter(func(n): return species.get(zone, {}).has(n.to_lower()))


## The modelled small creatures that live in a zone.
static func critters(zone: String) -> Array:
	ensure_loaded()
	return CRITTERS.keys().filter(func(n): return species.get(zone, {}).has(n.to_lower()))


## The modelled species that live in a zone.
static func modelled(zone: String) -> Array:
	ensure_loaded()
	return MODELS.keys().filter(func(n): return species.get(zone, {}).has(n.to_lower()))


## The zone a place belongs to: its nearest town's.
static func zone_of_town(town: String) -> String:
	return TOWN_ZONE.get(town, "S Arctic")


static func pack() -> Dictionary:
	ensure_loaded()
	return counts.duplicate(true)


static func unpack(d: Dictionary) -> void:
	ensure_loaded()
	reset()
	for z in d:
		if counts.has(z):
			for k in d[z]:
				if counts[z].has(k):
					counts[z][k] = float(d[z][k])
