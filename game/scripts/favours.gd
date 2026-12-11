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


## A new favour for p at this many hearts. The words are the owner's (11 Dec 2026):
##   Supply: "I know you're busy but if you happen to see [item], I could really use [count]."
##   Gift advice (shared affinity): "Do you know what [character]'s favorite [item type] is? [They] gave me
##     the best gift for my birthday, and I want to return the favor."
##   Tool: "You've probably already heard about them, but I just found out about [tool] and it would make
##     my life so much easier!" or "I heard that [upgrade] would let me get a lot more done in a day."
##   Personal: a person's own ask in their own words (Hank's fence; Bud's vegetables for Lee).
func offer(p: String, hearts: int, day: int, people: Dictionary = {}) -> Dictionary:
	var d: Dictionary = data[p]
	var r := RandomNumberGenerator.new()
	r.seed = hash([p, int(count.get(p, 0))])
	var f := {}
	var col: Dictionary = d.collection
	var roll := r.randf()
	if d.has("personal") and int(count.get(p, 0)) % 4 == 2 and not done_personal.has(p):
		var ps: Dictionary = d.personal
		if ps.has("to"):
			f = {"kind": "Personal", "text": ps.text, "needs": {}, "to": ps.to, "any": ps.any, "pts": int(ps.pts)}
		else:
			f = {"kind": "Personal", "text": ps.text + " (%s)" % _list(ps.needs), "needs": ps.needs.duplicate(), "pts": int(ps.pts)}
	elif hearts >= 8:
		var a: String = d.inputs[r.randi_range(0, d.inputs.size() - 1)]
		var needs: Dictionary = d.tool.needs.duplicate()
		needs[a] = int(needs.get(a, 0)) + 3
		f = {"kind": "Combo", "text": "I heard that %s would let me get a lot more done in a day. With %s and 3 %s, I could make you something too." % [d.tool.name, _list(d.tool.needs), a.to_lower()],
			"needs": needs, "pts": 40 + 10, "gift": d.output}
	elif hearts >= 6 and col.ready:
		var needs := {}
		for it in col.items:
			needs[it] = 1
		f = {"kind": "Collection", "text": "One of %s: %s." % [col.name, ", ".join(col.items.map(func(x): return String(x).to_lower()))], "needs": needs, "pts": 80}
	elif hearts >= 4 and roll < 0.34:
		f = {"kind": "Tool", "text": ("You've probably already heard about them, but I just found out about %s and it would make my life so much easier! (%s)" if roll < 0.17 else "I heard that %s would let me get a lot more done in a day. (%s)") % [d.tool.name, _list(d.tool.needs)],
			"needs": d.tool.needs.duplicate(), "pts": 40}
	elif hearts >= 4 and roll < 0.67 and not people.is_empty():
		var others: Array = people.keys().filter(func(x): return x != p and people[x].has("loves"))
		var who: String = others[r.randi_range(0, others.size() - 1)]
		var pr: String = people[who].get("pronoun", "they")
		f = {"kind": "Gift advice", "text": "Do you know what %s's favorite %s is? %s gave me the best gift for my birthday, and I want to return the favor." % [who, people[who].get("love_type", "thing"), pr.capitalize()],
			"needs": {}, "about": who, "pts": 20}
	elif hearts >= 4:
		var others: Array = data.keys().filter(func(x): return x != p)
		var to: String = others[r.randi_range(0, others.size() - 1)]
		var carry := "%s for %s" % [d.output, to]
		f = {"kind": "Delivery", "text": "Since you are heading that way, would you bring this %s to %s?" % [String(d.output).to_lower(), to],
			"needs": {}, "to": to, "carry": carry, "pts": 20}
	else:
		var a: String = d.inputs[r.randi_range(0, d.inputs.size() - 1)]
		var n := r.randi_range(2, 5)
		f = {"kind": "Supply", "text": "I know you're busy but if you happen to see %s, I could really use %d." % [a.to_lower(), n], "needs": {a: n}, "pts": 10}
	f["from"] = p
	open[p] = f
	return f


var done_personal := {}


static func _list(needs: Dictionary) -> String:
	var parts: Array = []
	for it in needs:
		parts.append("%d %s" % [int(needs[it]), String(it).to_lower()])
	return ", ".join(parts)


## Can p's favour be handed in from this bag?
func ready(p: String, u: PlantUse) -> bool:
	if not open.has(p) or open[p].kind == "Delivery" or open[p].kind == "Gift advice" or open[p].has("any"):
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
		if f.has("any") and f.to == p and not any_in_bag(f, u).is_empty():
			return q
	return ""


## For a personal "take them something" favour: the first fitting thing in the bag.
func any_in_bag(f: Dictionary, u: PlantUse) -> String:
	for it in f.get("any", []):
		if u.count(it) > 0:
			return it
	for it in u.bag:  # dishes made from them, well cooked or not
		for a in f.get("any", []):
			if String(it.n).begins_with(a) and int(it.c) > 0:
				return it.n
	return ""


func done(p: String, day: int) -> Dictionary:
	var f: Dictionary = open[p]
	if f.kind == "Personal":
		done_personal[p] = true
	open.erase(p)
	last[p] = day
	count[p] = int(count.get(p, 0)) + 1
	return f


func pack() -> Dictionary:
	return {"open": open, "last": last, "count": count, "personal": done_personal}


func unpack(d: Dictionary) -> void:
	open = d.get("open", {})
	last = d.get("last", {})
	count = d.get("count", {})
	done_personal = d.get("personal", {})
