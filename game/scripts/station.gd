extends Node3D
## The Research Station, part one (owner, 16 Dec 2026; docs/story.md, Retaking the Research Station;
## docs/world.md: about ten domes joined by corridors on the ground; horror in the spirit of Dead Space while
## the Grime holds it; the quests map: Retake the Research Station, React and fight).
## After the passage's vista: Bess Friend, the vet and the station's last survivor untouched by the Grime,
## runs to you from her camp ("You've got to help me! They're sick- we have to get inside."), tells her
## story, gives you food for HP before the first door, and won't climb into the vents (she is
## claustrophobic). You climb through the vent, drop into the dark first dome, and unlock its door from the
## inside for her: +10 friendship. Her lines are in dialogue/bess.dialogue (her numbers in data/bess.json).

const DOG := "res://assets/animals/alaskan_husky-rigged.glb"
const MUSHER := "res://assets/props/musher.glb"
const DOME := Vector3(0, 0, -12)       # the first dome
const DOME_R := 7.0
const DOOR := Vector3(0, 0, -5.0)      # its door, facing the camp
const VENT := Vector3(6.6, 0, -9.5)    # the vent grate on its side
const CAMP := Vector3(5, 0, 14)
const TUNNEL := Vector3(60, 0, 0)      # the vent crawl (off the map), entrance to exit along -z
const TUNNEL_LEN := 12.0
const WALK := 3.2

var cam := Camera3D.new()
var me: Node3D
var me_anim: AnimationPlayer
var pos := Vector3(-2, 0, 22)
var facing := PI
var move_in := Vector2.ZERO         # tests set this
var bess: Node3D
var bess_anim: AnimationPlayer
var bess_pos := CAMP + Vector3(-1.5, 0, 0)
var stage := "meet"                 # meet, story, to_door, at_door, vent, inside, opened
var where := "outside"              # outside, tunnel, inside
var door: Node3D
var door_open := 0.0
var lights: Array = []              # the inside lights that flicker
var clock := 0.0
var near := {}
var prompt := Label.new()
var say_label := Label.new()
var say_time := 0.0
var panel := PanelContainer.new()
var panel_body := VBoxContainer.new()
var chud := CrystalHud.new()
var bag: Bag = preload("res://scripts/bag.gd").new()
var lines: Dictionary = {}
var swarm := AudioStreamPlayer.new()
var stick: Control = null
var practice_mode := ""
var world_env: Environment
var sun: DirectionalLight3D
var labs := StationLabs.new()      # part two: the labs, the cure, the grimed people
var solids: Array = []              # the other domes [centre, radius] and corridors [a, b, half width]: solid (owner, 17 Dec 2026)
var patches: Array = []             # the purple Grime on the ground [centre, radius]: it hurts to touch
var cam_yaw := 0.0                  # the camera turns with you (owner: the door must come into view)
var grime_tick := 0.0
var skitter: Node3D                 # something glimpsed in the ducts
var skitter_t := -1.0
var my_barnacles: Array = []
const GH := Vector3(-20, 0, -18)    # the greenhouse: the second dome, joined to the first by a corridor
const GH_R := 6.0
var gh_door: Node3D
var gh_door_open := 0.0
var gh_dir := Vector3.ZERO
var gh_a := Vector3.ZERO            # the corridor: from the first dome's wall to the greenhouse's
var gh_b := Vector3.ZERO
## Part four (owner's step, 17 Dec 2026): more of the station opens, each room's door unlocked by what a
## cured worker knows. The greenhouse (Jess Talkinn's code), the galley (Pete Moss's key; Juan Daysoon),
## the roost (Juan's code; Ben Lookin and his cliff swallow Swell's empty roost; owner, 22 Dec 2026: no planes, only cliff swallows (owner, 26 Dec 2026: the mount is a giant cliff swallow, not a griffin)). Curing Ben starts Liberate Bird (docs/story.md).
const ROOMS := [
	{"id": "greenhouse", "at": Vector3(-20, 0, -18), "r": 6.0, "key": "Greenhouse code", "door": "4f7a5a", "floor": "3f5a3a", "event": "door:2",
		"open": "1-2-0-9. The keypad blinks green and the door hisses open on a corridor; at its end, purple grow lights."},
	{"id": "hangar", "at": Vector3(18, 0, -22), "r": 5.6, "key": "Roost code", "door": "4a5a7a", "floor": "50545c", "event": "door:hangar",
		"open": "Juan's code: the roost door grinds up. Inside, a giant cliff swallow's roost: a mud nest on the wall, a perch, a saddle on its rack. No swallow."},
	{"id": "galley", "at": Vector3(-6, 0, -36), "r": 5.2, "key": "Galley key", "door": "7a5a3a", "floor": "5a4a3a", "event": "door:galley",
		"open": "Pete's key turns. The galley: tables, a cold stove, and a pantry that smells of bread gone hard."},
]
## Who knows what, once cured: the key to the next room.
const KNOWS := {"Jess Talkinn": "Greenhouse code", "Pete Moss": "Galley key", "Juan Daysoon": "Roost code"}
var rooms := {}                    # id -> {door: Node3D, dir, a, b, open: float}


func _ready() -> void:
	SceneBudget.apply.call_deferred(self)   # inside the browser's frame (scripts/scene_budget.gd)
	practice_mode = Practice.take() if Practice.mode.begins_with("station") else ""
	lines = Lines.merge_into(JSON.parse_string(FileAccess.get_file_as_string("res://data/bess.json")), "res://dialogue/bess.dialogue")
	_environment()
	_ground()
	_ridges()
	_domes()
	_first_dome()
	add_child(labs)
	labs.setup(self, DOME)
	_greenhouse()
	_tunnel()
	_camp()
	_people()
	add_child(cam)
	cam.fov = 60
	add_child(swarm)
	swarm.stream = load("res://assets/sounds/enemies/swarm_spawn.wav")   # kept for an enemy swarm (owner)
	swarm.volume_db = -18.0
	_ui()
	var q: Quests = GameState.g().quests
	if not q.step.has("Retake the Research Station"):
		q.start("Retake the Research Station")
	if practice_mode == "station:labs":       # Practice: the door opened for Bess, in the labs
		_give_food()
		q.event("talk:Bess Friend")
		q.event("door:1")
		stage = "opened"
		where = "inside"
		door_open = 1.0
		pos = DOOR + Vector3(0, 0, -2.4)
		bess_pos = DOOR + Vector3(0, 0, -1.6)
	if practice_mode == "station:vent":       # Practice: Bess met, the food given, at the vent
		stage = "at_door"
		_give_food()
		pos = VENT + Vector3(1.2, 0, 0.8)
		bess_pos = DOOR + Vector3(-1.4, 0, 1.8)
		q.event("talk:Bess Friend")
	_place_cam(true)


# ---------- the place ----------

func _flat(c: Color, both := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(size: Vector3, at: Vector3, col: Color, parent: Node = self, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	var m := _flat(col)
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("7d97c4")
	sm.sky_horizon_color = Color("e2e6ee")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color("dde3ec")
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	world_env = env
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -40, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	FlatteringLight.apply(self, env, sun)


func _ground() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	g.mesh = pm
	g.material_override = _flat(Color("eef1f7"))
	add_child(g)
	var t := MeshInstance3D.new()          # the camp is where the snow gives way to summer tundra
	var tp := PlaneMesh.new()
	tp.size = Vector2(40, 22)
	t.mesh = tp
	t.position = Vector3(8, 0.01, 22)
	t.material_override = _flat(Color("7c7a52"))
	add_child(t)


## Pressure ridges and ice cliffs round the station (owner, 22 Dec 2026: block the long view): a full ring,
## low toward the camp in the south, so the station reads as a closed place on the ice.
func _ridges() -> void:
	PackLook.ring(self, Vector3(0, 0, -8), 56.0, 68.0, 0.0, TAU, "station", 11, 7.0, 16.0, 0.15, 0.35, PI * 0.5)


func _dome(at: Vector3, r: float, hollow := false) -> MeshInstance3D:
	var dm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.4
	sm.is_hemisphere = true
	sm.radial_segments = 32
	sm.rings = 10
	dm.mesh = sm
	dm.position = at
	dm.material_override = _flat(Color("e4e8ee"), hollow)
	add_child(dm)
	return dm


func _domes() -> void:
	# the rest of the station, as from the vista: domes joined by corridors on the ground, all dark
	var others := [Vector3(-20, 0, -18), Vector3(18, 0, -22), Vector3(-6, 0, -36), Vector3(26, 0, -6), Vector3(-30, 0, -2)]
	for k in others.size():
		var rk := 6.0 - k * 0.4
		_dome(others[k], rk, k < 3)           # the greenhouse, the hangar and the galley are hollow: you go in
		solids.append([others[k], rk])
		var a: Vector3 = DOME
		var b: Vector3 = others[k]
		var dirv := (b - a).normalized()
		var a2 := a + dirv * DOME_R        # from wall to wall, not into the domes
		var b2 := b - dirv * rk
		var mid := (a2 + b2) / 2.0 + Vector3(0, 1.3, 0)
		solids.append([a2, b2, 1.4])
		var c := _box(Vector3(2.6, 2.6, a2.distance_to(b2)), mid, Color("b9bec8"))
		c.look_at_from_position(mid, b + Vector3(0, 1.3, 0), Vector3.UP)
	var mast := _box(Vector3(0.5, 22, 0.5), Vector3(-9, 11, -16), Color("c8cbd2"))
	mast.name = "Mast"
	for k in 40:          # the Grime outside: purple stains creeping from the domes (docs/world.md)
		var gp := Vector3(randf_range(-28, 28), 0.02, randf_range(-34, -4))
		if gp.distance_to(DOME) < DOME_R + 0.5:
			continue
		var rad := randf_range(0.4, 1.6)
		patches.append([gp, rad])
	_patch_mesh(patches, Color(0.38, 0.16, 0.44))


## The Grime's purple stains as one flat mesh (one draw call for them all).
func _patch_mesh(list: Array, col: Color) -> void:
	var parts: Array = []
	for pt in list:
		var cm := CylinderMesh.new()
		cm.top_radius = float(pt[1])
		cm.bottom_radius = float(pt[1])
		cm.height = 0.02
		cm.radial_segments = 24
		cm.rings = 1
		parts.append([cm, Transform3D(Basis(), pt[0]), col])
	var mi := MeshInstance3D.new()
	mi.mesh = StationLabs.merged(parts)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The rooms off the first dome: each a floor, the corridor's inside, a locked door in the first dome's wall
## (StationLabs fills them: the greenhouse's beds and tank, the galley, the roost's empty stall).
func _greenhouse() -> void:
	for rm in ROOMS:
		var at: Vector3 = rm.at
		var dirv := (at - DOME).normalized()
		var a := DOME + dirv * DOME_R
		var b := at - dirv * float(rm.r)
		var fl := _box(Vector3(rm.r * 1.7, 0.05, rm.r * 1.7), at + Vector3(0, 0.02, 0), Color(rm.floor))
		fl.name = "Floor_" + rm.id
		var cf := _box(Vector3(2.0, 0.05, a.distance_to(b) + 1.2), (a + b) / 2.0 + Vector3(0, 0.03, 0), Color("4a4d55"))
		cf.name = "Corridor_" + rm.id
		cf.look_at_from_position(cf.position, b + Vector3(0, 0.03, 0), Vector3.UP)
		var dr := Node3D.new()
		dr.position = DOME + dirv * (DOME_R - 0.6)
		dr.look_at_from_position(dr.position, at, Vector3.UP)
		add_child(dr)
		var pnl := _box(Vector3(1.6, 2.2, 0.25), Vector3(0, 1.1, 0), Color(rm.door), dr)
		pnl.name = "Panel"
		var kp := _box(Vector3(0.25, 0.35, 0.06), Vector3(1.05, 1.3, 0.2), Color("ffb030"), dr, true)
		kp.name = "Keypad"
		rooms[rm.id] = {"door": dr, "dir": dirv, "a": a, "b": b, "open": 0.0, "room": rm, "unlocked": false}
	gh_door = rooms["greenhouse"].door
	gh_dir = rooms["greenhouse"].dir
	gh_a = rooms["greenhouse"].a
	gh_b = rooms["greenhouse"].b
	labs.setup_greenhouse(GH, GH_R)
	labs.setup_galley(ROOMS[2].at)
	labs.setup_hangar(ROOMS[1].at)


## Where the player is inside: the first dome, or an open room and its corridor.
func _inside_at(p: Vector3) -> bool:
	if Vector2(p.x - DOME.x, p.z - DOME.z).length() < DOME_R - 1.0:
		return true
	for id in rooms:
		var rm: Dictionary = rooms[id]
		if not rm.unlocked:
			continue
		var at: Vector3 = rm.room.at
		if Vector2(p.x - at.x, p.z - at.z).length() < float(rm.room.r) - 1.0:
			return true
		var d2 := Vector2(rm.dir.x, rm.dir.z)
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(rm.a.x, rm.a.z) - d2 * 1.2, Vector2(rm.b.x, rm.b.z) + d2 * 1.2)
		if q.distance_to(Vector2(p.x, p.z)) < 0.9:
			return true
	return false


func _first_dome() -> void:
	_dome(DOME, DOME_R, true)          # hollow: you will be inside it
	var fl := _box(Vector3(12, 0.05, 12), DOME + Vector3(0, 0.02, 0), Color("4a4d55"))
	fl.name = "Floor"
	door = Node3D.new()
	door.position = DOOR
	add_child(door)
	_box(Vector3(2.6, 2.6, 0.5), Vector3(0, 1.3, -0.2), Color("8a8f99"), door)        # the frame
	var panel3 := _box(Vector3(1.6, 2.2, 0.3), Vector3(0, 1.1, 0.1), Color("d2552f"), door)
	panel3.name = "Panel"
	_box(Vector3(0.3, 0.3, 0.05), Vector3(1.0, 1.3, 0.3), Color("ff4030"), door, true)   # its lock light
	var v := Node3D.new()                  # the vent grate, low on the dome's side
	v.position = VENT
	v.look_at_from_position(VENT, DOME, Vector3.UP)
	add_child(v)
	_box(Vector3(1.0, 0.7, 0.2), Vector3(0, 0.45, 0), Color("5a5d66"), v)
	for k in 4:
		_box(Vector3(0.9, 0.05, 0.22), Vector3(0, 0.2 + k * 0.15, 0), Color("2a2c31"), v)
	# inside: benches, a toppled chair, Grime on the floor, lights that flicker; dark and quiet
	for b in [Vector3(-3.5, 0.5, -14), Vector3(3.2, 0.5, -15), Vector3(-1, 0.5, -17)]:
		_box(Vector3(2.6, 1.0, 0.9), b, Color("6a6e78"))
	var chair := _box(Vector3(0.5, 0.9, 0.5), Vector3(1.6, 0.25, -10.5), Color("2f3340"))
	chair.rotation.z = PI / 2
	var inside_patches: Array = []
	for k in 9:
		var gp := DOME + Vector3(randf_range(-5, 5), 0.06, randf_range(-5, 4))
		inside_patches.append([gp, randf_range(0.3, 1.1)])
	_patch_mesh(inside_patches, Color(0.42, 0.14, 0.48))
	patches += inside_patches
	for at in [DOME + Vector3(-3, 3.8, -2), DOME + Vector3(3, 3.8, 1)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 9.0
		l.light_color = Color("d9e8ff")
		l.light_energy = 0.0
		add_child(l)
		lights.append(l)


func _tunnel() -> void:
	# the vent: a low square duct, too tight to stand in (Bess won't); light at the far end
	var t := Node3D.new()
	t.position = TUNNEL
	add_child(t)
	var c := Color("6b6f78")
	_box(Vector3(1.2, 0.05, TUNNEL_LEN), Vector3(0, 0, -TUNNEL_LEN / 2.0), c, t)
	_box(Vector3(1.2, 0.05, TUNNEL_LEN), Vector3(0, 1.0, -TUNNEL_LEN / 2.0), c, t)
	_box(Vector3(0.05, 1.0, TUNNEL_LEN), Vector3(-0.6, 0.5, -TUNNEL_LEN / 2.0), c, t)
	_box(Vector3(0.05, 1.0, TUNNEL_LEN), Vector3(0.6, 0.5, -TUNNEL_LEN / 2.0), c, t)
	for k in 6:       # seams, and Grime that has got into the duct
		_box(Vector3(1.2, 0.04, 0.06), Vector3(0, 0.03, -k * 2.0 - 1.0), Color("3a3c42"), t)
	_box(Vector3(0.7, 0.03, 1.4), Vector3(0.1, 0.04, -7.5), Color(0.42, 0.14, 0.48), t)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.8, -TUNNEL_LEN + 0.5)
	l.omni_range = 6.0
	l.light_energy = 0.8
	t.add_child(l)
	skitter = Node3D.new()          # something in the ducts: a low dark shape, glimpsed crossing far ahead
	t.add_child(skitter)
	for k in 3:
		var sg := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12 - k * 0.025
		sm.height = sm.radius * 1.2
		sg.mesh = sm
		sg.position = Vector3(-k * 0.16, 0.1, 0)
		sg.material_override = _flat(Color(0.12, 0.06, 0.14))
		skitter.add_child(sg)
	for k in 6:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.02, 0.02, 0.22)
		leg.mesh = bm
		leg.position = Vector3(-0.12 + (k / 2) * 0.12, 0.05, 0)
		leg.rotation.y = 0.5 * (k % 2 * 2 - 1)
		leg.material_override = _flat(Color(0.12, 0.06, 0.14))
		skitter.add_child(leg)
	skitter.visible = false
	var back := OmniLight3D.new()
	back.position = Vector3(0, 0.8, 0.4)
	back.omni_range = 3.0
	back.light_energy = 0.4
	t.add_child(back)


func _camp() -> void:
	# Bess's camp: her tent, a fire, and her team of six on a picket line
	var tent := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.4, 1.6, 2.8)
	tent.mesh = pm
	tent.position = CAMP + Vector3(2.5, 0.8, 1.5)
	tent.material_override = _flat(Color("c77b2e"))
	add_child(tent)
	var fire := OmniLight3D.new()
	fire.position = CAMP + Vector3(0, 0.6, 0)
	fire.light_color = Color("ffb060")
	fire.light_energy = 1.2
	fire.omni_range = 6.0
	add_child(fire)
	_box(Vector3(0.5, 0.25, 0.5), CAMP + Vector3(0, 0.12, 0), Color("ff8a3c"), self, true)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alaskan_husky.json"))
	var colours: Dictionary = data["coat"]["colours"]
	var variants: Array = data["coat"]["variants"]
	var team: Array = lines.get("team", [])
	_box(Vector3(0.05, 0.05, 9.0), CAMP + Vector3(-4, 0.3, 1.5), Color("3a2a1c"))          # the picket line
	var packed = load(DOG)
	for k in team.size():
		var dog: Node3D = packed.instantiate() if packed else Node3D.new()
		add_child(dog)
		DogLook.dress(dog, variants[(k * 3 + 2) % variants.size()], colours, 30.0 + k, false)
		dog.position = CAMP + Vector3(-4.6 + (k % 2) * 1.2, 0, -2.0 + k * 1.4)
		dog.rotation.y = PI / 2 if k % 2 == 0 else -PI / 2
		for c in dog.find_children("*", "AnimationPlayer", true, false):
			var a := c as AnimationPlayer
			var pose := "pose_lie_straight" if k % 3 == 0 else "pose_sit_straight"
			if a.has_animation(pose):
				a.play(pose)
		var l := Label3D.new()
		l.text = team[k]
		l.font_size = 32
		l.outline_size = 8
		l.pixel_size = 0.009
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0, 1.3, 0)
		dog.add_child(l)


func _people() -> void:
	var mp = load(MUSHER)
	me = mp.instantiate() if mp else Node3D.new()
	add_child(me)
	me_anim = _anim(me)
	bess = CastMember.make("bess_friend")  # Bess from her approved design (red kuspuk, cream trim, copper braid)
	add_child(bess)
	bess_anim = (bess as CastMember).player
	var bl := Label3D.new()
	bl.text = "Bess Friend"
	bl.font_size = 40
	bl.outline_size = 10
	bl.pixel_size = 0.009
	bl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bl.position = Vector3(0, 2.2, 0)
	bess.add_child(bl)


func _anim(n: Node) -> AnimationPlayer:
	for c in n.find_children("*", "AnimationPlayer", true, false):
		var a := c as AnimationPlayer
		for k in ["run", "work"]:
			if a.has_animation(k):
				a.get_animation(k).loop_mode = Animation.LOOP_LINEAR
		return a
	return null


func _play(a: AnimationPlayer, n: String, speed: float) -> void:
	if a == null or not a.has_animation(n):
		return
	if a.assigned_animation != n:
		a.play(n, 0.25)
	a.speed_scale = speed


# ---------- the screen ----------

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var out := Button.new()                 # out onto the ice: the eastern continent (owner, 23 Dec 2026)
	out.name = "Outside"
	out.text = "Outside"
	out.anchor_left = 0.5
	out.anchor_right = 0.5
	out.offset_left = -60
	out.offset_right = 60
	out.offset_top = 12
	out.custom_minimum_size = Vector2(120, 44)
	out.pressed.connect(func():
		Game.arrive = "ring:Research Station"
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	layer.add_child(out)
	layer.add_child(chud)
	add_child(bag)
	chud.attach_bag(bag)
	for l in [prompt, say_label]:
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		layer.add_child(l)
	prompt.add_theme_font_size_override("font_size", 24)
	prompt.add_theme_color_override("font_color", Color("ffe27a"))
	prompt.anchor_left = 0.5
	prompt.anchor_right = 0.5
	prompt.anchor_top = 1.0
	prompt.anchor_bottom = 1.0
	prompt.offset_top = -130
	prompt.offset_left = -420
	prompt.offset_right = 420
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_label.position = Vector2(16, CrystalHud.below_map())
	say_label.size = Vector2(760, 90)
	say_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_label.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.2, 0.92)
	sb.border_color = Color("f3d27a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -200
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.visible = false
	panel.add_child(panel_body)
	layer.add_child(panel)
	var js = load("res://scripts/joystick.gd")
	if js:
		stick = js.new()
		stick.position = Vector2(30, 0)
		stick.anchor_top = 1.0
		stick.anchor_bottom = 1.0
		stick.offset_top = -170
		layer.add_child(stick)
	var act := Button.new()               # touch: the Shift action, beside the Bag
	act.text = "Do it"
	act.anchor_left = 1.0
	act.anchor_right = 1.0
	act.anchor_top = 1.0
	act.anchor_bottom = 1.0
	act.offset_left = -300
	act.offset_right = -180
	act.offset_top = -100
	act.offset_bottom = -30
	act.pressed.connect(_act)
	layer.add_child(act)


func say(t: String) -> void:
	say_label.text = t
	say_time = 7.0


func _text(t: String, sz := 17, col := Color("f4efe4")) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	panel_body.add_child(l)
	return l


func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(f)
	panel_body.add_child(b)
	return b


func _clear() -> void:
	for c in panel_body.get_children():
		panel_body.remove_child(c)     # detached first: a new page's "Next" keeps its name
		c.queue_free()


func close_panel() -> void:
	panel.visible = false


# ---------- Bess, the door and the vent ----------

## Bess runs up: her first words, then her story (dialogue/bess.dialogue, the owner's words).
func meet_bess() -> void:
	_clear()
	_text("Bess Friend", 22, Color("f3d27a"))
	_text("\"%s\"" % lines["meet"][0], 19)
	var go := _button("What happened?", tell_story)
	go.name = "WhatHappened"
	panel.visible = true
	go.grab_focus()


## Long talk in short pieces (owner, 17 Dec 2026): two or three sentences a page, [Shift] Next.
static func chunks(t: String, per := 3) -> Array:
	var sentences: Array = []
	var cur := ""
	for i in t.length():
		cur += t[i]
		if t[i] in ".!?" and (i + 1 >= t.length() or t[i + 1] == " "):
			sentences.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		sentences.append(cur.strip_edges())
	var out: Array = []
	for i in range(0, sentences.size(), per):
		out.append(" ".join(sentences.slice(i, i + per)))
	return out


## Show pages one at a time; the last page's button does `last`.
func pages(who: String, items: Array, last_label: String, last: Callable, i := 0) -> void:
	_clear()
	if who != "":
		_text(who, 22, Color("f3d27a"))
	_text(items[i], 18)
	var b: Button
	if i + 1 < items.size():
		b = _button("Next  [Shift]", func(): pages(who, items, last_label, last, i + 1))
	else:
		b = _button(last_label, last)
	b.name = "GetInside" if i + 1 >= items.size() and last_label == "Let's get inside" else "Next"
	panel.visible = true
	b.grab_focus()


func tell_story() -> void:
	var ps := chunks(String(lines["story"][0])).map(func(c): return "\"%s\"" % c)
	pages("Bess Friend", ps, "Let's get inside", func():
		close_panel()
		stage = "to_door"
		GameSettings.ensure_loaded()
		GameState.g().quests.event("talk:Bess Friend")
		say("Bess follows you to the first dome."))


## Before the first door (owner): Bess gives you food for HP.
func _give_food() -> void:
	GameState.g().uses.give("Pemmican", "Food", 1)


func at_door() -> void:
	if stage == "to_door":
		stage = "at_door"
		_give_food()
		pages("", ["The door is locked! There must be another way in.",
			"Bess: \"Here, eat something first: you'll need it.\" She presses pemmican into your hand (+30 HP; [H] or Eat).",
			"She looks at the vent low on the dome's side and backs away: she won't go in there."], "Close", close_panel)
		return
	if stage == "at_door":
		say("The door is locked! There must be another way in.")


## Into the vent (Bess is claustrophobic: you go alone). The swarm sound, far off in the ducts.
func enter_vent() -> void:
	where = "tunnel"
	stage = "vent"
	pos = TUNNEL + Vector3(0, 0, -0.4)
	facing = 0.0
	swarm.play()
	skitter_t = 0.0          # a short skitter, and something crosses the far end of the duct
	say("You squeeze into the vent. Somewhere in the ducts, something skitters.")


func _out_of_vent() -> void:
	where = "inside"
	stage = "inside"
	pos = DOME + Vector3(3.5, 0, -1.0)
	var to_door := DOOR - pos            # facing the door, so it is in view (owner, 17 Dec 2026)
	facing = atan2(-to_door.x, -to_door.z)
	cam_yaw = facing
	_place_cam(true)
	say("You drop out of the vent into the first dome. The lights stutter. Purple stains the floor.")


## A night at Bess's camp (the greenhouse grows by days: the owner, "the user needs to work for it").
func rest() -> void:
	var g := GameState.g()
	g.day += 1
	Ecology.step()
	g.health = minf(100.0, g.health + 40.0)
	g.energy = 100.0
	labs.night()
	say("You sleep by Bess's fire. Morning: day %d (+40 HP, rested)." % g.day)


## A room's door (parts three and four): what a cured worker knows opens it; +10 friendship with Bess a door.
func open_room(id: String) -> void:
	var rm: Dictionary = rooms[id]
	if rm.unlocked or GameState.uses().count(rm.room.key) == 0:
		return
	rm.unlocked = true
	if id == "greenhouse":
		labs.gh_open = true
	var g := GameState.g()
	var p: People = g.people
	p.friendship["Bess Friend"] = clampi(int(p.friendship.get("Bess Friend", 0)) + int(lines.get("door_friendship", 10)), 0, 100)
	g.quests.event(rm.room.event)
	say(rm.room.open + " Bess squeezes your arm (+10 friendship with Bess).")


func _open_greenhouse() -> void:
	open_room("greenhouse")


## Someone cured: what they know (the next room's key), and Ben's errand (Liberate Bird).
func on_cured(who: String) -> void:
	if KNOWS.has(who) and GameState.uses().count(KNOWS[who]) == 0:
		GameState.uses().give(KNOWS[who], "Key items", 1)
	if who == "Ben Lookin":
		var q: Quests = GameState.g().quests
		var st := q.start("Liberate Bird")
		pages("Ben Lookin", ["\"Jen flew to Bird on Solar when the Grime came. Bird's the source, or near it, and she never came back.\"",
			"\"I'd fly you there myself, but Swell's gone. The Grime took him after it took me, and he went home to Bird. I don't know where he is now.\"",
			"\"So we walk. Bird's choked with it. Liberate Bird, and the cliff swallows there will carry you anywhere: no more summer passage.\"",
			"\"You'll want willow bark, kelp and garlic. You'll find them on the way.\"" + ("  " + st if st != "" else "")], "I'll go", close_panel)


## The door, from the inside: Bess comes in. +10 friendship a door (owner).
func open_door() -> void:
	stage = "opened"
	var g := GameState.g()
	var p: People = g.people
	p.friendship["Bess Friend"] = clampi(int(p.friendship.get("Bess Friend", 0)) + int(lines.get("door_friendship", 10)), 0, 100)
	g.quests.event("door:1")
	bess_pos = DOOR + Vector3(0, 0, -1.5)
	say("You slap the lock: the door slides open. Bess slips in, pale, and stands close (+10 friendship with Bess).")


func _find_near() -> Dictionary:
	if panel.visible:
		return {}
	match where:
		"outside":
			if stage == "meet" and pos.distance_to(bess_pos) < 3.0:
				return {"kind": "bess"}
			if stage in ["to_door", "at_door"] and pos.distance_to(DOOR + Vector3(0, 0, 1.0)) < 2.2:
				return {"kind": "door"}
			if stage == "at_door" and pos.distance_to(VENT) < 2.0:
				return {"kind": "vent"}
			if stage in ["at_door", "vent", "inside"] and pos.distance_to(bess_pos) < 2.4:
				return {"kind": "bess_again"}
		"tunnel":
			if pos.z < TUNNEL.z - TUNNEL_LEN + 1.6:
				return {"kind": "drop"}
		"inside":
			if stage == "inside" and pos.distance_to(DOOR + Vector3(0, 0, -1.0)) < 2.2:
				return {"kind": "unlock"}
	if stage == "opened":          # part two: the labs, the tundra's ingredients, the grimed people
		if where == "outside" and pos.distance_to(CAMP) < 3.0:
			return {"kind": "rest", "text": "[Shift] rest at Bess's camp until morning (day %d)" % GameState.g().day}
		if where == "inside":
			for id in rooms:
				var rm: Dictionary = rooms[id]
				if not rm.unlocked and pos.distance_to(rm.door.position) < 2.0:
					var has := GameState.uses().count(rm.room.key) > 0
					return {"kind": "room:" + id, "text": ("[Shift] open the %s for Bess (%s)" % [id, String(rm.room.key).to_lower()]) if has else "The %s door: locked. Someone who worked here will know how to open it." % id}
		return labs.near(pos, where == "inside")
	return {}


func _prompt_text() -> String:
	if near.has("text"):
		return near.text
	match near.get("kind", ""):
		"bess", "bess_again":
			return "[Shift] Bess Friend"
		"door":
			return "[Shift] the first dome's door"
		"vent":
			return "[Shift] climb into the vent"
		"drop":
			return "[Shift] drop down into the dome"
		"unlock":
			return "[Shift] unlock the door for Bess"
	if where == "outside" and stage == "meet":
		return "Someone is running toward you from a camp"
	return ""


func _act() -> void:
	if panel.visible:
		for c in panel_body.get_children():
			if c is Button:
				(c as Button).pressed.emit()
				return
		return
	match near.get("kind", ""):
		"bess":
			meet_bess()
		"bess_again":
			say("Bess: \"There must be another way in.\"")
		"door":
			at_door()
		"vent":
			enter_vent()
		"drop":
			_out_of_vent()
		"unlock":
			open_door()
		"rest":
			rest()
		var k:
			if String(k).begins_with("room:"):
				open_room(String(k).trim_prefix("room:"))
			elif String(k).begins_with("lab_") or String(k).begins_with("gh_"):
				labs.act(k, pos)


# ---------- each frame ----------

func _input_vector() -> Vector2:
	if move_in != Vector2.ZERO:
		return move_in
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A):
		v.x -= 1
	if Input.is_key_pressed(KEY_D):
		v.x += 1
	if Input.is_key_pressed(KEY_W):
		v.y -= 1
	if Input.is_key_pressed(KEY_S):
		v.y += 1
	if stick and stick.value.length() > 0.1:
		v = stick.value
	return v.limit_length(1.0)


func _blocked(p: Vector3) -> bool:
	match where:
		"tunnel":
			return absf(p.x - TUNNEL.x) > 0.35 or p.z > TUNNEL.z or p.z < TUNNEL.z - TUNNEL_LEN + 0.4
		"inside":
			if stage == "opened" and absf(p.x - DOOR.x) < 0.9 and p.z > DOOR.z - 1.6:
				return false   # through the open door
			return not _inside_at(p)
	if stage == "opened" and absf(p.x - DOOR.x) < 0.9 and p.z < DOOR.z + 1.2 and p.z > DOOR.z - 1.6:
		return false           # the open doorway
	if Vector2(p.x - DOME.x, p.z - DOME.z).length() < DOME_R + 0.4:
		return true            # outside: the dome's wall
	for sd in solids:          # the other domes and the corridors between them
		if sd.size() == 2:
			if Vector2(p.x - sd[0].x, p.z - sd[0].z).length() < float(sd[1]) + 0.4:
				return true
		else:
			var a := Vector2(sd[0].x, sd[0].z)
			var b := Vector2(sd[1].x, sd[1].z)
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
			if q.distance_to(Vector2(p.x, p.z)) < float(sd[2]) + 0.3:
				return true
	return absf(p.x) > 34.0 or p.z > 30.0 or p.z < -40.0


func _process(delta: float) -> void:
	clock += delta
	var v := _input_vector() if not panel.visible and not bag.shown else Vector2.ZERO
	var speed := WALK * (0.45 if where == "tunnel" else 1.0)     # a crawl in the vent
	if move_in == Vector2.ZERO and where != "tunnel":
		v = v.rotated(-cam_yaw)          # the controls turn with the camera
	var step := Vector3(v.x, 0, v.y) * speed * delta
	if step.length() > 0.0:
		for s in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			if not _blocked(pos + s):
				pos += s
				break
		facing = lerp_angle(facing, atan2(-v.x, -v.y), clampf(delta * 10.0, 0, 1))
		var raw := _input_vector()
		if move_in == Vector2.ZERO and raw.y < 0.3:    # the camera swings round behind you as you go
			cam_yaw = lerp_angle(cam_yaw, facing, clampf(delta * 1.6, 0, 1))
	if stage == "opened":            # in or out through the open door
		var in_dome := Vector2(pos.x - DOME.x, pos.z - DOME.z).length() < DOME_R - 0.5 or _inside_at(pos)
		where = "inside" if in_dome else "outside"
	me.position = pos
	me.rotation.y = facing
	me.visible = where != "tunnel"            # in the vent: your own eyes
	_play(me_anim, "run" if v.length() > 0.05 else "work", 0.55 * v.length() if v.length() > 0.05 else 0.0)
	_bess(delta)
	labs.update(delta, pos, where == "inside" and stage == "opened")
	_grime(delta)
	_skitter(delta)
	door_open = move_toward(door_open, 1.0 if stage == "opened" else 0.0, delta)
	for id in rooms:
		var rm: Dictionary = rooms[id]
		rm.open = move_toward(rm.open, 1.0 if rm.unlocked else 0.0, delta)
		(rm.door.get_node("Panel") as Node3D).position.x = rm.open * 1.7
	var pn := door.get_node("Panel") as Node3D
	pn.position.x = door_open * 1.7
	for l in lights:        # the inside lights stutter (horror while the Grime holds the station)
		(l as OmniLight3D).light_energy = (0.15 if fmod(clock * 7.3 + l.position.x, 3.0) < 0.4 else 1.1) if where == "inside" or stage == "opened" else 0.0
	var dark := where == "inside"       # inside, the sun can't reach: only the stuttering lights
	sun.visible = not dark
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if dark else Environment.AMBIENT_SOURCE_SKY
	world_env.ambient_light_color = Color(0.05, 0.05, 0.08)
	world_env.ambient_light_energy = 0.5 if dark else 0.6
	world_env.fog_enabled = not dark
	_minimap()
	near = _find_near()
	prompt.text = _prompt_text()
	say_time = maxf(0.0, say_time - delta)
	say_label.visible = say_time > 0.0
	_place_cam(false)


func _bess(delta: float) -> void:
	var goal := bess_pos
	match stage:
		"meet":           # she runs to you from her camp
			goal = pos + (bess_pos - pos).normalized() * 2.0 if pos.distance_to(bess_pos) > 2.2 else bess_pos
			if pos.distance_to(bess_pos) < 18.0 and pos.distance_to(bess_pos) > 2.2:
				bess_pos = bess_pos.move_toward(goal, delta * 3.0)
		"to_door":        # she keeps close behind you
			if pos.distance_to(bess_pos) > 2.0:
				bess_pos = bess_pos.move_toward(pos, delta * 3.0)
		"at_door", "vent", "inside":
			bess_pos = bess_pos.move_toward(DOOR + Vector3(-2.6, 0, 2.6), delta * 2.0)   # a step aside: the door and Bess each their own prompt
		"opened":
			bess_pos = bess_pos.move_toward(DOOR + Vector3(0, 0, -1.6), delta * 1.6)
	bess.position = bess_pos
	var to := pos - bess_pos
	bess.rotation.y = lerp_angle(bess.rotation.y, atan2(-to.x, -to.z), clampf(delta * 5.0, 0, 1))
	_play(bess_anim, "work", 1.0)


## The purple Grime hurts (owner, 17 Dec 2026): standing in it costs HP; below a quarter of your HP the
## Grime takes you and barnacles start to grow on you (rip them off with [Shift]: StationLabs).
func _grime(delta: float) -> void:
	if where == "tunnel" or panel.visible or bag.shown:
		return
	var on := false
	for pt in patches:
		if Vector2(pos.x - pt[0].x, pos.z - pt[0].z).length() < float(pt[1]):
			on = true
			break
	if not on:
		grime_tick = 0.0
		_my_barnacles()
		return
	var g := GameState.g()
	g.health = maxf(0.0, g.health - 4.0 * delta)
	grime_tick += delta
	if grime_tick > 2.5:
		grime_tick = 0.0
		if g.health < 25.0:
			labs.on_me += 1
			say("The Grime takes hold: a barnacle pushes up through your skin. Get off the purple! [Shift] rips it off (-5 HP).")
		else:
			say("The purple stain burns through your boots (-HP). Below a quarter of your health, the Grime takes hold.")
	_my_barnacles()


## Your own barnacles, shown on you.
func _my_barnacles() -> void:
	if my_barnacles.size() == labs.on_me:
		return
	var sk: Skeleton3D = null
	for c in me.find_children("*", "Skeleton3D", true, false):
		sk = c
	while my_barnacles.size() > labs.on_me:
		(my_barnacles.pop_back() as Node).queue_free()
	if sk == null:
		return
	var bones := ["spine_03", "upperarm_l", "lowerarm_r", "thigh_l", "spine_02", "upperarm_r"]
	while my_barnacles.size() < labs.on_me:
		var k := my_barnacles.size()
		var att := StationLabs.cluster_on(sk, bones[k % bones.size()], labs.rng)
		my_barnacles.append(att)


func _skitter(delta: float) -> void:
	if skitter_t < 0.0:
		return
	skitter_t += delta
	skitter.visible = skitter_t > 0.8 and skitter_t < 2.0
	skitter.position = Vector3(lerpf(-0.8, 0.8, clampf((skitter_t - 0.8) / 1.2, 0, 1)), 0, -TUNNEL_LEN + 1.2)
	if skitter_t > 2.6:           # the sound only a moment (owner: it went on too long)
		swarm.volume_db = lerpf(-18.0, -60.0, clampf((skitter_t - 2.6) / 0.8, 0, 1))
	if skitter_t > 3.4:
		swarm.stop()
		swarm.volume_db = -18.0
		skitter_t = -1.0


func _minimap() -> void:
	var m := func(p: Vector3) -> Vector2: return Vector2(p.x / 36.0, (p.z + 6.0) / 34.0)
	var marks: Array = [{"p": m.call(DOME), "c": Color("c8ccd6"), "r": 7.0}, {"p": m.call(CAMP), "c": Color("c77b2e"), "r": 3.0},
		{"p": m.call(bess_pos), "c": Color("8c2f39"), "r": 3.0}]
	marks.append({"p": m.call(pos if where != "tunnel" else VENT), "c": Color("ffd27a"), "r": 3.5})
	chud.marks = marks


func _place_cam(snap: bool) -> void:
	var want: Vector3
	var look: Vector3
	match where:
		"tunnel":         # first person, crawling
			want = pos + Vector3(0, 0.55, 0)
			look = want + Vector3(0, -0.05, -2.0)
		"inside":         # close behind you, kept inside the dome's wall
			want = pos + Vector3(sin(cam_yaw) * 2.6, 2.3, cos(cam_yaw) * 2.6)
			var off := Vector2(want.x - DOME.x, want.z - DOME.z)
			if off.length() > DOME_R - 1.2:
				off = off.normalized() * (DOME_R - 1.2)
				want = Vector3(DOME.x + off.x, want.y, DOME.z + off.y)
			look = pos + Vector3(-sin(cam_yaw) * 1.5, 0.9, -cos(cam_yaw) * 1.5)
		_:
			want = pos + Vector3(sin(cam_yaw) * 6.4, 3.8, cos(cam_yaw) * 6.4)
			look = pos + Vector3(-sin(cam_yaw) * 2.5, 0.9, -cos(cam_yaw) * 2.5)
	cam.position = want if snap or where == "tunnel" else cam.position.lerp(want, 0.08)
	cam.look_at(look, Vector3.UP)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_START:
				bag.toggle()
			JOY_BUTTON_A:
				_act()
		return
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.keycode == KEY_I or e.keycode == KEY_TAB or (e.keycode == KEY_ESCAPE and bag.shown):
		bag.toggle()
		return
	if bag.shown:
		return
	match e.keycode:
		KEY_SHIFT, KEY_ENTER, KEY_KP_ENTER:
			_act()
		KEY_ESCAPE:
			if panel.visible:
				close_panel()
