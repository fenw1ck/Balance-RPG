class_name Quests
## Quests and what people say (10 Dec 2026). The main mission (docs/story.md): Start → Closer Look →
## fix the road to Cotyledon → the Capital → ... → reopen the portals. Budding Friendship (Bud's starter
## quest) runs beside it. Built so far: Start, Closer Look and Budding Friendship; the rest are listed
## in the Quests tab as "to come".
##
## A quest is a list of steps; a step is done by an event the game reports ("moved", "bag", "zoom",
## "shore", "talk:<person>", "bed", "boat", "fished", "planted" ...). People's lines come from their
## personalities (docs/story.md, The people of Good Road).

const PLAYER := "Wren"  # until the new-game screen lets the player choose (wireframe section 8)

const QUESTS := {
	"Start": {"title": "Start: the night of the explosion", "main": true, "steps": [
		["Walk: the stick, WASD or tap where to go", "moved"],
		["Look around: zoom with + and − (or the mouse wheel)", "zoom"],
		["Open your bag (the Bag button, I or Tab)", "bag"],
		["Go down to the shore, where everyone is looking", "shore"],
		["Talk to the people on the shore (3)", "talk3"],
		["Thank Bud, and go back to bed", "bed"]]},
	"Closer Look": {"title": "Closer Look", "main": true, "steps": [
		["Meet Lee at the pier at first light", "talk:Lee Starbeard"],
		["Row out with Lee in his boat", "boat"],
		["Catch a fish with the old rod", "fished"],
		["Ask Lee about Good Road", "talk:Lee Starbeard"]]},
	"Budding Friendship": {"title": "Budding Friendship", "main": false, "steps": [
		["Go to Bud's farm, east of the inland town", "talk:Bud Early"],
		["Plant something in your western field", "planted"]]},
}
## The rest of the main mission, in order (docs/story.md): shown as "to come" until built.
const TO_COME := ["Fix the road to Cotyledon", "Go to the Capital", "The grocer's word: go to Crystal",
	"Cross the summer passage", "Retake the Research Station", "Research the Grime", "Find the source",
	"Reopen the portals (codes, rings, power, a test object first)"]

var step := {}      # quest -> index of the current step; absent: not started; -1: done
var talked := {}    # people talked to during the current step
var log_lines: Array = []


func start(q: String) -> String:
	if step.has(q):
		return ""
	step[q] = 0
	talked = {}
	return "New quest: " + QUESTS[q].title


func active() -> Array:
	return step.keys().filter(func(q): return int(step[q]) >= 0)


func is_done(q: String) -> bool:
	return int(step.get(q, 0)) == -1


func current(q: String) -> String:
	var i := int(step.get(q, -1))
	return QUESTS[q].steps[i][0] if i >= 0 else ""


## The line under the minimap: the main quest's step first.
func tracker() -> String:
	for q in active():
		if QUESTS[q].main:
			return "%s · %s" % [QUESTS[q].title, current(q)]
	for q in active():
		return "%s · %s" % [QUESTS[q].title, current(q)]
	return ""


## Report something the player did; returns lines for the toast (steps done, quests finished, new ones).
func event(e: String) -> Array:
	var said: Array = []
	for q in active():
		var i := int(step[q])
		var want: String = QUESTS[q].steps[i][1]
		var hit := want == e
		if want == "talk3" and e.begins_with("talk:"):
			talked[e] = true
			hit = talked.size() >= 3
		if not hit:
			continue
		talked = {}
		if i + 1 >= QUESTS[q].steps.size():
			step[q] = -1
			said.append("Quest done: " + QUESTS[q].title)
			said += _after(q)
		else:
			step[q] = i + 1
			said.append(QUESTS[q].steps[i + 1][0])
	return said


func _after(q: String) -> Array:
	match q:
		"Start":
			return [start("Closer Look"), start("Budding Friendship")]
		"Closer Look":
			return ["Next: " + TO_COME[0] + " (to come)"]
	return []


## Where each person is: on the shore the night of the explosion, otherwise at home or work.
func where(person: String) -> String:
	if int(step.get("Start", -1)) >= 0:
		return "Good Road waterfront"
	return {"Bud Early": "Bud's farm", "Lee Starbeard": "Good Road waterfront", "Bon Chance": "Good Road waterfront",
		"Ida Knot": "Good Road inland", "Hank O'Hare": "Good Road inland", "Quinn Tuple": "Good Road inland",
		"Dale Ease": "Good Road inland"}.get(person, "")


## What someone says now: [lines ([speaker, text]), choices ([label, event])].
func talk(person: String) -> Array:
	var P := PLAYER
	if int(step.get("Start", -1)) >= 0:
		match person:
			"Bud Early":
				if current("Start").begins_with("Thank"):
					return [[["Bud Early", "Still with me, %s? Good. Nothing more to see tonight, and the cows won't care what blew up, they'll want milking at six all the same." % P],
						["Bud Early", "Come by the farm when you're up. I've a few things you'll need, the way the world's going."]],
						[["Thank you, Bud. I'm going back to bed.", "bed"]]]
				return [[["Bud Early", "There you are! You had glass in your hair like confetti. Hold still, let me look... no, you'll live. Ha!"],
					["Bud Early", "Whole town's out in their nightclothes. Go on, say hello, then come back to me."]], []]
			"Lee Starbeard":
				return [[["Lee Starbeard", "Do you think they are ok? Whoever's out there."],
					["Lee Starbeard", "That's no fire I know. I'll take the boat out at first light to look. Come down to the pier if you're willing."]], []]
			"Ida Knot":
				return [[["Ida Knot", "What could it be? It's... did I bank the forge? I banked the forge. I think. What was I saying?"]], []]
			"Bon Chance":
				return [[["Bon Chance", "That looks disastrous! Mind you, I once sailed through a storm that lit the sky green for a week, so."],
					["Bon Chance", "Oh the wind blew high and the sky burned white, heave away, me lads... no? Nobody?"]], []]
			"Quinn Tuple":
				return [[["Quinn Tuple", "My gran used to say a light in the north means a long winter. Never saw one this colour, though."],
					["Quinn Tuple", "(humming a slow hauling song)"]], []]
			"Dale Ease":
				return [[["Dale Ease", "Terrible business. Terrible. Somebody's going to need a great deal of rope and lamp oil by morning, mark me."],
					["Dale Ease", "If you hear what it was, tell me first. Information's worth more than fish."]], []]
			"Hank O'Hare":
				return [[["Hank O'Hare", "Blew the shutters clean open and not a hair out of place. Thick hair is a wind-break, I always say."],
					["Hank O'Hare", "I'll knit something warm for whoever turns up from over there. They'll be cold."]], []]
	match person:
		"Lee Starbeard":
			var i := int(step.get("Closer Look", -1))
			if i == 0:
				return [[["Lee Starbeard", "You came. Good. The water's flat at this hour."],
					["Lee Starbeard", "Take an oar. We'll go as far as the point and look across."]], [["Row out with Lee", "boat"]]]
			if i == 1:
				return [[["Lee Starbeard", "The boat's ready when you are."]], [["Row out with Lee", "boat"]]]
			if i == 2:
				return [[["Lee Starbeard", "Cast where the water's open. Wait for the float to go under, then strike."]], []]
			if i == 3:
				return [[["Lee Starbeard", "That rod was the second to last fisher's. I'm the last one, now."],
					["Lee Starbeard", "We'll have to go to the Capital soon, all of us. Good Road can't keep itself like this. Not without some big changes."]],
					[["Like what?", "likewhat"]]]
			return [[["Lee Starbeard", "Fair winds, %s." % P]], []]
		"Bud Early":
			if int(step.get("Budding Friendship", -1)) == 0:
				return [[["Bud Early", "There they are! Come in, come in. Now. Show me your tools."],
					["Bud Early", "You don't even own an ax? %s, c'mon, we aren't kids anymore." % P],
					["Bud Early", "These were my grandpa's. They aren't the most modern or sturdy, but it is better than nothing."],
					["Bud Early", "Axe, watering can, seeds. The western field's yours to work: west of the barn, past the fence. Not the southern one, mind."]],
					[["Thank you, Bud", "kit"]]]
			return [[["Bud Early", "Busy hands, happy heart! How's the field coming?"]], []]
		"Ida Knot":
			return [[["Ida Knot", "Oh! You. Yes. The anvil. I'll make you something, if I can find my tongs. Where are my tongs?"]], []]
		"Bon Chance":
			return [[["Bon Chance", "Best ice on the coast, cut by these very hands. Fifteen for a block, and I'm practically giving it away."]], []]
		"Quinn Tuple":
			return [[["Quinn Tuple", "Work goes faster with a song. One, two, and pull..."]], []]
		"Dale Ease":
			return [[["Dale Ease", "Ah, a person of enterprise! Anything you grow, I can move. For a modest consideration."]], []]
		"Hank O'Hare":
			return [[["Hank O'Hare", "Feel this wool. No, really, feel it. Almost as soft as my hair."]], []]
	return [[[person, "Hello."]], []]


## Lee's answer to "Like what?" (Main Story): the fisher's house, the road, the empty homes.
const LIKE_WHAT := [
	["Lee Starbeard", "A fisher's house fit to live in, for a start. Mine lets the sea in at every seam."],
	["Lee Starbeard", "The road. Nothing comes in or goes out of Good Road while the road's broken. Fix it to Cotyledon and we can trade again."],
	["Lee Starbeard", "And the empty homes: bring them up to snuff, and new people will come to fill them. The last fisher who left said it was the houses, and eating nothing but fish every day."],
]


func pack() -> Dictionary:
	return {"step": step}


func unpack(d: Dictionary) -> void:
	step = {}
	for q in d.get("step", {}):
		step[q] = int(d.step[q])
