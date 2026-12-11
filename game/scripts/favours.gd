class_name Favours
## Friendship side quests generated from professions (owner, 10 Dec 2026; docs/side-quests.md). A person's
## profession needs ingredients (Supply), tools (Tool), makes finished work (Delivery: carry it to someone),
## or collects one thing intensively (Collection); at the top a Combo (supply and tool, then a gift of the
## finished work). Which kind comes by hearts: under 4 a Supply; 4 and 5 a Tool or a Delivery; 6 and 7 a
## Collection (when it can be done yet); 8 and up a Combo. Friendship by effort: Supply 10 a kind of item,
## Tool 40, Delivery 20 (and 20 with whoever receives it), Collection 80, Combo the sum. One open favour a
## person, and a few days between asks.

const GAP := 3     # days between asks
var data: Dictionary = {}
var open := {}     # person -> {kind, text, needs {item: n}, to, carry, pts, gift}
var last := {}     # person -> day the last favour was done
var count := {}    # person -> favours done (varies what's asked)


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/professions.json")).people


func can_ask(p: String, day: int) -> bool:
	return data.has(p) and not open.has(p) and day - int(last.get(p, -99)) >= GAP


## A new favour for p at this many hearts.
func offer(p: String, hearts: int, day: int) -> Dictionary:
	var d: Dictionary = data[p]
	var r := RandomNumberGenerator.new()
	r.seed = hash([p, int(count.get(p, 0))])
	var f := {}
	var col: Dictionary = d.collection
	if hearts >= 8:
		var a: String = d.inputs[r.randi_range(0, d.inputs.size() - 1)]
		var needs: Dictionary = d.tool.needs.duplicate()
		needs[a] = int(needs.get(a, 0)) + 3
		f = {"kind": "Combo", "text": "Bring %s for %s, and 3 %s: then I can make you something." % [_list(d.tool.needs), d.tool.name, a.to_lower()],
			"needs": needs, "pts": 40 + 10, "gift": d.output}
	elif hearts >= 6 and col.ready:
		var needs := {}
		for it in col.items:
			needs[it] = 1
		f = {"kind": "Collection", "text": "One of %s: %s." % [col.name, ", ".join(col.items.map(func(x): return String(x).to_lower()))], "needs": needs, "pts": 80}
	elif hearts >= 4:
		if r.randf() < 0.5:
			f = {"kind": "Tool", "text": "I need %s: %s." % [d.tool.name, _list(d.tool.needs)], "needs": d.tool.needs.duplicate(), "pts": 40}
		else:
			var others: Array = data.keys().filter(func(x): return x != p)
			var to: String = others[r.randi_range(0, others.size() - 1)]
			var carry := "%s for %s" % [d.output, to]
			f = {"kind": "Delivery", "text": "Since you are heading that way, would you bring this %s to %s?" % [String(d.output).to_lower(), to],
				"needs": {}, "to": to, "carry": carry, "pts": 20}
	else:
		var a: String = d.inputs[r.randi_range(0, d.inputs.size() - 1)]
		var n := r.randi_range(2, 5)
		f = {"kind": "Supply", "text": "Could you bring me %d %s? It's what my work runs on." % [n, a.to_lower()], "needs": {a: n}, "pts": 10}
	f["from"] = p
	open[p] = f
	return f


static func _list(needs: Dictionary) -> String:
	var parts: Array = []
	for it in needs:
		parts.append("%d %s" % [int(needs[it]), String(it).to_lower()])
	return ", ".join(parts)


## Can p's favour be handed in from this bag?
func ready(p: String, u: PlantUse) -> bool:
	if not open.has(p) or open[p].kind == "Delivery":
		return false
	for it in open[p].needs:
		if u.count(it) < int(open[p].needs[it]):
			return false
	return true


## The delivery someone is carrying for this person, or "".
func delivery_for(p: String, u: PlantUse) -> String:
	for q in open:
		var f: Dictionary = open[q]
		if f.kind == "Delivery" and f.to == p and u.count(f.carry) > 0:
			return q
	return ""


func done(p: String, day: int) -> Dictionary:
	var f: Dictionary = open[p]
	open.erase(p)
	last[p] = day
	count[p] = int(count.get(p, 0)) + 1
	return f


func pack() -> Dictionary:
	return {"open": open, "last": last, "count": count}


func unpack(d: Dictionary) -> void:
	open = d.get("open", {})
	last = d.get("last", {})
	count = d.get("count", {})
