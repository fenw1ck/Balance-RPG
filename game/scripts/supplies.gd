class_name Supplies
## Crystal's supplies send you to Acorn and Ruby (owner, 16 Dec 2026; 17 Dec 2026: built from each town's
## notes, docs/world.md). Crystal has spruce and birch but no hardwood and no forge: a sled that will last
## the passage wants steam-bent ash runners from Acorn's carpenter and a steel brake claw from Ruby's smith.
## The sellers are from the roster (data/characters.json): Walter Log, Acorn's carpenter; Philip Tank, Ruby's
## miner and tinker (the roster has no blacksmith in Ruby). The prices are proposed.

const SELLERS := {
	"Walter Log": {"town": "Acorn", "item": "Ash runners", "price": 45, "n": 2, "trade": "Acorn's carpenter"},
	"Philip Tank": {"town": "Ruby", "item": "Steel brake claw", "price": 60, "n": 1, "trade": "Ruby's miner and tinker"},
}
const QUEST := "Supplies from Acorn and Ruby"
const WORDS := "res://dialogue/towns.dialogue"    # what they say (Dialogue Manager; owner, 22 Dec 2026)


static func seller(who: String) -> Dictionary:
	return SELLERS.get(who, {})


## Buy what a seller makes: "" when bought, or why not. The goods go in the passage's pack (Expedition).
static func buy(who: String) -> String:
	var s := seller(who)
	if s.is_empty():
		return "Nothing for sale."
	Expedition.ensure_loaded()
	var have := Expedition.count(s.item)
	if have >= int(s.n):
		return "You have the %s you need (%d)." % [String(s.item).to_lower(), have]
	var cost := int(s.price) * (int(s.n) - have)
	var g := GameState.g()
	if g.money < cost:
		return "Not enough money (%d of %d)." % [g.money, cost]
	g.money -= cost
	Expedition.add(s.item, int(s.n) - have)
	Expedition.save()
	g.quests.event("bought:" + String(s.item))
	return ""


## The talk: [lines, choices] as Quests.talk gives them.
static func talk(who: String) -> Array:
	var s := seller(who)
	var lines: Array = Lines.spoken(WORDS).get(who.to_lower().replace(" ", "_"), [])   # dialogue/towns.dialogue
	Expedition.ensure_loaded()
	var have := Expedition.count(s.item)
	var ch: Array = []
	if have < int(s.n):
		ch.append(["Buy %s: %d for $ %d" % [String(s.item).to_lower(), int(s.n) - have, int(s.price) * (int(s.n) - have)], "buy:" + who])
	ch.append(["Goodbye", ""])
	return [lines, ch]
