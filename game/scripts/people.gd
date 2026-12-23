class_name People
## Friendship and gifts (10 Dec 2026; docs/story.md, The people of Good Road). Everyone in Good Road likes
## fish and fish dishes; each loves one thing from far away (data/people.json; proposed until confirmed).
## One gift a day each. Friendship runs 0 to 100, ten points a heart; talking each day adds a little.

const LOVED := 80
const LIKED := 25
const NEUTRAL := 8

var data: Dictionary = {}
var friendship := {}   # person -> 0..100
var gifted := {}       # person -> the day of the last gift
var chatted := {}      # person -> the day of the last talk


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))


func names() -> Array:
	return data.people.keys()


func hearts(p: String) -> int:
	return int(friendship.get(p, 0)) / 10


func _add(p: String, n: int) -> void:
	friendship[p] = clampi(int(friendship.get(p, 0)) + n, 0, 100)


## A daily chat: +2 the first time each day.
func chat(p: String, day: int) -> void:
	if data.people.has(p) and int(chatted.get(p, -1)) != day:
		chatted[p] = day
		_add(p, 2)


func can_gift(p: String, day: int) -> bool:
	return data.people.has(p) and int(gifted.get(p, -1)) != day


func giftable(u: PlantUse) -> Array:
	return u.bag.filter(func(it): return it.t != "Tools" and not String(it.n).ends_with("seeds")).map(func(it): return it.n)


## Give one: returns [points, the person's reply].
func give(p: String, item: String, day: int) -> Array:
	gifted[p] = day
	var love: String = data.people[p].loves
	var fishy := Economy.is_fish(item) or item.begins_with("Fish stew") or item.begins_with("Grilled fish")
	var pts := NEUTRAL
	var kind := "neutral"
	if item == love:
		pts = LOVED
		kind = "loved"
	elif fishy:
		pts = LIKED
		kind = "liked"
	_add(p, pts)
	return [pts, reply(p, kind, item.to_lower())]


## How each takes a gift, in their own manner: dialogue/gifts.dialogue (Dialogue Manager; owner, 22 Dec
## 2026), cues <name>_loved, <name>_liked, <name>_neutral; {{item}} is the gift.
const GIFTS := "res://dialogue/gifts.dialogue"


static func reply(p: String, kind: String, item: String) -> String:
	var l: Array = Lines.spoken(GIFTS).get(p.to_lower().replace(" ", "_").replace("'", "") + "_" + kind, [])
	return String(l[0][1]).replace("{{item}}", item) if not l.is_empty() else "Thank you."


func pack() -> Dictionary:
	return {"friendship": friendship, "gifted": gifted, "chatted": chatted}


func unpack(d: Dictionary) -> void:
	friendship = {}
	gifted = {}
	chatted = {}
	for k in d.get("friendship", {}):
		friendship[k] = int(d.friendship[k])
	for k in d.get("gifted", {}):
		gifted[k] = int(d.gifted[k])
	for k in d.get("chatted", {}):
		chatted[k] = int(d.chatted[k])
