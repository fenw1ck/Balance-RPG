class_name Skills
## Techniques, their levels and the skills bought with points (docs/skills.md: technique trees; the data
## is data/techniques.json, exported from Art-Assets relationship-maps-trees.js by tools/trees-json.js).
##
## Using a technique earns its experience; each level gives one point; a technique tops out at level 10,
## and has 13 to 19 skills, so a player chooses branches. Within a branch, skills unlock in order. A skill
## that needs another technique's skill ("needs") waits for it.

const MAX_LEVEL := 10

var data: Dictionary = {}
var xp := {}      # technique -> experience toward the next level
var level := {}   # technique -> level, 0..10
var spent := {}   # technique -> points spent
var have := {}    # "Technique › Skill" -> true


func _init() -> void:
	var f := FileAccess.open("res://data/techniques.json", FileAccess.READ)
	if f:
		data = JSON.parse_string(f.get_as_text())


## Experience for the next level: 10, 20, 30 ... (quick at first, slower later)
static func need(lv: int) -> int:
	return 10 * (lv + 1)


func techniques() -> Array:
	return data.get("techniques", {}).keys()


func points(t: String) -> int:
	return int(level.get(t, 0)) - int(spent.get(t, 0))


## Use a technique: returns a line for the toast when it levels up, else "".
func gain(t: String, amount: int) -> String:
	if not data.get("techniques", {}).has(t) or int(level.get(t, 0)) >= MAX_LEVEL:
		return ""
	xp[t] = int(xp.get(t, 0)) + amount
	var said := ""
	while int(level.get(t, 0)) < MAX_LEVEL and int(xp[t]) >= need(int(level.get(t, 0))):
		xp[t] = int(xp[t]) - need(int(level.get(t, 0)))
		level[t] = int(level.get(t, 0)) + 1
		said = "%s level %d: a point to spend (Bag › Skills)" % [t, level[t]]
	return said


func has(t: String, skill: String) -> bool:
	return have.has(t + " › " + skill)


func branch(t: String, b: String) -> Array:
	return data.techniques[t].branches[b]


## Why a skill can't be learned yet ("" when it can).
func blocked(t: String, b: String, i: int) -> String:
	var sk: Array = branch(t, b)
	var s: Dictionary = sk[i]
	if has(t, s.skill):
		return "learned"
	if i > 0 and not has(t, sk[i - 1].skill):
		return "learn %s first" % sk[i - 1].skill
	for n in s.needs:
		if not have.has(n):
			return "needs %s" % n
	if points(t) <= 0:
		return "no %s points" % t
	return ""


func learn(t: String, b: String, i: int) -> bool:
	if blocked(t, b, i) != "":
		return false
	have[t + " › " + branch(t, b)[i].skill] = true
	spent[t] = int(spent.get(t, 0)) + 1
	return true
