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
	print("dialogue: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
