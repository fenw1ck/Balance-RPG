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
	["Towns on the roads", [
		["town:Cotyledon", "Cotyledon: hanging gardens and fields"],
		["town:Acorn", "Acorn: the great tree; Walter Log sells ash runners"],
		["town:Ruby", "Ruby: inside the cone; Philip Tank forges the brake claw"],
		["town:Capital", "The Capital: the hill city, its squares, the mask shop, the castle"],
		["town:Crystal", "Crystal: A-frames on the flood wall; the arch into Ken's yard"],
		["town:Research Station", "The Research Station from outside: domes on the ice (the eastern continent)"],
		["town:Basket", "Basket: the store street and porch houses far apart"],
		["town:Bird", "Bird: the sea cliff, its ledges, the moor and the dock"],
		["town:Tidal", "Tidal: ships on stilts over the mudflats"],
		["town:Coldspot", "Coldspot: the great front in the glacier"],
		["town:Pirate's Cove", "Pirate's Cove: the crescent island's harbour and cave"],
	]],
	["The main world in 3D (first step)", [
		["world3d:waterfront", "A 3D view alone (no bag or saves): Good Road waterfront"],
		["world3d:inland", "Good Road inland in 3D"],
		["view:bird", "Bird: the cliff town in 3D, to look round (not on the map yet)"],
		["view:tidal", "Tidal: ships on stilts over the estuary, to look round (not on the map yet)"],
		["view:basket", "Basket: porch houses and the store street, to look round (not on the map yet)"],
	]],
	["The Research Station", [
		["station:camp", "Bess Friend's camp: she runs to you, her story"],
		["station:vent", "The first door: the vent, the dark dome, the door opened for Bess"],
		["station:labs", "The labs: Jen's research, the cure, the grimed workers and their barnacles"],
	]],
]


## Tester mode (owner, 16 Dec 2026: how open worlds are tested without hours of quests and grinding):
## every prerequisite met at once. Money for the dogs and the supplies, five dogs bought, Ken's old sled
## repaired, a team of eight trained, the passage outfitted, his mitts found, the Summer Passage quest at
## its outfitted step, and the rings open for fast travel. Testing only; a real game earns these.
static func meet_prerequisites() -> void:
	Kennel.ensure_loaded()
	Expedition.ensure_loaded()
	Kennel.money = maxi(Kennel.money, 2000)
	var names := ["Toast", "Jam", "Biscuit", "Crumb", "Scone"]
	for k in Kennel.for_sale.size():
		if not Kennel.for_sale[k]["sold"]:
			Kennel.buy(k, names[k] if Kennel.name_problem(names[k]) == "" else Kennel.dice(k)[0])
	Kennel.sled_repaired = true
	Kennel.ken = maxi(Kennel.ken, Kennel.FRIENDS)
	if Kennel.team.size() != 8:
		var t: Array = Kennel.data().get("tutorial_team", []).duplicate()
		var mine: Array = Kennel.dogs.map(func(d): return d["name"])
		for i in mini(mine.size(), 4):
			t[[6, 7, 4, 5][i]] = mine[i]
		Kennel.team = t
	for n in Kennel.team:
		Kennel.trained[n] = 100
	Kennel.save()
	Expedition.sled_built = true
	Expedition.outfit_all()
	var q: Quests = GameState.g().quests
	if not q.step.has("Summer Passage"):
		q.start("Summer Passage")
		q.event("talk:Chance Encounter")


static func start(tree: SceneTree, m: String) -> void:
	mode = m
	GameSettings.ensure_loaded()
	if GameSettings.tester:
		meet_prerequisites()
	elif m.begins_with("ken") or m.begins_with("passage"):     # a purse for five dogs, to try the yard
		Kennel.ensure_loaded()
		Kennel.money = maxi(Kennel.money, Kennel.START_MONEY)
	if m.begins_with("ken"):
		if m == "ken:friends":
			Kennel.ensure_loaded()
			Kennel.ken = maxi(Kennel.ken, Kennel.FRIENDS)
		tree.change_scene_to_file("res://scenes/ken_yard.tscn")
	elif m == "passage:booth":
		tree.change_scene_to_file("res://scenes/ken_yard.tscn")
	elif m.begins_with("town:"):          # straight into a town on the roads (main world)
		GameState.g().arrive = m
		tree.change_scene_to_file("res://scenes/main.tscn")
	elif m.begins_with("station"):
		tree.change_scene_to_file("res://scenes/station.tscn")
	elif m.begins_with("world3d"):
		tree.change_scene_to_file("res://scenes/world3d.tscn")
	elif m.begins_with("view:"):
		tree.change_scene_to_file("res://scenes/town_view.tscn")
	elif m == "passage:vista":
		tree.change_scene_to_file("res://scenes/vista.tscn")
	else:
		tree.change_scene_to_file("res://scenes/sled_tutorial.tscn")


## The scene takes the mode (and clears it, so a reload starts plainly).
static func take() -> String:
	var m := mode
	mode = ""
	return m
