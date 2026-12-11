extends SceneTree
## Cooking, eating and selling (scripts/economy.gd).

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var u := PlantUse.new()
	var sk := Skills.new()
	u.give("Dolly Varden", "Fish", 1)
	u.give("Carrot", "Crops and forage", 2)
	u.give("Celeriac", "Crops and forage", 1)
	var stew: Array = Economy.RECIPES.filter(func(r): return r[0] == "Fish stew")[0]
	var roast: Array = Economy.RECIPES.filter(func(r): return r[0] == "Roast roots")[0]
	check(not Economy.pick(stew, u).is_empty(), "fish stew: any fish, a carrot and a celeriac are in the bag")
	check(Economy.pick(roast, u).is_empty(), "roast roots needs a parsnip too")
	check(Economy.cook(stew, u, true) == "Fish stew (well cooked)", "cooked well")
	check(u.count("Dolly Varden") == 0 and u.count("Carrot") == 1 and u.count("Celeriac") == 0, "the ingredients are used")
	check(Economy.energy("Fish stew (well cooked)") > Economy.energy("Fish stew"), "well cooked gives more energy")
	check(Economy.energy("Dolly Varden") == 0 and Economy.energy("Carrot") > 0, "raw fish isn't eaten; a carrot is")
	var p0 := Economy.price("Romanesco", sk)
	sk.have["Bargaining and reading people › Haggle"] = true
	check(Economy.price("Romanesco", sk) == int(round(p0 * 1.1)), "Haggle: 10%% more (%d -> %d)" % [p0, Economy.price("Romanesco", sk)])
	check(Economy.price("Pacific halibut", null) > Economy.price("Great sculpin", null), "a halibut is worth more than a sculpin")
	u.give("Carrot seeds", "Crops and forage", 3)
	var chest: Array = []
	var n := Economy.ship_all(u, chest, sk)
	check(n == 2 and u.count("Carrot seeds") == 3, "the chest takes the carrot and the stew, not the seeds (%d)" % n)
	check(Economy.pay(chest, sk) > 0 and chest.is_empty(), "paid overnight; the chest is empty")
	# the smithy: Ida forges an iron axe for money and charcoal; the axe tier makes chopping quicker
	var v := PlantUse.new()
	var sk2 := Skills.new()
	v.give("Axe", "Tools", 1)
	v.give("Watering can", "Tools", 1)
	var iron_axe: Array = Smithy.WORK.filter(func(x): return x[0] == "Iron axe")[0]
	check(Smithy.blocked(iron_axe, v, 300, sk2, false).contains("birch logs"), "Ida needs charcoal wood")
	v.give("Birch logs", "Materials", 5)
	check(Smithy.blocked(iron_axe, v, 100, sk2, false) == "$ 250", "and $ 250")
	check(Smithy.blocked(iron_axe, v, 300, sk2, true).contains("Forge heat"), "forging it yourself needs Forge heat")
	check(Smithy.blocked(iron_axe, v, 300, sk2, false) == "" and Smithy.make(iron_axe, v, false) == 250, "Ida forges it for $ 250")
	check(v.count("Iron axe") == 1 and v.count("Axe") == 0 and v.count("Birch logs") == 0, "the old axe and the logs go; the iron axe is yours")
	v.use(Vector2i(35, 38), "birch", 0)
	check(v.use(Vector2i(35, 38), "birch", 0).begins_with("Timber"), "an iron axe fells a birch in two strokes")
	check(Smithy.blocked(Smithy.WORK.filter(func(x): return x[0] == "Starmetal axe")[0], v, 9999, sk2, false).contains("White heat"), "starmetal needs White heat")

	# ice boxes: perishables age each night; a cold box stops their clock; ice melts; upgrades
	var w := PlantUse.new()
	w.give("Pacific cod", "Fish", 2)
	w.give("Carrot", "Crops and forage", 3)
	check(int(w.bag[0].left) == 2 and int(w.bag[1].left) == 14, "fish keep 2 days, carrots 14")
	var box := Icebox.make()
	w.give("Ice block", "Materials", 1)
	check(Icebox.put_in(box, w) == 5 and w.count("Pacific cod") == 0, "food goes in; the ice block stays in the bag")
	check(Icebox.add_ice(box, w) == "" and float(box.ice) == 2.0, "a block keeps a wooden box cold 2 days")
	Icebox.night(box)
	Icebox.night(box)
	check(int(box.items[0].left) == 2, "two cold nights: the fish hasn't aged")
	var spoiled := Icebox.night(box) + Icebox.night(box)
	check(spoiled.has("Pacific cod") and box.items.any(func(it): return it.n == "Rancid fish"), "the ice is gone: two more nights and the fish spoils, rancid: dog food (%s)" % [spoiled])
	w.give("Ice block", "Materials", 1)
	check(Icebox.age(w.bag).has("Ice block"), "ice melts in a day out of a box")
	box.tier = 1
	w.give("Ice block", "Materials", 3)
	Icebox.add_ice(box, w)
	Icebox.add_ice(box, w)
	check(float(box.ice) == 8.0 and Icebox.add_ice(box, w) == "the ice compartment is full", "zinc-lined: 4 days a block, two blocks at most")
	check(Icebox.upgrade_blocked(box, w, 9999, sk).contains("Framing"), "cork insulation needs Joinery › Framing")

	# mining: a pickaxe from Ida; rocks give ore; forging yourself needs the ore
	var m := PlantUse.new()
	var rock := Vector2i(40, 70)
	check(m.action(rock, "iron_rock", 0) == "", "no pickaxe, no mining")
	m.give("Pickaxe", "Tools", 1)
	var out := ""
	for k in 4:
		out = m.use(rock, "iron_rock", 0)
	check(out == "+2 iron ore" and m.count("Iron ore") == 2, "four strokes: 2 iron ore (%s)" % out)
	check(m.action(rock, "iron_rock", 5) == "" and m.action(rock, "iron_rock", 14) == "Mine", "the face weathers fresh in 14 days")
	var sk3 := Skills.new()
	sk3.have["Fire and heat › Forge heat"] = true
	m.give("Axe", "Tools", 1)
	m.give("Birch logs", "Materials", 5)
	check(Smithy.blocked(iron_axe, m, 500, sk3, true) == "3 iron ore", "forging an iron axe yourself needs 3 iron ore")
	m.give("Iron ore", "Materials", 1)
	check(Smithy.blocked(iron_axe, m, 500, sk3, true) == "" and Smithy.make(iron_axe, m, true) == 90 and m.count("Iron ore") == 0, "with the ore: $ 90 and the ore is used")

	print("economy: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
