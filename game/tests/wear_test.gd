extends SceneTree
## Headless check: godot --headless --path game -s tests/wear_test.gd
## Clothes that do something (owner, 22 Dec 2026): Cotyledon's tunic and overalls each give 10 more bag
## slots but can't be worn together; a belt pouch (10 more) goes with either; Ruby's work clothes give fire
## resistance. Hovering a piece in the bag says what it does when equipped. Kept in a save.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var g = GameState.g()
	g.reset()
	ok(Bag.slots() == 24, "the rucksack holds 24 in your own clothes")
	g.money = 1000
	var ch: Array = Wear.talk("a farmer of Cotyledon")[1]
	ok(ch.size() == 4 and String(ch[0][1]).begins_with("wear-buy:"), "the farmer offers the tunic, the overalls and a pouch")
	ok(Wear.buy("Cotyledon tunic") == "" and g.money == 920, "the tunic bought ($ 80)")
	ok(Bag.slots() == 24, "bought but not yet worn: still 24")
	Wear.put_on("Cotyledon tunic")
	ok(Bag.slots() == 34, "the tunic on: 34 slots")
	Wear.buy("Cotyledon overalls")
	Wear.put_on("Cotyledon overalls")
	ok(Bag.slots() == 34 and not Wear.is_worn("Cotyledon tunic"), "the overalls replace the tunic (not both): 34")
	Wear.buy("Leather pouch")
	Wear.put_on("Leather pouch")
	ok(Bag.slots() == 44, "a pouch with the overalls: 44")
	ok(Wear.effect("Cotyledon tunic") == "+10 Inventory Slots when equipped", "hover text: +10 Inventory Slots when equipped")
	ok(Wear.damage(20.0, "fire") == 20.0, "no fire resistance yet: fire takes HP")
	ok(Wear.sells("Philip Tank") and Wear.choices("Philip Tank").size() == 1, "Philip Tank sells Ruby's work clothes")
	Wear.buy("Ruby work clothes")
	Wear.put_on("Ruby work clothes")
	ok(Wear.resists("fire") and Wear.damage(20.0, "fire") == 0.0 and Wear.damage(20.0) == 20.0, "Ruby work clothes: fire takes no HP (other harm still does)")
	ok(Bag.slots() == 34 and Wear.effect("Ruby work clothes").begins_with("Fire Resistance"), "the work clothes replace the overalls; the pouch stays: 34")
	Wear.put_on("Not owned")
	ok(Wear.worn("outfit") == "Ruby work clothes", "can't put on clothes you don't own")
	Wear.take_off("outfit")
	Wear.take_off("pouch")
	ok(Bag.slots() == 24 and not Wear.resists("fire"), "everything off: 24")
	g.wear = {"owned": ["Cotyledon tunic"], "worn": "Cotyledon tunic"}
	ok(Bag.slots() == 34, "an older save (one outfit as text) still loads")
	var keep: Dictionary = {"owned": ["Cotyledon overalls", "Leather pouch"], "worn": {"outfit": "Cotyledon overalls", "pouch": "Leather pouch"}}
	g.reset()
	ok(Bag.slots() == 24, "a new game starts without pockets")
	g.wear = keep
	ok(Bag.slots() == 44, "a save's clothes come back")
	print("wear: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
