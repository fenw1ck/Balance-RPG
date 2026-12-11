class_name Economy
## Cooking, eating and selling (10 Dec 2026).
## Cook at a fire or the stew pot: pick a recipe you have the ingredients for, then a timing bar
## (Fire and heat): in the gold, it's well cooked (more energy, a better price). Measuring and mixing ›
## Standard measures cooks from the card without the bar, always well cooked.
## Eat from the bag for energy. Sell by putting things in the shipping chest at Bud's farm: paid
## overnight. Bargaining › Haggle gets 10% more; Appraisal shows prices in the bag.

## What things are worth (raw). Fish by size: small 15, medium 40, large 80, huge 200.
const PRICE := {
	"Carrot": 35, "Parsnip": 45, "Kohlrabi": 40, "Celeriac": 55, "Cauliflower": 70, "Broccoli": 60, "Romanesco": 90,
	"Peas": 8, "Nasturtium flowers": 6, "Wild blueberries": 10, "Birch logs": 12,
	"Copper ore": 20, "Iron ore": 30, "Coal": 15, "Starmetal": 250,
}
const FISH_PRICE := {"small": 15, "medium": 40, "large": 80, "huge": 200}
const EAT := {  # energy from eating raw
	"Carrot": 6, "Kohlrabi": 6, "Peas": 3, "Wild blueberries": 4, "Nasturtium flowers": 2, "Broccoli": 5, "Cauliflower": 5,
}

## [dish, ingredients ({item or "any fish": count}), energy, price]
const RECIPES := [
	["Grilled fish", {"any fish": 1}, 20, 0],
	["Roast roots", {"Carrot": 1, "Parsnip": 1}, 25, 120],
	["Fish stew", {"any fish": 1, "Carrot": 1, "Celeriac": 1}, 45, 0],
	["Garden peas and carrots", {"Peas": 2, "Carrot": 1}, 20, 70],
	["Brassica soup", {"any brassica": 1, "Kohlrabi": 1}, 30, 150],
	["Nasturtium salad", {"Nasturtium flowers": 2, "Kohlrabi": 1}, 18, 80],
	["Blueberry porridge", {"Wild blueberries": 3}, 15, 50],
	# The arctic recipes (owner): any chef in an arctic region can teach them; the highest tier, 600 HP on
	# the summer passage (energy 60 x 10). Names: "lembas" and "Sailor Boy" are other people's (Tolkien's;
	# a brand of pilot bread), so the game says waybread and pilot bread.
	["Pemmican", {"Meat": 1, "Wild blueberries": 2, "Butter": 1}, 60, 220],
	["Waybread", {"Flour": 2, "Butter": 1}, 60, 180],
	["Pilot bread", {"Flour": 2}, 60, 140],
	["Peanut cookies", {"Peanuts": 1, "Flour": 1, "Butter": 1}, 60, 200],
	["Mac and cheese", {"Macaroni": 1, "Cheese": 1, "Butter": 1}, 60, 210],
	["Hearty stew", {"Meat": 1, "Carrot": 1, "Parsnip": 1, "Celeriac": 1}, 60, 260],
	["Slop", {"Coal": 1, "Rancid fish": 2}, 0, 0],
	["Slop", {"Coal": 1, "Rancid meat": 2}, 0, 0],  # dog food (owner): coal for the fire, a cookpot; makes 4
	["Slop", {"Coal": 1, "any fish": 1}, 0, 0],
]
const BRASSICAS := ["Broccoli", "Cauliflower", "Romanesco"]
const ARCTIC := ["Pemmican", "Waybread", "Pilot bread", "Peanut cookies", "Mac and cheese", "Hearty stew"]


## HP a food gives on the summer passage (owner: an average meal 200, the arctic recipes 600): ten times
## its energy.
static func passage_hp(item: String) -> int:
	return energy(item) * 10


static func is_fish(item: String) -> bool:
	for f in Fishing.FISH:
		if f[0] == item:
			return true
	return false


static func fish_size(item: String) -> String:
	for f in Fishing.FISH:
		if f[0] == item:
			return f[5]
	return ""


## The price of one, with the skills that change it. Well-cooked dishes ("... (well cooked)") sell for more.
static func price(item: String, sk: Skills) -> int:
	var base := 0
	var dish := item.trim_suffix(" (well cooked)")
	for r in RECIPES:
		if r[0] == dish:
			base = r[3]
			if base == 0:  # fish dishes: the fish's worth and a half
				base = 60
	if base == 0:
		base = PRICE.get(item, FISH_PRICE.get(fish_size(item), 0))
	if item.ends_with("(well cooked)"):
		base = int(base * 1.3)
	if sk and sk.has("Bargaining and reading people", "Haggle"):
		base = int(round(base * 1.1))
	return base


static func energy(item: String) -> int:
	var dish := item.trim_suffix(" (well cooked)")
	for r in RECIPES:
		if r[0] == dish:
			return int(r[2] * (1.25 if item.ends_with("(well cooked)") else 1.0))
	if is_fish(item):
		return 0  # cook it first
	return EAT.get(item, 0)


## Which bag items would go into a recipe, or [] if something is missing.
static func pick(recipe: Array, u: PlantUse) -> Array:
	var used: Array = []
	var have := {}
	for it in u.bag:
		have[it.n] = it.c
	for need in recipe[1]:
		var n: int = recipe[1][need]
		var options: Array = []
		if need == "any fish":
			for k in have:
				if is_fish(k):
					options.append(k)
		elif need == "any brassica":
			options = BRASSICAS.filter(func(b): return have.has(b))
		else:
			options = [need] if have.has(need) else []
		var got := false
		for o in options:
			if int(have[o]) >= n:
				have[o] = int(have[o]) - n
				used.append([o, n])
				got = true
				break
		if not got:
			return []
	return used


static func cook(recipe: Array, u: PlantUse, well: bool) -> String:
	var used := pick(recipe, u)
	if used.is_empty():
		return ""
	for x in used:
		u.give(x[0], "", -x[1])
	if recipe[0] == "Slop":  # a pot of slop feeds four
		u.give("Slop", "Food", 4)
		return "Slop"
	var dish: String = recipe[0] + (" (well cooked)" if well else "")
	u.give(dish, "Food", 1)
	return dish


## Everything that sells, out of the bag and into the chest; returns how many went in.
static func ship_all(u: PlantUse, chest: Array, sk: Skills) -> int:
	var n := 0
	for it in u.bag.duplicate():
		if price(it.n, sk) > 0 and not it.n.ends_with("seeds"):
			chest.append([it.n, int(it.c)])
			n += int(it.c)
			u.bag.erase(it)
	return n


## Overnight: the chest's contents are paid for.
static func pay(chest: Array, sk: Skills) -> int:
	var total := 0
	for x in chest:
		total += price(x[0], sk) * int(x[1])
	chest.clear()
	return total
