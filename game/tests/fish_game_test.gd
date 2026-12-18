extends SceneTree
## Headless check: godot --headless --path game -s tests/fish_game_test.gd
## Fishing, the minigame (owner, 17 Dec 2026; docs/mechanics.md): hold to cast, a perfect cast at the top
## (+5), the bite, reeling in the moving band with the green bar (a snapped line when it empties), the
## catch card that stops time, proficiency (+5 a fish, +30 a new species, +10 a record), tools and tiers,
## trash 1 in 10, chests and geodes 1 in 15, the fish book.
var fails: Array = []
var got := {}


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


var fg: FishGame
var f := 0


func _initialize():
	fg = FishGame.new()
	root.add_child(fg)
	fg.finished.connect(func(r): got = r)


func _process(_d):
	f += 1
	if f != 3:
		return false
	fg.set_process(false)
	var at := func(): return Vector2(400, 300)
	Fishdex.unpack({})
	# a perfect cast
	fg.start("sea", "rod", 0, 30, 12.0, false, at, 7)
	ok(fg.state == "charge" and fg.hint.text.contains("[Space]"), "the tutorial names the buttons")
	fg.press()
	for i in 63:
		fg._process(1.0 / 60.0)
	fg.release()
	ok(fg.perfect and Fishdex.proficiency == 5 and fg.state == "wait", "held to the top: a perfect cast, +5 Fishing (power %.2f)" % fg.power)
	ok(fg.shadows.size() == 4, "fish shadows scatter where the line lands")
	var waited := 0
	while fg.state == "wait" and waited < 600:
		fg._process(1.0 / 60.0)
		waited += 1
	ok(fg.state == "bite" and fg.hint.text.contains("!"), "the bite: an exclamation mark")
	var hooked := false
	for s in 40:                  # seed until the line brings up a fish
		fg.rng.seed = s
		fg.state = "bite"
		fg.result = {}
		fg.hook()
		if fg.state == "reel":
			hooked = true
			break
	ok(hooked, "hooked: on to the reel")
	# perfect play: the line follows the band
	var steps := 0
	while fg.state == "reel" and steps < 4000:
		fg.reel_step(1.0 / 60.0, fg.line < fg.band - 0.02 or (fg.line < fg.band + 0.02 and fg.lvel < 0.0))
		steps += 1
	ok(fg.state == "card" and fg.result.kind == "fish", "kept in the band: the fish is landed (%s)" % fg.result.get("name", ""))
	ok(paused, "the catch card stops time")
	ok(fg.result.new and Fishdex.caught.has(fg.result.name) and Fishdex.proficiency == 5 + 35, "a new species: +5 and +30 (%d)" % Fishdex.proficiency)
	fg.close_card()
	ok(not paused and got.get("kind", "") == "fish", "any button: time goes on, the fish in hand")
	# a snapped line: never lift
	fg.start("sea", "rod", 0, 30, 12.0, false, at, 3)
	fg.state = "bite"
	for s in 40:
		fg.rng.seed = s
		fg.state = "bite"
		fg.hook()
		if fg.state == "reel":
			break
	steps = 0
	while fg.state == "reel" and steps < 4000:
		fg.reel_step(1.0 / 60.0, false)
		steps += 1
	ok(got.get("kind", "") == "snapped", "off the band, the green bar empties: the line snaps")
	# tools and tiers: halibut needs the steel-guide rod
	var r := RandomNumberGenerator.new()
	var low := 0
	var high := 0
	for i in 3000:
		r.seed = i
		var a := Fishing.catch("sea", 30, 12.0, r, true, "rod", 0)
		r.seed = i
		var b := Fishing.catch("sea", 30, 12.0, r, true, "rod", 2)
		if a.get("name", "") == "Pacific halibut":
			low += 1
		if b.get("name", "") == "Pacific halibut":
			high += 1
	ok(low == 0 and high > 0, "the halibut only with the steel-guide rod (%d / %d)" % [low, high])
	var kinds := {"trash": 0, "chest": 0, "geode": 0}
	for i in 6000:
		r.seed = i + 99999
		var c := Fishing.catch("river", 30, 12.0, r, false, "rod", 0)
		if kinds.has(c.get("kind", "")):
			kinds[c.kind] += 1
	ok(absf(kinds.trash / 6000.0 - 0.1) < 0.02 and absf(kinds.chest / 6000.0 - 1.0 / 15) < 0.02 and absf(kinds.geode / 6000.0 - 1.0 / 15) < 0.02, "trash 1 in 10, chests and geodes 1 in 15 (%s)" % str(kinds))
	# a record
	Fishdex.unpack({"caught": {"Arctic char": {"n": 1, "record": 1.0}}, "proficiency": 0})
	var lg := Fishdex.log_catch("Arctic char", 2.0)
	ok(lg.record and lg.xp == 15 and Fishdex.proficiency == 15, "a record-size catch: +5 and +10")
	ok(Fishdex.where_when("Burbot").contains("night") and Fishdex.where_when("Burbot").contains("fish trap"), "the fish book's info: " + Fishdex.where_when("Burbot"))
	print("fish game: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
