class_name Smithy
## Ida Knot's smithy (10 Dec 2026): better tools at the anvil. The tiers follow Euclid's axes (Art-Assets
## tools.js: bronze, iron, starmetal). Ida forges for you for money; with Fire and heat › Forge heat you
## work the forge yourself for less, on a timing bar (and earn Fire and heat). Charcoal comes from your
## birch logs. Starmetal needs White heat and starmetal, which comes later.

## [result, replaces, $ from Ida, $ yourself, birch logs, needs (skill or item, "" for none), what it does]
const WORK := [
	["Iron axe", "Axe", 250, 90, 5, "", "a birch falls one stroke sooner"],
	["Iron watering can", "Watering can", 200, 70, 3, "", "waters two more crops in a row"],
	["Starmetal axe", "Iron axe", 900, 400, 8, "Fire and heat › White heat", "a birch falls in one stroke"],
]
const AXES := {"Axe": 0, "Iron axe": 1, "Starmetal axe": 2}
const CANS := {"Watering can": 1, "Iron watering can": 3}


static func axe_tier(u: PlantUse) -> int:
	var t := -1
	for a in AXES:
		if u.count(a) > 0:
			t = maxi(t, AXES[a])
	return t


static func can_reach(u: PlantUse) -> int:  # crops watered at once (before skills)
	var n := 0
	for c in CANS:
		if u.count(c) > 0:
			n = maxi(n, CANS[c])
	return n


## Why this work can't be done now ("" when it can). self_made: working the forge yourself.
static func blocked(w: Array, u: PlantUse, money: int, sk: Skills, self_made: bool) -> String:
	if u.count(w[0]) > 0:
		return "you have it"
	if u.count(w[1]) == 0:
		return "bring your %s" % w[1].to_lower()
	if w[5] != "" and not sk.have.has(w[5]):
		return "needs %s" % w[5]
	if self_made and not sk.has("Fire and heat", "Forge heat"):
		return "needs Fire and heat › Forge heat"
	if money < (w[3] if self_made else w[2]):
		return "$ %d" % (w[3] if self_made else w[2])
	if u.count("Birch logs") < w[4]:
		return "%d birch logs for charcoal" % w[4]
	return ""


static func make(w: Array, u: PlantUse, self_made: bool) -> int:  # returns the money spent
	u.give(w[1], "Tools", -1)
	u.give(w[0], "Tools", 1)
	u.give("Birch logs", "Materials", -w[4])
	return w[3] if self_made else w[2]
