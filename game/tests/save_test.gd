extends SceneTree
## Saving and loading (scripts/save.gd): a game packed and unpacked into a fresh game keeps the day,
## the place, the bag, crops, codex, skills, friends and walked land; the JSON survives the round trip.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var a = load("res://scripts/main.gd").new()
	a.day = 37
	a.minutes = 14.5 * 60.0
	a.player.pos = Vector2(52.5, 45.5)
	a.uses.give("Carrot", "Crops and forage", 4)
	a.uses.give("Carrot seeds", "Crops and forage", 2)
	a.uses.plant(Vector2i(36, 52), 37)
	a.uses.sampled["blueberry"] = true
	a.skills.gain("Growing", 25)
	a.skills.learn("Growing", "Water", 0)
	a.friends["rabbit@60,40"] = true
	a.walked[Vector2i(1, 1)] = true
	a.play_time = 3700.0
	var text := JSON.stringify(Save.pack(a))
	var b = load("res://scripts/main.gd").new()
	Save.unpack(b, JSON.parse_string(text))
	check(b.day == 37 and absf(b.minutes - 870.0) < 0.01, "day and clock")
	check(b.player.pos.distance_to(Vector2(52.5, 45.5)) < 0.01, "where you stand")
	check(b.uses.count("Carrot") == 4 and b.uses.count("Carrot seeds") == 1, "the bag (4 carrots, 1 seed left)")
	check(b.uses.planted.get(Vector2i(36, 52), "") == "carrot" and int(b.uses.state[Vector2i(36, 52)].sown) == 37, "the planted carrot")
	check(b.uses.sampled.has("blueberry"), "the codex")
	check(b.skills.has("Growing", "Watering can") and int(b.skills.level.Growing) == a.skills.level.Growing and b.skills.points("Growing") == a.skills.points("Growing"), "skills, levels and points")
	check(b.friends.has("rabbit@60,40") and b.walked.has(Vector2i(1, 1)), "friends and walked land")
	a.free()
	b.free()
	print("save: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
