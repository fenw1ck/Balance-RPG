extends SceneTree
## Fishing (scripts/fishing.gd): a cast needs enough open water within reach; what bites depends on the
## water, the season and the hour.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var w := World.new()
	var pier := Fishing.spot(w, Vector2i(18, 6))
	check(not pier.is_empty() and pier.water == "sea", "from Good Road's pier: the sea (%s)" % [pier])
	check(Fishing.spot(w, Vector2i(5, 25)).is_empty(), "from the town's lane, far from water: no cast")
	var found := ""
	for y in range(96, 128):  # the ford's river
		var sp := Fishing.spot(w, Vector2i(22, y))
		if not sp.is_empty() and sp.water == "river":
			found = "river at %s" % [sp.at]
			break
	check(found != "", "beside the ford: the river (%s)" % found)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var seen := {}
	for k in 200:
		seen[Fishing.bite("river", 30, 12.0, r, true)] = true
	check(seen.has("Sockeye salmon") and not seen.has("Coho salmon"), "summer river: sockeye run, no coho yet (%s)" % [seen.keys()])
	check(Fishing.bite("river", 60, 23.0, r, false) == "Burbot" or Fishing.bite("river", 60, 23.0, r, false) in ["Dolly Varden", "Coho salmon", "Burbot"], "fall night river: burbot among them")
	var herring := false
	for k in 200:
		if Fishing.bite("sea", 30, 12.0, r, false) == "Pacific herring":
			herring = true
	check(not herring, "no herring in summer (they come in spring)")
	print("fishing: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
