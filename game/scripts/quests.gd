class_name Quests
## Quests and what people say (10 Dec 2026). The main mission (docs/story.md): Start → Closer Look →
## fix the road to Cotyledon → the Capital → ... → reopen the portals. Budding Friendship (Bud's starter
## quest) runs beside it. Built so far: Start, Closer Look and Budding Friendship; the rest are listed
## in the Quests tab as "to come".
##
## A quest is a list of steps; a step is done by an event the game reports ("moved", "bag", "zoom",
## "shore", "talk:<person>", "bed", "boat", "fished", "planted" ...). People's lines come from their
## personalities (docs/story.md, The people of Good Road).

var PLAYER := "Wren"  # the new-game screen sets it (wireframe section 8)

const QUESTS := {
	"Start": {"title": "Start: the night of the explosion", "main": true, "steps": [
		["Walk: the stick, WASD or tap where to go", "moved"],
		["Look around: zoom with + and − (or the mouse wheel)", "zoom"],
		["Open your bag (the Bag button, I or Tab)", "bag"],
		["Go down to the shore, where everyone is looking", "shore"],
		["Talk to Lee on the pier when you're ready to go (or check on the others first)", "gonow"]]},
	# Closer Look (owner, 10 Dec 2026): straight from Start, that night, in Lee's boat
	"Closer Look": {"title": "Closer Look", "main": true, "steps": [
		["Look across the water with Lee", "something"],
		["Lee: \"We have to find out what happened\"", "accept"],
		["Catch a fish from the boat", "fished"],
		["Ask Lee to go back", "back"]]},
	"Budding Friendship": {"title": "Budding Friendship", "main": false, "steps": [
		["Go to Bud's farm, east of the inland town, and talk to Bud", "talk:Bud Early"],
		["Plant something in your western field", "planted"]]},
	# Seedlings (owner, 10 Dec 2026): Bud is behind; summer seeds before Summer 1. The town level's tutorial.
	"Seedlings": {"title": "Seedlings", "main": false, "steps": [
		["Bring Bud summer seeds before Summer 1", "seeds"]]},
	# Capital Idea (owner, 10 Dec 2026): Lee pays $500 to find out whether the Capital knows what the
	# explosion was about. Offered after Closer Look; the Capital is past the mended road.
	"Capital Idea": {"title": "Capital Idea", "main": true, "steps": [
		["Ask in the Capital's square: Carrie Drop's grocery, under the arcade", "talk:Carrie Drop"],
		["Bring the news back to Lee", "talk:Lee Starbeard"]]},
	# Fix the Road (owner): the road out of Good Road toward Cotyledon and the Capital is too broken to
	# travel. Five places, in walking order (World.DAMAGE).
	"Fix the Road": {"title": "Fix the Road", "main": true, "steps": [
		["Clear the fallen spruce on the switchback (an axe)", "fixed:0"],
		["Mend the washed-out road at the ford (4 birch logs)", "fixed:1"],
		["Break up the rockfall below the overlook (a pickaxe)", "fixed:2"],
		["Fill the mud hole by the camp (4 birch logs)", "fixed:3"],
		["Replank the broken bridge (6 birch logs and Joinery › Pegs and joints)", "fixed:4"]]},
}
## The rest of the main mission, in order (docs/story.md): shown as "to come" until built.
const TO_COME := [ "The grocer's word: go to Crystal",
	"Cross the summer passage", "Retake the Research Station", "Research the Grime", "Find the source",
	"Reopen the portals (codes, rings, power, a test object first)"]

var step := {}      # quest -> index of the current step; absent: not started; -1: done
var talked := {}    # people talked to during the current step
var log_lines: Array = []
## Lee (docs/rules.md): told that the Capital doesn't know, he sails for Bird to see for himself; if he
## hasn't heard from you by Spring 1 of Year 2 (day 112), he goes anyway and comes back contaminated.
var lee := "home"  # "home", "bird" or "contaminated"
var bud := ""       # Seedlings: "", "pleased" (seeds in time) or "let down" (Summer 1 came first)
const SUMMER_1 := 28  # day 28 of each year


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
			return [start("Closer Look")]
		"Fix the Road":
			return ["The road to the Capital is open"]
		"Capital Idea":
			return ["Next: " + TO_COME[0] + " (to come)"]
		"Seedlings":
			bud = "pleased"
	return []


## Where each person is: on the shore the night of the explosion, otherwise at home or work.
func where(person: String) -> String:
	if int(step.get("Start", -1)) >= 0:
		return "Good Road waterfront"
	if person == "Lee Starbeard" and lee != "home":
		return "away"
	return {"Bud Early": "Bud's farm", "Lee Starbeard": "Good Road waterfront", "Bon Chance": "Good Road waterfront",
		"Ida Knot": "Good Road inland", "Hank O'Hare": "Good Road inland", "Quinn Tuple": "Good Road inland",
		"Dale Ease": "Good Road inland"}.get(person, "")


## What someone says now: [lines ([speaker, text]), choices ([label, event])].
var day_now := 0               # main keeps these current, so people can speak to the date and the bag
var has_summer_seeds := false


func talk(person: String) -> Array:
	var P := PLAYER
	if int(step.get("Start", -1)) >= 0:
		match person:
			"Bud Early":
				return [[["Bud Early", "There you are! You had glass in your hair like confetti. Hold still, let me look... no, you'll live. Ha!"],
					["Bud Early", "Whole town's down here in their nightclothes. If you have a second, come to the farm. Not tonight! But soon. I've a few things you'll need, the way the world's going."]], []]
			"Lee Starbeard":
				return [[["Lee Starbeard", "Do you think they are ok? Whoever's out there."],
					["Lee Starbeard", "I'm taking the boat out for a closer look. I'd be glad of a second pair of eyes."]],
					[["Ready to go now", "gonow"], ["Check on the others first", ""]]]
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
				return [[["Lee Starbeard", "I still can't see what caused the explosion."]],
					[["Can we go closer?", "closer"], ["I think I see something...", "something"]]]
			if i == 1:
				return [[["Lee Starbeard", "We have to find out what happened. Maybe the Capital would know, but the road is in such bad shape, I don't think anyone could make it right now."]],
					[["Then we'll fix the road", "accept"]]]
			if i == 2:
				return [[["Lee Starbeard", "Cast where it's open. Wait for the float to go under, then strike."]], []]
			if i == 3:
				return [[["Lee Starbeard", "Good fish. That's breakfast, anyway."]], [["Can we go back?", "back"]]]
			if is_done("Closer Look") and not step.has("Capital Idea"):
				return [[["Lee Starbeard", "I've been thinking. Somebody has to go to the Capital and find out whether they know what that explosion was. When the road's mended, that somebody could be you."],
					["Lee Starbeard", "Five hundred when you come back with an answer. It's honest pay for an honest errand."]],
					[["I'll go", "reputation"], ["Not yet", ""]]]
			if int(step.get("Capital Idea", -1)) == 1:
				return [[["Lee Starbeard", "You're back. What did they say?"],
					[PLAYER, "The Capital is as much in the dark as we are."],
					["Lee Starbeard", "The summer passage is on the other side of the world. If only my boat could handle deeper waters. There must be more we can do."],
					["Lee Starbeard", "Here, as promised. You've earned it."]], []]
			if is_done("Closer Look") and not is_done("Fix the Road"):
				return [[["Lee Starbeard", "The road first. Nothing gets to the Capital till it's mended. Bud has logs, Ida has tools."]], []]
			return [[["Lee Starbeard", "Fair winds, %s." % P]], []]
		"Bud Early":
			if int(step.get("Budding Friendship", -1)) == 0:
				return [[["Bud Early", "There they are! Come in, come in. Now. Show me your tools."],
					["Bud Early", "You don't even own an ax? %s, c'mon, we aren't kids anymore." % P],
					["Bud Early", "These were my grandpa's. They aren't the most modern or sturdy, but it is better than nothing."],
					["Bud Early", "Axe, watering can, seeds. The western field's yours to work: west of the barn, past the fence. Not the southern one, mind."]],
					[["Thank you, Bud", "kit"]]]
			var sd := int(step.get("Seedlings", -2))
			if is_done("Budding Friendship") and sd == -2 and day_now % 112 < SUMMER_1:
				return [[["Bud Early", "Farming is all about planning. I am already behind. I can't keep up!"],
					["Bud Early", "But if you could get me some summer seeds before the 1st of summer, I wouldn't be so unhappy."]],
					[["I'll find some", "seedlings"], ["Not now", ""]]]
			if sd == 0:
				if has_summer_seeds:
					return [[["Bud Early", "Is that... summer seed? Oh, you beauty. Give it here!"]], [["Give Bud the summer seeds", "seeds"], ["Not yet", ""]]]
				return [[["Bud Early", "Any luck with those summer seeds? Dale knows people, and travellers come up the road when it's open."]], []]
			if bud == "pleased":
				return [[["Bud Early", "Look at that summer field coming up! Planning, see? Well. Your planning."]], []]
			if bud == "let down":
				return [[["Bud Early", "Summer came and the field's half bare. Can't be helped. Next year I start in winter."]], []]
			return [[["Bud Early", "Busy hands, happy heart! How's the field coming?"]], []]
		"Ida Knot":
			return [[["Ida Knot", "Oh! You. Yes. The anvil. I'll make you something, if I can find my tongs. Where are my tongs?"]], []]
		"Bon Chance":
			return [[["Bon Chance", "Best ice on the coast, cut by these very hands. Fifteen for a block, and I'm practically giving it away."]], []]
		"Quinn Tuple":
			return [[["Quinn Tuple", "Work goes faster with a song. One, two, and pull..."]], []]
		"Dale Ease":
			var buy: Array = [["Window glass, $ 25 a pane", "buy:Window glass:25"]]
			if int(step.get("Seedlings", -1)) == 0:
				buy.append(["Summer seeds? ($ 120)", "buy:Summer seed stock:120"])
			buy.append(["Goodbye", ""])
			return [[["Dale Ease", "Ah, a person of enterprise! Anything you grow, I can move. For a modest consideration."],
				["Dale Ease", "Glass? The blast took every pane in town, and I, by remarkable foresight, have a crate. Twenty-five a pane."]], buy]
		"traveller":
			var buy2: Array = [["Summer seed stock, $ 40", "buy:Summer seed stock:40"], ["Goodbye", ""]]
			return [[["traveller", "Cotyledon's market had seed going cheap when I came through. Beans, squash, corn: summer stuff."]], buy2]
		"Carrie Drop":  # the Capital grocer (docs/story.md, the main mission 5): she'll send you to Crystal
			if int(step.get("Capital Idea", -1)) == 0:
				return [[["Carrie Drop", "Good Road? You walked the whole road? Then you've earned a pear. Go on."],
					["Carrie Drop", "The explosion. Everyone in the square's asking. The council's posted a notice saying they're 'looking into it', which means they don't know either."],
					["Carrie Drop", "Nobody here knows. If anyone does, it's the glassmakers out at Crystal. They watch the sky for a living."],
					["Carrie Drop", "But go home first and tell your people. No sense leaving them wondering."]], []]
			return [[["Carrie Drop", "Fresh in from the prairies this morning. Mind the pears, they bruise if you look at them."]], []]
		"a stallholder":
			return [[["a stallholder", "Candles, lamp oil, wicks! The council's buying lamp oil by the barrel since the light in the sky. Makes you think."]], []]
		"a council clerk":
			return [[["a council clerk", "The council is looking into it. That is the official position. I am not permitted to have an unofficial one."]], []]
		"a carter":
			return [[["a carter", "Road from the coast was out all winter, they say. You came up it? Then it's open. I'll tell the others."]], []]
		"gate warden":
			return [[["gate warden", "Through the outer gate, along the street, through the inner gate: the square. Market's under the arcades."]], []]
		"Hank O'Hare":
			return [[["Hank O'Hare", "Feel this wool. No, really, feel it. Almost as soft as my hair."]], []]
	return [[[person, "Hello."]], []]


## Each new day: Bud's deadline (Seedlings). Returns a line for the toast, or "".
func seed_day(day: int) -> String:
	if int(step.get("Seedlings", -1)) == 0 and day % 112 >= SUMMER_1:
		step["Seedlings"] = -1
		bud = "let down"
		return "Summer 1: Bud planted what he had. Seedlings is over (Good Road is a little less happy)"
	return ""


## Each new day: Lee's choice (docs/rules.md). Returns a line for the toast, or "".
func lee_day(day: int) -> String:
	if lee != "home":
		return ""
	if is_done("Capital Idea"):
		lee = "bird"
		return "Lee's boat is gone from the pier. A note on the post: \"Gone to Bird to see for myself. Mind the nets. L.\""
	if day >= 112:
		lee = "contaminated"
		return "Lee's boat is gone: he waited for news, then sailed for Bird alone."
	return ""


## Closer Look, in the boat (owner, 10 Dec 2026).
const CLOSER := [["Lee Starbeard", "Not in this boat. Past the shelf the water goes deep and the currents run hard. Deep water wants charts, a lit coast and a bigger hull."],
	["Lee Starbeard", "The lighthouses used to light the way. They've been dark for years. Light them again and the deep sea opens up. Not tonight, though."]]
## Back at the pier after Closer Look (owner).
const KEEP_ROD := [["", "Here's your rod back."], ["Lee Starbeard", "Nah, keep it. Just keep track of it this time!"]]
const ACCEPTED := [["Lee Starbeard", "Nothing we can do about it from here. Might as well do some fishing."],
	["", "Oh. I, uh, didn't bring my fishing rod."],
	["Lee Starbeard", "I always bring a spare. It was Gil Netter's, the second to last fisher in Good Road."]]


## Lee's answer to "Like what?" (Main Story): the fisher's house, the road, the empty homes.
const LIKE_WHAT := [
	["Lee Starbeard", "A fisher's house fit to live in, for a start. Mine lets the sea in at every seam."],
	["Lee Starbeard", "The road. Nothing comes in or goes out of Good Road while the road's broken. Fix it to Cotyledon and we can trade again."],
	["Lee Starbeard", "And the empty homes: bring them up to snuff, and new people will come to fill them. The last fisher who left said it was the houses, and eating nothing but fish every day."],
]


func pack() -> Dictionary:
	return {"step": step, "lee": lee, "bud": bud}


func unpack(d: Dictionary) -> void:
	lee = d.get("lee", "home")
	bud = d.get("bud", "")
	step = {}
	for q in d.get("step", {}):
		step[q] = int(d.step[q])
