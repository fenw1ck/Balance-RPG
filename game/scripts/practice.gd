class_name Practice
extends RefCounted
## The Practice tab in the bag (owner, 16 Dec 2026): every new chunk of the game can be opened straight
## from the bag, so a single human tester can keep up. Each entry starts its scene in the right state:
## a knot ready to tie, a dog's leg with a loop on it, the hook-up walk, the staged fight, Ken's yard.
## Roadmap rule: a new chunk gets an entry here when it is built.

static var mode := ""          # what the next scene should set up; it clears it once done

const ENTRIES := [
	["Rope rigging", [
		["knot:slipped_clove_hitch", "Slipped clove hitch: the snub line to the post"],
		["knot:round_turn_two_half_hitches", "Round turn and two half hitches: a tree line round a trunk"],
		["knot:square_lashing", "Square lashing: a splint on the sled"],
		["tangle:leg", "Untangling: two rings round a foreleg"],
		["tangle:neck", "Untangling: a neck and a leg, a ring round both (the neck first)"],
		["tangle:two_legs", "Untangling: two legs bound together"],
		["tangle:figure8", "Untangling: a figure-eight between a leg and the gangline"],
		["tangle:two_dogs", "Untangling: two dogs caught together"],
	]],
	["Dogsledding", [
		["sled:hookup", "Hooking up: walk each dog to the line, clip it in"],
		["sled:fight", "The staged fight, and the untangling lesson"],
		["sled:run", "The tutorial run, from the yard"],
		["sled:team", "A run with your own team (chosen in Ken's yard)"],
		["sled:expert", "Expert: the Steps and the Gorge (about 2000 ft of climb and drop)"],
		["ken", "Ken's home, shop and dog yard"],
		["ken:friends", "Ken's yard as his friend: his team out back"],
	]],
	["The summer passage", [
		["ken", "Outfitting in Ken's yard: birch poles, the workbench, the counter's supplies, the booth"],
		["passage:booth", "At the booth, outfitted and trained: Ken comes along"],
		["passage:run", "The passage itself (the Steps and the Gorge, Ken along)"],
		["passage:vista", "The far side: the vista of the eastern continent's north"],
	]],
]


static func start(tree: SceneTree, m: String) -> void:
	mode = m
	if m.begins_with("ken") or m.begins_with("passage"):     # testing only: a purse for five dogs
		Kennel.ensure_loaded()
		Kennel.money = maxi(Kennel.money, Kennel.START_MONEY)
	if m.begins_with("ken"):
		if m == "ken:friends":
			Kennel.ensure_loaded()
			Kennel.ken = maxi(Kennel.ken, Kennel.FRIENDS)
		tree.change_scene_to_file("res://scenes/ken_yard.tscn")
	elif m == "passage:booth":
		tree.change_scene_to_file("res://scenes/ken_yard.tscn")
	elif m == "passage:vista":
		tree.change_scene_to_file("res://scenes/vista.tscn")
	else:
		tree.change_scene_to_file("res://scenes/sled_tutorial.tscn")


## The scene takes the mode (and clears it, so a reload starts plainly).
static func take() -> String:
	var m := mode
	mode = ""
	return m
