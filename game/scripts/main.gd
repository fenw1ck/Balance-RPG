extends Node2D
## The first playable test: the Good Road waterfront and the first chunks of the road inland,
## isometric 2D. Chunks load around the player (the view plus one ring) and are forgotten behind.
## Phone: joystick bottom left, tap the ground to walk there, pinch or + and - for the three zoom
## steps, Map button. Browser: WASD or arrows, click to walk, mouse wheel, G for the grid, M for the map.

const ZOOMS := [0.5, 1.0, 2.0]  # far, normal, close (agreed: three steps)
const N := ChunkData.N
## The day's pace (agreed 9 Dec 2026: Stardew is too fast). The Capital is a day's walk: the 20 real
## minutes of walking fill a travelling day from 6 am to 8 pm, so 14 game hours take 20 minutes.
## A whole day (6 am to 2 am) is then about 29 real minutes. The road through the marsh, built once
## the player can afford its Grime, halves the walk to half a day.
const MINUTES_PER_SECOND := 14.0 * 60.0 / (20.0 * 60.0)

var world := World.new()
var grounds := Node2D.new()     # one Ground per loaded chunk, back to front
var wilds := Node2D.new()       # wild plants and animals per loaded chunk, over the ground, under things
var wild_of := {}               # chunk -> [WildLayer, animals...]
var fauna := Node2D.new()        # the animals, over the wild plants
var things_layer := Node2D.new()  # every thing in the loaded chunks, and the player, back to front
var player := preload("res://scripts/player.gd").new()
var cam := Camera2D.new()
var stick := preload("res://scripts/joystick.gd").new()
var tint := CanvasModulate.new()
var worldmap := preload("res://scripts/worldmap.gd").new()
var bag := preload("res://scripts/bag.gd").new()
var minimap := preload("res://scripts/minimap.gd").new()
var zoom_i := 1
var stick_v := Vector2.ZERO
var pinch := {}
var pinch_d0 := 0.0
var info: Label
var clock_label: Label
var things: Array = []
var loaded: Array = []
var ground_of := {}       # chunk -> its Ground, kept while the chunk stays loaded
var build_queue: Array = []  # ground patches still to draw, a few each frame
var show_grid := false  # G shows the tile grid
var minutes := 6.0 * 60.0 + 10.0  # Year 1, Spring 1, 6:10 am: the morning after the explosion
var day := 0
var fps_t := 0.0
var fps_label := Label.new()
var skills := Skills.new()  # techniques and skills (10 Dec 2026)
var friends := {}            # animals befriended (by where they live), kept when chunks unload
var walked := {}             # chunks the player has walked (Navigation experience; Survey draws them)
var heading := Vector2(0, 1)
var last_pos := Vector2.ZERO
var rain := CPUParticles2D.new()  # rain and snow, over the screen
var uses := PlantUse.new()  # plant actions: forage, harvest, cut, plant, archive (10 Dec 2026)
var use_btn := Button.new()
var sample_btn := Button.new()
var seed_btn := Button.new()  # which seed to plant (tap to change)
var toast := Label.new()
var toast_t := 0.0
var energy_bar: ProgressBar
var bar := preload("res://scripts/timing_bar.gd").new()  # the chop timing bar
var bar_mode := "chop"     # what the timing bar is for: chop, cast, reel or cook
var cook_recipe: Array = []
var forge_work: Array = []
var fish := {}             # the fishing in progress: {"state": wait/bite, "spot", "t", "good"}
var bobber := Node2D.new()
var fish_rng := RandomNumberGenerator.new()
var money := 0
var mine_reached := 0      # the deepest mine level reached (the lift stops at 5, 10, 15 ...)
var quests := Quests.new()
var people := People.new()
var title := preload("res://scripts/title.gd").new()
var family_name := "Ovate"
var story_form := false  # link option newgame=1 shows the new-game form (for screenshots)
var talk := preload("res://scripts/dialogue.gd").new()
var flash := ColorRect.new()  # the explosion's white light
var glow := Node2D.new()      # the eerie glow over the sea (Coldspot's broken gateway)
var story := false            # link option story=1
var start_cell := Vector2i.ZERO
var boat_t := -1.0            # the Closer Look boat trip: seconds in, or -1
var boat_node := Node2D.new()
var quest_label := Label.new()
var iceboxes := {}         # "x,y" -> the box at that place (Icebox.make)
var play_time := 0.0
var saves := preload("res://scripts/save_screen.gd").new()
var shot: Image  # the last place, taken as the Saves screen opens (before it covers the view)
var repaired := {}         # houses mended with Joinery (by name and place), kept in the save
var compost := {"layers": [], "ready": -1}  # Bud's compost heap: "g"/"b" layers; the day it's soil
var fed := {}              # food item -> the last day it was shipped (the town eats what you ship)
var dogs := Dogs.new()     # the sled team in Ken Nell's yard at Crystal
var sled := Sled.new()     # the sled run: Ken's courses and the summer passage
var arctic_learned := false  # Stu Potts taught the cold-weather recipes
var gear: Array = []       # data/gear.json recipes
var snares := {}           # "x,y" -> the day it was set
var favours := Favours.new()  # friendship side quests from professions (docs/side-quests.md)
var talking := ""          # who the talk box is with
var aim := Aim.new()       # the bow's targeting
var aim_target: Node2D = null
var butchered := {}        # carcasses already taken ("key" -> true)
var shipping: Array = []   # [item, count] in the shipping chest, paid overnight
var cook_menu := VBoxContainer.new()
var target = null  # the plant thing in reach, or a Vector2i field tile to plant, or null


## Is box a in front of box b on screen? Footprints that do not overlap are separated along x or y;
## the one further east or further south is nearer the camera. When a is ahead on one axis but
## behind on the other (one is north-east of the other) they cannot cover each other: no order.
static func in_front(a: Rect2, b: Rect2) -> bool:
	var ahead_x := a.position.x >= b.end.x
	var ahead_y := a.position.y >= b.end.y
	var behind_x := a.end.x <= b.position.x
	var behind_y := a.end.y <= b.position.y
	return (ahead_x and not behind_y) or (ahead_y and not behind_x)


static func rect_of(d: Dictionary) -> Rect2:
	return Rect2(d.x, d.y, d.w, d.d)


## The painter's order for things that never move (agreed: the painter's algorithm): a topological
## sort of "is behind", ties broken by how far back the footprint's centre is. The "is behind" pairs
## are found once (n squared), then Kahn's sort (9 Dec 2026: the old way was n cubed, 0.1 s).
static func back_to_front(list: Array) -> Array:
	var n := list.size()
	var rects: Array = list.map(func(d): return rect_of(d))
	var after: Array = []   # after[i]: the things that must be drawn after i
	var waiting := PackedInt32Array()
	waiting.resize(n)
	for i in n:
		after.append([])
	for i in n:
		for j in n:
			if i != j and in_front(rects[j], rects[i]):
				after[i].append(j)
				waiting[j] += 1
	var ready: Array = []
	for i in n:
		if waiting[i] == 0:
			ready.append(i)
	var out: Array = []
	var done := {}
	while out.size() < n:
		if ready.is_empty():  # a cycle (should not happen): take the farthest back that is left
			var best := -1
			for i in n:
				if not done.has(i) and (best < 0 or _depth(list[i]) < _depth(list[best])):
					best = i
			ready.append(best)
		var bi := 0
		for k in ready.size():
			if _depth(list[ready[k]]) < _depth(list[ready[bi]]):
				bi = k
		var i: int = ready[bi]
		ready.remove_at(bi)
		if done.has(i):
			continue
		done[i] = true
		out.append(list[i])
		for j in after[i]:
			waiting[j] -= 1
			if waiting[j] == 0 and not done.has(j):
				ready.append(j)
	return out


static func _depth(d: Dictionary) -> float:
	return d.x + d.w / 2.0 + d.y + d.d / 2.0


func _ready() -> void:
	add_child(tint)
	add_child(grounds)
	add_child(wilds)
	add_child(fauna)
	bobber.visible = false
	bobber.z_index = 0
	bobber.draw.connect(func():  # the line from the rod tip, then a red and white float
		var tip := Iso.to_screen(player.pos.x, player.pos.y, player.height()) + Vector2(10, -2.2 * Iso.LH) - bobber.position
		bobber.draw_line(tip, Vector2(0, -4), Color(0.95, 0.95, 0.9, 0.6), 1.0)
		bobber.draw_circle(Vector2(0, -3), 3.5, Color("e8e2d4"))
		bobber.draw_circle(Vector2(0, -5), 3.5, Color("d9534f"))
		bobber.draw_arc(Vector2(0, 0), 7.0, 0, TAU, 16, Color(1, 1, 1, 0.5), 1.0))
	add_child(bobber)  # over the water, under the things
	add_child(things_layer)
	# the glow: far out over the sea, toward Coldspot (east along the coast), pale and wrong
	glow.position = Iso.to_screen(2.0, -12.0, 0.0)  # above the horizon, seen from the shore
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = gm
	glow.draw.connect(func():
		for k in 18:
			var r := 40.0 + k * 34.0
			glow.draw_circle(Vector2.ZERO, r, Color(0.5, 0.95, 0.85, 0.12 * (1.0 - k / 18.0)))
		glow.draw_circle(Vector2.ZERO, 30.0, Color(0.95, 1.0, 0.97, 0.8)))
	glow.z_index = -1
	add_child(glow)
	move_child(glow, get_children().find(grounds) + 1)
	boat_node.visible = false
	boat_node.draw.connect(func():  # Lee's rowing boat with the two of you, and (far off) the other boat
		boat_node.draw_colored_polygon(PackedVector2Array([Vector2(-26, -4), Vector2(26, -4), Vector2(18, 6), Vector2(-18, 6)]), Color("6a4a2c"))
		boat_node.draw_line(Vector2(-26, -4), Vector2(26, -4), Color("8a6a42"), 2.0)
		boat_node.draw_circle(Vector2(-8, -16), 5.0, Color("e6b54a"))
		boat_node.draw_rect(Rect2(-12, -12, 8, 9), Color("e6b54a"))
		boat_node.draw_circle(Vector2(10, -16), 5.0, Color("b9a98a"))
		boat_node.draw_rect(Rect2(6, -12, 8, 9), Color("6a7a8a"))
		boat_node.draw_line(Vector2(-14, -6), Vector2(-30, 8), Color("8a6a42"), 2.0)
		boat_node.draw_line(Vector2(14, -6), Vector2(30, 8), Color("8a6a42"), 2.0)
		pass)
	add_child(boat_node)
	player.world = world
	player.moved.connect(_on_moved)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	cam.position_smoothing_enabled = true
	add_child(cam)
	_hud()
	add_child(worldmap)
	worldmap.visible = false
	add_child(bag)
	add_child(sled)
	add_child(aim)
	aim.shot.connect(_shot)
	sled.finished.connect(_sled_done)
	gear = JSON.parse_string(FileAccess.get_file_as_string("res://data/gear.json")).recipes
	bag.uses = uses
	bag.skills = skills
	bag.quests = quests
	bag.people = people
	bag.town = func(): return Town.report(world, repaired, people, quests, day)
	bag.health = func(): return Town.health(world, fed, repaired, day)
	bag.crystal = func(): return Town.crystal(repaired, dogs)
	bag.dogs = dogs
	bag.favours = favours
	bag.learned.connect(func(t): _say(t); _apply_skills())
	bag.ate.connect(func(item):
		uses.give(item, "", -1)
		energy_bar.value += Economy.energy(item)
		_say("Ate the %s: +%d energy" % [item.to_lower(), Economy.energy(item)]))
	add_child(saves)
	add_child(talk)
	talk.chosen.connect(_chose)
	saves.load_slot.connect(_load_slot)
	saves.save_slot.connect(func(slot): _say("Saved to slot " + slot if Save.write(self, slot, shot) else "Could not save"))
	var placed := _apply_link_options()
	var in_game := get_tree().current_scene == self
	var newest := Save.newest() if in_game and not placed else ""
	if story:  # story=1: a new game from the explosion, even with other link options (x, y still place you)
		var keep := player.pos
		_new_game()
		if placed and keep != Vector2(13.5, 18.5):
			player.pos = keep
			player._place()
	elif placed or not in_game:  # a shared view or a test: skip the story, with the starter things
		_give_kit(true)
	else:  # the title page: Continue (the newest save), New game, Load game
		add_child(title)
		title.continue_game.connect(func(): _load_slot(newest))
		title.load_game.connect(_open_saves)
		title.new_game.connect(func(f, fam, cp):
			quests.PLAYER = f
			family_name = fam
			player.cape = cp
			_new_game())
		var d := Save.read(newest) if newest != "" else {}
		title.show_title("" if d.is_empty() else "%s · %s" % [d.get("place", "?"), Save.date(int(d.day))])
		if story_form:
			title.menu.visible = false
			title.form.visible = true
			title._build_form()
	_load_around(true)
	_weather_morning.call_deferred()
	_on_moved()


## Options in the page address (web) or after -- on the command line, for sharing a view and for
## screenshots: ?x=22&y=45 (where to stand), time=21.5 (hour), zoom=0|1|2, map=1, grid=1, day=300,
## view=3d (the 3D test scene).
func _apply_link_options() -> bool:
	var q := ""
	if OS.has_feature("web"):
		q = str(JavaScriptBridge.eval("window.location.search")).trim_prefix("?")
	else:
		q = "&".join(OS.get_cmdline_user_args()).replace("--", "")
	var o := {}
	for part in q.split("&", false):
		var kv := part.split("=")
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if o.has("x") and o.has("y"):
		player.pos = Vector2(float(o.x) + 0.5, float(o.y) + 0.5)
		player._place()
	if o.has("time"):
		minutes = float(o.time) * 60.0
	if o.has("day"):
		day = int(o.day)
	if o.has("zoom"):
		zoom_i = clampi(int(o.zoom), 0, 2)
		cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	if o.get("grid", "0") == "1":
		show_grid = true
	if o.get("view", "") == "3d":  # the first 3D test scene (scripts/garden_3d.gd)
		get_tree().change_scene_to_file.call_deferred("res://scenes/garden_3d.tscn")
	if o.get("boat", "") == "1":  # Closer Look's boat trip, for screenshots
		quests.start("Closer Look")
		_boat_trip.call_deferred()
	if o.has("mine"):  # go to a mine level, for screenshots
		mine_reached = int(o.mine)
		_to_level.call_deferred(int(o.mine))
	if o.get("horizon", "") == "1":  # the view across the water, for screenshots
		_horizon.call_deferred()
	if o.get("newgame", "") == "1":
		story_form = true
	if o.get("story", "") == "1":
		story = true
	if o.has("money"):
		money = int(o.money)
	if o.get("icebox", "") == "1":  # open the nearest ice box, for screenshots
		(func():
			for t in things:
				if t.data.name == "ice box":
					_open_icebox(t.data)
					return).call_deferred()
	if o.has("dogs"):  # dogs=N: N dogs in Crystal's yard, fenced and lit (screenshots)
		for i in int(o.dogs):
			dogs.adopt()
			dogs.team[-1].mood = "happy"
		repaired["yard:fence@Crystal"] = true
		repaired["yard:lights@Crystal"] = true
		_load_around.call_deferred(true)
	if o.get("aim", "") == "1":  # the bow's targeting on the nearest animal (screenshots)
		(func():
			for an in fauna.get_children():
				if Animal_HP(an.kind) > 0:
					aim_target = an
					aim.open(an.kind, 7.0, false, 2)
					return
			aim.open("deer", 7.0, false, 2)).call_deferred()
	if o.has("sled"):  # sled=N: Ken's course N with the team; sled=cross: the crossing (screenshots)
		(func():
			for d in dogs.team:
				d.hp = 220
			if o.sled == "climb":
				sled.start({"name": "The ice wall", "sections": [], "climb": 60}, dogs.team, {"hp": 6000.0})
				sled.state = "climb"
				sled.climb_h = 20.0
				sled.calve_col = 1
				sled.calve_t = 1.0
				return
			if o.sled == "cross":
				sled.bridged = true
				sled.start(Sled.crossing(), dogs.team, {"hp": 8000.0, "cold": 0.55, "food": [["Pemmican", 600], ["Fish stew", 450]], "booties": 40, "wax": true})
			else:
				_train(int(o.sled))
			sled.command("go", true)).call_deferred()
	if o.has("compost"):  # compost=N: N layers in Bud's heap, and a few tilled tiles (screenshots)
		for i in int(o.compost):
			compost.layers.append("b" if i % 2 == 0 else "g")
		for x in range(34, 40):
			uses.tilled[Vector2i(x, 52)] = true
		_load_around.call_deferred(true)
	if o.has("windows"):  # windows=mix: every other building glazed, every third with boxes too (screenshots)
		var k := 0
		for h in Town.homes(world, repaired):
			if o.windows == "all" or k % 2 == 0:
				repaired["glass:" + h.key] = true
				if o.windows == "all" or k % 3 == 0:
					repaired["boxes:" + h.key] = true
				if o.windows == "all" or k % 4 == 0:
					repaired["shutters:" + h.key] = true
			k += 1
		_load_around.call_deferred(true)
	if o.get("forge", "") == "1":  # open the anvil's menu, for screenshots
		_open_forge_menu.call_deferred()
	if o.has("saveto"):  # save to a slot a second in, picture and all (for trying the Saves screen)
		get_tree().create_timer(1.0).timeout.connect(func(): Save.write(self, o.saveto, get_viewport().get_texture().get_image()))
	if o.get("saves", "") == "1":  # open the Saves screen, for screenshots
		_open_saves.call_deferred()
	if o.has("bag"):  # open the bag on a tab (bag=Skills), for screenshots
		bag.tab = o.bag
		bag.toggle.call_deferred()
	if o.get("demo", "") == "crops":  # each vegetable at three stages in Bud's western field, for screenshots
		var sps := ["carrot", "parsnip", "kohlrabi", "celeriac", "cauliflower", "broccoli", "romanesco"]
		for i in sps.size():
			for j in 3:
				var at := Vector2i(34 + i, 52 + j * 2)
				uses.planted[at] = sps[i]
				var g: Array = PlantUse.SPECIES[sps[i]].grow
				uses.state[at] = {"sown": day, "grown": [g[1] - 1, g[1] + 1, g[2]][j], "watered": -1}
	if o.get("demo", "") == "fish":  # a line already out, for screenshots
		(func():
			var sp := Fishing.spot(world, player.cell())
			if not sp.is_empty():
				fish = {"state": "wait", "spot": sp, "good": true, "t": 999.0}
				_show_bobber(sp.at)
				_find_target()).call_deferred()
	if o.has("learn"):  # learn a technique's whole tree at once (learn=Reading%20animals), for trying it
		var t: String = o.learn.uri_decode()
		if skills.data.techniques.has(t):
			for b in skills.data.techniques[t].branches:
				for sk in skills.data.techniques[t].branches[b]:
					skills.have[t + " › " + sk.skill] = true
		_apply_skills.call_deferred()
	if o.has("give"):  # items to start with, for trying things: give=Birch%20logs*3,Carrot*2
		for g in o.give.uri_decode().split(","):
			var parts: PackedStringArray = g.split("*")
			uses.give(parts[0], "Materials", int(parts[1]) if parts.size() > 1 else 1)
	if o.has("xp"):  # experience to start with, for trying skills: xp=40 gives every technique 40
		for t in skills.techniques():
			skills.gain(t, int(o.xp))
	if o.get("map", "0") == "1":
		_toggle_map.call_deferred()
	cam.position_smoothing_enabled = not o.has("x")
	return not o.is_empty() and not (o.size() == 1 and o.has("newgame"))


## Load the chunks in the ring around the player; forget the rest. Rebuilds drawing and paths.
## Mend one place on the road: what it needs (tool, logs, skill), then it's gone and the road is open.
var road_hits := 0


func _fix_road(d: Dictionary) -> void:
	var i := int(d.dmg)
	var dm: Array = ChunkData.DAMAGE[i]
	if dm[3] == "axe" and Smithy.axe_tier(uses) < 0:
		_say("You need an axe (Bud has one for you)")
		return
	if dm[3] == "Pickaxe" and uses.count("Pickaxe") == 0:
		_say("You need a pickaxe (Ida makes them)")
		return
	if dm[4] != "" and not skills.have.has(dm[4]):
		_say("You need " + dm[4])
		return
	if uses.count("Birch logs") < dm[2]:
		_say("You need %d birch logs" % dm[2])
		return
	if dm[3] != "":  # a few strokes with the axe or the pickaxe
		road_hits += 1
		energy_bar.value -= 3.0
		if road_hits < 3:
			_say("%s (%d of 3)" % [dm[1], road_hits])
			return
		road_hits = 0
	uses.give("Birch logs", "", -dm[2])
	if dm[3] == "axe":
		uses.give("Birch logs", "Materials", 3)
	repaired["road:%d" % i] = true
	world.damage_fixed[i] = true
	for c in world.chunks:
		world.chunks[c].things = world.chunks[c].things.filter(func(t): return not (t.kind == "damage" and int(t.get("dmg", -1)) == i))
	for c in player.path_chunks.duplicate():
		player._drop_chunk_paths(c)
	_load_around(true)
	_say("The road is open past %s" % dm[0].trim_prefix("a ").trim_prefix("the "))
	var lv := skills.gain("Joinery and building", 4)
	if lv != "":
		_say(lv)
	_quest("fixed:%d" % i)
	# mended out of order: skip the steps already done
	for k in 5:
		var cur := int(quests.step.get("Fix the Road", -1))
		if cur >= 0 and world.damage_fixed.has(cur):
			_quest("fixed:%d" % cur)


## The mine (10 Dec 2026): ladders between levels; the lift (as the Stardew elevator, in steps of 5)
## goes to any fifth level you have reached, or back to the surface.
func in_station() -> bool:
	return world.chunk_of(player.cell().x, player.cell().y) == World.STATION_IN


func mine_level() -> int:
	return maxi(0, World.mine_level_at(world.chunk_of(player.cell().x, player.cell().y)))


func _go(p: Vector2) -> void:
	player.pos = p
	player._place()
	for c in player.path_chunks.duplicate():
		player._drop_chunk_paths(c)
	_load_around(true)
	_on_moved()
	cam.reset_smoothing()  # a jump, not a glide


func _to_level(l: int) -> void:
	if l <= 0:
		_go(Vector2(7.0, 32 + 28.6))  # out at the old mine's mouth
		_say("Daylight")
		return
	var c := World.mine_chunk(l)
	_go(Vector2(c.x * N + 16.5, c.y * N + 16.5))
	if l > mine_reached:
		mine_reached = l
		if l % 5 == 0:
			_say("Level %d: the lift will stop here now" % l)
	_say("The mine, level %d" % l)
	var lv := skills.gain("Navigation", 1)
	if lv != "":
		_say(lv)


func _mine_move(what: String) -> void:
	var l := mine_level()
	match what:
		"Climb down":
			_to_level(l + 1)
		"Climb up":
			_to_level(l - 1 if l > 1 else 0)
		"Enter the mine", "Take the lift":
			if mine_reached < 5 and what == "Enter the mine":
				_to_level(1)
				return
			for ch in cook_menu.get_children():
				ch.queue_free()
			var stops: Array = [1] + range(5, mine_reached + 1, 5)
			if l > 0:
				stops = [0] + range(5, mine_reached + 1, 5)
			for s in stops:
				var b := Button.new()
				b.text = "The surface" if s == 0 else "Level %d" % s
				b.custom_minimum_size = Vector2(240, 36)
				b.pressed.connect(func(): cook_menu.visible = false; _to_level(s))
				cook_menu.add_child(b)
			var close := Button.new()
			close.text = "Not now"
			close.pressed.connect(func(): cook_menu.visible = false)
			cook_menu.add_child(close)
			cook_menu.visible = true
			_centre_menu.call_deferred()


func _road_state() -> void:
	var on := quests.step.has("Start") and not quests.is_done("Fix the Road")
	world.damage_fixed = {}
	for k in repaired:
		if String(k).begins_with("road:"):
			world.damage_fixed[int(String(k).trim_prefix("road:"))] = true
	if on != world.road_damage_on:
		world.road_damage_on = on
		world.chunks.clear()  # remake chunks with (or without) the damage


func _load_around(force := false) -> void:
	_road_state()
	var pc := world.chunk_of(player.cell().x, player.cell().y)
	var r := 2 if zoom_i == 0 else 1
	var want: Array = []
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := pc + Vector2i(dx, dy)
			if world.get_chunk(c) != null:
				want.append(c)
	if not force and want == loaded:
		return
	loaded = want
	world.forget_far(want)
	for c in ground_of.keys():
		if not want.has(c):
			ground_of[c].queue_free()
			ground_of.erase(c)
	for c in wild_of.keys():
		if not want.has(c):
			for n in wild_of[c]:
				n.queue_free()
			wild_of.erase(c)
	for n in things_layer.get_children():
		if n != player:
			things_layer.remove_child(n)
			n.queue_free()
	var sorted := want.duplicate()
	sorted.sort_custom(func(a, b): return a.x + a.y < b.x + b.y)
	var all: Array = []
	for c in sorted:
		var ch: ChunkData = world.get_chunk(c)
		if not ground_of.has(c):
			var g := preload("res://scripts/ground.gd").new()
			g.setup(ch, c)
			g.show_grid = show_grid
			grounds.add_child(g)
			ground_of[c] = g
			for p in g.patches():
				build_queue.append(p)
		grounds.move_child(ground_of[c], sorted.find(c))
		if not wild_of.has(c):
			var wl := preload("res://scripts/wild_layer.gd").new()
			wl.setup(ch, c)
			wilds.add_child(wl)
			var nodes := [wl]
			for a in ch.animals:
				var an := preload("res://scripts/animal.gd").new()
				an.setup(a[0], Vector2(c.x * N + a[1] + 0.5, c.y * N + a[2] + 0.5), world, player, hash([c, a[1], a[2]]))
				an.skills = skills
				if repaired.has("down:%s@%d,%d" % [a[0], c.x * N + a[1], c.y * N + a[2]]):
					if a[0] != "researcher":
						an.queue_free()
						continue
					an.knocked = true
				an.injured = a.size() > 3 and a[3] == "injured"
				if an.injured:
					an.hp = 1
				an.bit.connect(func(dmg): energy_bar.value -= dmg; _say("The %s bites! (-%d energy)" % [an.kind, int(dmg)]))
				var key := "%s@%d,%d" % [a[0], c.x * N + a[1], c.y * N + a[2]]
				an.set_meta("key", key)
				if friends.has(key):
					an.tame = true
				fauna.add_child(an)
				nodes.append(an)
			wild_of[c] = nodes
		wilds.move_child(wild_of[c][0], mini(sorted.find(c), wilds.get_child_count() - 1))
		for d in ch.things:
			var gd: Dictionary = d.duplicate()
			gd.x += c.x * N
			gd.y += c.y * N
			var key := "%s@%d,%d" % [gd.name, gd.x, gd.y]
			if repaired.has(key):
				gd.damaged = false
			if gd.kind == "door" and repaired.has("station:outer" if String(gd.name).begins_with("the outer") else "station:inner"):
				gd.name = String(gd.name).replace("(broken)", "(working)")
			gd["glass"] = repaired.has("glass:" + key) or not Town.GOOD_ROAD.has(c)  # the blast broke Good Road's glass
			gd["boxes"] = repaired.has("boxes:" + key)
			gd["shutters"] = repaired.has("shutters:" + key)
			if gd.kind == "dogcircle" and ch.piece == "Crystal":  # your dogs in their circles; the yard's improvements
				var di := DOGNAMES.find(gd.name)
				gd["has_dog"] = di >= 0 and di < dogs.team.size()
				if gd.has_dog:
					gd["mood"] = dogs.team[di].mood
				gd["fence"] = repaired.has("yard:fence@Crystal")
				gd["lights"] = repaired.has("yard:lights@Crystal")
			if gd.name == "compost heap":
				gd["layers"] = compost.layers
				gd["ready"] = int(compost.ready) >= 0 and day >= int(compost.ready)
			if gd.kind == "carcass" and butchered.has("%d,%d" % [gd.x, gd.y]):
				continue
			if gd.kind == "npc" and quests.where(gd.name) != "" and quests.where(gd.name) != ch.piece:
				continue  # someone who is elsewhere just now
			if gd.kind == "npc" and int(quests.step.get("Start", -1)) >= 0:
				gd["pajamas"] = true
			all.append(gd)
		for at in uses.planted:  # crops the player planted
			if world.chunk_of(at.x, at.y) == c:
				all.append(_crop(at, uses.planted[at]))
		for k in snares:  # your snares
			var sp2: PackedStringArray = String(k).split(",")
			var at2 := Vector2i(int(sp2[0]), int(sp2[1]))
			if world.chunk_of(at2.x, at2.y) == c:
				all.append({"kind": "snare", "x": at2.x, "y": at2.y, "w": 1, "d": 1, "h": 0.2, "level": world.level(at2.x, at2.y),
					"name": "your snare", "blocks": false, "hides": false, "damaged": false, "sprite": ""})
		for at in uses.tilled:  # hoed ground waiting for seed
			if world.chunk_of(at.x, at.y) == c and not uses.planted.has(at):
				all.append({"kind": "tilled", "x": at.x, "y": at.y, "w": 1, "d": 1, "h": 0.0, "level": world.level(at.x, at.y),
					"name": "tilled soil", "blocks": false, "hides": false, "damaged": false, "sprite": ""})
	things.clear()
	for d in back_to_front(all):
		var t := preload("res://scripts/thing.gd").new()
		t.setup(d)
		things_layer.add_child(t)
		things.append(t)
	if player.get_parent() == null:
		things_layer.add_child(player)
	player.build_paths(loaded)
	_refresh_plants()


func _crop(at: Vector2i, sp: String) -> Dictionary:
	return {"kind": "plant", "x": at.x, "y": at.y, "w": 1, "d": 1, "h": 0.5, "level": world.level(at.x, at.y),
		"name": PlantUse.SPECIES[sp].name, "blocks": false, "hides": false, "damaged": false,
		"sprite": "pea-mature" if sp == "pea" else "", "sp": sp}


## Stages, rings and counts for every usable plant in view; then what the Use button offers.
func _refresh_plants() -> void:
	for t in things:
		var d: Dictionary = t.data
		if not d.has("sp"):
			continue
		var at := Vector2i(d.x, d.y)
		d.stage = uses.stage(at, d.sp, day)
		d.ring = uses.ring(at, d.sp, day)
		d.left = uses.left(at, d.sp, day) if PlantUse.SPECIES[d.sp].use == "forage" else 0
		d.wet = int(uses.state.get(at, {}).get("watered", -1)) == day
		var hid: String = PlantUse.SPECIES[d.sp].get("hidden", "")
		d.hidden = hid != "" and not skills.have.has(hid)
		t.queue_redraw()
	_find_target()


func _find_target() -> void:
	target = null
	var best := 1.7
	for t in things:
		var d: Dictionary = t.data
		if not d.has("sp"):
			continue
		var at := Vector2i(d.x, d.y)
		var dist := player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5))
		if d.get("hidden", false):
			continue
		if PlantUse.SPECIES[d.sp].use == "mine" and uses.action(at, d.sp, day) == "":
			continue  # rocks aren't for the codex
		if dist < best and (uses.action(at, d.sp, day) != "" or not uses.sampled.has(d.sp)):
			best = dist
			target = t
	var act := ""
	if boat_mode == "sea":  # in Lee's boat: talk to Lee, or fish once you have the rod
		var cl := int(quests.step.get("Closer Look", -1))
		if cl == 2 and fish.is_empty() and uses.count("Fishing rod") > 0:
			target = {"at": Vector2i(int(BOAT_SEA.x) - 2, int(BOAT_SEA.y) - 1), "water": "sea", "open": 9, "boat": true}
			act = "Fish"
		elif fish.is_empty():
			target = null
			act = "Talk"
		if not fish.is_empty():
			act = "Strike!" if fish.state == "bite" else "Reel in"
		use_btn.text = act
		use_btn.visible = act != ""
		sample_btn.visible = false
		seed_btn.visible = false
		return
	for t in things:  # people first: Talk
		var dn: Dictionary = t.data
		if dn.kind == "npc" and player.pos.distance_to(Vector2(dn.x + 0.5, dn.y + 0.5)) < 1.7:
			target = t
			act = "Talk"
			break
	if act == "" and target == null and uses.count("Bow") > 0 and uses.count("Arrows") > 0:  # the bow, at range
		for an in fauna.get_children():
			var dd: float = player.pos.distance_to(an.pos)
			if not an.tame and Animal_HP(an.kind) > 0 and dd >= 1.7 and dd < 12.0:
				target = an
				act = "Aim"
				break
	if act == "" and target == null:  # hunting (owner): the walking stick; capture what's injured
		for an in fauna.get_children():
			if an.knocked and player.pos.distance_to(an.pos) < 1.7 and uses.count("Slapdash cure") > 0 and int(repaired.get("dosed:%s" % an.get_meta("key"), -1)) != day:
				target = an
				act = "Dose"
				break
			if not an.tame and not an.knocked and Animal_HP(an.kind) > 0 and player.pos.distance_to(an.pos) < 1.7:
				target = an
				act = "Capture" if an.injured and not (an.kind in ["wolf", "researcher", "wolverine", "weasel", "raccoon", "monkey", "grimed rabbit"]) else "Strike"
				break
	if act == "" and target == null and skills.has("Reading animals", "Taming"):
		for an in fauna.get_children():
			if not an.tame and an.kind != "frog" and player.pos.distance_to(an.pos) < 2.0:
				target = an
				act = "Befriend" if an.last_visit != day else ""
				break
	if target and target.get_script() == preload("res://scripts/animal.gd") and act == "":
		pass
	elif target and target.get_script() == preload("res://scripts/animal.gd"):
		pass
	elif act == "Talk":
		pass
	elif target:
		act = uses.action(Vector2i(target.data.x, target.data.y), target.data.sp, day)
	else:
		var c := player.cell()
		var sp := uses.seed_in_bag()
		if world.kind(c.x, c.y) == "field" and not uses.planted.has(c) and _plantable(c):
			if not uses.tilled.has(c) and uses.count("Hoe") > 0:  # till first (owner)
				target = c
				act = "Till"
			elif uses.tilled.has(c) and sp != "":
				target = c
				act = "Plant %s" % PlantUse.SPECIES[sp].name
		elif (world.kind(c.x, c.y) == "grass" or world.kind(c.x, c.y) == "snow") and uses.count("Snare") > 0 and not snares.has("%d,%d" % [c.x, c.y]):
			target = c
			act = "Set snare"
	if act == "":  # the mine
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "ladder" and Rect2(d.x - 1.2, d.y - 1.2, d.w + 2.4, d.d + 2.4).has_point(player.pos):
				target = t
				act = {"the old mine": "Enter the mine", "the ladder down": "Climb down", "the ladder up": "Climb up", "the lift": "Take the lift"}[d.name]
				break
	if act == "":  # the broken road
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "damage" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.8:
				target = t
				act = ChunkData.DAMAGE[int(d.dmg)][1]
				break
	if act == "" and skills.has("Joinery and building", "Pegs and joints"):  # mend a house the blast damaged
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "house" and d.damaged and Rect2(d.x - 2, d.y - 2, d.w + 4, d.d + 4).has_point(player.pos):
				target = t
				act = "Repair" if uses.count("Birch logs") >= 3 else ""
				if act == "":
					target = null
				break
	if act == "":  # the windows (owner): glass, storm shutters, window boxes, from a menu with the costs
		for t in things:
			var d: Dictionary = t.data
			if Thing.window_count(d) > 0 and not d.damaged and not (d.get("glass", false) and d.get("shutters", false) and d.get("boxes", false)) \
					and Rect2(d.x - 1.5, d.y - 1.5, d.w + 3, d.d + 3).has_point(player.pos):
				target = t
				act = "Windows"
				break
	if act == "":
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "prop" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.8:
				if d.sprite == "cauldron" or d.sprite == "campfire":
					target = t
					act = "Cook"
				elif d.name == "the shipping chest":
					target = t
					act = "Ship"
				elif d.name.begins_with("an old cache") and not repaired.has("opened@%d,%d" % [d.x, d.y]) and world.level(player.cell().x, player.cell().y) == d.level:
					target = t
					act = "Open"
			elif d.kind == "dogcircle" and place_name() == "Crystal" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.6:
				target = t
				act = "Dog yard"
			elif d.kind == "crate" and d.name == "the station's door" and player.pos.distance_to(Vector2(d.x + 1.0, d.y + 0.5)) < 2.2:
				target = t
				act = "Enter the station"
			elif d.kind == "door" and String(d.name).begins_with("the outer door") and player.pos.distance_to(Vector2(d.x + 1.0, d.y + 0.5)) < 2.0:
				target = t
				act = "Fix the door" if not repaired.has("station:outer") and quests.step.get("Retake the Research Station", -1) == 3 else "Leave the station"
			elif d.kind == "door" and String(d.name).begins_with("the inner door") and not repaired.has("station:inner") and player.pos.distance_to(Vector2(d.x + 1.0, d.y + 0.5)) < 2.0 and quests.step.get("Retake the Research Station", -1) == 3:
				target = t
				act = "Fix the door"
			elif d.kind == "journal" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.6:
				target = t
				act = "Read the journal"
			elif d.kind == "crate" and d.name == "the lab bench" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.0:
				target = t
				act = "Mix the cure"
			elif d.kind == "carcass" and not butchered.has("%d,%d" % [d.x, d.y]) and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.6:
				target = t
				act = "Butcher"
			elif d.kind == "snare" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.4:
				target = t
				act = "Check snare"
			elif d.kind == "crate" and d.name == "smelter" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.2:
				target = t
				act = "Smelt"
			elif d.kind == "crate" and d.name == "the requirements board" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.2:
				target = t
				act = "Read"
			elif d.kind == "crate" and d.name == "compost heap" and Rect2(d.x - 1, d.y - 1, d.w + 2, d.d + 2).has_point(player.pos):
				target = t
				act = "Compost"
			elif d.kind == "crate" and d.name == "ice box" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.8:
				target = t
				act = "Ice box"
			elif d.kind == "crate" and d.name == "anvil" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.2:
				target = t
				act = "Forge"
	if act == "" and fish.is_empty() and (uses.count("Fishing rod") > 0 or skills.has("Edges", "Ice saw")):
		var sp := Fishing.spot(world, player.cell())
		if not sp.is_empty():
			target = sp
			if day % 112 / 28 == 3:  # winter: the water is frozen; with an ice saw, cut blocks for the ice boxes
				act = "Cut ice" if skills.has("Edges", "Ice saw") else ""
			elif uses.count("Fishing rod") > 0:
				act = "Fish"
	if not fish.is_empty():
		act = "Strike!" if fish.state == "bite" else "Reel in"
	seed_btn.visible = target is Vector2i and uses.seeds_in_bag().size() > 1
	seed_btn.text = "Seed ▸"
	use_btn.text = act
	use_btn.visible = act != ""
	sample_btn.visible = target is Node2D and target.get_script() != preload("res://scripts/animal.gd") and target.data.has("sp") and not uses.sampled.has(target.data.sp)


## Only the player's own bed: the western field at Bud's farm (the southern field is off limits).
func _plantable(c: Vector2i) -> bool:
	var ch := world.chunk_of(c.x, c.y)
	var cd: ChunkData = world.get_chunk(ch)
	return cd != null and cd.piece.begins_with("Bud") and c.y - ch.y * N < 27


func _use() -> void:
	if bar.running:  # the second press is the stroke
		bar.strike()
		return
	if target == null or not use_btn.visible:
		return
	if use_btn.text == "Aim" and target is Node2D:
		aim_target = target
		var lvl := int(skills.level.get("Reading animals", 0)) if skills.level is Dictionary else 0
		aim.open(target.kind, player.pos.distance_to(target.pos), target.goal.distance_to(target.pos) > 0.05, lvl)
		return
	if (use_btn.text == "Strike" or use_btn.text == "Capture") and target is Node2D:
		_hunt(target, use_btn.text == "Capture")
		return
	if target is Node2D and target.get_script() == preload("res://scripts/animal.gd"):  # Taming: a visit a day
		target.trust += 1
		target.last_visit = day
		if target.trust >= 3:
			target.tame = true
			friends[target.get_meta("key")] = true
			target.queue_redraw()
			_say("The %s trusts you now" % target.kind)
		else:
			_say("The %s lets you come close (%d of 3 days)" % [target.kind, target.trust])
		var lv := skills.gain("Reading animals", 3)
		if lv != "":
			_say(lv)
		_find_target()
		return
	if use_btn.text == "Mine":  # a swing of the pickaxe (each stroke chips the rock)
		var d: Dictionary = target.data
		var said := uses.use(Vector2i(d.x, d.y), d.sp, day)
		energy_bar.value -= 3.0
		_say(said)
		var lv := skills.gain("Navigation", 1)
		if lv != "":
			_say(lv)
		_refresh_plants()
		return
	if use_btn.text == "Chop":  # chopping is a timing bar: strike in the gold
		bar_mode = "chop"
		bar.start(int(Time.get_ticks_msec()))
		return
	if target is Node2D and target.get("data") and target.data.get("kind", "") == "damage":
		_fix_road(target.data)
		return
	if use_btn.text == "Repair":  # three birch logs: new boards, the hole patched, the windows unboarded
		var d: Dictionary = target.data
		uses.give("Birch logs", "", -3)
		repaired["%s@%d,%d" % [d.name, d.x, d.y]] = true
		d.damaged = false
		target.queue_redraw()
		energy_bar.value -= 5.0
		_say("You mend %s" % d.name)
		var lv := skills.gain("Joinery and building", 5)
		if lv != "":
			_say(lv)
		_find_target()
		return
	if use_btn.text == "Windows":
		win_target = target
		var d: Dictionary = target.data
		var n := Thing.window_count(d)
		var ch: Array = []
		if not d.get("glass", false):
			ch.append(["Replace the glass: %d pane%s of window glass" % [n, "" if n == 1 else "s"], "win:glass"])
		else:
			if not d.get("shutters", false):
				ch.append(["Storm shutters: %d birch logs (gales can't break the glass)" % (2 * n), "win:shutters"])
			if not d.get("boxes", false):
				ch.append(["Window boxes: %d birch logs, %d soil, %d seed packets" % [n, n, n], "win:boxes"])
		ch.append(["Not now", ""])
		talk.say([["", "%s: %d window%s%s." % [d.name, n, "" if n == 1 else "s", ", glazed" if d.get("glass", false) else ", the glass broken"]]], ch)
		return
	if use_btn.text == "Open":  # a cache left on a ledge: money, seeds or charcoal wood, once
		var d: Dictionary = target.data
		repaired["opened@%d,%d" % [d.x, d.y]] = true
		var r := RandomNumberGenerator.new()
		r.seed = hash([d.x, d.y])
		var roll := r.randi_range(0, 2)
		if roll == 0:
			var m := r.randi_range(60, 180)
			money += m
			_say("The cache holds $ %d in old coins" % m)
		elif roll == 1:
			var sp: String = ["romanesco", "celeriac", "cauliflower"][r.randi_range(0, 2)]
			uses.give(PlantUse.SPECIES[sp].seed, "Crops and forage", 3)
			_say("The cache holds 3 %s" % PlantUse.SPECIES[sp].seed.to_lower())
		else:
			uses.give("Birch logs", "Materials", 4)
			_say("The cache holds 4 dry birch logs")
		var lv := skills.gain("Knots and rope", 3)
		if lv != "":
			_say(lv)
		_find_target()
		return
	if use_btn.text == "Ship":
		var n := Economy.ship_all(uses, shipping, skills)
		_say(("%d things in the chest: paid tonight" % n) if n > 0 else "Nothing to sell")
		_find_target()
		return
	if use_btn.text == "Cook":
		_open_cook_menu()
		return
	if use_btn.text == "Talk" and boat_mode == "sea":
		_lee_in_boat()
		return
	if use_btn.text == "Talk":
		var who: String = target.data.name
		quests.day_now = day
		quests.seed_in_bag = uses.count(Quests.seed_stock(day)) > 0
		quests.bud_gift = ""
		for it in uses.bag:  # the first thing Bud likes or loves, for Make It Up to Bud
			if people.reaction("Bud Early", it.n) in ["liked", "loved"]:
				quests.bud_gift = it.n
				break
		var said: Array = quests.talk(who)
		people.chat(who, day)
		var ch: Array = said[1].duplicate()
		if who == "Ken Nell":  # Ken's menu depends on your team: puppies, food, meat, training, gear
			ch = _ken_menu()
		talking = who
		if int(quests.step.get("Start", -1)) < 0:  # favours (profession side quests)
			var fv: Array = []
			var from := favours.delivery_for(who, uses)
			if from != "":
				var fo: Dictionary = favours.open[from]
				fv.append([("Give %s from %s" % [String(favours.any_in_bag(fo, uses)).to_lower(), from]) if fo.has("any") else ("Deliver the %s" % String(fo.carry).to_lower()), "fdeliver:" + from])
			if favours.ready(who, uses):
				fv.append(["Here's what you asked for", "fdone"])
			elif favours.open.has(who) and favours.open[who].kind == "Gift advice":
				var ab: String = favours.open[who].about
				var lv2: Array = people.learned(ab, "loved")
				if not lv2.is_empty():
					fv.append(["Tell them: %s loves %s" % [ab, String(lv2[0]).to_lower()], "fadvice"])
			elif favours.can_ask(who, day):
				fv.append(["Anything I can do for you?", "fask"])
			if not fv.is_empty():
				if ch.is_empty():
					ch = fv + [["Goodbye", ""]]
				elif ch[-1][0] == "Goodbye" or ch[-1][0] == "Not now":
					ch = ch.slice(0, ch.size() - 1) + fv + [ch[-1]]
		var menu: bool = not ch.is_empty() and ch[-1][0] == "Goodbye"  # a shop or wants menu: a gift fits in it
		if (ch.is_empty() or menu) and people.can_gift(who, day) and not people.giftable(uses).is_empty() and int(quests.step.get("Start", -1)) < 0:
			ch = ch.filter(func(c): return c[1] != "") + [["Give a gift", "gift:" + who], ["Goodbye", ""]]
		talk.say(said[0], ch)
		if who == "Bud Early" and not quests.step.has("Budding Friendship") and quests.step.has("Start"):
			_say(quests.start("Budding Friendship"))  # "If you have a second, come to the farm"
			if not int(quests.step.get("Start", -1)) >= 0:  # met at the farm: his lines and the kit now
				var again: Array = quests.talk(who)
				talk.say(again[0], again[1])
		var rep_before := int(quests.step.get("Capital Idea", -1))
		if who != "Bud Early" or int(quests.step.get("Budding Friendship", -1)) != 0:
			_quest("talk:" + who)
		if rep_before == 1 and quests.is_done("Capital Idea"):
			money += 500
			_say("Lee pays you $ 500")
		return
	if use_btn.text in ["Enter the mine", "Climb down", "Climb up", "Take the lift"]:
		_mine_move(use_btn.text)
		return
	if use_btn.text == "Enter the station":
		_go(Vector2(World.STATION_IN.x * N + 22.0, World.STATION_IN.y * N + 29.5))
		_quest("inside")
		_say("Inside the Research Station. Lights flicker. Something moves in the living room.")
		return
	if use_btn.text == "Leave the station":
		var st := world.station
		_go(Vector2(st.x * N + 16.0, st.y * N + 22.5))
		_say("Out into the cold")
		return
	if use_btn.text == "Fix the door":  # with the survivors' help (owner: anyone not Grimed helps)
		var d: Dictionary = target.data
		if uses.count("Iron bars") < 2 or uses.count("Copper ore") < 3:
			_say("The door needs 2 iron bars and 3 copper ore (wiring)")
			return
		uses.give("Iron bars", "", -2)
		uses.give("Copper ore", "", -3)
		repaired["station:outer" if String(d.name).begins_with("the outer") else "station:inner"] = true
		_say("Ty holds the light; you fix the %s. It seals." % ("outer door" if String(d.name).begins_with("the outer") else "inner door"))
		_station_check()
		return
	if use_btn.text == "Read the journal":
		var d: Dictionary = target.data
		var k := int(String(d.name).trim_prefix("journal ")) - 1
		repaired["journal:%d" % k] = true
		talk.say([["", ChunkData.JOURNALS[k]]])
		if k >= 4 and not quests.step.has("Remediation"):
			_say(quests.start("Remediation"))
		return
	if use_btn.text == "Mix the cure":  # the slapdash cure (owner): a stopgap, taken every day
		if uses.count("Coal") < 1 or uses.count("Wild blueberries") < 2 or uses.count("Ice block") < 1:
			_say("The slapdash cure: 1 coal (charcoal), 2 wild blueberries, 1 ice block to keep it cold")
			return
		uses.give("Coal", "", -1)
		uses.give("Wild blueberries", "", -2)
		uses.give("Ice block", "", -1)
		uses.give("Slapdash cure", "Materials", 2)
		_say("Two doses of the slapdash cure. Petra: \"Every day. Don't miss one.\"")
		_quest("slapdash")
		return
	if use_btn.text == "Dose":
		var an: Node2D = target
		uses.give("Slapdash cure", "", -1)
		repaired["dosed:%s" % an.get_meta("key")] = day
		_say("You give the researcher a dose. Their breathing settles.")
		_station_check()
		return
	if use_btn.text == "Butcher":  # what a predator left: rancid meat for the dogs
		var d: Dictionary = target.data
		butchered["%d,%d" % [d.x, d.y]] = true
		uses.give("Rancid meat", "Food", 3)
		_say("What the wolves left: 3 rancid meat (dog food)")
		_load_around(true)
		return
	if use_btn.text == "Check snare":
		var d: Dictionary = target.data
		var k := "%d,%d" % [d.x, d.y]
		if int(snares.get(k, day)) < day and absi(hash([k, day])) % 100 < 45:
			uses.give("Meat", "Food", 1)
			_say("A rabbit in the snare: 1 meat. You reset it.")
		else:
			_say("Nothing yet. (A snare is checked the next day.)")
		snares[k] = day
		return
	if use_btn.text == "Dog yard":
		var ch: Array = []
		if not dogs.team.is_empty():
			ch.append(["Feed the dogs from your bag (slop, meat, fish)", "yard:feed"])
		if not repaired.has("yard:fence@Crystal"):
			ch.append(["Fence the yard: 30 birch logs", "yard:fence"])
		if not repaired.has("yard:lights@Crystal"):
			ch.append(["Twinkly lights: 2 window glass, 6 copper ore", "yard:lights"])
		ch.append(["Not now", ""])
		var tm: Array = dogs.team.map(func(d): return "%s %d HP, %s" % [d.name, d.hp, d.mood])
		talk.say([["", "Ken's dog yard. Your team: " + (", ".join(tm) if tm else "none yet (Ken sells puppies)") + "."]], ch)
		return
	if use_btn.text == "Smelt":  # Ruby's smelter: iron ore and coal into iron bars (the summer passage wants 50)
		var why := Smithy.smelt_blocked(uses)
		if why != "":
			_say("To smelt an iron bar: " + why)
			return
		Smithy.smelt(uses)
		energy_bar.value -= 3.0
		_say("You smelt an iron bar (%d in your bag)" % uses.count("Iron bars"))
		var lv := skills.gain("Fire and heat", 2)
		if lv != "":
			_say(lv)
		return
	if use_btn.text == "Read":  # the summer passage gate's board (owner: requirements clearly listed)
		var ch: Array = []
		if not dogs.passage.gate:
			ch.append(["Open the gate and bridge the crevasses (200 birch logs, 100 oak logs, 50 iron bars, 5 starmetal)", "opengate"])
		else:
			ch.append(["Cross the summer passage", "cross"])
		ch.append(["Not now", ""])
		talk.say([["", "THE SUMMER PASSAGE. To open the gate, bring:"],
			["", "Lumber: 200 birch logs. Hardwood: 100 oak, from Acorn. Iron: 50 bars and starmetal: 5, from Ruby."],
			["", "Open from Spring 20 to Fall 10. To cross: a dog sled, a harness for each dog, at least 4 dogs of 200 HP or more (8 recommended), crampons and ice axes for the wall. Booties, wax, warm clothes and food: as much as you can carry. Cross at your own risk."]], ch)
		return
	if use_btn.text == "Compost":
		_compost_menu()
		return
	if use_btn.text == "Ice box":
		_open_icebox(target.data)
		return
	if use_btn.text == "Cut ice":
		uses.give("Ice block", "Materials", 2)
		energy_bar.value -= 3.0
		_say("You saw two blocks from the ice (they melt in a day out of a box)")
		var lv := skills.gain("Edges", 2)
		if lv != "":
			_say(lv)
		return
	if use_btn.text == "Forge":
		_open_forge_menu()
		return
	if use_btn.text == "Fish":  # cast: a timing bar; a good cast reaches better water
		fish = {"state": "cast", "spot": target}
		bar_mode = "cast"
		bar.start(int(Time.get_ticks_msec()))
		return
	if not fish.is_empty():
		_fish_press()
		return
	var said := ""
	var kind := ""
	if target is Vector2i and use_btn.text == "Set snare":
		snares["%d,%d" % [target.x, target.y]] = day
		uses.give("Snare", "", -1)
		_say("Snare set. Check it tomorrow.")
		_load_around(true)
		return
	if target is Vector2i and use_btn.text == "Till":
		_say(uses.till(target, randf()))
		energy_bar.value -= 2.0
		_load_around(true)
		return
	if target is Vector2i:
		said = uses.plant(target, day)
		kind = "plant"
		if said.begins_with("Planted"):
			_quest("planted")
		_load_around(true)
	else:
		var d: Dictionary = target.data
		var at := Vector2i(d.x, d.y)
		kind = PlantUse.SPECIES[d.sp].use
		var row: Array = []
		if uses.planted.has(at):  # a sweep: the ripe crops either side in the same row
			for dir in [-1, 1]:
				var x: int = at.x + dir
				while uses.planted.get(Vector2i(x, at.y), "") == d.sp:
					row.append(Vector2i(x, at.y))
					x += dir
		var was_crop := uses.planted.has(at)
		said = uses.use(at, d.sp, day, row)
		if was_crop and not uses.planted.has(at):
			_load_around(true)  # one-time crops leave bare soil
	energy_bar.value -= PlantUse.ENERGY.get(kind, 1.0)
	var lv := skills.gain("Growing", 2 if kind != "plant" else 3)
	var reach := Smithy.can_reach(uses) + (2 if skills.has("Growing", "Watering can") else 0)  # crops in a row
	if said == "Watered" and reach > 1 and target is Node2D:
		var at0 := Vector2i(target.data.x, target.data.y)
		var n := 1
		for k in range(1, reach):
			for dx in [-k, k]:
				var nb := at0 + Vector2i(dx, 0)
				if n < reach and uses.planted.has(nb) and uses.action(nb, uses.planted[nb], day) == "Water":
					uses.use(nb, uses.planted[nb], day)
					n += 1
		said = "Watered %d" % n
	_say(said if lv == "" else lv)
	_refresh_plants()


func _stroke(good: bool) -> void:
	if bar_mode == "cook":
		_cooked(cook_recipe, good)
		return
	if bar_mode == "forge":
		if good:
			money -= Smithy.make(forge_work, uses, true)
			_say("You forge a %s" % forge_work[0].to_lower())
			var lv := skills.gain("Fire and heat", 5)
			if lv != "":
				_say(lv)
		else:
			_say("The iron cooled too soon: try again")
		energy_bar.value -= 4.0
		return
	if bar_mode == "cast":
		fish.good = good
		fish.state = "wait"
		var near_sign := false
		for an in fauna.get_children():
			if (an.kind == "gull" or an.kind == "heron") and an.pos.distance_to(Vector2(fish.spot.at) + Vector2(0.5, 0.5)) < 5.0:
				near_sign = true
		fish.t = fish_rng.randf_range(2.0, 6.0) * (0.5 if near_sign else 1.0) * (0.7 if fish.spot.get("boat", false) else 1.0)
		_show_bobber(fish.spot.at)
		_say("A fine cast" if good else "A short cast")
		energy_bar.value -= 0.5
		_find_target()
		return
	if bar_mode == "reel":
		var water: String = fish.spot.water
		var got := Fishing.bite(water, day, fmod(minutes / 60.0, 24.0), fish_rng, fish.good, fish.spot.get("boat", false))
		_end_fishing()
		if good and got != "":
			uses.give(got, "Fish", 1)
			_say("Caught a %s!" % got.to_lower())
			_quest("fished")
			var lv := skills.gain("Reading animals", 3)
			var lk := skills.gain("Knots and rope", 1)
			if lv != "" or lk != "":
				_say(lv if lv != "" else lk)
		else:
			_say("It slipped the hook")
		return
	if not (target is Node2D):
		return
	var d: Dictionary = target.data
	energy_bar.value -= PlantUse.ENERGY.cut
	if not good:
		_say("A glancing blow")
		return
	var said := uses.use(Vector2i(d.x, d.y), d.sp, day)
	var lv := skills.gain("Edges", 3)
	_say(said if lv == "" else lv)
	_refresh_plants()


## The cook menu: one button per recipe you have the ingredients for.
func _open_cook_menu() -> void:
	for c in cook_menu.get_children():
		c.queue_free()
	var any := false
	for r in Economy.RECIPES:
		if Economy.pick(r, uses).is_empty() or (Economy.ARCTIC.has(r[0]) and not arctic_learned):
			continue
		any = true
		var b := Button.new()
		b.text = "%s (+%d energy)" % [r[0], r[2]]
		b.custom_minimum_size = Vector2(240, 36)
		b.pressed.connect(func():
			cook_menu.visible = false
			if skills.has("Measuring and mixing", "Standard measures"):  # from the card: always well cooked
				_cooked(r, true)
			else:
				bar_mode = "cook"
				cook_recipe = r
				bar.start(int(Time.get_ticks_msec())))
		cook_menu.add_child(b)
	var close := Button.new()
	close.text = "Not now"
	close.pressed.connect(func(): cook_menu.visible = false)
	cook_menu.add_child(close)
	cook_menu.visible = true
	_centre_menu.call_deferred()
	if not any:
		cook_menu.visible = false
		_say("Nothing to cook: try a fish, or carrots and a parsnip")


## Ida's anvil: what she can forge for you, and what you can forge yourself (with Forge heat).
func _open_forge_menu() -> void:
	for c in cook_menu.get_children():
		c.queue_free()
	for w in Smithy.WORK:
		for self_made in [false, true]:
			var why := Smithy.blocked(w, uses, money, skills, self_made)
			if why == "you have it":
				continue
			var b := Button.new()
			var cost: int = w[3] if self_made else w[2]
			b.text = "%s %s: $ %d + %d logs%s" % [w[0], "(forge it yourself)" if self_made else "(Ida)", cost, w[4], "" if why == "" else "  (" + why + ")"]
			b.tooltip_text = w[6]
			b.disabled = why != ""
			b.custom_minimum_size = Vector2(420, 34)
			b.pressed.connect(func():
				cook_menu.visible = false
				if self_made:  # your own work: the heat on a timing bar
					bar_mode = "forge"
					forge_work = w
					bar.start(int(Time.get_ticks_msec()))
				else:
					money -= Smithy.make(w, uses, false)
					_say("Ida forges you a %s" % w[0].to_lower()))
			cook_menu.add_child(b)
	# Glassblowing (Fire and heat): window glass at the forge, from glass sand (Carrie knows a man) and coal
	var gb := Button.new()
	var gwhy := Smithy.glass_blocked(uses, skills)
	gb.text = "Window glass (blow it yourself): %d glass sand + %d coal%s" % [Smithy.GLASS[0], Smithy.GLASS[1], "" if gwhy == "" else "  (" + gwhy + ")"]
	gb.disabled = gwhy != ""
	gb.custom_minimum_size = Vector2(420, 34)
	gb.pressed.connect(func():
		cook_menu.visible = false
		Smithy.blow_glass(uses)
		energy_bar.value -= 4.0
		_say("You blow a pane of window glass (worth $ 100 at Dale's)")
		var lv := skills.gain("Fire and heat", 3)
		if lv != "":
			_say(lv))
	cook_menu.add_child(gb)
	var close := Button.new()
	close.text = "Not now"
	close.pressed.connect(func(): cook_menu.visible = false)
	cook_menu.add_child(close)
	cook_menu.visible = true
	_centre_menu.call_deferred()


## Each night: food in the bag ages; ice boxes keep theirs while their ice lasts, and the ice melts.
func _food_night() -> void:
	var gone := Icebox.age(uses.bag)
	for k in iceboxes:
		gone += Icebox.night(iceboxes[k])
	if not gone.is_empty():
		_say("Spoiled overnight: " + ", ".join(gone).to_lower())


func _open_icebox(d: Dictionary) -> void:
	var key := "%d,%d" % [d.x, d.y]
	if not iceboxes.has(key):
		iceboxes[key] = Icebox.make()
	var box: Dictionary = iceboxes[key]
	for c in cook_menu.get_children():
		c.queue_free()
	var tier: Array = Icebox.TIERS[int(box.tier)]
	var head := Label.new()
	var n := 0
	for it in box.items:
		n += int(it.c)
	head.text = "%s · %d of %d places used · %s" % [tier[0], box.items.size(), tier[1],
		("cold for %d more day%s" % [int(box.ice), "" if int(box.ice) == 1 else "s"]) if float(box.ice) > 0.0 else "no ice: food is ageing"]
	head.add_theme_color_override("font_color", Color("ffd27a"))
	cook_menu.add_child(head)
	if box.items:
		var inside := Label.new()
		inside.text = ", ".join(box.items.map(func(it): return "%s x%d (%d days)" % [it.n, it.c, it.left]))
		inside.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inside.custom_minimum_size = Vector2(420, 0)
		inside.add_theme_font_size_override("font_size", 12)
		cook_menu.add_child(inside)
	var opts: Array = [
		["Put food in", func(): _say("%d put in the ice box" % Icebox.put_in(box, uses)), ""],
		["Take everything out", func(): _say("%d taken out" % Icebox.take_out(box, uses)), "" if box.items else "empty"],
		["Add an ice block (%d days)" % tier[2], func():
			var why := Icebox.add_ice(box, uses)
			_say("The box is cold" if why == "" else why.capitalize()), "" if uses.count("Ice block") > 0 else "no ice block"],
		["Buy an ice block from Bon ($ %d)" % Icebox.ICE_PRICE, func():
			money -= Icebox.ICE_PRICE
			uses.give("Ice block", "Materials", 1)
			_say("Bon hands you a block of lake ice"), "" if money >= Icebox.ICE_PRICE else "$ %d" % Icebox.ICE_PRICE],
	]
	var up := Icebox.upgrade_blocked(box, uses, money, skills)
	if up != "the best there is":
		var nx: Array = Icebox.TIERS[int(box.tier) + 1]
		opts.append(["Upgrade to a %s ($ %d + %d logs: %d places, ice lasts %d days)" % [nx[0].to_lower(), nx[3], nx[4], nx[1], nx[2]], func():
			money -= nx[3]
			uses.give("Birch logs", "", -nx[4])
			box.tier = int(box.tier) + 1
			_say("Now a %s" % nx[0].to_lower())
			var lv := skills.gain("Joinery and building", 4)
			if lv != "":
				_say(lv), up])
	for o in opts:
		var b := Button.new()
		b.text = o[0] + ("" if o[2] == "" else "  (" + o[2] + ")")
		b.disabled = o[2] != ""
		b.custom_minimum_size = Vector2(440, 34)
		var f: Callable = o[1]
		b.pressed.connect(func(): f.call(); _open_icebox(d))
		cook_menu.add_child(b)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): cook_menu.visible = false)
	cook_menu.add_child(close)
	cook_menu.visible = true
	_centre_menu.call_deferred()


## Choosing a gift: everything that isn't a tool or seed.
func _gift_menu(who: String) -> void:
	for c in cook_menu.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = "A gift for %s (%d hearts)" % [who, people.hearts(who)]
	head.add_theme_color_override("font_color", Color("ffd27a"))
	cook_menu.add_child(head)
	for item in people.giftable(uses):
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(320, 32)
		b.pressed.connect(func():
			cook_menu.visible = false
			uses.give(item, "", -1)
			var r := people.give(who, item, day)
			talk.say([[who, r[1]]])
			_say("%s: +%d friendship" % [who, r[0]])
			var lv := skills.gain("Bargaining and reading people", 1)
			if lv != "":
				_say(lv))
		cook_menu.add_child(b)
	var close := Button.new()
	close.text = "Not now"
	close.pressed.connect(func(): cook_menu.visible = false)
	cook_menu.add_child(close)
	cook_menu.visible = true
	_centre_menu.call_deferred()


func _centre_menu() -> void:  # the menu in the middle of the screen, on a dark panel
	cook_menu.reset_size()
	cook_menu.position = (get_viewport().get_visible_rect().size - cook_menu.size) / 2.0


func _cooked(r: Array, well: bool) -> void:
	var dish := Economy.cook(r, uses, well)
	if dish != "":
		_say("Cooked: " + dish.to_lower())
		energy_bar.value -= 1.0
		for t in ["Fire and heat", "Measuring and mixing"]:
			var lv := skills.gain(t, 2)
			if lv != "":
				_say(lv)
	_find_target()


func _fish_press() -> void:
	if fish.state == "bite":  # struck in time: now reel it in
		fish.state = "reel"
		bar_mode = "reel"
		bar.period = 0.8  # a fish fights: the marker runs faster
		bar.start(int(Time.get_ticks_msec()))
	elif fish.state == "wait":  # pulled in too soon
		_end_fishing()
		_say("You reel in an empty line")


func _show_bobber(at: Vector2i) -> void:
	bobber.position = Iso.to_screen(at.x + 0.5, at.y + 0.5, -0.1)
	bobber.visible = true
	bobber.queue_redraw()


func _end_fishing() -> void:
	fish = {}
	bobber.visible = false
	bar.period = 1.1
	_find_target()


func _fish_tick(delta: float) -> void:
	if fish.is_empty():
		return
	if player.pos.distance_to(Vector2(fish.spot.at) + Vector2(0.5, 0.5)) > Fishing.REACH + 1.5:
		_end_fishing()  # walked away: the line comes in
		return
	if fish.state == "wait":
		fish.t -= delta
		bobber.position.y = Iso.to_screen(fish.spot.at.x + 0.5, fish.spot.at.y + 0.5, -0.1).y + sin(Time.get_ticks_msec() / 300.0) * 1.5
		bobber.queue_redraw()
		if fish.t <= 0.0:
			fish.state = "bite"
			fish.t = 1.2  # strike within this
			bobber.position.y += 5.0  # the float dips under
			_say("A bite! Strike!")
			_find_target()
	elif fish.state == "bite":
		fish.t -= delta
		if fish.t <= 0.0:
			_end_fishing()
			_say("It got away")


func _sample() -> void:
	if target is Node2D and target.get("data") and target.data.has("sp"):
		_say(uses.sample(target.data.sp))
		var lv := skills.gain("Growing", 1)
		if lv != "":
			_say(lv)
		energy_bar.value -= PlantUse.ENERGY.sample
		_refresh_plants()


func _say(text: String) -> void:
	if text != "":
		toast.text = text
		toast.modulate.a = 1.0
		toast_t = 2.0


func _hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	# Layout as in Euclid (owner, 9 Dec 2026): the minimap upper left, health and energy upper right
	# with the clock under them.
	minimap.world = world
	minimap.position = Vector2(12, 12)
	minimap.tapped.connect(_toggle_map)
	root.add_child(minimap)
	info = Label.new()
	info.position = Vector2(12, 12 + minimap.custom_minimum_size.y + 4)
	info.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.7))
	info.add_theme_font_size_override("font_size", 11)
	root.add_child(info)
	for i in 2:  # health and energy (agreed: the player has health and gets tired)
		var bar := ProgressBar.new()
		bar.value = 100 if i == 0 else 80
		bar.show_percentage = false
		bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		bar.position = Vector2(-212, 16 + i * 22)
		bar.size = Vector2(196, 16)
		bar.modulate = Color("d9534f") if i == 0 else Color("e6b54a")
		root.add_child(bar)
		if i == 1:
			energy_bar = bar
	clock_label = Label.new()
	clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_label.position = Vector2(-250, 60)
	clock_label.size = Vector2(234, 20)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.add_theme_color_override("font_color", Color("fff3d6"))
	root.add_child(clock_label)
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(-90, 84)
	fps_label.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.6))
	root.add_child(fps_label)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position = Vector2(30, -170)
	stick.changed.connect(func(v): stick_v = v)
	root.add_child(stick)
	var zoom_box := VBoxContainer.new()
	zoom_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	zoom_box.position = Vector2(-70, -60)
	for s in ["+", "−"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(48, 48)
		b.pressed.connect(func(): _zoom(1 if s == "+" else -1))
		zoom_box.add_child(b)
	root.add_child(zoom_box)
	var bar_box := HBoxContainer.new()
	bar_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bar_box.position = Vector2(-470, -80)
	bar_box.alignment = BoxContainer.ALIGNMENT_END
	bar_box.size = Vector2(450, 48)
	for b in [seed_btn, sample_btn, use_btn]:  # Use names the action (Forage, Harvest, Chop, Plant ...)
		b.custom_minimum_size = Vector2(110, 48)
		b.visible = false
		bar_box.add_child(b)
	sample_btn.text = "Take a sample"
	use_btn.add_theme_color_override("font_color", Color("ffd27a"))
	use_btn.pressed.connect(_use)
	seed_btn.pressed.connect(func(): uses.next_seed(); _find_target())
	sample_btn.pressed.connect(_sample)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2(-200, 70)
	toast.size = Vector2(400, 30)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 18)
	toast.add_theme_color_override("font_color", Color("fff3d6"))
	toast.add_theme_color_override("font_outline_color", Color("120c06"))
	toast.add_theme_constant_override("outline_size", 4)
	toast.modulate.a = 0.0
	root.add_child(toast)
	# rain: short streaks falling across the whole screen (snow: slow white flakes)
	rain.amount = 260
	rain.lifetime = 1.2
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(900, 10)
	rain.position = Vector2(640, -20)
	rain.direction = Vector2(0.1, 1)
	rain.initial_velocity_min = 300
	rain.initial_velocity_max = 420
	rain.emitting = false
	var streak := Image.create(2, 14, false, Image.FORMAT_RGBA8)
	for yy in 14:
		for xx in 2:
			streak.set_pixel(xx, yy, Color(1, 1, 1, float(yy) / 14.0))
	rain.texture = ImageTexture.create_from_image(streak)
	rain.particle_flag_align_y = true
	root.add_child(rain)
	cook_menu.visible = false
	root.add_child(cook_menu)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.position = Vector2(-150, -150)
	bar.struck.connect(_stroke)
	root.add_child(bar)
	var sv := Button.new()  # the Saves screen (Esc on a keyboard)
	sv.text = "Saves"
	sv.custom_minimum_size = Vector2(72, 48)
	sv.pressed.connect(_open_saves)
	bar_box.add_child(sv)
	quest_label.position = Vector2(12, 12 + minimap.custom_minimum_size.y + 22)
	quest_label.add_theme_color_override("font_color", Color("ffd27a"))
	quest_label.add_theme_font_size_override("font_size", 13)
	root.add_child(quest_label)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	for s in ["Map", "Bag"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(72, 48)
		b.pressed.connect(_toggle_map if s == "Map" else func(): bag.toggle(); _quest("bag"))
		bar_box.add_child(b)
	root.add_child(bar_box)
	horizon.set_anchors_preset(Control.PRESET_FULL_RECT)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizon.visible = false
	horizon.draw.connect(_draw_horizon)
	root.add_child(horizon)
	root.add_child(flash)  # over everything


## What learned skills change (the ones marked * in Bag › Skills).
## A patch on the cape for each technique you've learned a skill in (docs/mechanics.md).
const PATCH := {"Knots and rope": Color("c8b89a"), "Edges": Color("b8c0c8"), "Fire and heat": Color("e0703a"),
	"Weather reading": Color("8ab8e0"), "Navigation": Color("ffd27a"), "Reading animals": Color("a07a4a"),
	"Preserving food": Color("6aa0a0"), "Measuring and mixing": Color("c8a0e0"), "Joinery and building": Color("8a6a46"),
	"Mending and stitching": Color("e0a0b0"), "Growing": Color("6fa046"), "Rhythm and performance": Color("d9534f"),
	"Bargaining and reading people": Color("d4a73a"), "Grime handling": Color("43d6c8")}


func _apply_skills() -> void:
	player.patches = []
	for t in PATCH:
		for h in skills.have:
			if String(h).begins_with(t + " › "):
				player.patches.append(PATCH[t])
				break
	player.queue_redraw()
	var climb := skills.has("Knots and rope", "Climbing rope")
	if climb != world.climb:  # the walking graph changes: rebuild it
		world.climb = climb
		for c in player.path_chunks.duplicate():
			player._drop_chunk_paths(c)
		player.build_paths(loaded)
	uses.edge_bonus = 1 if skills.has("Edges", "Strop and hone") else 0
	for an in fauna.get_children():
		an.queue_redraw()
	_on_moved()


## Morning: the sky for today, and what Weather reading lets you see ahead.
func _weather_morning() -> void:
	var w := Weather.of(day)
	rain.emitting = w.rain or w.snow
	rain.color = Color(0.95, 0.97, 1.0, 0.9) if w.snow else Color(0.7, 0.8, 0.95, 0.55)
	rain.gravity = Vector2(30, 120) if w.snow else Vector2(120, 900)
	rain.scale_amount_min = 0.35 if w.snow else 1.0
	rain.scale_amount_max = 0.5 if w.snow else 1.3
	rain.initial_velocity_min = 40.0 if w.snow else 300.0
	rain.initial_velocity_max = 70.0 if w.snow else 420.0
	rain.lifetime = 6.0 if w.snow else 1.2
	var lines: Array = ["Today: " + Weather.say(day)]
	if skills.has("Weather reading", "Clouds"):
		lines.append("tomorrow " + Weather.say(day + 1))
	if skills.has("Weather reading", "Red skies and halos"):
		lines.append("the day after " + Weather.say(day + 2))
	if skills.has("Weather reading", "Frost hollows"):
		for k in range(1, 4):
			if Weather.of(day + k).frost and not w.frost:
				lines.append("frost in %d day%s" % [k, "" if k == 1 else "s"])
				break
	_say(" · ".join(lines))
	var lv := skills.gain("Weather reading", 2)
	if lv != "":
		_say(lv)


func place_name() -> String:
	var c := player.cell()
	var cd: ChunkData = world.get_chunk(world.chunk_of(c.x, c.y))
	return cd.piece if cd else "the road"


func _open_saves() -> void:
	shot = get_viewport().get_texture().get_image()
	saves.show_screen(true)


func _load_slot(slot: String) -> void:
	var d := Save.read(slot)
	if d.is_empty():
		return
	Save.unpack(self, d)
	player._place()
	_apply_skills()
	_load_around(true)
	_on_moved()
	_say("Loaded " + ("the autosave" if slot == "auto" else "slot " + slot))


## Bud's starter things (Budding Friendship gives them in the story; shared views and tests get them now).
func _give_kit(rod: bool) -> void:
	uses.give("Axe", "Tools", 1)
	uses.give("Hoe", "Tools", 1)
	uses.give("Carrot seeds", "Crops and forage", 6)
	uses.give("Pea seeds", "Crops and forage", 3)
	for sp in ["parsnip", "kohlrabi", "celeriac", "cauliflower", "broccoli", "romanesco"]:  # Bud's seed box
		uses.give(PlantUse.SPECIES[sp].seed, "Crops and forage", 2)
	uses.give("Watering can", "Tools", 1)
	if rod:
		uses.give("Fishing rod", "Tools", 1)


## A new game: the night of the explosion (docs/story.md, Main Story). You wake in your home on the
## waterfront at half past midnight; white light, glass, darkness; Bud Early comes to help.
func _new_game() -> void:
	day = 0
	minutes = 24.5 * 60.0
	player.pos = Vector2(5.5, 21.5)
	player._place()
	start_cell = player.cell()
	_say(quests.start("Start"))
	flash.color = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(flash, "color", Color(1, 1, 1, 0), 0.6)
	tw.tween_property(flash, "color", Color(0, 0, 0, 0.95), 0.4)
	tw.tween_interval(1.2)
	tw.tween_property(flash, "color", Color(0, 0, 0, 0), 1.5)
	tw.tween_callback(func(): talk.say([["", "White light. Glass everywhere. Then darkness."],
		["Bud Early", "%s! %s, can you hear me? It's Bud. Don't move too fast, there's glass all over you." % [quests.PLAYER, quests.PLAYER]],
		["Bud Early", "Something blew, out over the sea. The whole town's down on the shore. Come on, slowly. Can you walk?"]]))


func _quest(e: String) -> void:
	for line in quests.event(e):
		if line != "":
			_say(line)
	_update_tracker()


func _update_tracker() -> void:
	quest_label.text = quests.tracker()


const DOGNAMES := Dogs.NAMES


static func Animal_HP(k: String) -> int:
	return preload("res://scripts/animal.gd").HP.get(k, 0)


## Hunting with the walking stick (owner): prey runs, so it takes a quick hand; predators bite back.
## A beaten-down prey animal can be captured instead (it becomes tame).
func _hunt(an: Node2D, capture: bool) -> void:
	energy_bar.value -= 2.0
	if capture:
		an.tame = true
		an.injured = false
		friends[an.get_meta("key")] = true
		an.queue_redraw()
		_say("You calm the injured %s and take it in (Ken can see to it)" % an.kind)
		_find_target()
		return
	an.hp -= 1
	if an.hp <= 0 and an.kind == "researcher":  # contaminated people can't be killed: knocked out (owner)
		an.knocked = true
		repaired["down:%s" % an.get_meta("key")] = true
		an.queue_redraw()
		_say("The researcher goes down, out cold. Not dead: there may be a way back.")
		_station_check()
		_find_target()
		return
	if an.hp <= 0 and preload("res://scripts/animal.gd").GRIMED.has(an.kind) or (an.hp <= 0 and an.kind == "wolf" and in_station()):
		repaired["down:%s" % an.get_meta("key")] = true
		_say("The Grimed %s is down." % an.kind)
		an.queue_free()
		_station_check.call_deferred()
		_find_target()
		return
	if an.hp <= 0:
		var gives: Dictionary = preload("res://scripts/animal.gd").GIVES.get(an.kind, {})
		var got: Array = []
		for it in gives:
			uses.give(it, "Food" if it == "Meat" else "Materials", int(gives[it]))
			got.append("%d %s" % [int(gives[it]), String(it).to_lower()])
		_say("The %s is down: %s" % [an.kind, ", ".join(got)])
		an.queue_free()
		var lv := skills.gain("Reading animals", 3)
		if lv != "":
			_say(lv)
	else:
		if an.kind != "wolf":
			an.injured = an.hp <= preload("res://scripts/animal.gd").HP[an.kind] / 2
			an.goal = an.pos + (an.pos - player.pos).normalized() * 3.0  # it bolts
		_say("A hit! The %s %s" % [an.kind, "fights back" if an.kind == "wolf" else ("staggers" if an.injured else "bolts")])
	_find_target()


## An arrow loosed (owner): a hit on the head kills; the chest wounds badly; the legs lame it. A hit
## arrow comes back half the time; a miss is lost.
func _shot(part: String, hit: bool) -> void:
	uses.give("Arrows", "", -1)
	var an := aim_target
	if an == null or not is_instance_valid(an):
		return
	if not hit:
		_say("Missed. The arrow is gone into the snow.")
		an.goal = an.pos + (an.pos - player.pos).normalized() * 4.0
		return
	if randf() < 0.5:
		uses.give("Arrows", "Tools", 1)
	match part:
		"head":
			an.hp = 0
		"chest":
			an.hp -= 2
		"legs":
			an.hp -= 1
			an.injured = true
	an.wounded = true
	if an.hp <= 0:
		var gives: Dictionary = preload("res://scripts/animal.gd").GIVES.get(an.kind, {})
		var got: Array = []
		for it in gives:
			uses.give(it, "Food" if it == "Meat" else "Materials", int(gives[it]))
			got.append("%d %s" % [int(gives[it]), String(it).to_lower()])
		_say("A clean shot: the %s is down. %s" % [an.kind, ", ".join(got)])
		an.queue_free()
	else:
		_say("Hit in the %s! %s" % [part, "It goes lame: follow it or capture it." if part == "legs" else "It runs, bleeding: follow the blood."])
	var lv := skills.gain("Reading animals", 2)
	if lv != "":
		_say(lv)
	_find_target()


## Securing the station (owner): both doors working and every Grimed thing down. Knocked-out researchers
## need the slapdash cure every day.
func _station_check() -> void:
	if repaired.has("station:outer") and repaired.has("station:inner"):
		_quest("doors")
	var down := 0
	for e in ChunkData.STATION_ENEMIES:
		if repaired.has("down:%s@%d,%d" % [e[0], World.STATION_IN.x * N + e[1], World.STATION_IN.y * N + e[2]]):
			down += 1
	if down >= ChunkData.STATION_ENEMIES.size():
		_quest("cleared")
	var dosed := 0
	for e in ChunkData.STATION_ENEMIES:
		if e[0] == "researcher" and int(repaired.get("dosed:%s@%d,%d" % [e[0], World.STATION_IN.x * N + e[1], World.STATION_IN.y * N + e[2]], -1)) == day:
			dosed += 1
	if dosed >= 3:
		_quest("dosed")


## Ken Nell's menu: puppies, leaving food, meat for sale (owner: animal handlers sell meat), the training
## courses (the next new one and any to rerun), and the gear bench.
func _ken_menu() -> Array:
	var ch: Array = [["A puppy, $ %d" % Dogs.PUPPY_PRICE, "puppy"], ["Leave dog food with Ken", "kenfood"],
		["Meat, $ 25", "buy:Meat:25"], ["Rancid meat, $ 8", "buy:Rancid meat:8"]]
	if not dogs.team.is_empty():
		var nxt := 0
		while dogs.passed.has(nxt):
			nxt += 1
		if nxt < Sled.COURSES.size():
			ch.append(["Train: %s (new)" % Sled.COURSES[nxt].name, "train:%d" % nxt])
		for k in dogs.passed:
			ch.append(["Rerun: %s (+5 HP a dog)" % Sled.COURSES[k].name, "train:%d" % k])
	ch.append(["Make sled gear", "gear:yard"])
	ch.append(["Goodbye", ""])
	return ch


func _train(k: int) -> void:
	if dogs.team.is_empty():
		_say("No dogs yet")
		return
	training_course = k
	sled.crossing_dig_ok = true
	sled.can_repair = true
	sled.start(Sled.COURSES[k], dogs.team)


var training_course := -1


func _sled_done(res: Dictionary) -> void:
	if training_course >= 0:
		_say(dogs.trained(training_course, res.ok))
		training_course = -1
		_load_around(true)
		return
	# the crossing
	var p: Dictionary = dogs.passage
	p.cleared = res.cleared
	p.known = maxi(int(p.known), int(res.known))
	p.tries = int(p.tries) + 1
	uses.give("Booties", "", int(res.booties_left) - uses.count("Booties"))  # worn-out booties are gone
	for e in res.eaten:  # what you ate is gone from the bag
		uses.give(String(e).trim_prefix("ate "), "", -1)
	for d in res.dogs:  # the dogs come back tired and sore: Ken will have them right in a few days
		for td in dogs.team:
			if td.name == d.name:
				td.mood = "unhappy" if d.hp < 100 else td.mood
	if res.ok:
		p.crossed = true
		dogs.side = "the Research Station"
		if not res.bagged:
			dogs.achievements.append("Across without bagging a dog")
		if int(res.started_with) == 4:
			dogs.achievements.append("Across with only four dogs")
		_quest("crossed")
		var st := world.station + Vector2i(1, 0)
		player.pos = Vector2(st.x * N + 20.5, st.y * N + 14.5)
		player._place()
		_load_around(true)
		_say("Across the summer passage! Ken Nell meets you at the Research Station's dog yard." + (" Achievements: " + ", ".join(dogs.achievements) if not dogs.achievements.is_empty() else ""))
	else:
		_say("Back at the gate. What you cleared stays cleared, and the way you know will be faster next time.")


## The gear bench (Ken's yard) or Hank's clothes: recipes from data/gear.json.
func _gear_menu(where: String) -> void:
	var ch: Array = []
	for i in gear.size():
		var g: Dictionary = gear[i]
		if g.where != where:
			continue
		var need: Array = []
		var ok := true
		for it in g.needs:
			need.append("%d %s" % [int(g.needs[it]), String(it).to_lower()])
			if uses.count(it) < int(g.needs[it]):
				ok = false
		ch.append(["%s%s: %s%s" % [g.make, (" x%d" % int(g.n)) if int(g.n) > 1 else "", ", ".join(need), "" if ok else " (missing)"], "make:%d" % i])
	ch.append(["Not now", ""])
	talk.say([["", "What to make? (%s)" % ("Ken's bench" if where == "yard" else "Hank's table")]], ch)


func _make(i: int) -> void:
	var g: Dictionary = gear[i]
	for it in g.needs:
		if uses.count(it) < int(g.needs[it]):
			_say("Missing: %d %s" % [int(g.needs[it]), String(it).to_lower()])
			return
	for it in g.needs:
		uses.give(it, "", -int(g.needs[it]))
	uses.give(g.make, "Tools" if g.make in ["Dog sled", "Crampons", "Ice axes", "Bow", "Arrows"] else "Materials", int(g.n))
	_say("Made: %s%s (%s)" % [g.make, (" x%d" % int(g.n)) if int(g.n) > 1 else "", g.does])
	var lv := skills.gain("Mending and stitching" if g.where == "hank" else "Joinery and building", 3)
	if lv != "":
		_say(lv)


## The gate (owner): 200 birch, 100 oak, 50 iron bars, 5 starmetal open it and bridge the crevasses.
const GATE := {"Birch logs": 200, "Oak logs": 100, "Iron bars": 50, "Starmetal": 5}


func _open_gate() -> void:
	for it in GATE:
		if uses.count(it) < GATE[it]:
			_say("The gate wants %d %s (you have %d)" % [GATE[it], String(it).to_lower(), uses.count(it)])
			return
	for it in GATE:
		uses.give(it, "", -GATE[it])
	dogs.passage.gate = true
	_quest("supplies")
	_say("The toll keeper lifts the bar. Crews take your lumber out onto the ice: bridges over the crevasses.")


## Cold-weather clothes cut the cold (proposed: wool 25%, a parka 45%, the full kit 60%).
func _cold() -> float:
	if uses.count("Parka") > 0 and uses.count("Mitts") > 0 and uses.count("Mukluks") > 0 and uses.count("Fur hood") > 0:
		return 0.4
	if uses.count("Parka") > 0:
		return 0.55
	if uses.count("Wool layer") > 0:
		return 0.75
	return 1.0


## The passage is open from Spring 20 to Fall 10 (owner); the dogs train all year.
static func passage_open(day: int) -> bool:
	var d := day % 112
	return d >= 19 and d <= 65


func _cross() -> void:
	var team: Array = dogs.ready_to_run()
	var why := ""
	if not passage_open(day):
		_say("The passage is frozen shut: it opens from Spring 20 to Fall 10")
		return
	if uses.count("Dog sled") < 1:
		why = "a dog sled (Ken's bench)"
	elif team.size() < Dogs.TEAM_MIN:
		why = "at least %d dogs of %d HP or more (you have %d)" % [Dogs.TEAM_MIN, Dogs.RUN_MIN, team.size()]
	elif uses.count("Harness") < team.size():
		why = "a harness for each dog (%d)" % team.size()
	elif uses.count("Crampons") < 1 or uses.count("Ice axes") < 1:
		why = "crampons and ice axes for the wall"
	if why != "":
		_say("You can't cross yet: you need " + why)
		return
	var food: Array = []
	for it in uses.bag:
		var hp := Economy.passage_hp(it.n)
		if hp > 0:
			for k in int(it.c):
				food.append([it.n, hp])
	var wax := uses.count("Runner wax") > 0
	if wax:
		uses.give("Runner wax", "", -1)
	training_course = -1
	sled.crossing_dig_ok = skills.have.keys().any(func(k): return String(k).begins_with("Edges"))
	sled.can_repair = skills.have.keys().any(func(k): return String(k).begins_with("Mending"))
	sled.bridged = dogs.passage.gate
	sled.start(Sled.crossing(), team.slice(0, Dogs.TEAM_MAX), {"hp": 8000.0, "cold": _cold(), "food": food,
		"booties": uses.count("Booties"), "wax": wax, "cleared": dogs.passage.cleared, "known": dogs.passage.known})


## Crystal's dog yard (owner): feed the team; fencing and twinkly lights make the town happier.
func _yard(what: String) -> void:
	match what:
		"feed":
			var n := dogs.feed_from(uses)
			_say(("You feed %d dogs" % n) if n > 0 else "Nothing to feed them, or they've had their two meals")
		"fence":
			if uses.count("Birch logs") < 30:
				_say("You need 30 birch logs")
				return
			uses.give("Birch logs", "", -30)
			repaired["yard:fence@Crystal"] = true
			_say("A fence round the dog yard (Crystal is happier)")
		"lights":
			if uses.count("Window glass") < 2 or uses.count("Copper ore") < 6:
				_say("You need 2 window glass and 6 copper ore")
				return
			uses.give("Window glass", "", -2)
			uses.give("Copper ore", "", -6)
			repaired["yard:lights@Crystal"] = true
			_say("Twinkly lights strung over the dog yard (Crystal is happier)")
	_load_around(true)


## Compost (owner: the lasagna method): layers of greens and browns, alternating, in Bud's bay by the
## western field. Six layers make a heap; two weeks later it is soil: six sacks.
const COMPOST_LAYERS := 6
const COMPOST_DAYS := 14


func _greens() -> Array:  # fresh plant stuff: produce, greens, berries (not seed)
	return uses.bag.filter(func(it): return it.t == "Crops and forage" and not String(it.n).contains("seed") and it.n != "Soil" and int(it.c) > 0).map(func(it): return it.n)


func _compost_menu() -> void:
	var lay: Array = compost.layers
	var ch: Array = []
	var lines := "The heap: %d of %d layers." % [lay.size(), COMPOST_LAYERS]
	if int(compost.ready) >= 0:
		if day >= int(compost.ready):
			ch.append(["Turn out the compost: %d sacks of soil" % COMPOST_LAYERS, "compost:turn"])
			lines = "The heap has gone dark and crumbly: it's soil."
		else:
			lines = "The heap is rotting down: soil in %d days." % (int(compost.ready) - day)
	else:
		var last: String = lay[-1] if lay else ""
		var g := _greens()
		if last != "g":
			ch.append(["Add a green layer (%s)" % (g[0].to_lower() if g else "no greens in your bag"), "compost:g"])
		if last != "b":
			ch.append(["Add a brown layer (1 birch log, shredded)", "compost:b"])
		lines += " Greens and browns in turn, like a lasagna: wet green stuff, then dry brown stuff."
	ch.append(["Not now", ""])
	talk.say([["", lines]], ch)


func _compost(what: String) -> void:
	match what:
		"turn":
			uses.give("Soil", "Crops and forage", COMPOST_LAYERS)
			compost = {"layers": [], "ready": -1}
			_say("You turn out the compost: %d sacks of soil" % COMPOST_LAYERS)
		"g":
			var g := _greens()
			if g.is_empty():
				_say("You need something green: produce, greens or berries")
				return
			uses.give(g[0], "", -1)
			compost.layers.append("g")
			_say("A green layer: %s" % g[0].to_lower())
		"b":
			if uses.count("Birch logs") < 1:
				_say("You need a birch log for the brown layer")
				return
			uses.give("Birch logs", "", -1)
			compost.layers.append("b")
			_say("A brown layer: shredded birch")
	if compost.layers.size() >= COMPOST_LAYERS and int(compost.ready) < 0:
		compost.ready = day + COMPOST_DAYS
		_say("The heap is built. Soil in %d days" % COMPOST_DAYS)
	var lv := skills.gain("Growing", 1)
	if lv != "":
		_say(lv)
	_load_around(true)


## Glass, storm shutters or window boxes on the building chosen in the Windows menu (owner, 10 Dec 2026).
var win_target: Node2D = null


func _windows(what: String) -> void:
	if win_target == null:
		return
	var d: Dictionary = win_target.data
	var n := Thing.window_count(d)
	var key := "%s@%d,%d" % [d.name, d.x, d.y]
	var packets: Array = uses.bag.filter(func(it): return String(it.n).ends_with(" seeds") and int(it.c) > 0).map(func(it): return it.n)
	var seeds := 0
	for p in packets:
		seeds += uses.count(p)
	var need := ""
	match what:
		"glass":
			if uses.count("Window glass") < n:
				need = "%d panes of window glass (you have %d; Dale sells them)" % [n, uses.count("Window glass")]
		"shutters":
			if uses.count("Birch logs") < 2 * n:
				need = "%d birch logs" % (2 * n)
		"boxes":
			if uses.count("Birch logs") < n or uses.count("Soil") < n or seeds < n:
				need = "%d birch logs, %d soil (Bud sells it) and %d seed packets" % [n, n, n]
	if need != "":
		_say("You need " + need)
		return
	var before: Dictionary = Town.report(world, repaired, people, quests, day)
	match what:
		"glass":
			uses.give("Window glass", "", -n)
			_say("You glaze %s: %d pane%s" % [d.name, n, "" if n == 1 else "s"])
		"shutters":
			uses.give("Birch logs", "", -2 * n)
			_say("Storm shutters on %s: the next gale won't break the glass" % d.name)
		"boxes":
			uses.give("Birch logs", "", -n)
			uses.give("Soil", "", -n)
			var left := n
			for p in packets:
				var k := mini(left, uses.count(p))
				uses.give(p, "", -k)
				left -= k
			_say("Window boxes on %s, sown and watered" % d.name)
	repaired["%s:%s" % [what, key]] = true
	d[what] = true
	win_target.queue_redraw()
	energy_bar.value -= 3.0
	_town_changed(before)
	var lv := skills.gain("Joinery and building", 2)
	if lv != "":
		_say(lv)
	_find_target()


## A gale on the coast breaks glazed windows that have no storm shutters (owner): half the buildings, by chance.
func _gale_night() -> void:
	if Weather.of(day).wind != "a gale":
		return
	var before: Dictionary = Town.report(world, repaired, people, quests, day)
	var broke: Array = []
	for h in Town.homes(world, repaired):
		if h.glass and not h.shutters and absi(hash([day, h.key])) % 2 == 0:
			repaired.erase("glass:" + h.key)
			broke.append(h.name)
	if not broke.is_empty():
		_say("The gale broke the glass at %s. Storm shutters would have saved it." % ", ".join(broke))
		_load_around(true)
		_town_changed(before)


## Good Road's mood moved: say so (the town level, owner 10 Dec 2026).
func _town_changed(before: Dictionary) -> void:
	var now: Dictionary = Town.report(world, repaired, people, quests, day)
	var dh := int(now.happiness) - int(before.happiness)
	if dh != 0:
		_say("Good Road: happiness %s%d (%s, %d of 100)" % ["+" if dh > 0 else "", dh, now.word, now.happiness])


## A choice in the talk box.
func _chose(e: String) -> void:
	match e:
		"gonow":  # Start ends: straight into Closer Look, out in Lee's boat that night
			_quest("gonow")
			_boat_trip()
		"closer":  # the deep sea, explained; then the same question again
			talk.say(Quests.CLOSER)
			talk.finished.connect(func(): _lee_in_boat(), CONNECT_ONE_SHOT)
		"something":
			_horizon()
		"accept":
			_quest("accept")
			_say(quests.start("Fix the Road"))
			var lines: Array = Quests.ACCEPTED.map(func(l): return [quests.PLAYER if l[0] == "" else l[0], l[1]])
			talk.say(lines)
			uses.give("Fishing rod", "Tools", 1)
			_find_target()
		"back":
			_quest("back")
			boat_mode = "back"
			boat_t = 0.0
		"kit":
			_give_kit(false)
			_say("Bud gives you his grandpa's axe, a watering can and a box of seeds")
			_quest("talk:Bud Early")
		var gp when String(gp).begins_with("gift:"):
			_gift_menu(String(gp).trim_prefix("gift:"))
		"reputation":
			_say(quests.start("Capital Idea"))
			_say("Lee will pay $ 500 when you bring back an answer")
		"where":  # Crystal Clarity: the second bard tells you where the summer passage is
			talk.say([["Chance Encounter", Quests.WHERE_PASSAGE]])
			_quest("where")
		"likewhat":
			talk.say(Quests.LIKE_WHAT)
		"seedlings":  # Bud's worry starts the town-level tutorial
			_say(quests.start("Seedlings"))
			var rep: Dictionary = Town.report(world, repaired, people, quests, day)
			talk.say([["Bud Early", "Planning, %s. Summer 1 is the first day of summer. After that the ground's too warm for what I've got." % quests.PLAYER],
				["", "Good Road is a town, and a town has a mood. Bud's worry is part of it."],
				["", "Right now Good Road is %s (%d of 100). Bag › Towns shows why: damaged homes, broken windows, the road, friendships, and whether people's needs are met." % [rep.word, rep.happiness]],
				["", "Glass in the windows, window boxes and mended homes all lift it. Dale sells window glass; storm shutters keep a gale from breaking it again."],
				["", "A happy town works harder: while Good Road is happy (60 or more), what you ship pays 10% more."]])
		"seeds":
			uses.give(Quests.seed_stock(day), "", -1)
			var before: Dictionary = Town.report(world, repaired, people, quests, day)
			_quest("seeds")
			people.bond("Bud Early", 50)
			talk.say([["Bud Early", "Summer seed, before summer! I could kiss you. I won't. But I could."]])
			_town_changed(before)
		"makeup":  # Seedlings missed, made up: less friendship than in time, and Seedlings counts as done
			uses.give(quests.bud_gift, "", -1)
			uses.give(Quests.seed_stock(day), "", -1)
			var before: Dictionary = Town.report(world, repaired, people, quests, day)
			_quest("makeup")
			people.bond("Bud Early", 20)
			talk.say([["Bud Early", "%s, and %s! You remembered. All right. All right, we're square. Next season I'll be ahead of it, you watch." % [quests.bud_gift, Quests.seed_stock(day).to_lower()]]])
			_town_changed(before)
		"budseed":  # Bud's want every season: seed for the season after
			uses.give(Quests.seed_stock(day), "", -1)
			quests.bud_seasons.append(Quests.season_key(day))
			people.bond("Bud Early", 30)
			_say("Bud is glad of the %s (friendship +30)" % Quests.seed_stock(day).to_lower())
			talk.say([["Bud Early", "Ahead of the season! Look at us. Planning!"]])
		var cp when String(cp).begins_with("compost:"):
			_compost(String(cp).trim_prefix("compost:"))
		"puppy":
			if money < Dogs.PUPPY_PRICE:
				_say("A puppy is $ %d" % Dogs.PUPPY_PRICE)
			else:
				var nm := dogs.adopt()
				if nm == "":
					_say("The yard is full: eight dogs")
				else:
					money -= Dogs.PUPPY_PRICE
					_say("A puppy: %s (%d HP). Ken: \"Feed her twice a day and she'll grow.\"" % [nm, Dogs.PUPPY_HP])
					_load_around(true)
		"kenfood":
			var took := 0
			var cap := Dogs.ken_cap(people.hearts("Ken Nell"))
			for it in uses.bag.duplicate():
				if Dogs.is_food(it.n):
					var k := dogs.deposit(it.n, int(it.c), people.hearts("Ken Nell"))
					if k > 0:
						uses.give(it.n, "", -k)
						took += k
			_say(("Ken takes %d of dog food (he keeps up to %d of each)" % [took, cap]) if took > 0 else "No dog food in your bag, or Ken's store is full (%d of each)" % cap)
		var tr when String(tr).begins_with("train:"):
			_train(int(String(tr).trim_prefix("train:")))
		var gm when String(gm).begins_with("gear:"):
			_gear_menu(String(gm).trim_prefix("gear:"))
		var mk when String(mk).begins_with("make:"):
			_make(int(String(mk).trim_prefix("make:")))
		"fask":
			var f := favours.offer(talking, people.hearts(talking), day, people.data.people)
			if f.kind == "Delivery":
				uses.give(f.carry, "Materials", 1)
			talk.say([[talking, f.text]])
			_say("Favour (%s) for %s: see Bag › Quests" % [f.kind, talking])
		"fdone":
			var f: Dictionary = favours.open[talking]
			for it in f.needs:
				uses.give(it, "", -int(f.needs[it]))
			favours.done(talking, day)
			people.bond(talking, int(f.pts))
			var gift := ""
			if f.has("gift"):
				uses.give(f.gift, "Materials", 1)
				gift = " They give you: %s." % String(f.gift).to_lower()
			talk.say([[talking, "That's it exactly. Thank you!"]])
			_say("Favour done for %s: friendship +%d.%s" % [talking, int(f.pts), gift])
		"fadvice":
			var f: Dictionary = favours.open[talking]
			favours.done(talking, day)
			people.bond(talking, int(f.pts))
			talk.say([[talking, "Of course! Why didn't I think of that? Thank you!"]])
			_say("Favour done for %s: friendship +%d" % [talking, int(f.pts)])
		var fd when String(fd).begins_with("fdeliver:"):
			var from := String(fd).trim_prefix("fdeliver:")
			var f: Dictionary = favours.open[from]
			if f.has("any"):
				uses.give(favours.any_in_bag(f, uses), "", -1)
			else:
				uses.give(f.carry, "", -1)
			favours.done(from, day)
			people.bond(from, int(f.pts))
			people.bond(talking, 20)
			talk.say([[talking, "From %s? For me? Oh, that's lovely." % from]])
			_say("Delivered for %s: friendship +%d with %s, +20 with %s" % [from, int(f.pts), from, talking])
		"arctic":
			arctic_learned = true
			_say("Stu Potts teaches you six cold-weather recipes (600 HP each on the passage): cook them at any pot")
		"opengate":
			_open_gate()
		"cross":
			_cross()
		var yd when String(yd).begins_with("yard:"):
			_yard(String(yd).trim_prefix("yard:"))
		var wn when String(wn).begins_with("win:"):
			_windows(String(wn).trim_prefix("win:"))
		var b when String(b).begins_with("buy:"):
			var parts: PackedStringArray = String(b).split(":")
			var price := int(parts[2])
			if money < price:
				_say("You need $ %d" % price)
			else:
				money -= price
				uses.give(parts[1], "Crops and forage" if parts[1].contains("seed") or parts[1] == "Soil" else "Materials", 1)
				_say("Bought 1 %s for $ %d" % [parts[1].to_lower(), price])
				var lv := skills.gain("Bargaining and reading people", 1)
				if lv != "":
					_say(lv)
		"":
			pass
		_:
			_quest(e)


## Closer Look happens in Lee's boat: row out (boat_mode "out"), sit at sea ("sea": talk, fish), row back.
var boat_mode := ""
const BOAT_PIER := Vector2(18.5, 4.0)
const BOAT_SEA := Vector2(12.0, -3.0)


func _boat_trip() -> void:
	boat_mode = "out"
	boat_t = 0.0
	boat_node.visible = true
	player.visible = false
	_say("You take an oar. Lee takes the other.")


func _lee_in_boat() -> void:
	var said: Array = quests.talk("Lee Starbeard")
	talk.say(said[0], said[1])


func _boat_tick(delta: float) -> void:
	if boat_mode == "":
		return
	var at := BOAT_SEA
	if boat_mode == "out" or boat_mode == "back":
		boat_t += delta
		var u := clampf(boat_t / 6.0, 0.0, 1.0)
		at = BOAT_PIER.lerp(BOAT_SEA, u if boat_mode == "out" else 1.0 - u)
		if u >= 1.0:
			if boat_mode == "out":
				boat_mode = "sea"
				_lee_in_boat()
			else:
				boat_mode = ""
				boat_node.visible = false
				player.visible = true
				player.pos = Vector2(18.5, 6.5)
				player._place()
				talk.say(Quests.KEEP_ROD.map(func(l): return [quests.PLAYER if l[0] == "" else l[0], l[1]]) + [["Lee Starbeard", "Get some sleep. Tomorrow, the road."]])
				talk.finished.connect(func(): _sleep(Vector2(5.5, 21.5)), CONNECT_ONE_SHOT)
				return
	boat_node.position = Iso.to_screen(at.x, at.y, -0.1)
	boat_node.queue_redraw()
	cam.position = boat_node.position
	player.pos = at  # so fishing measures from the boat
	_find_target()


## Sleep until morning, waking at `at`.
func _sleep(at: Vector2) -> void:
	var tw := create_tween()
	tw.tween_property(flash, "color", Color(0, 0, 0, 1), 1.0)
	tw.tween_callback(func():
		player.pos = at
		player._place()
		minutes = 26.0 * 60.0 - 1.0
		_load_around(true))
	tw.tween_interval(0.8)
	tw.tween_property(flash, "color", Color(0, 0, 0, 0), 1.2)


## "I think I see something": the view across the water (owner, 10 Dec 2026). Coldspot is so far off that
## its fire is a half circle on the horizon with a broken reflection on the water; a boat crosses in front
## of it and is gone, because it is the same dark blue as the night sky.
var horizon := Control.new()
var horizon_t := -1.0


func _horizon() -> void:
	horizon_t = 0.0
	horizon.visible = true
	horizon.queue_redraw()


func _horizon_tick(delta: float) -> void:
	if horizon_t < 0.0:
		return
	horizon_t += delta
	horizon.queue_redraw()
	if horizon_t > 7.0:
		horizon_t = -1.0
		horizon.visible = false
		_quest("something")
		_lee_in_boat()


func _draw_horizon() -> void:
	var sz := horizon.size
	var hy := sz.y * 0.56  # the horizon line
	var sky := Color("0d1830")
	# sky: dark navy, a touch lighter low down
	for k in 16:
		var y0 := hy * k / 16.0
		horizon.draw_rect(Rect2(0, y0, sz.x, hy / 16.0 + 1), sky.lerp(Color("1a2a48"), float(k) / 16.0))
	horizon.draw_rect(Rect2(0, hy, sz.x, sz.y - hy), Color("08101e"))
	var cx := sz.x * 0.55
	# the glow: a half circle sitting on the waterline, a soft halo around it
	for k in 10:
		var r := 30.0 + k * 22.0
		horizon.draw_circle(Vector2(cx, hy), r, Color(0.45, 0.9, 0.8, 0.06 * (1.0 - k / 10.0)))
	var half := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		half.append(Vector2(cx, hy) + Vector2(cos(a), sin(a)) * 38.0)
	horizon.draw_colored_polygon(half, Color(0.85, 1.0, 0.95, 0.9))
	horizon.draw_rect(Rect2(0, hy - 1, sz.x, 2), Color(0.3, 0.45, 0.5, 0.5))  # the waterline (covers the circle's lower half)
	horizon.draw_rect(Rect2(0, hy + 1, sz.x, sz.y - hy), Color("08101e"))
	# the reflection: broken, wavering bands under the glow, wider and fainter with depth
	var tt := horizon_t
	for k in 14:
		var y := hy + 6 + k * 7.0
		var w := 70.0 - k * 2.0 + sin(tt * 3.0 + k * 1.7) * 10.0
		var off := sin(tt * 2.0 + k * 0.9) * (4.0 + k)
		horizon.draw_rect(Rect2(cx - w / 2 + off, y, w, 2.5), Color(0.7, 1.0, 0.9, 0.5 - k * 0.032))
	# the boat: the same dark blue as the sky at the horizon, so only the glow shows it
	var bx := lerpf(cx - 220.0, cx + 220.0, clampf((tt - 1.0) / 5.0, 0.0, 1.0))
	var bc := sky.lerp(Color("1a2a48"), 15.0 / 16.0)
	horizon.draw_colored_polygon(PackedVector2Array([Vector2(bx - 16, hy - 1), Vector2(bx + 16, hy - 1), Vector2(bx + 11, hy - 6), Vector2(bx - 11, hy - 6)]), bc)
	horizon.draw_line(Vector2(bx, hy - 6), Vector2(bx, hy - 26), bc, 1.5)
	horizon.draw_colored_polygon(PackedVector2Array([Vector2(bx + 1, hy - 25), Vector2(bx + 11, hy - 8), Vector2(bx + 1, hy - 8)]), bc)
	horizon.draw_string(ThemeDB.fallback_font, Vector2(30, sz.y - 40), "Far off, where the glow meets the water...", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.95, 0.84, 0.8))


func _toggle_map() -> void:
	worldmap.visible = not worldmap.visible
	if worldmap.visible:
		worldmap.surveyed = skills.has("Navigation", "Survey")
		worldmap.open(day, world.progress(player.cell().x, player.cell().y))


func _zoom(d: int) -> void:
	_quest("zoom")
	zoom_i = clampi(zoom_i + d, 0, ZOOMS.size() - 1)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	_load_around()


## A direction on screen (right, down) to a direction in tile space.
func screen_to_tile_dir(v: Vector2) -> Vector2:
	if v.length() < 0.05:
		return Vector2.ZERO
	var t := Vector2(v.x / 32.0 + v.y / 16.0, v.y / 16.0 - v.x / 32.0)
	return t.normalized() * v.length()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:  # closing the game saves it
		Save.write(self, "auto", get_viewport().get_texture().get_image())


func _process(delta: float) -> void:
	_clock(delta)
	_flicker(delta)
	# draw new ground a few patches a frame, nearest first, so walking never stalls
	var t0 := Time.get_ticks_usec()
	while build_queue.size() > 0 and Time.get_ticks_usec() - t0 < 6000:
		var best := 0
		var pp := Iso.to_screen(player.pos.x, player.pos.y)
		for k in build_queue.size():
			if not is_instance_valid(build_queue[k]):
				best = k
				break
			if build_queue[k].center().distance_squared_to(pp) < build_queue[best].center().distance_squared_to(pp):
				best = k
		var p = build_queue[best]
		build_queue.remove_at(best)
		if is_instance_valid(p):
			p.build()
	if build_queue.is_empty():
		player.build_some()
	_fish_tick(delta)
	_boat_tick(delta)
	_horizon_tick(delta)
	var hr := fmod(minutes / 60.0, 24.0)
	glow.visible = hr < 7.5 or hr > 19.0  # the glow defies the night (and still shows at first light)
	play_time += delta
	if toast_t > 0.0:
		toast_t -= delta
		toast.modulate.a = clampf(toast_t, 0.0, 1.0)
	fps_t += delta
	if fps_t > 1.0:
		fps_t = 0.0
		print_verbose("fps ", Engine.get_frames_per_second())
		clock_label.tooltip_text = ""
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	if worldmap.visible or bag.shown:
		return
	var k := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	k += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var v := stick_v if stick_v.length() > k.length() else k.limit_length(1.0)
	player.step(screen_to_tile_dir(v), delta)


## The day clock and the light: night is dark blue, dawn and dusk are warm.
func _clock(delta: float) -> void:
	minutes += delta * MINUTES_PER_SECOND
	if minutes >= 26.0 * 60.0:  # 2 am: the day ends (as in Stardew Valley), the next starts at 6
		minutes = 6.0 * 60.0
		day += 1
		uses.new_day(day)
		_food_night()
		var ln := quests.lee_day(day)
		if ln != "":
			_say(ln)
		_gale_night()
		for line in dogs.night(day):
			_say(line)
		var fee := dogs.fee_due(day)
		if fee > 0:
			money -= fee
			_say("Ken Nell's care for the dogs this season: $ %d" % fee)
		var sd_before: Dictionary = Town.report(world, repaired, people, quests, day)
		var sl := quests.seed_day(day)
		if sl != "":
			_say(sl)
			_town_changed(sd_before)
		if not shipping.is_empty():
			var n := 0
			for x in shipping:
				if Icebox.keeps(x[0]) >= 0:  # food: the town eats what you ship
					fed[x[0]] = day
				n += int(x[1])
			var paid := Economy.pay(shipping, skills)
			var tb := Town.bonus(Town.report(world, repaired, people, quests, day))
			if tb > 0.0:
				paid = int(round(paid * (1.0 + tb)))
				_say("Good Road is happy: shipping pays 10% more")
			money += paid
			_say("Bud sold %d things from the chest: $ %d" % [n, paid])
			var lvb := skills.gain("Bargaining and reading people", 2)
			if lvb != "":
				_say(lvb)
		Save.write(self, "auto", get_viewport().get_texture().get_image())  # the night's save
		_weather_morning()
		_refresh_plants()  # crops grow, berries come back, stumps resprout
	var h := fmod(minutes / 60.0, 24.0)
	var seasons := ["Spring", "Summer", "Fall", "Winter"]
	var hh := int(h)
	var ampm := "am" if hh < 12 else "pm"
	clock_label.text = "Year %d, %s %d · %d:%02d %s" % [day / 112 + 1, seasons[day % 112 / 28], day % 28 + 1,
		(hh + 11) % 12 + 1, int(fmod(minutes, 60.0)) / 10 * 10, ampm]
	clock_label.text += " · " + Weather.say(day).split(",")[0] + " · $ %d" % money
	var night := Color(0.42, 0.47, 0.68)
	var warm := Color(1.0, 0.82, 0.68)
	var c := Color.WHITE
	if h < 5.0 or h >= 21.0:
		c = night
	elif h < 7.0:
		c = night.lerp(warm, (h - 5.0)) if h < 6.0 else warm.lerp(Color.WHITE, h - 6.0)
	elif h >= 18.0:
		c = Color.WHITE.lerp(warm, (h - 18.0) / 1.5) if h < 19.5 else warm.lerp(night, (h - 19.5) / 1.5)
	var w := Weather.of(day)
	if w.rain or w.snow:
		c = c.darkened(0.18)
	if mine_level() > 0:  # lamplight underground, whatever the hour
		c = Color(0.62, 0.55, 0.48)
	if in_station():  # emergency light, cold and blue
		c = Color(0.42, 0.48, 0.56)
	rain.visible = mine_level() == 0 and not in_station()
	tint.color = c


var _flick := 0.0


## The station's lights flicker (owner).
func _flicker(delta: float) -> void:
	_flick += delta
	if _flick < 0.12 or not in_station():
		return
	_flick = 0.0
	for t in things:
		if t.data.kind == "flicker":
			t.modulate.a = 1.0 if randf() > 0.3 else 0.15


func _on_moved() -> void:
	_load_around()
	cam.position = Iso.to_screen(player.pos.x, player.pos.y, player.height())
	# Draw order: the player goes after every thing it stands in front of, before the rest.
	var pr := Rect2(player.pos - Vector2(0.01, 0.01), Vector2(0.02, 0.02))
	var idx := 0
	for i in things.size():
		if in_front(pr, rect_of(things[i].data)):
			idx = i + 1
	things_layer.move_child(player, mini(idx, things_layer.get_child_count() - 1))
	# Fade things that stand in front of the player and cover them on screen.
	var pb := Iso.to_screen(player.pos.x, player.pos.y, player.height())
	for t in things:
		var d: Dictionary = t.data
		if not d.hides:
			continue
		var front := in_front(rect_of(d), pr)
		var left := Iso.to_screen(d.x, d.y + d.d, d.level).x
		var right := Iso.to_screen(d.x + d.w, d.y, d.level).x
		var top := Iso.to_screen(d.x, d.y, d.level + d.h + (1.6 if d.kind == "house" else 0.0)).y
		var bottom := Iso.to_screen(d.x + d.w, d.y + d.d, d.level).y
		var covers := pb.x > left - 6 and pb.x < right + 6 and pb.y - 1.7 * Iso.LH < bottom and pb.y > top
		t.set_faded(front and covers)
	_find_target()
	var c := player.cell()
	if start_cell != Vector2i.ZERO and (c - start_cell).length() > 2.5:
		_quest("moved")
	var cdh: ChunkData = world.get_chunk(world.chunk_of(c.x, c.y))
	if cdh and cdh.piece == "the summer passage gate":
		_quest("gate")
	if cdh and cdh.piece == "the Research Station" and int(quests.step.get("Retake the Research Station", -1)) == 0:
		var cc := world.chunk_of(c.x, c.y)
		var seen := 0
		for t in cdh.things:
			if t.name == "a dwelling":
				var key := "searched@%d,%d" % [cc.x * N + t.x, cc.y * N + t.y]
				if Vector2(c).distance_to(Vector2(cc.x * N + t.x + 2, cc.y * N + t.y + 2)) < 4.0 and not repaired.has(key):
					repaired[key] = true
					_say("You search a dwelling: cold, dark, Grime in the corners")
				if repaired.has(key):
					seen += 1
		if seen >= 6:
			_quest("dwellings")
	if cdh and cdh.piece.begins_with("Bud") and quests.step.has("Start") and not quests.step.has("Budding Friendship") and quests.is_done("Start"):
		_say(quests.start("Budding Friendship"))
	var sti := int(quests.step.get("Start", -1))
	if sti >= 4 and (world.chunk_of(c.x, c.y) != Vector2i.ZERO or c.y > 13):  # the shore until Lee: "Ready to go now"
		player.pos = Vector2(player.pos.x, minf(player.pos.y, 13.4)) if world.chunk_of(c.x, c.y) == Vector2i.ZERO else Vector2(16.5, 11.5)
		player.path = PackedVector2Array()
		player._place()
		_say("Not now: Lee's waiting at the pier")
		c = player.cell()
	var kc := world.kind(c.x, c.y)
	if (kc == "sand" or kc == "pier") and world.chunk_of(c.x, c.y) == Vector2i.ZERO:
		_quest("shore")
	if player.pos.distance_to(last_pos) > 0.05:
		heading = (player.pos - last_pos).normalized()
		last_pos = player.pos
	var wc := world.chunk_of(c.x, c.y)
	if not walked.has(wc):  # a new stretch of land: Navigation experience
		walked[wc] = true
		var lv := skills.gain("Navigation", 3)
		if lv != "":
			_say(lv)
	for an in fauna.get_children():
		if not an.met and player.pos.distance_to(an.pos) < 4.0:
			an.met = true
			var lva := skills.gain("Reading animals", 2)
			if lva != "":
				_say(lva)
	minimap.north = skills.has("Navigation", "Lodestone needle")
	minimap.heading = heading if skills.has("Navigation", "Compass") else Vector2.ZERO
	minimap.follow(c)
	_update_tracker()
	var ch := world.chunk_of(c.x, c.y)
	var cd: ChunkData = world.get_chunk(ch)
	info.text = "chunk %d, %d (%s) · tile %d, %d · level %d · %s" % [ch.x, ch.y, cd.piece if cd else "?", c.x, c.y,
		world.level(c.x, c.y), world.kind(c.x, c.y)]


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_M:
			_toggle_map()
		elif e.keycode == KEY_I or e.keycode == KEY_TAB or (e.keycode == KEY_ESCAPE and bag.shown):
			bag.toggle()
			_quest("bag")
		elif (e.keycode == KEY_E or e.keycode == KEY_SPACE) and talk.open:
			talk.next()
		elif e.keycode == KEY_E or e.keycode == KEY_SPACE:
			_use()
		elif e.keycode == KEY_F:
			_sample()
		elif e.keycode == KEY_F5:
			_say("Saved" if Save.write(self, "auto", get_viewport().get_texture().get_image()) else "Could not save")
		elif e.keycode == KEY_ESCAPE and not bag.shown and not worldmap.visible:
			if saves.shown:
				saves.show_screen(false)
			else:
				_open_saves()
		elif e.keycode == KEY_G:
			show_grid = not show_grid
			for g in grounds.get_children():
				g.show_grid = show_grid
				g.redraw_all()
	if worldmap.visible or bag.shown:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_tap(get_global_mouse_position())
	if e is InputEventMagnifyGesture:
		_zoom(1 if e.factor > 1.0 else -1)
	if e is InputEventScreenTouch:  # two fingers pinch to zoom
		if e.pressed:
			pinch[e.index] = e.position
		else:
			pinch.erase(e.index)
		if pinch.size() == 2:
			pinch_d0 = pinch.values()[0].distance_to(pinch.values()[1])
	if e is InputEventScreenDrag and pinch.size() == 2 and pinch.has(e.index):
		pinch[e.index] = e.position
		var d: float = pinch.values()[0].distance_to(pinch.values()[1])
		if d > pinch_d0 * 1.4:
			_zoom(1)
			pinch_d0 = d
		elif d < pinch_d0 / 1.4:
			_zoom(-1)
			pinch_d0 = d


## Tap to walk: find the tile under the finger, trying the higher levels first.
func _tap(p: Vector2) -> void:
	for lv in [2, 1, 0]:
		var t := Iso.to_tile(p, lv)
		var c := Vector2i(floori(t.x), floori(t.y))
		if world.level(c.x, c.y) == lv and world.standable(c.x, c.y):
			player.walk_to(c)
			return
