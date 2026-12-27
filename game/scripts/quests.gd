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
		["Talk to Lee when you're ready to go (or check on the others first)", "gonow"]]},
	# Closer Look (owner, 10 Dec 2026): straight from Start, that night, in Lee's boat
	"Closer Look": {"title": "Closer Look", "main": true, "steps": [
		["Look across the water with Lee", "something"],
		["Lee: \"We have to find out what happened\"", "accept"],
		["Catch a fish from the boat", "fished"],
		["Ask Lee to go back", "back"]]},
	"Budding Friendship": {"title": "Budding Friendship", "main": false, "steps": [
		["Go to Bud's farm, east of the inland town, and talk to Bud", "talk:Bud Early"],
		["Plant something in your western field", "planted"]]},
	# Earning our Reputation (the quests map): Lee pays $500 to go to the Capital and $500 to come back
	# with news. Offered after Closer Look; the Capital is past the mended road.
	"Earning our Reputation": {"title": "Earning our Reputation", "main": false, "steps": [
		["Go to the Capital for news of the explosion", "capital"],
		["Bring the news back to Lee", "talk:Lee Starbeard"]]},
	# Fix the Road (owner): the road out of Good Road toward Cotyledon and the Capital is too broken to
	# travel. Five places, in walking order (World.DAMAGE).
	"Fix the Road": {"title": "Fix the Road", "main": true, "steps": [
		["Clear the fallen spruce on the switchback (an axe)", "fixed:0"],
		["Mend the washed-out road at the ford (4 birch logs)", "fixed:1"],
		["Break up the rockfall below the overlook (a pickaxe)", "fixed:2"],
		["Fill the mud hole by the camp (4 birch logs)", "fixed:3"],
		["Replank the broken bridge (6 birch logs and Joinery › Pegs and joints)", "fixed:4"]]},
	# Summer Passage (the quests map: Chance Encounter in Crystal gives it; owner, 16 Dec 2026: outfit, then
	# the booth, where Ken comes along; the passage is the expert sled run)
	"Summer Passage": {"title": "Summer Passage", "main": true, "steps": [
		["Talk to Chance Encounter at the booth to the summer passage", "talk:Chance Encounter"],
		["Outfit for the passage: a sled you built, trained dogs, food or medicine, winter gear", "outfitted"],
		["Cross the summer passage", "crossed"]]},
	# Retake the Research Station (the quests map: across the summer passage; React and fight; owner,
	# 16 Dec 2026: Bess Friend; docs/story.md). Part one: her camp and the first door.
	# Crystal's supplies send you to Acorn and Ruby (owner, 16 and 17 Dec 2026; scripts/supplies.gd)
	"Supplies from Acorn and Ruby": {"title": "Supplies from Acorn and Ruby", "main": true, "steps": [
		["Buy ash runners from Walter Log, Acorn's carpenter (by the great tree's roots)", "bought:Ash runners"],
		["Have Philip Tank, Ruby's miner and tinker, forge a steel brake claw (inside the cone)", "bought:Steel brake claw"],
		["Build the sled at Ken's workbench", "sled_built"]]},
	"Retake the Research Station": {"title": "Retake the Research Station", "main": true, "steps": [
		["Meet Bess Friend at her camp by the station", "talk:Bess Friend"],
		["Climb through the vent and open the first door for Bess", "door:1"],
		["Find the labs' research: they were working on a cure", "labs"],
		["Gather the cure's ingredients: dandelion root, blueberries, a horseshoe crab, eggs", "ingredients"],
		["Mix the Grime tonic at the lab bench", "mixed"],
		["Break a grimed worker's barnacles and give them the tonic", "degrime"],
		["Open the greenhouse for Bess (a cured worker knows the code)", "door:2"],
		["Free Barry Busch or Leif Green in the greenhouse", "degrime:greenhouse"],
		["Plant the greenhouse beds with the cure's ingredients", "planted"],
		["Tend the beds (water each day, rest at Bess's camp) and harvest", "harvested"],
		["Free Juan Daysoon in the galley (Pete Moss has the key)", "degrime:Juan Daysoon"],
		["Free Ben Lookin in the roost (Juan knows the code)", "degrime:Ben Lookin"]]},
	# Ben Lookin's errand (owner, 17 Dec 2026): Bird holds tier II and the bees; it opens cliff swallow travel
	"Liberate Bird": {"title": "Liberate Bird", "main": true, "steps": [
		["Forage willow bark on the way to Bird", "forage:Willow bark"],
		["Forage kelp on the coast", "forage:Kelp"],
		["Forage garlic", "forage:Garlic"],
		["Reach Bird (to come)", "reach:Bird"],
		["Find tier II of the cure, and Bird's beekeepers (to come)", "tier2"],
		["Free Bird: its cliff swallows carry you between the continents (to come)", "swallow"]]},
}
## The rest of the main mission, in order (docs/story.md): shown as "to come" until built.
const TO_COME := ["Go to the Capital", "The grocer's word: go to Crystal",
 "Research the Grime", "Find the source",
	"Reopen the portals (codes, rings, power, a test object first)"]

var step := {}      # quest -> index of the current step; absent: not started; -1: done
var talked := {}    # people talked to during the current step
var log_lines: Array = []
var tracked: Array = []   # up to three quests shown on screen (owner, 17 Dec 2026)
const TRACK_MAX := 3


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


## Track or untrack a quest; at most three. Returns false when three are already tracked.
func track(q: String) -> bool:
	if q in tracked:
		tracked.erase(q)
		return true
	if tracked.size() >= TRACK_MAX:
		return false
	tracked.append(q)
	return true


## The tracked quests still going, as [title, step]; with none tracked, the main quest.
func tracked_lines() -> Array:
	var out: Array = []
	for q in tracked:
		if QUESTS.has(q) and step.has(q) and not is_done(q):
			out.append([QUESTS[q].title, current(q)])
	if out.is_empty():
		for q in active():
			if QUESTS[q].main:
				return [[QUESTS[q].title, current(q)]]
	return out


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
			return ["Next: " + TO_COME[0] + " (to come)"]
	return []


## Where each person is: on the shore the night of the explosion, otherwise at home or work.
func where(person: String) -> String:
	var home: String = {"Bud Early": "Bud's farm", "Lee Starbeard": "Good Road waterfront", "Bon Chance": "Good Road waterfront",
		"Ida Knot": "Good Road inland", "Hank O'Hare": "Good Road inland", "Quinn Tuple": "Good Road inland",
		"Dale Ease": "Good Road inland"}.get(person, "")
	if home != "" and int(step.get("Start", -1)) >= 0:   # the night of the explosion: Good Road is on the shore
		return "Good Road waterfront"
	return home


## People's words live in dialogue/good_road.dialogue (Dialogue Manager; owner, 22 Dec 2026), where the owner
## edits them; the choices and the story logic stay here. A cue's lines as [speaker, text]; "" is the player.
const TALK := "res://dialogue/good_road.dialogue"


static func cue_lines(cue: String) -> Array:
	return (Lines.spoken(TALK).get(cue, []) as Array).map(func(l): return ["" if l[0] == "You" else l[0], l[1]])


## A cue's lines with the player's name filled in.
func said(cue: String) -> Array:
	return cue_lines(cue).map(func(l): return [PLAYER if l[0] == "" else l[0], String(l[1]).replace("{{player}}", PLAYER)])


## What someone says now: [lines ([speaker, text]), choices ([label, event])].
func talk(person: String) -> Array:
	if int(step.get("Start", -1)) >= 0:
		match person:
			"Bud Early":
				return [said("start_bud"), []]
			"Lee Starbeard":
				return [said("start_lee"),
					[["Go now", "gonow"], ["Check on the others first", ""]]]
			"Ida Knot":
				return [said("start_ida"), []]
			"Bon Chance":
				return [said("start_bon"), []]
			"Quinn Tuple":
				return [said("start_quinn"), []]
			"Dale Ease":
				return [said("start_dale"), []]
			"Hank O'Hare":
				return [said("start_hank"), []]
	match person:
		"Lee Starbeard":
			var i := int(step.get("Closer Look", -1))
			if i == 0:
				return [said("lee_boat_look"),
					[["Can we go closer?", "closer"], ["I think I see something...", "something"]]]
			if i == 1:
				return [said("lee_boat_fix_road"),
					[["Then we'll fix the road", "accept"]]]
			if i == 2:
				return [said("lee_boat_cast"), []]
			if i == 3:
				return [said("lee_boat_fish"), [["Can we go back?", "back"]]]
			if is_done("Closer Look") and not step.has("Earning our Reputation"):
				return [said("lee_reputation_offer"),
					[["I'll go", "reputation"], ["Not yet", ""]]]
			if int(step.get("Earning our Reputation", -1)) == 1:
				return [said("lee_reputation_back"), []]
			if is_done("Closer Look") and not is_done("Fix the Road"):
				return [said("lee_road_first"), []]
			return [said("lee_farewell"), []]
		"Bud Early":
			if int(step.get("Budding Friendship", -1)) == 0:
				return [said("bud_farm_tools"),
					[["Thank you, Bud", "kit"]]]
			return [said("bud_daily"), []]
		"Carrie Drop":     # the Capital's grocer (owner, 16 Dec 2026; docs/story.md): she sends you north
			return [said("carrie"), []]
		"Ida Knot":
			return [said("ida"), []]
		"Bon Chance":
			return [said("bon"), []]
		"Quinn Tuple":
			return [said("quinn"), []]
		"Dale Ease":
			return [said("dale"), []]
		"Hank O'Hare":
			return [said("hank"), []]
	return [[[person, "Hello."]], []]


## Closer Look, in the boat (owner, 10 Dec 2026).
static var CLOSER: Array = cue_lines("lee_deep_water")    # dialogue/good_road.dialogue
static var ACCEPTED: Array = cue_lines("lee_accepted")


## Lee's answer to "Like what?" (Main Story): the fisher's house, the road, the empty homes.
static var LIKE_WHAT: Array = cue_lines("lee_like_what")    # dialogue/good_road.dialogue


func pack() -> Dictionary:
	return {"step": step, "tracked": tracked}


func unpack(d: Dictionary) -> void:
	step = {}
	tracked = []
	for q in d.get("tracked", []):
		tracked.append(String(q))
	for q in d.get("step", {}):
		step[q] = int(d.step[q])
