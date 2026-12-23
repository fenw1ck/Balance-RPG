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
var skills: Skills = Game.skills  # techniques and skills (10 Dec 2026); Balance's one state (scripts/game.gd)
var friends := {}            # animals befriended (by where they live), kept when chunks unload
var walked := {}             # chunks the player has walked (Navigation experience; Survey draws them)
var heading := Vector2(0, 1)
## The main world in 3D (owner, 22 Dec 2026: "let's finish the 3D transfer"). One world, two views (the
## decision of 8 Dec): the game, its rules, quests, talk, bag and saves are the same; the 3D view
## (scripts/world3d.gd, embedded) shows the world and you in 3D, built from the same chunks, and the 2D
## drawing is hidden. Settings has the choice; ?view=2d in the address shows the 2D view.
var view3d: Node3D = null
var _last3d := Vector2.ZERO
var last_pos := Vector2.ZERO
var rain := CPUParticles2D.new()  # rain and snow, over the screen
var uses: PlantUse = Game.uses  # plant actions: forage, harvest, cut, plant, archive (10 Dec 2026)
var use_btn := Button.new()
var sample_btn := Button.new()
var seed_btn := Button.new()  # which seed to plant (tap to change)
var tool_btn := Button.new()  # which fishing tool: rod, net or trap (tap to change)
var fish_tool := "rod"
var fish_game := FishGame.new()   # the fishing minigame (owner, 17 Dec 2026)
var traps := {}                   # "x,y" -> the day a trap was set there
var toast := Label.new()
var toast_t := 0.0
var energy_bar: ProgressBar
var health_bar: ProgressBar
var bar := preload("res://scripts/timing_bar.gd").new()  # the chop timing bar
var bar_mode := "chop"     # what the timing bar is for: chop, cast, reel or cook
var cook_recipe: Array = []
var forge_work: Array = []
var fish := {}             # the fishing in progress: {"state": wait/bite, "spot", "t", "good"}
var bobber := Node2D.new()
var fish_rng := RandomNumberGenerator.new()
var money: int:            # Balance's money, the same in Crystal (Game.money)
	get:
		return Game.money
	set(v):
		Game.money = v
var mine_reached := 0      # the deepest mine level reached (the lift stops at 5, 10, 15 ...)
var quests: Quests = Game.quests
var people: People = Game.people
var title := preload("res://scripts/title.gd").new()
var family_name := "Assan"
var story_form := false  # link option newgame=1 shows the new-game form (for screenshots)
var talk := preload("res://scripts/dialogue.gd").new()
var flash := ColorRect.new()  # the explosion's white light
var shards := Control.new()   # the window's glass flying in, over the white light (screen space)
var shard_t := -1.0
var shard_list: Array = []
var floor_glass := Node2D.new()  # broken glass glinting on the floor around you, the night of the explosion
var glint_t := 0.0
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
var shipping: Array = []   # [item, count] in the shipping chest, paid overnight
var cook_menu := VBoxContainer.new()
var target = null  # the plant thing in reach, or a Vector2i field tile to plant, or null
var pending_talk = null
var prefetch: Array = []
var stand_ins := StandIns.new()  # G4: things drawn once to pictures on shared pages  # chunks just outside the loaded ones, made ahead of time  # a person you clicked: walk over, then talk
const TALK_REACH := 2.2  # tiles: how close you stand to talk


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
	# Only things that can overlap on screen need an order between them (11 Dec 2026, G0: every pair,
	# 37,000 tests for 194 things, took 14 ms). Screen x is x - y, so a thing covers the columns from
	# x - (y + d) to x + w - y; pairs that share no column never overlap.
	var cols := {}
	for i in n:
		var r: Rect2 = rects[i]
		for col in range(floori(r.position.x - r.end.y) - 1, ceili(r.end.x - r.position.y) + 1):
			if not cols.has(col):
				cols[col] = []
			cols[col].append(i)
	var seen := {}
	for col in cols:
		var ids: Array = cols[col]
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				var i: int = ids[a]
				var j: int = ids[b]
				var pair := mini(i, j) * n + maxi(i, j)
				if seen.has(pair):
					continue
				seen[pair] = true
				if in_front(rects[j], rects[i]):
					after[i].append(j)
					waiting[j] += 1
				elif in_front(rects[i], rects[j]):
					after[j].append(i)
					waiting[i] += 1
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
	floor_glass.visible = false
	floor_glass.draw.connect(_draw_floor_glass)
	add_child(floor_glass)
	move_child(floor_glass, get_children().find(glow) + 1)  # on the ground, under the people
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
	add_child(stand_ins)
	stand_ins.cleared.connect(func():
		for t in things:
			if is_instance_valid(t):
				t.queue_redraw())
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	stand_ins.set_zoom(ZOOMS[zoom_i])
	cam.position_smoothing_enabled = true
	add_child(cam)
	_hud()
	add_child(worldmap)
	worldmap.visible = false
	worldmap.travel.connect(_fast_travel)
	ring.draw.connect(_draw_ring)
	ring.position = Iso.to_screen(RING.x, RING.y, 0.0)
	add_child(ring)
	move_child(ring, get_children().find(grounds) + 1)
	add_child(bag)
	bag.uses = uses
	bag.skills = skills
	bag.quests = quests
	bag.people = people
	bag.learned.connect(func(t): _say(t); _apply_skills())
	bag.ate.connect(func(item):
		uses.give(item, "", -1)
		energy_bar.value += Economy.energy(item)
		health_bar.value = minf(100.0, health_bar.value + Economy.heal(item))
		_say("Ate the %s: +%d energy" % [item.to_lower(), Economy.energy(item)]))
	add_child(saves)
	bag.open_saves.connect(func():
		bag.toggle()
		_open_saves())
	saves.closed.connect(func():       # Back from the saves screen returns to the bag, where it was opened
		if not bag.shown and not (title.is_inside_tree() and title.visible):
			bag.tab = "Saves"
			bag.toggle())
	add_child(talk)
	talk.chosen.connect(_chose)
	saves.load_slot.connect(_load_slot)
	saves.save_slot.connect(func(slot): _say("Saved to slot " + slot if Save.write(self, slot, shot) else "Could not save"))
	var placed := _apply_link_options()
	GameSettings.ensure_loaded()
	if GameSettings.view_3d and not link_2d and DisplayServer.get_name() != "headless":
		set_view_3d(true)
	var in_game := get_tree().current_scene == self
	if Game.arrive.begins_with("town:"):         # Practice: straight into a town on the roads
		var tn := Game.arrive.trim_prefix("town:")
		Game.arrive = ""
		_give_kit(true)
		var tc: Vector2i = world.towns.get(tn, Vector2i.ZERO)
		player.pos = Vector2(tc.x * N + ChunkData.PATH_X + 0.5, tc.y * N + ChunkData.PATH_Y + 3.5)
		player._place()
		_load_around(true)
		_on_moved()
		_say("Practice: %s" % tn)
		return
	if Game.arrive.begins_with("ring:") and in_game:   # out of a town's own scene onto its ring (the station's door)
		var rt := Game.arrive.trim_prefix("ring:")
		Game.arrive = ""
		var d := Save.read("auto")
		if not d.is_empty():
			Save.unpack(self, d, false)
		_fast_travel(rt)
		return
	if Game.arrive == "Good Road" and in_game:     # fast travel: back by Good Road's ring, the day where it was
		Game.arrive = ""
		_arrive_by_ring()
		return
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
			_fresh_state()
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
## view=3d (the 3D test scene), view=crystal (the dogsledding tutorial), view=kens (Ken's dog yard; ken=40 to be friends),
## practice=<entry> (any entry of the bag's Practice tab, e.g. practice=passage:run).
var link_2d := false


## Show the world in 3D (on) or as the 2D drawing (off).
func set_view_3d(on: bool) -> void:
	if on and view3d == null:
		view3d = preload("res://scenes/world3d.tscn").instantiate()
		view3d.embedded = true
		view3d.host = self
		view3d.world = world                 # the same chunks, the same road damage and its repairs
		view3d.name = "View3D"
		view3d.pos = Vector3(player.pos.x, 0, player.pos.y)
		add_child(view3d)
	elif not on and view3d != null:
		view3d.queue_free()
		view3d = null
	for layer in [grounds, wilds, fauna, things_layer, glow, boat_node, floor_glass, ring, bobber]:
		if is_instance_valid(layer):
			layer.visible = not on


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
	stand_ins.set_zoom(ZOOMS[zoom_i])
	if o.get("grid", "0") == "1":
		show_grid = true
	link_2d = o.get("view", "") == "2d"
	if o.get("view", "") == "3d":  # the first 3D test scene (scripts/garden_3d.gd)
		get_tree().change_scene_to_file.call_deferred("res://scenes/garden_3d.tscn")
	if o.get("view", "") == "crystal":  # Crystal's dogsledding tutorial (scripts/sled_tutorial.gd)
		get_tree().change_scene_to_file.call_deferred("res://scenes/sled_tutorial.tscn")
	if o.has("practice"):  # practice=passage:run: straight to any entry of the bag's Practice tab (testing)
		Practice.start.call_deferred(get_tree(), String(o.practice).uri_decode())
	if o.get("view", "") == "kens":  # Ken's home, shop and dog yard in Crystal (scripts/ken_yard.gd)
		if o.has("ken"):            # ken=40: friends with Ken already, to see his team (testing)
			Kennel.ensure_loaded()
			Kennel.ken = clampi(int(o.ken), 0, 100)
		get_tree().change_scene_to_file.call_deferred("res://scenes/ken_yard.tscn")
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
	if force and view3d:          # something changed on the land (a crop, a repair, a new day): the 3D view rebuilds
		view3d.rebuild()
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
	# The ring just outside stays in memory and is made ahead of time, a chunk a frame (11 Dec 2026,
	# G0: making 5 chunks in the frame you crossed into them took 70 ms).
	prefetch = []
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			if absi(dx) == r + 1 or absi(dy) == r + 1:
				prefetch.append(pc + Vector2i(dx, dy))
	world.forget_far(want + prefetch)
	for c in ground_of.keys():
		if not want.has(c):
			ground_of[c].queue_free()
			ground_of.erase(c)
	for c in wild_of.keys():
		if not want.has(c):
			for n in wild_of[c]:
				n.queue_free()
			wild_of.erase(c)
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
			if repaired.has("%s@%d,%d" % [gd.name, gd.x, gd.y]):
				gd.damaged = false
			if gd.kind == "npc" and quests.where(gd.name) != "" and quests.where(gd.name) != ch.piece:
				continue  # someone who is elsewhere just now
			if gd.kind == "npc" and int(quests.step.get("Start", -1)) >= 0:
				gd["pajamas"] = true
			all.append(gd)
		for at in uses.planted:  # crops the player planted
			if world.chunk_of(at.x, at.y) == c:
				all.append(_crop(at, uses.planted[at]))
	# Keep the things that are still in view, as they are (11 Dec 2026, G0: freeing and remaking all of
	# them, 130 to 195, made every crossing into a new area redraw everything in one frame).
	var old := {}
	for t in things:
		if is_instance_valid(t):
			old[t.get_meta("src")] = t
	things.clear()
	var order := 0
	for d in back_to_front(all):
		var key: int = d.hash()
		var t = old.get(key)
		if t != null:
			old.erase(key)
		else:
			t = preload("res://scripts/thing.gd").new()
			t.setup(d)
			t.set_meta("src", key)
			things_layer.add_child(t)
		things_layer.move_child(t, order)
		order += 1
		things.append(t)
	for t in old.values():
		things_layer.remove_child(t)
		t.queue_free()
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
	var near_npc := TALK_REACH
	for t in things:  # people first: Talk (the nearest in reach)
		var dn: Dictionary = t.data
		var dd := player.pos.distance_to(Vector2(dn.x + 0.5, dn.y + 0.5))
		if dn.kind == "npc" and dd < near_npc:
			near_npc = dd
			target = t
			act = "Talk"
	if act == "" and target == null and skills.has("Reading animals", "Taming"):
		for an in fauna.get_children():
			if not an.tame and an.kind != "frog" and player.pos.distance_to(an.pos) < 2.0:
				target = an
				act = "Befriend" if an.last_visit != day else ""
				break
	if target and target.get_script() == preload("res://scripts/animal.gd"):
		pass
	elif act == "Talk":
		pass
	elif target:
		act = uses.action(Vector2i(target.data.x, target.data.y), target.data.sp, day)
	else:
		var c := player.cell()
		var sp := uses.seed_in_bag()
		if world.kind(c.x, c.y) == "field" and sp != "" and not uses.planted.has(c) and _plantable(c):
			target = c
			act = "Plant %s" % PlantUse.SPECIES[sp].name
	if act == "":  # the mine
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "ladder" and Rect2(d.x - 1.2, d.y - 1.2, d.w + 2.4, d.d + 2.4).has_point(player.pos):
				target = t
				act = {"the old mine": "Enter the mine", "the ladder down": "Climb down", "the ladder up": "Climb up", "the lift": "Take the lift"}[d.name]
				break
	if act == "":  # a way into a town's own scene (Crystal)
		for t in things:
			var d: Dictionary = t.data
			if d.kind == "way" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.0:
				target = t
				act = "Go into the Research Station" if String(d.name).contains("Research Station") else "Go into Crystal"
				break
	if act == "":  # the rides: Ruby's lava tubes, Acorn's zip line
		for t in things:
			var d: Dictionary = t.data
			if d.kind in ["tube", "zipline"] and not d.get("closed", false) and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.7:
				target = t
				act = "Slide down" if d.kind == "tube" else "Zip line"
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
			elif d.kind == "crate" and d.name == "ice box" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 1.8:
				target = t
				act = "Ice box"
			elif d.kind == "crate" and d.name == "anvil" and player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < 2.2:
				target = t
				act = "Forge"
	var tools := _fish_tools()
	tool_btn.visible = false
	if act == "" and fish.is_empty() and not fish_game.visible and (not tools.is_empty() or skills.has("Edges", "Ice saw")):
		var sp := Fishing.spot(world, player.cell())
		if not sp.is_empty():
			target = sp
			if day % 112 / 28 == 3:  # winter: the water is frozen; with an ice saw, cut blocks for the ice boxes
				act = "Cut ice" if skills.has("Edges", "Ice saw") else ""
			elif not tools.is_empty():
				if not fish_tool in tools:
					fish_tool = tools[0]
				var key := "%d,%d" % [sp.at.x, sp.at.y]
				if traps.has(key):
					act = "Check trap" if day > int(traps[key]) else ""
				else:
					act = {"rod": "Fish", "net": "Net", "trap": "Set trap"}[fish_tool]
				tool_btn.visible = tools.size() > 1
				tool_btn.text = "%s ▸" % fish_tool.capitalize()
	if not fish.is_empty():
		act = "Strike!" if fish.state == "bite" else "Reel in"
	seed_btn.visible = target is Vector2i and uses.seeds_in_bag().size() > 1
	seed_btn.text = "Seed ▸"
	use_btn.text = act
	use_btn.visible = act != ""
	sample_btn.visible = target is Node2D and target.get_script() != preload("res://scripts/animal.gd") and target.data.has("sp") and not uses.sampled.has(target.data.sp)


## Talk to someone (the Talk button, Space or E beside them, or clicking them).
func _talk(t) -> void:
	pending_talk = null
	if talk.open:
		return
	var who: String = t.data.name
	if Wear.sells(who) and Supplies.seller(who).is_empty():   # Cotyledon's clothes with pockets (Wear)
		var wt: Array = Wear.talk(who)
		talk.say(wt[0], wt[1])
		_quest("talk:" + who)
		return
	if not Supplies.seller(who).is_empty():       # Acorn's carpenter, Ruby's smith (Crystal's supplies)
		var st: Array = Supplies.talk(who)
		if Wear.sells(who):                        # Philip also sells Ruby's work clothes
			st[1] = Wear.choices(who) + st[1]
		talk.say(st[0], st[1])
		_quest("talk:" + who)
		return
	var said: Array = quests.talk(who)
	people.chat(who, day)
	var ch: Array = said[1].duplicate()
	if ch.is_empty() and people.can_gift(who, day) and not people.giftable(uses).is_empty() and int(quests.step.get("Start", -1)) < 0:
		ch = [["Give a gift", "gift:" + who], ["Goodbye", ""]]
	talk.say(said[0], ch)
	if who == "Bud Early" and not quests.step.has("Budding Friendship") and quests.step.has("Start"):
		_say(quests.start("Budding Friendship"))  # "If you have a second, come to the farm"
		if not int(quests.step.get("Start", -1)) >= 0:  # met at the farm: his lines and the kit now
			var again: Array = quests.talk(who)
			talk.say(again[0], again[1])
	var rep_before := int(quests.step.get("Earning our Reputation", -1))
	if who != "Bud Early" or int(quests.step.get("Budding Friendship", -1)) != 0:
		_quest("talk:" + who)
	if rep_before == 1 and quests.is_done("Earning our Reputation"):
		money += 500
		_say("Lee pays you $ 500 more")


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
		_talk(target)
		return
	if use_btn.text == "Go into Crystal":
		_into_town("Crystal")
		return
	if use_btn.text == "Go into the Research Station":
		Save.write(self, "auto")
		get_tree().change_scene_to_file.call_deferred("res://scenes/station.tscn")
		return
	if use_btn.text in ["Enter the mine", "Climb down", "Climb up", "Take the lift"]:
		_mine_move(use_btn.text)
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
	if use_btn.text in ["Fish", "Net", "Check trap"]:   # the minigame (scripts/fish_game.gd)
		var sp: Dictionary = target
		var tl := "trap" if use_btn.text == "Check trap" else ("net" if use_btn.text == "Net" else "rod")
		if tl == "trap":
			traps.erase("%d,%d" % [sp.at.x, sp.at.y])
		fish_game.start(sp.water, tl, Fishing.tier(uses, tl), day, fmod(minutes / 60.0, 24.0), sp.get("boat", false),
			func(): return get_viewport().get_canvas_transform() * Iso.to_screen(sp.at.x + 0.5, sp.at.y + 0.5, -0.1))
		use_btn.visible = false
		return
	if use_btn.text in ["Slide down", "Zip line"]:
		_ride(target.data)
		return
	if use_btn.text == "Set trap":
		var sp: Dictionary = target
		traps["%d,%d" % [sp.at.x, sp.at.y]] = day
		_say("Trap set: check it tomorrow")
		_find_target()
		return
	if not fish.is_empty():
		_fish_press()
		return
	var said := ""
	var kind := ""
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
		if Economy.pick(r, uses).is_empty():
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


## A ride (owner: Ruby's lava tubes are slides, Acorn has zip lines): carried to where it lands.
func _ride(d: Dictionary) -> void:
	var go: Array = d.get("go", [0, 0])
	var from := player.pos
	var to := Vector2(d.x + 0.5 + go[0], d.y + 0.5 + go[1])
	use_btn.visible = false
	var tw := create_tween()
	tw.tween_method(func(v: Vector2):
		player.pos = v
		player._place()
		_on_moved(), from, to, 0.6 + from.distance_to(to) * 0.06).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		_say("Wheee!" if d.kind == "tube" else "You fly over the forest on the zip line")
		_find_target())


## The fishing tools in the bag (rod, net, trap), each at its best tier.
func _fish_tools() -> Array:
	var out: Array = []
	for tl in ["rod", "net", "trap"]:
		if Fishing.tier(uses, tl) >= 0:
			out.append(tl)
	return out


## What the minigame brought up (FishGame.finished).
func _fish_done(r: Dictionary) -> void:
	match r.get("kind", ""):
		"fish":
			uses.give(r.name, "Fish", 1)
			_quest("fished")
			var lv := skills.gain("Reading animals", 3)
			if lv != "":
				_say(lv)
		"trash":
			uses.give(r.name, "Materials", 1)
		"chest":
			var coins := 20 + fish_rng.randi() % 60
			money += coins
			_say("A treasure chest: $ %d inside" % coins)
		"geode":
			uses.give("Geode", "Treasures", 1)
		"snapped":
			_say("The line snapped")
		"missed":
			_say("It got away")
		"early":
			_say("Too soon: you reel in an empty line")
		"none":
			_say("Nothing biting here with this")
	energy_bar.value -= 0.5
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
		bar.value = Game.health if i == 0 else Game.energy     # the same in Crystal
		bar.show_percentage = false
		bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		bar.position = Vector2(-212, 16 + i * 22)
		bar.size = Vector2(196, 16)
		bar.modulate = Color("d9534f") if i == 0 else Color("e6b54a")
		root.add_child(bar)
		if i == 1:
			energy_bar = bar
		else:
			health_bar = bar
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
	for b in [tool_btn, seed_btn, sample_btn, use_btn]:  # Use names the action (Forage, Harvest, Chop, Plant ...)
		b.custom_minimum_size = Vector2(110, 48)
		b.visible = false
		bar_box.add_child(b)
	sample_btn.text = "Take a sample"
	use_btn.add_theme_color_override("font_color", Color("ffd27a"))
	use_btn.pressed.connect(_use)
	seed_btn.pressed.connect(func(): uses.next_seed(); _find_target())
	tool_btn.pressed.connect(func():
		var ts := _fish_tools()
		if not ts.is_empty():
			fish_tool = ts[(ts.find(fish_tool) + 1) % ts.size()]
		_find_target())
	root.add_child(fish_game)
	fish_game.finished.connect(_fish_done)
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
	quest_label.position = Vector2(12, 12 + minimap.custom_minimum_size.y + 22)
	quest_label.add_theme_color_override("font_color", Color("ffd27a"))
	quest_label.add_theme_font_size_override("font_size", 13)
	root.add_child(quest_label)
	quest_label.visible = false        # the tracked quests show opposite the minimap now (QuestHud)
	root.add_child(QuestHud.new(84.0))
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
	shards.set_anchors_preset(Control.PRESET_FULL_RECT)
	shards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shards.draw.connect(_draw_shards)
	root.add_child(shards)  # the glass, over the light


## What learned skills change (the ones marked * in Bag › Skills).
func _apply_skills() -> void:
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
	uses.give("Carrot seeds", "Crops and forage", 6)
	uses.give("Pea seeds", "Crops and forage", 3)
	for sp in ["parsnip", "kohlrabi", "celeriac", "cauliflower", "broccoli", "romanesco"]:  # Bud's seed box
		uses.give(PlantUse.SPECIES[sp].seed, "Crops and forage", 2)
	uses.give("Watering can", "Tools", 1)
	if rod:
		uses.give("Fishing rod", "Tools", 1)


## A new game: the night of the explosion (docs/story.md, Main Story). You wake in your home on the
## waterfront at half past midnight; white light, glass, darkness; Bud Early comes to help.
## A new game in a session that already played one (back from Crystal, say): Balance's state starts fresh.
func _fresh_state() -> void:
	Game.reset()
	uses = Game.uses
	skills = Game.skills
	quests = Game.quests
	people = Game.people
	bag.uses = uses
	bag.skills = skills
	bag.quests = quests
	bag.people = people


func _exit_tree() -> void:
	if energy_bar:              # carried to Crystal and back
		Game.energy = energy_bar.value
		Game.health = health_bar.value
	Game.day = day


# ---- the rings (owner, 16 Dec 2026): every town has one, a fast travel point ----
const RING := Vector2(11.5, 18.5)      # Good Road's ring, by the waterfront
var ring := Node2D.new()


func _draw_ring() -> void:
	# a standing stone ring, seen in the iso view: a gold-lit ellipse on the ground and its arch
	ring.draw_arc(Vector2(0, 0), 26.0, 0, TAU, 40, Color(0.55, 0.52, 0.5), 5.0)
	ring.draw_arc(Vector2(0, -2), 22.0, 0, TAU, 40, Color(1.0, 0.85, 0.45, 0.5), 2.0)


## Fast travel from the world map: Good Road's ring here, or another town (the world kept in the autosave).
func _fast_travel(city: String) -> void:
	if city == "Good Road":
		player.pos = RING + Vector2(1.0, 1.0)
		player._place()
		_on_moved()
		_say("You step out of Good Road's ring.")
		return
	if world.towns.has(city) and city != "Crystal":    # the towns on the roads: their own ring
		var tc: Vector2i = world.towns[city]
		player.pos = Vector2(tc.x * N + ChunkData.RING_AT.x + 1.5, tc.y * N + ChunkData.RING_AT.y + 2.5)
		player._place()
		_load_around(true)
		_on_moved()
		_say("You step out of %s's ring." % city)
		return
	Save.write(self, "auto")
	Game.arrive = city
	if city == "Crystal":
		get_tree().change_scene_to_file.call_deferred("res://scenes/ken_yard.tscn")


## Reaching a town by land (owner, 16 Dec 2026): the map clears round it and you are told where you are.
func _town_reached() -> void:
	var tn := world.town_at(world.chunk_of(player.cell().x, player.cell().y))
	if tn != "" and not worldmap.seen.has(tn):
		worldmap.seen.append(tn)
		_say("You reach %s." % ("the Capital" if tn == "Capital" else tn))


## Crystal by land: through the town and into Ken's yard (the dogsledding north).
func _into_town(tn: String) -> void:
	Save.write(self, "auto")
	Game.arrive = tn
	if tn == "Crystal":
		get_tree().change_scene_to_file.call_deferred("res://scenes/ken_yard.tscn")


func _arrive_by_ring() -> void:
	var d := Save.read("auto")
	if not d.is_empty():
		Save.unpack(self, d, false)      # the world as you left it; the bag, money and Crystal stay live
	day = Game.day if Game.day > day else day
	player.pos = RING + Vector2(1.0, 1.0)
	player._place()
	_apply_skills()
	_load_around(true)
	_weather_morning.call_deferred()
	_on_moved()
	_say("You step out of Good Road's ring.")


func _new_game() -> void:
	day = 0
	minutes = 24.5 * 60.0
	player.pos = Vector2(5.5, 21.5)
	player._place()
	start_cell = player.cell()
	_say(quests.start("Start"))
	# Shown, not told (owner, 11 Dec 2026): white light, the window's glass flying everywhere, then darkness.
	flash.color = Color(1, 1, 1, 1)
	_burst_glass()
	var tw := create_tween()
	tw.tween_interval(0.35)  # the white holds while the glass comes in
	tw.tween_property(flash, "color", Color(1, 1, 1, 0.25), 0.7)
	tw.tween_property(flash, "color", Color(0, 0, 0, 1), 0.5)  # then darkness
	tw.tween_interval(1.6)
	tw.tween_callback(func(): _place_floor_glass())
	tw.tween_property(flash, "color", Color(0, 0, 0, 0), 1.8)
	tw.tween_callback(func(): talk.say([
		["Bud Early", "%s! %s, can you hear me? It's Bud. Don't move too fast, there's glass all over you." % [quests.PLAYER, quests.PLAYER]],
		["Bud Early", "Something blew, out over the sea. The whole town's down on the shore. Come on, slowly. Can you walk?"]]))


## The window blowing in: shards burst from it, spin and fly past you, catching the light.
func _burst_glass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	shard_list.clear()
	for k in 46:
		var a := rng.randf_range(-PI, PI)
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 4)
		for j in n:  # an irregular sliver: long along one axis
			var aa := TAU * j / n + rng.randf_range(-0.4, 0.4)
			pts.append(Vector2(cos(aa) * rng.randf_range(0.6, 1.0), sin(aa) * rng.randf_range(0.15, 0.45)))
		shard_list.append({"dir": Vector2(cos(a), sin(a) * 0.8), "speed": rng.randf_range(260.0, 900.0),
			"spin": rng.randf_range(-9.0, 9.0), "rot": rng.randf_range(0.0, TAU), "size": rng.randf_range(10.0, 46.0),
			"delay": rng.randf_range(0.0, 0.25), "pts": pts, "glint": rng.randf()})
	shard_t = 0.0


func _shard_tick(delta: float) -> void:
	if shard_t < 0.0:
		return
	shard_t += delta
	if shard_t > 1.9:
		shard_t = -1.0
	shards.queue_redraw()


func _draw_shards() -> void:
	if shard_t < 0.0:
		return
	var vs := get_viewport().get_visible_rect().size
	var from := vs * Vector2(0.42, 0.4)  # the window
	for sh in shard_list:
		var t: float = shard_t - sh.delay
		if t <= 0.0:
			continue
		var grow: float = 1.0 + t * 2.2  # coming toward you
		var at: Vector2 = from + sh.dir * sh.speed * t + Vector2(0, 160.0 * t * t)
		var rot: float = sh.rot + sh.spin * t
		var fade := clampf(1.6 - t, 0.0, 1.0)
		var poly := PackedVector2Array()
		for q in sh.pts:
			poly.append(at + (q as Vector2).rotated(rot) * sh.size * grow)
		shards.draw_colored_polygon(poly, Color(0.82, 0.93, 0.97, 0.55 * fade))
		poly.append(poly[0])
		shards.draw_polyline(poly, Color(0.25, 0.42, 0.5, 0.85 * fade), 1.5, true)
		var g := absf(sin(rot * 1.7 + sh.glint * TAU))  # a glint as it turns
		if g > 0.8:
			shards.draw_line(poly[0], poly[1], Color(1, 1, 1, fade * (g - 0.8) * 5.0), 2.5, true)


## Glass on the floor where you woke: small glints that wink, until the Start night is over.
func _place_floor_glass() -> void:
	floor_glass.visible = true
	floor_glass.set_meta("at", player.pos)
	floor_glass.queue_redraw()


func _draw_floor_glass() -> void:
	if not floor_glass.visible or not floor_glass.has_meta("at"):
		return
	var c: Vector2 = floor_glass.get_meta("at")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 40:
		var p := c + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
		var s := Iso.to_screen(p.x, p.y, world.height_at(p))
		var a := rng.randf_range(0.0, TAU)
		var l := rng.randf_range(2.0, 5.0)
		var tw := absf(sin(glint_t * rng.randf_range(1.5, 4.0) + k))
		floor_glass.draw_line(s - Vector2(cos(a), sin(a) * 0.5) * l, s + Vector2(cos(a), sin(a) * 0.5) * l,
			Color(0.8, 0.92, 1.0, 0.35 + 0.55 * tw), 1.2)
		if tw > 0.93:
			floor_glass.draw_circle(s, 1.6, Color(1, 1, 1, 0.9))


func _quest(e: String) -> void:
	for line in quests.event(e):
		if line != "":
			_say(line)
	_update_tracker()


func _update_tracker() -> void:
	quest_label.text = quests.tracker()


## A choice in the talk box.
func _chose(e: String) -> void:
	match e:
		"gonow":  # Start ends: straight into Closer Look, out in Lee's boat at first light
			if int(quests.step.get("Start", -1)) >= 0:  # Lee offers this at any point of the night: it ends Start
				quests.step["Start"] = Quests.QUESTS["Start"].steps.size() - 1
			_quest("gonow")
			minutes = 5.0 * 60.0  # the clock starts again at 5 am (same date: the night belongs to it)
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
		var wb when String(wb).begins_with("wear-buy:"):
			var item := String(wb).trim_prefix("wear-buy:")
			var why := Wear.buy(item)
			if why == "":
				Wear.put_on(item)
				why = "You put on the %s: %s" % [item.to_lower(), Wear.effect(item).trim_suffix(" when equipped")]
			_say(why)
			money = GameState.g().money
		var wo when String(wo).begins_with("wear-on:"):
			Wear.put_on(String(wo).trim_prefix("wear-on:"))
			_say("You put on the %s" % String(wo).trim_prefix("wear-on:").to_lower())
		var bp when String(bp).begins_with("buy:"):
			var why := Supplies.buy(String(bp).trim_prefix("buy:"))
			_say(why if why != "" else "Bought: the %s are in the passage pack" % String(Supplies.seller(String(bp).trim_prefix("buy:")).item).to_lower())
			money = GameState.g().money
		var gp when String(gp).begins_with("gift:"):
			_gift_menu(String(gp).trim_prefix("gift:"))
		"reputation":
			_say(quests.start("Earning our Reputation"))
			money += 500
			_say("Lee pays you $ 500 for the journey")
		"likewhat":
			talk.say(Quests.LIKE_WHAT)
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
				talk.say([["Lee Starbeard", "Get some sleep. Tomorrow, the road."]])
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
	stand_ins.set_zoom(ZOOMS[zoom_i])
	if view3d:                    # in 3D the camera comes in close or draws back (the same three steps)
		view3d.set_zoom(zoom_i)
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
	if Engine.get_process_frames() % 30 == 0:      # the zone you're in (Ecology): its fish, its animals
		var pc := player.cell()
		Ecology.here = world.zone_of(world.chunk_of(pc.x, pc.y))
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
	if build_queue.is_empty() and not player.build_some(3.0):  # walking paths, 3 ms a frame
		for c in prefetch:  # then the next ring of land, one chunk a frame
			if not world.chunks.has(c):
				world.get_chunk(c)
				break
	_fish_tick(delta)
	_boat_tick(delta)
	_horizon_tick(delta)
	_shard_tick(delta)
	if floor_glass.visible:
		if int(quests.step.get("Start", -1)) < 0:
			floor_glass.visible = false
		else:
			glint_t += delta
			if fmod(glint_t, 0.12) < delta:
				floor_glass.queue_redraw()
	var hr := fmod(minutes / 60.0, 24.0)
	glow.visible = (hr < 7.5 or hr > 19.0) and view3d == null  # the glow defies the night (the 3D view has its own)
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
	player.step(v if view3d else screen_to_tile_dir(v), delta)   # in 3D, up on the screen is up the map
	if view3d:
		boat_node.visible = false
		floor_glass.visible = false
		view3d.follow(player.pos, heading, player.pos.distance_to(_last3d) > 0.001 and boat_mode == "", delta, boat_mode != "")
		view3d.set_hour(fmod(minutes / 60.0, 24.0))
		view3d.set_bobber(null if fish.is_empty() else Vector2(fish.spot.at.x + 0.5, fish.spot.at.y + 0.5), not fish.is_empty() and fish.get("state", "") == "bite")
		_last3d = player.pos


## The day clock and the light: night is dark blue, dawn and dusk are warm.
func _clock(delta: float) -> void:
	# The Start night is its own stretch of time, like a Stardew festival day (owner, 11 Dec 2026): it
	# begins at 12:30 am and the clock stands still while you talk to everyone on the shore. Lee's trip
	# (Closer Look) starts it again at 5 am.
	if int(quests.step.get("Start", -1)) < 0:
		minutes += delta * MINUTES_PER_SECOND
	if minutes >= 26.0 * 60.0:  # 2 am: the day ends (as in Stardew Valley), the next starts at 6
		minutes = 6.0 * 60.0
		day += 1
		Ecology.step()          # the ecosystems' day (docs/ecosystems.md)
		uses.new_day(day)
		_food_night()
		if not shipping.is_empty():
			var n := 0
			for x in shipping:
				n += int(x[1])
			var paid := Economy.pay(shipping, skills)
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
	rain.visible = mine_level() == 0
	tint.color = c


func _on_moved() -> void:
	_load_around()
	_town_reached()
	for t in things_layer.get_children():   # people with sprites show their back when you're behind them
		if t is Thing and t.data.kind == "npc" and absf(t.data.x - player.pos.x) + absf(t.data.y - player.pos.y) < 14.0:
			var behind: bool = player.pos.x + player.pos.y < float(t.data.x + t.data.y) - 0.5
			if bool(t.data.get("back", false)) != behind:
				t.data["back"] = behind
				t.queue_redraw()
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
	if pending_talk != null and is_instance_valid(pending_talk) and not talk.open \
			and player.pos.distance_to(Vector2(pending_talk.data.x + 0.5, pending_talk.data.y + 0.5)) < TALK_REACH:
		player.path = PackedVector2Array()  # arrived beside the person you clicked
		_talk(pending_talk)
	var c := player.cell()
	if start_cell != Vector2i.ZERO and (c - start_cell).length() > 2.5:
		_quest("moved")
	var cdh: ChunkData = world.get_chunk(world.chunk_of(c.x, c.y))
	if cdh and cdh.piece.begins_with("the Capital"):
		_quest("capital")
	if cdh and cdh.piece.begins_with("Bud") and quests.step.has("Start") and not quests.step.has("Budding Friendship") and quests.is_done("Start"):
		_say(quests.start("Budding Friendship"))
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


## Space and E come here first (11 Dec 2026): a button you had clicked kept the keyboard focus and took
## Space for itself, so Space beside a person did nothing. Menus and the name form still get them.
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_SPACE or e.keycode == KEY_E)):
		return
	if bag.shown or worldmap.visible or saves.shown or cook_menu.visible or (title.is_inside_tree() and title.visible):
		return
	if talk.open:
		talk.next()
	else:
		_use()
	get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		bag.toggle()      # the bag on a controller (owner): Start opens and closes it
		_quest("bag")
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_M:
			_toggle_map()
		elif e.keycode == KEY_I or e.keycode == KEY_TAB or (e.keycode == KEY_ESCAPE and bag.shown):
			bag.toggle()
			_quest("bag")
		elif e.keycode == KEY_F:
			_sample()
		elif e.keycode == KEY_F5:
			_say("Saved" if Save.write(self, "auto", get_viewport().get_texture().get_image()) else "Could not save")
		elif e.keycode == KEY_ESCAPE and saves.shown:      # Esc: back from the saves screen to the bag
			saves.show_screen(false)
			saves.closed.emit()
		elif e.keycode == KEY_ESCAPE and not worldmap.visible:   # Esc opens the bag (owner, 22 Dec 2026); Saves is a tab in it
			bag.toggle()
			_quest("bag")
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
			if view3d:
				_tap3d(e.position)
			else:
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


## The person drawn under a point on screen (their figure, feet to head), nearest the front first.
func _person_at(p: Vector2):
	var hit = null
	var depth := -INF
	for t in things:
		var d: Dictionary = t.data
		if d.kind != "npc":
			continue
		var feet := Iso.to_screen(d.x + 0.5, d.y + 0.5, d.level)
		var r := Rect2(feet.x - 12, feet.y - d.h * Iso.LH - 10, 24, d.h * Iso.LH + 16)
		if r.has_point(p) and d.x + d.y > depth:
			depth = d.x + d.y
			hit = t
	return hit


## Tap to walk in the 3D view: the ground under the finger (or a person near it).
func _tap3d(p: Vector2) -> void:
	if talk.open:
		return
	var at: Vector2 = view3d.screen_to_tile(p)
	for t in things:
		var d: Dictionary = t.data
		if d.kind == "npc" and Vector2(d.x + 0.5, d.y + 0.5).distance_to(at) < 1.3:
			if player.pos.distance_to(Vector2(d.x + 0.5, d.y + 0.5)) < TALK_REACH:
				_talk(t)
			else:
				pending_talk = t
				player.walk_to(Vector2i(d.x, d.y + 1) if world.standable(d.x, d.y + 1) else Vector2i(d.x + 1, d.y))
			return
	var c := Vector2i(floori(at.x), floori(at.y))
	if world.standable(c.x, c.y):
		pending_talk = null
		player.walk_to(c)


## Tap to walk: find the tile under the finger, trying the higher levels first.
func _tap(p: Vector2) -> void:
	if talk.open:
		return
	var who = _person_at(p)
	if who != null:  # clicked a person: talk, walking over first if they're out of reach
		var at := Vector2(who.data.x + 0.5, who.data.y + 0.5)
		if player.pos.distance_to(at) < TALK_REACH:
			_talk(who)
			return
		pending_talk = who
		var best := Vector2i(-99999, -99999)
		for o in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var c: Vector2i = Vector2i(who.data.x, who.data.y) + o
			if world.standable(c.x, c.y) and Vector2(c).distance_to(player.pos) < Vector2(best).distance_to(player.pos):
				best = c
		player.walk_to(best if best.x > -99999 else Vector2i(who.data.x, who.data.y))
		return
	pending_talk = null
	for lv in [2, 1, 0]:
		var t := Iso.to_tile(p, lv)
		var c := Vector2i(floori(t.x), floori(t.y))
		if world.level(c.x, c.y) == lv and world.standable(c.x, c.y):
			player.walk_to(c)
			return
