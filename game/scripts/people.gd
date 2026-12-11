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
	return [pts, REPLY[p][kind].replace("{item}", item.to_lower())]


## How each takes a gift, in their own manner (personalities from the owner).
const REPLY := {
	"Bud Early": {"loved": "Dates! From Cotyledon! Oh, you've made my whole week, come here, you!", "liked": "A good fish never goes amiss in this house. Thank you, friend!", "neutral": "Well, isn't that kind. Every little thing helps!"},
	"Lee Starbeard": {"loved": "Cloudberry preserves. I haven't tasted these since Crystal. Thank you. I mean it.", "liked": "A fine fish. Thank you.", "neutral": "That's kind of you."},
	"Ida Knot": {"loved": "Coffee! Real Capital coffee! I can finally... what was I doing? Doesn't matter. Thank you!", "liked": "Oh, fish, lovely, I'll... I'll put it somewhere. Not the forge. Thank you.", "neutral": "For me? Oh. Yes. Thank you. Where did I put my tongs?"},
	"Quinn Tuple": {"loved": "A Basket songbook! The old songs, the proper ones. You've a good heart.", "liked": "Fish for supper, just like the old days. Thank you kindly.", "neutral": "That's very decent of you. They don't make folk like you anymore."},
	"Dale Ease": {"loved": "Pirate's Cove sea glass? Do you know what this is worth? I'll never sell it. Probably.", "liked": "Fish! Always a market for fish. Thank you, partner.", "neutral": "Hm. Not much resale in {item}, but the thought's worth something."},
	"Bon Chance": {"loved": "A ship in a bottle from Tidal! Finest I've ever seen. Well, second finest. I built the finest.", "liked": "A fish! Not as big as the ones I catch, but it'll do.", "neutral": "{item}? I've had better, but I'll take it."},
	"Hank O'Hare": {"loved": "Cliff-goat cashmere... feel that. Softer than my hair. Nearly.", "liked": "Fish oil's grand for the scalp, you know. Thank you!", "neutral": "That's thoughtful. Don't touch the hair."},
}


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
