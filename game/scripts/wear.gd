class_name Wear
## Clothes that do something (owner, 22 Dec 2026): Cotyledon's tunics have lots of pockets and give the
## wearer 10 more item slots; its overalls "do the same thing as an extra pouch" (owner): 10 more slots.
## They are alternatives (one outfit at a time), so the most is 10 extra. Bought from the farmer at
## Cotyledon's market; worn from the bag's Wear tab or straight after buying. Prices are proposed.

const CLOTHES := {
	"Cotyledon tunic": {"pockets": 10, "price": 80, "town": "Cotyledon", "about": "a tunic with lots of pockets"},
	"Cotyledon overalls": {"pockets": 10, "price": 80, "town": "Cotyledon", "about": "overalls with a bib pouch"},
}
const SELLER := "a farmer of Cotyledon"     # at the market stalls on the square


static func state() -> Dictionary:
	var g := GameState.g()
	if not g.wear.has("owned"):
		g.wear = {"owned": [], "worn": ""}
	return g.wear


## Extra bag slots from what you wear (0 in your own clothes).
static func pockets() -> int:
	var w: String = state().get("worn", "")
	return int(CLOTHES.get(w, {}).get("pockets", 0))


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


## Put a piece on ("" takes it off and wears your own clothes again).
static func put_on(item: String) -> void:
	if item == "" or owns(item):
		state().worn = item


## The farmer's talk: [lines, choices].
static func talk() -> Array:
	var lines := ["Pockets! Everyone in Cotyledon wears them. A tunic holds ten more things, and the overalls' bib pouch does the same."]
	var ch: Array = []
	for item in CLOTHES:
		if not owns(item):
			ch.append(["Buy a %s: $ %d (10 more bag slots)" % [item.to_lower(), int(CLOTHES[item].price)], "wear-buy:" + item])
		elif state().worn != item:
			ch.append(["Put on your %s" % item.to_lower(), "wear-on:" + item])
	ch.append(["Goodbye", ""])
	return [lines, ch]
