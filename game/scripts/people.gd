class_name People
## Friendship and gifts (10 Dec 2026; docs/story.md, The people of Good Road). Everyone in Good Road likes
## fish and fish dishes; each loves one thing from far away (data/people.json; proposed until confirmed).
## One gift a day each. Friendship runs 0 to 100, ten points a heart; talking each day adds a little.

const LOVED := 80
const LIKED := 25
const NEUTRAL := 8
const DISLIKED := -10

var data: Dictionary = {}
var friendship := {}   # person -> 0..100
var gifted := {}       # person -> the day of the last gift
var chatted := {}      # person -> the day of the last talk
var known := {}        # person -> {item: "loved" | "liked" | "disliked" | "neutral"}: learned by giving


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


## How someone takes a thing: "loved", "liked", "disliked" or "neutral".
func reaction(p: String, item: String) -> String:
	if not data.people.has(p):
		return "neutral"
	if item == String(data.people[p].loves):
		return "loved"
	if item == String(data.people[p].get("dislikes", "")):
		return "disliked"
	if Economy.is_fish(item) or item.begins_with("Fish stew") or item.begins_with("Grilled fish"):
		return "liked"
	return "neutral"


## Friendship from a quest (Seedlings, Bud's seasonal seed).
func bond(p: String, n: int) -> void:
	_add(p, n)


## Give one: returns [points, the person's reply].
func give(p: String, item: String, day: int) -> Array:
	gifted[p] = day
	var kind := reaction(p, item)
	var pts: int = {"loved": LOVED, "liked": LIKED, "disliked": DISLIKED, "neutral": NEUTRAL}[kind]
	_add(p, pts)
	if not known.has(p):
		known[p] = {}
	known[p][item] = kind
	return [pts, REPLY[p][kind].replace("{item}", item.to_lower())]


## What the player has learned about someone's tastes, by kind.
func learned(p: String, kind: String) -> Array:
	var out: Array = []
	for it in known.get(p, {}):
		if known[p][it] == kind:
			out.append(it)
	return out


## How each takes a gift, in their own manner (personalities from the owner).
const REPLY := {
	"Ken Nell": {"disliked": "Peas. The dogs won't touch them and neither will I.", "loved": "Smoked salmon from Tidal! The dogs'll smell it on me for a week. Thank you.", "liked": "Fish. Good. Half for me, half for the team.", "neutral": "Kind of you. I'll find a use for it."},
	"Bud Early": {"disliked": "Coal? Keep that away from my beds, friend, it sours the soil.", "loved": "Dates! From Cotyledon! Oh, you've made my whole week, come here, you!", "liked": "A good fish never goes amiss in this house. Thank you, friend!", "neutral": "Well, isn't that kind. Every little thing helps!"},
	"Lee Starbeard": {"disliked": "Ice. Thank you, but I've no box on the boat for it.", "loved": "Cloudberry preserves. I haven't tasted these since Crystal. Thank you. I mean it.", "liked": "A fine fish. Thank you.", "neutral": "That's kind of you."},
	"Ida Knot": {"disliked": "More wood? The forge is... there's wood everywhere. Where do I put it?", "loved": "Coffee! Real Capital coffee! I can finally... what was I doing? Doesn't matter. Thank you!", "liked": "Oh, fish, lovely, I'll... I'll put it somewhere. Not the forge. Thank you.", "neutral": "For me? Oh. Yes. Thank you. Where did I put my tongs?"},
	"Quinn Tuple": {"disliked": "Copper ore. In my day we'd have known what to do with it. I don't.", "loved": "A Basket songbook! The old songs, the proper ones. You've a good heart.", "liked": "Fish for supper, just like the old days. Thank you kindly.", "neutral": "That's very decent of you. They don't make folk like you anymore."},
	"Dale Ease": {"disliked": "Peas. There's no margin in peas. None.", "loved": "Pirate's Cove sea glass? Do you know what this is worth? I'll never sell it. Probably.", "liked": "Fish! Always a market for fish. Thank you, partner.", "neutral": "Hm. Not much resale in {item}, but the thought's worth something."},
	"Bon Chance": {"disliked": "Blueberries? That's bird food. Give 'em to the gulls.", "loved": "A ship in a bottle from Tidal! Finest I've ever seen. Well, second finest. I built the finest.", "liked": "A fish! Not as big as the ones I catch, but it'll do.", "neutral": "{item}? I've had better, but I'll take it."},
	"Hank O'Hare": {"disliked": "Coal dust in the hair! Take it away, take it away.", "loved": "Cliff-goat cashmere... feel that. Softer than my hair. Nearly.", "liked": "Fish oil's grand for the scalp, you know. Thank you!", "neutral": "That's thoughtful. Don't touch the hair."},
}


func pack() -> Dictionary:
	return {"friendship": friendship, "gifted": gifted, "chatted": chatted, "known": known}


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
	known = d.get("known", {})
