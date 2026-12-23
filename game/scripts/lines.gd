class_name Lines
## People's lines in Dialogue Manager files (addons/dialogue_manager, Nathan Hoad, MIT; owner, 22 Dec 2026).
## The owner edits game/dialogue/*.dialogue directly, as plain text:
##
##     ~ meet
##     Bess: You've got to help me!
##     => END
##
## A cue (~ name) is the moment the lines are said; each "Name: text" line is one speech. read() turns a file
## into {cue: [text, ...]} so the scenes' own talk boxes show them a page at a time.

static func read(path: String) -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(path):
		push_warning("missing dialogue " + path)
		return out
	var res = load(path)
	if res == null or not ("cues" in res):
		return out
	for cue in res.cues:
		var said := []
		var id: String = res.cues[cue]
		var guard := 0
		while id != "" and id != "end" and res.lines.has(id) and guard < 500:
			guard += 1
			var line: Dictionary = res.lines[id]
			var kind := String(line.get("type", ""))
			if kind == "dialogue":
				said.append(String(line.get("text", "")))
			elif kind == "goto" or (kind == "cue" and guard > 1):
				break
			id = String(line.get("next_id", ""))
		out[cue] = said
	return out


## A file's lines with who says them: {cue: [[character, text], ...]} (cached; "" for a line without a name).
static var _spoken := {}


static func spoken(path: String) -> Dictionary:
	if _spoken.has(path):
		return _spoken[path]
	var out := {}
	if ResourceLoader.exists(path):
		var res = load(path)
		for cue in res.cues:
			var said := []
			var id: String = res.cues[cue]
			var guard := 0
			while id != "" and id != "end" and res.lines.has(id) and guard < 500:
				guard += 1
				var line: Dictionary = res.lines[id]
				var kind := String(line.get("type", ""))
				if kind == "dialogue":
					said.append([String(line.get("character", "")), String(line.get("text", ""))])
				elif kind == "goto" or (kind == "cue" and guard > 1):
					break
				id = String(line.get("next_id", ""))
			out[cue] = said
	else:
		push_warning("missing dialogue " + path)
	_spoken[path] = out
	return out


## Lay a dialogue file's lines over a data dictionary: a key that held one line (a String) gets the first.
static func merge_into(data: Dictionary, path: String) -> Dictionary:
	var said := read(path)
	for cue in said:
		var v: Array = said[cue]
		if data.get(cue) is String:
			data[cue] = v[0] if not v.is_empty() else ""
		else:
			data[cue] = v
	return data
