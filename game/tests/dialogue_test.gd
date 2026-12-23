extends SceneTree
## Headless check: godot --headless --path game -s tests/dialogue_test.gd
## People's lines live in Dialogue Manager files (game/dialogue/*.dialogue; owner, 22 Dec 2026): each file
## loads, every cue has lines, and the scenes get the same lines they had from the JSON before.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	for f in DirAccess.get_files_at("res://dialogue"):
		if f.ends_with(".dialogue"):
			var said := Lines.read("res://dialogue/" + f)
			ok(not said.is_empty() and said.values().all(func(v): return (v as Array).size() > 0), "%s: %d cues, each with lines" % [f, said.size()])
	var b := Lines.merge_into(JSON.parse_string(FileAccess.get_file_as_string("res://data/bess.json")), "res://dialogue/bess.dialogue")
	ok(b["meet"][0].begins_with("You've got to help me!"), "Bess meets you with the owner's words")
	ok((b["fight"] as Array).size() == 2 and b["fight"][1] == "Stop squirming!", "Bess's two fight lines")
	ok(String(b["story"][0]).length() > 500, "Bess's story, whole")
	ok(int(b["door_friendship"]) == 10 and (b["team"] as Array).size() == 6, "her numbers and team stay in data/bess.json")
	var k := Lines.merge_into(JSON.parse_string(FileAccess.get_file_as_string("res://data/ken.json")), "res://dialogue/ken.dialogue")
	ok(k["names_question"] is String and String(k["names_question"]) == "Do you know all their names?", "Ken's question stays one line")
	ok(k["start"][0] == "LET'S GO!", "Ken's start")
	ok((k["yard"] as Array).size() == 3, "Ken's three yard lines")
	# the talk of Good Road and the road (quests), the station's people, the sellers (owner, 22 Dec 2026)
	var q := Quests.new()
	q.PLAYER = "Wren"
	ok(q.said("lee_farewell")[0][1] == "Fair winds, Wren.", "Lee's farewell names you")
	ok(q.said("lee_reputation_back")[1][0] == "Wren", "your own line is yours")
	ok(Quests.ACCEPTED.size() == 3 and Quests.ACCEPTED[1][0] == "", "Lee's spare rod, with your line")
	ok(Quests.CLOSER.size() == 2 and Quests.LIKE_WHAT.size() == 3, "the deep water and Lee's 'like what?'")
	q.step = {"Start": 0}
	ok(q.talk("Bud Early")[0][0][1].begins_with("There you are!"), "the night of the explosion: Bud first")
	q.step = {"Closer Look": 0}
	var lee: Array = q.talk("Lee Starbeard")
	ok(lee[0][0][1].begins_with("I still can't see") and lee[1].size() == 2, "in the boat: Lee's line, and your two choices")
	q.step = {}
	ok(q.talk("Carrie Drop")[0].size() == 3, "Carrie's three lines")
	ok(StationLabs.said("Jess Talkinn", "cured").contains("1-2-0-9"), "Jess, cured, gives the greenhouse code")
	ok(StationLabs.said("Ben Lookin", "grimed") != "", "Ben, grimed, mutters")
	ok((Supplies.talk("Walter Log")[0] as Array).size() == 2, "Walter Log's two lines")
	ok(People.reply("Bud Early", "loved", "dates").begins_with("Dates!"), "Bud loves his dates (gifts.dialogue)")
	ok(People.reply("Dale Ease", "neutral", "a pebble").contains("a pebble"), "a gift's name fills {{item}}")
	ok(People.reply("Hank O'Hare", "liked", "fish") != "Thank you.", "Hank O'Hare's apostrophe finds his cue")
	print("dialogue: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
