class_name Icebox
## Food keeps by ice boxes (owner, 10 Dec 2026; docs/mechanics.md). Perishable food carries a clock in
## days; each night it ticks down, and at 0 the food spoils. In an ice box with ice in it the clock
## stops. Ice blocks melt: each one keeps the box cold for a few days, longer in a better box. Upgrades
## give more room and longer-lasting ice (historically: plain wood, then zinc-lined, then cork-insulated).

## How many days things keep out of the ice (fresh produce by how well it really keeps).
const KEEPS := {
	"Carrot": 14, "Parsnip": 21, "Celeriac": 21, "Kohlrabi": 10, "Cauliflower": 5, "Broccoli": 4, "Romanesco": 5,
	"Peas": 3, "Nasturtium flowers": 1, "Wild blueberries": 4, "Ice block": 1,
}
const FISH_DAYS := 2
const DISH_DAYS := 3

## [name, stacks it holds, days one ice block lasts, $ to build, birch logs, skill needed]
const TIERS := [
	["Wooden ice box", 8, 2, 0, 0, ""],
	["Zinc-lined ice box", 16, 4, 300, 6, ""],
	["Cork-insulated ice box", 24, 7, 700, 10, "Joinery and building › Framing"],
]
const MAX_BLOCKS := 2  # the ice compartment holds two blocks at a time
const ICE_PRICE := 15  # Bon Chance cuts and sells ice


## Days an item keeps, or -1 when it doesn't spoil.
static func keeps(item: String) -> int:
	if KEEPS.has(item):
		return KEEPS[item]
	if Economy.is_fish(item):
		return FISH_DAYS
	var dish := item.trim_suffix(" (well cooked)")
	for r in Economy.RECIPES:
		if r[0] == dish:
			return DISH_DAYS
	return -1


static func make(tier := 0) -> Dictionary:
	return {"tier": tier, "items": [], "ice": 0.0}


## One night for a list of stacks: each perishable loses a day; spoiled ones go. Returns what spoiled.
static func age(stacks: Array) -> Array:
	var gone: Array = []
	for it in stacks.duplicate():
		if not it.has("left"):
			continue
		it.left = int(it.left) - 1
		if int(it.left) <= 0:
			stacks.erase(it)
			gone.append(it.n)
			if Economy.is_fish(it.n) or it.n == "Meat":  # spoiled fish and meat go rancid: dog food (owner)
				var rn := "Rancid fish" if it.n != "Meat" else "Rancid meat"
				var merged := false
				for o in stacks:
					if o.n == rn:
						o.c = int(o.c) + int(it.c)
						merged = true
				if not merged:
					stacks.append({"n": rn, "t": "Food", "c": int(it.c)})
	return gone


## One night for a box: cold boxes keep everything; the ice melts a day.
static func night(box: Dictionary) -> Array:
	if float(box.ice) > 0.0:
		box.ice = maxf(0.0, float(box.ice) - 1.0)
		return []
	return age(box.items)


static func put_in(box: Dictionary, u: PlantUse) -> int:
	var cap: int = TIERS[int(box.tier)][1]
	var n := 0
	for it in u.bag.duplicate():
		if not it.has("left") or it.n == "Ice block":
			continue
		var same = null
		for b in box.items:
			if b.n == it.n:
				same = b
		if same == null and box.items.size() >= cap:
			continue
		if same:
			same.c = int(same.c) + int(it.c)
			same.left = mini(int(same.left), int(it.left))
		else:
			box.items.append(it.duplicate())
		u.bag.erase(it)
		n += int(it.c)
	return n


static func take_out(box: Dictionary, u: PlantUse) -> int:
	var n := 0
	for b in box.items:
		u.give(b.n, "", int(b.c), int(b.left))
		n += int(b.c)
	box.items.clear()
	return n


static func add_ice(box: Dictionary, u: PlantUse) -> String:
	var per: int = TIERS[int(box.tier)][2]
	if u.count("Ice block") <= 0:
		return "no ice block in the bag"
	if float(box.ice) + per > per * MAX_BLOCKS:
		return "the ice compartment is full"
	u.give("Ice block", "", -1)
	box.ice = float(box.ice) + per
	return ""


static func upgrade_blocked(box: Dictionary, u: PlantUse, money: int, sk: Skills) -> String:
	var t := int(box.tier) + 1
	if t >= TIERS.size():
		return "the best there is"
	var nx: Array = TIERS[t]
	if nx[5] != "" and not sk.have.has(nx[5]):
		return "needs " + nx[5]
	if money < nx[3]:
		return "$ %d" % nx[3]
	if u.count("Birch logs") < nx[4]:
		return "%d birch logs" % nx[4]
	return ""
