extends SceneTree
## Headless check: godot --headless --path game -s tests/wear_test.gd
## Clothes with pockets (owner, 22 Dec 2026): Cotyledon's tunic gives 10 more bag slots, and its overalls do
## the same ("an extra pouch"); one outfit at a time. Bought from the farmer at Cotyledon's market, changed
## in the bag's Wear tab, kept in a save.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var g = GameState.g()
	g.reset()
	ok(Bag.slots() == 24, "the rucksack holds 24 in your own clothes")
	g.money = 100
	var ch: Array = Wear.talk()[1]
	ok(ch.size() == 3 and String(ch[0][1]).begins_with("wear-buy:"), "the farmer offers the tunic and the overalls")
	ok(Wear.buy("Cotyledon tunic") == "" and g.money == 20, "the tunic bought ($ 80)")
	ok(Wear.buy("Cotyledon overalls") != "", "not enough money left for the overalls")
	ok(Bag.slots() == 24, "bought but not yet worn: still 24")
	Wear.put_on("Cotyledon tunic")
	ok(Bag.slots() == 34, "the tunic on: 34 slots")
	g.money = 100
	Wear.buy("Cotyledon overalls")
	Wear.put_on("Cotyledon overalls")
	ok(Bag.slots() == 34, "the overalls do the same (one outfit at a time): 34")
	Wear.put_on("Not owned")
	ok(g.wear.worn == "Cotyledon overalls", "can't put on clothes you don't own")
	Wear.put_on("")
	ok(Bag.slots() == 24, "back in your own clothes: 24")
	Wear.put_on("Cotyledon tunic")
	var keep: Dictionary = g.wear.duplicate(true)
	g.reset()
	ok(Bag.slots() == 24, "a new game starts without pockets")
	g.wear = keep
	ok(Bag.slots() == 34 and Wear.owns("Cotyledon overalls"), "a save's clothes come back (owned and worn)")
	print("wear: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
