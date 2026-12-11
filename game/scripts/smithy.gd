class_name Smithy
## Ida Knot's smithy (10 Dec 2026): better tools at the anvil. The tiers follow Euclid's axes (Art-Assets
## tools.js: bronze, iron, starmetal). Ida forges for you for money; with Fire and heat › Forge heat you
## work the forge yourself for less, on a timing bar (and earn Fire and heat). Charcoal comes from your
## birch logs. Starmetal needs White heat and starmetal, which comes later.

## [result, replaces ("" for nothing), $ from Ida, $ yourself, birch logs, needs (skill, "" for none),
##  what it does, ore yourself ([item, n]: forging it yourself you bring the metal)]
const WORK := [
	["Pickaxe", "", 120, 40, 2, "", "mine rock for ore", ["Iron ore", 2]],
	["Iron axe", "Axe", 250, 90, 5, "", "a birch falls one stroke sooner", ["Iron ore", 3]],
	["Iron watering can", "Watering can", 200, 70, 3, "", "waters two more crops in a row", ["Iron ore", 2]],
	["Starmetal axe", "Iron axe", 900, 400, 8, "Fire and heat › White heat", "a birch falls in one stroke", ["Starmetal", 2]],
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


## Glassblowing (Fire and heat): one pane of window glass from glass sand and coal, at the forge.
const GLASS := [2, 1]  # glass sand, coal


static func glass_blocked(u: PlantUse, sk: Skills) -> String:
	if not sk.has("Fire and heat", "Glassblowing"):
		return "needs Fire and heat › Glassblowing"
	if u.count("Glass sand") < GLASS[0] or u.count("Coal") < GLASS[1]:
		return "%d glass sand and %d coal" % GLASS
	return ""


static func blow_glass(u: PlantUse) -> void:
	u.give("Glass sand", "Materials", -GLASS[0])
	u.give("Coal", "Materials", -GLASS[1])
	u.give("Window glass", "Materials", 1)


## Smelting (Ruby's smelter): 3 iron ore and 1 coal make an iron bar.
const SMELT := [3, 1]


static func smelt_blocked(u: PlantUse) -> String:
	if u.count("Iron ore") < SMELT[0] or u.count("Coal") < SMELT[1]:
		return "%d iron ore and %d coal" % SMELT
	return ""


static func smelt(u: PlantUse) -> void:
	u.give("Iron ore", "Materials", -SMELT[0])
	u.give("Coal", "Materials", -SMELT[1])
	u.give("Iron bars", "Materials", 1)


## Why this work can't be done now ("" when it can). self_made: working the forge yourself.
static func blocked(w: Array, u: PlantUse, money: int, sk: Skills, self_made: bool) -> String:
	if u.count(w[0]) > 0:
		return "you have it"
	if w[1] != "" and u.count(w[1]) == 0:
		return "bring your %s" % w[1].to_lower()
	if w[5] != "" and not sk.have.has(w[5]):
		return "needs %s" % w[5]
	if w[0] == "Starmetal axe" and u.count("Starmetal") < 2:
		return "2 starmetal"
	if self_made and not sk.has("Fire and heat", "Forge heat"):
		return "needs Fire and heat › Forge heat"
	if self_made and u.count(w[7][0]) < w[7][1]:
		return "%d %s" % [w[7][1], w[7][0].to_lower()]
	if money < (w[3] if self_made else w[2]):
		return "$ %d" % (w[3] if self_made else w[2])
	if u.count("Birch logs") < w[4]:
		return "%d birch logs for charcoal" % w[4]
	return ""


static func make(w: Array, u: PlantUse, self_made: bool) -> int:  # returns the money spent
	if w[1] != "":
		u.give(w[1], "Tools", -1)
	if self_made or w[0] == "Starmetal axe":
		u.give(w[7][0], "Materials", -w[7][1])
	u.give(w[0], "Tools", 1)
	u.give("Birch logs", "Materials", -w[4])
	return w[3] if self_made else w[2]
