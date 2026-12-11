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
		["Till a row in your western field with the hoe, then plant something", "planted"]]},
	# Seedlings (owner, 10 Dec 2026): Bud is behind; summer seeds before Summer 1. The town level's tutorial.
	"Seedlings": {"title": "Seedlings", "main": false, "steps": [
		["Bring Bud summer seeds before Summer 1", "seeds"]]},
	# Missing Summer 1 doesn't fail Seedlings for good (owner): a gift Bud likes or loves and seed for the
	# coming season make it up to him, for less friendship, and turn Seedlings from missed to done.
	"Make It Up to Bud": {"title": "Make It Up to Bud", "main": false, "steps": [
		["Bring Bud something he likes or loves, and seed for the coming season", "makeup"]]},
	# Crystal Clarity (owner, 10 Dec 2026): Carrie sends you to the bard Chance Encounter in Crystal. He
	# doesn't know: it's too dangerous, the passage isn't kept up, nobody has heard from the other side in
	# years. Ask him where the passage is: the toll gate at the east end of town, its requirements on a board.
	"Crystal Clarity": {"title": "Crystal Clarity", "main": true, "steps": [
		["Find the bard Chance Encounter in Crystal (the north road, past the Acorn and Ruby turnings)", "talk:Chance Encounter"],
		["Ask Chance where the summer passage is", "where"],
		["Find the summer passage: the east end of Crystal", "gate"]]},
	# Summer Passage (owner): the gate asks for lumber in great quantity, hardwood and metal, which sends
	# you to Acorn and Ruby before the crossing to the eastern continent. Amounts proposed.
	"Summer Passage": {"title": "Summer Passage", "main": true, "steps": [
		["Gather what the gate asks: 200 birch logs, 100 oak (Acorn), 50 iron bars and 5 starmetal (Ruby). Acorn and Ruby are to come", "supplies"],
		["Cross the summer passage (open Spring 20 to Fall 10)", "crossed"]]},
	# Retake the Research Station (the main mission): the station is held by the Grime. A first step.
	"Retake the Research Station": {"title": "Retake the Research Station", "main": true, "steps": [
		["Search the six dwellings round the living room", "dwellings"],
		["Go inside: the door at the front of the living room", "inside"],
		["Find anyone who isn't Grimed", "talk:Petra Dish"],
		["Get both doors working, the outer and the inner (2 iron bars and 3 copper ore each)", "doors"],
		["Bring down every Grimed thing in the station (the researchers only get knocked out)", "cleared"],
		["Make the slapdash cure at the lab bench", "slapdash"]]},
	# Remediation (owner, 11 Dec 2026): opened by the journals. The slapdash cure must be taken daily; the
	# total cure is one time but has to be researched and developed; the weekly cure is the efficient one.
	"Remediation": {"title": "Remediation", "main": true, "steps": [
		["Make the slapdash cure at the lab bench (1 coal, 2 wild blueberries, 1 ice block)", "slapdash"],
		["Dose the knocked-out researchers: the slapdash cure every day", "dosed"],
		["Research the total cure (to come)", "totalcure"]]},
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
const TO_COME := [
	"Research the Grime", "Find the source",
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
			return [start("Crystal Clarity")]
		"Seedlings":
			if bud != "made up":
				bud = "pleased"
		"Crystal Clarity":
			return [start("Summer Passage")]
		"Summer Passage":
			return [start("Retake the Research Station")]
		"Retake the Research Station":
			return ["The station is secure. Next: " + TO_COME[0] + " (to come)"]
		"Make It Up to Bud":
			bud = "made up"
			step["Seedlings"] = -1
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
var seed_in_bag := false     # the next season's seed stock is in the bag
var bud_gift := ""            # something in the bag Bud likes or loves ("" if none)
var bud_seasons: Array = []   # the seasons Bud has had his seed for (year * 4 + season)
const SEASONS := ["Spring", "Summer", "Fall", "Winter"]


## Glass sand (owner): it comes across the summer passage, so it is dear until the passage reopens,
## and cheapest once the main mission is complete.
func sand_price() -> int:
	if is_done("Reopen the portals"):
		return 10
	if is_done("Cross the summer passage"):
		return 40
	return 70


## The seed Bud is planning for: the season after this one's (owner).
static func seed_stock(day: int) -> String:
	return SEASONS[(day % 112 / 28 + 1) % 4] + " seed stock"


static func season_key(day: int) -> int:
	return day / 28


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
					["Bud Early", "Axe, hoe, watering can, seeds. Till before you sow. The western field's yours to work: west of the barn, past the fence. Not the southern one, mind."]],
					[["Thank you, Bud", "kit"]]]
			var sd := int(step.get("Seedlings", -2))
			var next_seed := seed_stock(day_now)
			if is_done("Budding Friendship") and sd == -2 and day_now % 112 < SUMMER_1:
				return [[["Bud Early", "Farming is all about planning. I am already behind. I can't keep up!"],
					["Bud Early", "But if you could get me some summer seeds before the 1st of summer, I wouldn't be so unhappy."]],
					[["I'll find some", "seedlings"], ["Not now", ""]]]
			if sd == 0:
				if seed_in_bag:
					return [[["Bud Early", "Is that... summer seed? Oh, you beauty. Give it here!"]], [["Give Bud the summer seeds", "seeds"], ["Not yet", ""]]]
				return [[["Bud Early", "Any luck with those summer seeds? Dale knows people, and travellers come up the road when it's open."]], []]
			if int(step.get("Make It Up to Bud", -1)) == 0:  # Seedlings missed: a gift he likes and the next season's seed
				if seed_in_bag and bud_gift != "":
					return [[["Bud Early", "What's this, then?"]], [["Give Bud the %s and the %s" % [bud_gift.to_lower(), next_seed.to_lower()], "makeup"], ["Not yet", ""]]]
				return [[["Bud Early", "Summer came and the field's half bare. Can't be helped. Next year I start in winter."]], []]
			var want: Array = []  # every season: seed for the season after (owner), a friendship option
			if seed_in_bag and bud_seasons.find(season_key(day_now)) == -1 and is_done("Budding Friendship"):
				want = [["Give Bud the %s" % next_seed.to_lower(), "budseed"]]
			var soil := [["A sack of soil, $ 5", "buy:Soil:5"], ["Beeswax from the hives, $ 20", "buy:Beeswax:20"]]
			if bud == "pleased" or bud == "made up":
				return [[["Bud Early", "Look at that field coming up! Planning, see? Well. Your planning."],
					["Bud Early", "If you see %s, I'm always buying. Always planning!" % next_seed.to_lower()]], want + soil + [["Goodbye", ""]]]
			return [[["Bud Early", "Busy hands, happy heart! How's the field coming?"]], want + soil + [["Goodbye", ""]]]
		"Ida Knot":
			return [[["Ida Knot", "Oh! You. Yes. The anvil. I'll make you something, if I can find my tongs. Where are my tongs?"]], []]
		"Bon Chance":
			return [[["Bon Chance", "Best ice on the coast, cut by these very hands. Fifteen for a block, and I'm practically giving it away."]], []]
		"Quinn Tuple":
			return [[["Quinn Tuple", "Work goes faster with a song. One, two, and pull..."]], []]
		"Dale Ease":
			var buy: Array = [["Window glass, $ 100 a pane", "buy:Window glass:100"],
				["%s? ($ 120)" % seed_stock(day_now), "buy:%s:120" % seed_stock(day_now)],
				["Rope, $ 15", "buy:Rope:15"], ["Runner wax, $ 30", "buy:Runner wax:30"], ["Goodbye", ""]]
			return [[["Dale Ease", "Ah, a person of enterprise! Anything you grow, I can move. For a modest consideration."],
				["Dale Ease", "Glass? The blast took every pane in town, and I, by remarkable foresight, have a crate. A hundred a pane, and that's me robbing myself."]], buy]
		"traveller":
			var buy2: Array = [["%s, $ 40" % seed_stock(day_now), "buy:%s:40" % seed_stock(day_now)], ["Goodbye", ""]]
			return [[["traveller", "Cotyledon's market had seed going cheap when I came through, whatever's next to sow. Cheaper than any shop on the coast."]], buy2]
		"Carrie Drop":  # the Capital grocer: busy and connected (owner); she sends you to Crystal
			if int(step.get("Capital Idea", -1)) == 0:
				return [[["Carrie Drop", "Two for one on the pears, Mags, the small ones. Sorry, love, with you in a moment. Good Road? You walked the whole road? Hold that thought."],
					["Carrie Drop", "The explosion. I've had the harbourmaster, two council clerks and the bishop's cook in here since dawn, and not one of them knows. The council's notice says they're 'looking into it'."],
					["Carrie Drop", "If anyone's heard, it's that bard up in Crystal. Sings the news before the news knows it. What's his name... Chance. Chance Encounter! Talk to him."],
					["Carrie Drop", "North road out of the bottom of the square: past the turnings for Acorn and Ruby, to the foot of the mountains and over. I'll put word on the next cart that you're a friend of mine."],
					["Carrie Drop", "But go home first and tell your people. No sense leaving them wondering. Next! Yes, the onions..."]], []]
			if int(step.get("Crystal Clarity", -1)) >= 0:
				return [[["Carrie Drop", "Still here? Chance Encounter, up in Crystal. North road, past the Acorn and Ruby turnings. Go! And bring me back word, I've half the square asking."]], [["Glass sand, $ %d a sack" % sand_price(), "buy:Glass sand:%d" % sand_price()], ["Goodbye", ""]]]
			return [[["Carrie Drop", "Fresh in from the prairies this morning. Mind the pears. Glass sand? It comes over the summer passage, so it's dear, but I know a man."]], [["Glass sand, $ %d a sack" % sand_price(), "buy:Glass sand:%d" % sand_price()], ["Goodbye", ""]]]
		"Chance Encounter":  # a bard of Crystal (owner); lines proposed
			var ce := _chance_talk("Chance Encounter", [["Chance Encounter", "Well! Fancy running into you. No, really: it's my name. Chance Encounter, bard, at your service."],
				["Chance Encounter", "The explosion? I've a verse for it, but not an answer. Nobody up here knows."],
				["Chance Encounter", "And the other side? It's just too dangerous. If the summer passage were kept up it'd be one thing. We haven't heard from over there in years."]])
			if not ce.is_empty():
				return ce
			return [[["Chance Encounter", "Still in one piece? Good. Stay that way."]], []]
		"Petra Dish":  # a researcher who escaped the Grime (names proposed: petri dish, titration)
			if not is_done("Retake the Research Station") and int(step.get("Retake the Research Station", -1)) <= 2:
				return [[["Petra Dish", "Don't... oh. You're not Grimed. You're not Grimed! Ty, it's a person!"],
					["Petra Dish", "We've been in here since the full cure failed. The others... they're not themselves. Don't kill them, please: knock them down, they can come back."],
					["Petra Dish", "We'll help you secure the station. Both doors have to work again, outer and inner, and everything Grimed has to be down. Then the stopgap: it has to be taken every day."]], []]
			return [[["Petra Dish", "Every day. The stopgap only holds it a day at a time. The real cure is in the notes somewhere. We'll find it."]], []]
		"Ty Tration":
			return [[["Ty Tration", "I'll hold the light, you fix the wiring. The big ones can't follow you into the ducts, but the weasels live up there. Mind your fingers."]], []]
		"Ken Nell":  # the dog handler at Crystal's yard (owner: an animal handler who trains dogs); name proposed
			return [[["Ken Nell", "Mind the circles, they'll lick you to death. Eight circles, nobody's chain reaches the next."],
				["Ken Nell", "You want to cross with a team? Start with pups. A pup's small yet; it needs feeding twice a day to grow, and training to grow past what it'd grow anyway. Gee is right, haw is left, whoa to stop, and 'Let's go!' to go."],
				["Ken Nell", "I'll care for them, here and, if you ever get them over, on the Research Station side. A hundred a season. Leave me food: slop, meat, fish, even rancid. They're not fussy."]],
				[["A puppy, $ %d" % Dogs.PUPPY_PRICE, "puppy"], ["Leave dog food with Ken", "kenfood"], ["Goodbye", ""]]]
		"an Acorn forester":
			return [[["an Acorn forester", "Oak? You'll want a good axe: they're slow to fall and slower to grow back. Take the old ones, leave the young."]], []]
		"a Ruby smelter":
			return [[["a Ruby smelter", "Three of iron ore and one of coal, and the smelter gives you a bar. Starmetal you dig yourself; there's none anywhere but here."]], []]
		"the toll keeper":
			return [[["the toll keeper", "It's all on the board. Bring it, and the gate opens. Nobody's brought it in years."]], []]
		"a stallholder":
			return [[["a stallholder", "Candles, lamp oil, wicks! The council's buying lamp oil by the barrel since the light in the sky. Makes you think."]], []]
		"a council clerk":
			return [[["a council clerk", "The council is looking into it. That is the official position. I am not permitted to have an unofficial one."]], []]
		"a carter":
			return [[["a carter", "Road from the coast was out all winter, they say. You came up it? Then it's open. I'll tell the others."]], []]
		"gate warden":
			return [[["gate warden", "Through the outer gate, along the street, through the inner gate: the square. Market's under the arcades."]], []]
		"Hank O'Hare":  # fiber arts: canvas, wool, and the cold-weather clothes (owner: clothes cut the cold)
			return [[["Hank O'Hare", "Feel this wool. No, really, feel it. Almost as soft as my hair."],
				["Hank O'Hare", "Going north? Bring me hides and I'll make you a parka, mitts, mukluks, a fur hood. Wool layers I can do now."]],
				[["Canvas, $ 40", "buy:Canvas:40"], ["Wool, $ 20", "buy:Wool:20"], ["Cold-weather clothes", "gear:hank"], ["Goodbye", ""]]]
		"Stu Potts":  # Crystal's cook (owner: any chef in an arctic region teaches the highest tier); name proposed
			return [[["Stu Potts", "You're crossing? Then you'll eat what I tell you. Pemmican, waybread, pilot bread, peanut cookies, mac and cheese, hearty stew."],
				["Stu Potts", "Those'll keep you going in the cold like nothing else. Flour, butter, the lot: I sell what you can't grow."]],
				[["Teach me the cold-weather recipes", "arctic"], ["Flour, $ 8", "buy:Flour:8"], ["Butter, $ 10", "buy:Butter:10"], ["Peanuts, $ 12", "buy:Peanuts:12"],
				["Cheese, $ 15", "buy:Cheese:15"], ["Macaroni, $ 8", "buy:Macaroni:8"], ["Goodbye", ""]]]
	return [[[person, "Hello."]], []]


## Crystal Clarity: Chance Encounter can be asked where the passage is.
func _chance_talk(who: String, lines: Array) -> Array:
	var i := int(step.get("Crystal Clarity", -1))
	if i == 0:
		return [lines, [["Where is the summer passage?", "where"], ["Goodbye", ""]]]
	if i == 1:
		return [[[who, "You still want the passage? Fine."]], [["Where is the summer passage?", "where"], ["Goodbye", ""]]]
	return []


const WHERE_PASSAGE := "East, to the very end of town, past the last house: the old toll gate. What it takes to cross is written up on the board. Most people read it and turn back."


## Each new day: Bud's deadline (Seedlings). Returns a line for the toast, or "".
func seed_day(day: int) -> String:
	if int(step.get("Seedlings", -1)) == 0 and day % 112 >= SUMMER_1:
		step["Seedlings"] = -1
		bud = "let down"
		return "Summer 1: Bud planted what he had. Seedlings missed. " + start("Make It Up to Bud")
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
	return {"step": step, "lee": lee, "bud": bud, "bud_seasons": bud_seasons}


func unpack(d: Dictionary) -> void:
	lee = d.get("lee", "home")
	bud = d.get("bud", "")
	bud_seasons = d.get("bud_seasons", []).map(func(v): return int(v))
	step = {}
	for q in d.get("step", {}):
		step[q] = int(d.step[q])
