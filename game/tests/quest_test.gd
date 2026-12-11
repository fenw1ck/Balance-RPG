extends SceneTree
## The opening quests (scripts/quests.gd): Start's tutorial steps and the shore, three people and Bud's
## good night; Closer Look and Budding Friendship begin; Lee, the boat and a fish; Bud's kit.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var q := Quests.new()
	q.start("Start")
	check(q.where("Bud Early") == "Good Road waterfront" and q.where("Ida Knot") == "Good Road waterfront", "the night of the explosion: everyone is on the shore")
	for e in ["moved", "zoom", "bag", "shore"]:
		q.event(e)
	check(q.current("Start").begins_with("Talk to the people"), "tutorial done; now the shore")
	q.event("talk:Ida Knot")
	q.event("talk:Ida Knot")
	q.event("talk:Bon Chance")
	check(q.current("Start").begins_with("Talk to the people"), "the same person twice counts once")
	q.event("talk:Lee Starbeard")
	check(q.current("Start").begins_with("Thank Bud"), "three people: now Bud")
	var bud: Array = q.talk("Bud Early")
	check(bud[1].size() == 1 and bud[1][0][1] == "bed", "Bud offers: going back to bed")
	var said := q.event("bed")
	check(q.is_done("Start") and q.step.has("Closer Look") and q.step.has("Budding Friendship"), "Start done: Closer Look and Budding Friendship begin (%s)" % [said])
	check(q.where("Bud Early") == "Bud's farm" and q.where("Ida Knot") == "Good Road inland", "everyone goes home")
	check(q.tracker().begins_with("Closer Look"), "the tracker shows the main quest first")
	q.event("talk:Lee Starbeard")
	check(q.talk("Lee Starbeard")[1][0][1] == "boat", "Lee: row out")
	q.event("boat")
	q.event("fished")
	check(q.talk("Lee Starbeard")[1][0][0] == "Like what?", "Lee: the last fisher; you ask 'Like what?'")
	said = q.event("talk:Lee Starbeard")
	check(q.is_done("Closer Look") and str(said).contains("Fix the road to Cotyledon"), "Closer Look done; next: fix the road (%s)" % [said])
	var kit: Array = q.talk("Bud Early")
	check(String(kit[0][1][1]).contains("You don't even own an ax?") and kit[1][0][1] == "kit", "Bud's lines (the owner's) and the kit")
	q.event("talk:Bud Early")
	q.event("planted")
	check(q.is_done("Budding Friendship"), "Budding Friendship: talk to Bud, plant something")
	var d := q.pack()
	var q2 := Quests.new()
	q2.unpack(JSON.parse_string(JSON.stringify(d)))
	check(q2.is_done("Closer Look") and q2.is_done("Start"), "quests save and load")
	print("quests: " + ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails else 0)
