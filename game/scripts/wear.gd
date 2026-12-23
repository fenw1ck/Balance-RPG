class_name Wear
## Clothes that do something (owner, 22 Dec 2026). Two places to wear them:
## - the outfit: one at a time. Cotyledon's tunic (lots of pockets) and its overalls ("the pants will do the
##   same thing as an extra pouch") each give 10 more bag slots; Ruby's thick work clothes give fire
##   resistance (fire takes no HP while you wear them).
## - a pouch on the belt, worn with any outfit: 10 more bag slots.
## So the bag holds 24, or 34 with a Cotyledon outfit or a pouch, or 44 with both. The extra slots show in
## the bag while the clothes are on; in the bag, a piece of clothing says what it does when equipped.
## Bought from the farmer at Cotyledon's market and from Philip Tank in Ruby; prices are proposed.

const CLOTHES := {
	"Cotyledon tunic": {"slot": "outfit", "slots": 10, "price": 80, "seller": "a farmer of Cotyledon", "about": "a tunic with lots of pockets"},
	"Cotyledon overalls": {"slot": "outfit", "slots": 10, "price": 80, "seller": "a farmer of Cotyledon", "about": "overalls with a bib pouch"},
	"Leather pouch": {"slot": "pouch", "slots": 10, "price": 60, "seller": "a farmer of Cotyledon", "about": "a pouch for your belt: wear it with any outfit"},
	"Ruby work clothes": {"slot": "outfit", "resist": "fire", "price": 120, "seller": "Philip Tank", "about": "thick, dirty work clothes from the mines"},
}
const SLOTS := ["outfit", "pouch"]


static func state() -> Dictionary:
	var g := GameState.g()
	if not g.wear.has("owned"):
		g.wear = {"owned": [], "worn": {}}
	if g.wear.worn is String:              # an older save: one piece worn as the outfit
		g.wear.worn = {"outfit": g.wear.worn} if g.wear.worn != "" else {}
	return g.wear


static func worn(slot: String) -> String:
	return String(state().worn.get(slot, ""))


static func is_worn(item: String) -> bool:
	return CLOTHES.has(item) and worn(String(CLOTHES[item].slot)) == item


## Extra bag slots from everything you have on.
static func pockets() -> int:
	var n := 0
	for s in SLOTS:
		n += int(CLOTHES.get(worn(s), {}).get("slots", 0))
	return n


## True while something you wear stops this kind of damage ("fire").
static func resists(kind: String) -> bool:
	for s in SLOTS:
		if CLOTHES.get(worn(s), {}).get("resist", "") == kind:
			return true
	return false


## The HP a hit really takes: fire takes none while you wear fire resistance. Fire sources (Ruby's lava
## and forges) call this.
static func damage(hp: float, kind := "") -> float:
	return 0.0 if kind != "" and resists(kind) else hp


## What a piece does when equipped: the words shown when you hover it in the bag.
static func effect(item: String) -> String:
	var c: Dictionary = CLOTHES.get(item, {})
	if c.has("slots"):
		return "+%d Inventory Slots when equipped" % int(c.slots)
	if c.get("resist", "") == "fire":
		return "Fire Resistance when equipped: fire takes no HP"
	return ""


static func owns(item: String) -> bool:
	return item in state().owned


## Buy a piece: "" when bought, or why not.
static func buy(item: String) -> String:
	if not CLOTHES.has(item):
		return "Nothing like that for sale."
	if owns(item):
		return "You already have the %s." % item.to_lower()
	var g := GameState.g()
	var cost := int(CLOTHES[item].price)
	if g.money < cost:
		return "Not enough money (%d of %d)." % [g.money, cost]
	g.money -= cost
	state().owned.append(item)
	return ""


## Equip a piece you own, in its place (it takes the place of what was there).
static func put_on(item: String) -> void:
	if owns(item):
		state().worn[String(CLOTHES[item].slot)] = item


## Take off what's in a place ("outfit": back to your own clothes).
static func take_off(slot: String) -> void:
	state().worn.erase(slot)


static func sells(who: String) -> bool:
	for item in CLOTHES:
		if CLOTHES[item].seller == who:
			return true
	return false


## A seller's choices for clothes: buy what you don't have, put on what you have.
static func choices(who: String) -> Array:
	var ch: Array = []
	for item in CLOTHES:
		if CLOTHES[item].seller != who:
			continue
		if not owns(item):
			ch.append(["Buy %s: $ %d (%s)" % [_a(item), int(CLOTHES[item].price), effect(item).trim_suffix(" when equipped")], "wear-buy:" + item])
		elif not is_worn(item):
			ch.append(["Put on your %s" % item.to_lower(), "wear-on:" + item])
	return ch


## The farmer's talk at Cotyledon's market: [lines, choices].
static func talk(who: String) -> Array:
	var lines := ["Pockets! Everyone in Cotyledon wears them. A tunic holds ten more things, the overalls' bib pouch does the same, and a pouch on your belt goes with either."]
	return [lines, choices(who) + [["Goodbye", ""]]]


static func _a(item: String) -> String:
	return ("" if item.ends_with("s") else "a ") + item.to_lower()
