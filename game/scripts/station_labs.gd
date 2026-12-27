class_name StationLabs
extends Node3D
## The Research Station, part two (owner, 16 Dec 2026; docs/story.md, docs/mechanics.md): inside the
## first dome, the labs. Jen's research gives the cure's recipe ("down and dirty": dandelion root,
## blueberries, a horseshoe crab, eggs to test on); the eggs and the crab are in the storeroom, the dandelion
## and blueberries on the tundra by Bess's camp; the Grime tonic (tier I) is mixed at the lab bench. The
## station's people are barnacled with Grime: the barnacles are armour (a person can't be hurt until every
## barnacle is broken), and breaking them doesn't cure; only the cure does. A blow from a grimed person can
## grow a barnacle on you, and ripping it off costs HP. Degriming a person: +30 friendship with Bess.

const INGREDIENTS := ["Dandelion root", "Blueberries", "Horseshoe crab", "Eggs"]
const TONIC := "Grime tonic (tier I)"
const BARNACLES := 8              # each worker's armour
const WORKER_HP := 60.0
const HIT := 6.0                  # a grimed person's blow
const RIP := 5.0                  # the HP a barnacle costs to rip off yourself
const SHAMBLE := 0.9
## Part three, as the owner set it (17 Dec 2026, 15:18): the station's people from the roster
## (data/characters.json) and the owner's two additions, Pete Moss and Barry Busch. Their lines here are
## proposed, for the owner to change; Bess's fight and plead lines are the owner's (dialogue/bess.dialogue).
const PEOPLE := [
	{"name": "Jess Talkinn", "look": {"body": "f_medium", "hair_style": "braid", "outfit": "goodroad", "skin": 4, "hair": 2, "eyes": 3, "clothes": 6, "trousers": 0},
		"where": "lab"},
	{"name": "Pete Moss", "look": {"body": "m_medium", "hair_style": "spiked", "beard": "short", "outfit": "goodroad", "skin": 2, "hair": 1, "eyes": 6, "clothes": 6, "trousers": 1},
		"where": "lab"},
	{"name": "Barry Busch", "look": {"body": "m_large", "hair_style": "curly_short", "beard": "full", "outfit": "goodroad", "skin": 8, "hair": 0, "eyes": 2, "clothes": 4, "trousers": 2},
		"where": "greenhouse"},
	{"name": "Juan Daysoon", "look": {"body": "m_medium", "hair_style": "ponytail", "beard": "short", "outfit": "goodroad", "skin": 5, "hair": 0, "eyes": 1, "clothes": 3, "trousers": 1},
		"where": "galley"},
	{"name": "Ben Lookin", "look": {"body": "m_large", "hair_style": "pixie", "beard": "full", "outfit": "goodroad", "skin": 7, "hair": 1, "eyes": 0, "clothes": 7, "trousers": 1},
		"where": "hangar"},
	{"name": "Leif Green", "look": {"body": "m_thin", "hair_style": "straight", "outfit": "goodroad", "skin": 3, "hair": 3, "eyes": 4, "clothes": 1, "trousers": 0},
		"where": "greenhouse"},
]
## The greenhouse grows tier I only (owner): beds for dandelion and blueberries, a tank for horseshoe crabs
## and kelp, an empty hive for a queen and colony brought later. The player works for it: plant from the
## bag, water once a day, rest at Bess's camp for the night; the lab bench is in the first dome.
## Their words: dialogue/station.dialogue (Dialogue Manager; owner, 22 Dec 2026), cues <name>_grimed, <name>_cured.
const WORDS := "res://dialogue/station.dialogue"


static func said(who: String, moment: String) -> String:
	var l: Array = Lines.spoken(WORDS).get(who.to_lower().replace(" ", "_") + "_" + moment, [])
	return String(l[0][1]) if not l.is_empty() else ""


const BEDS := {"dandelion": {"item": "Dandelion root", "days": 2, "yield": 3}, "blueberries": {"item": "Blueberries", "days": 4, "yield": 3}}
const CRAB_DAYS := 5            # a new horseshoe crab in the tank every five days
var beds := {}                  # name -> {planted: bool, watered: int, last: day watered}
var tank := {"crabs": 0, "since": 0, "kelp": false}
var gh_centre := Vector3.ZERO      # the greenhouse (the second dome)
var gh_r := 6.0
var gh_open := false
var bess_line := 0

var st: Node3D                    # the station scene (its say, its player position)
var workers: Array = []           # {node, pos, hp, state: grimed | subdued | cured, barnacles: [Node3D], cd}
var on_me := 0                    # barnacles grown on you
var research := false
var mixed := 0
var spots := {}                   # the things you can use: name -> position
var rng := RandomNumberGenerator.new()


func setup(station: Node3D, dome: Vector3) -> void:
	st = station
	rng.seed = 7
	# the labs inside the first dome: Jen's research on a bench, the mixing bench, the storeroom shelf
	spots = {
		"research": dome + Vector3(-3.2, 0, -1.5),
		"bench": dome + Vector3(3.2, 0, -1.5),
		"eggs": dome + Vector3(-3.8, 0, -3.4),      # clear of the galley's door
		"crab": dome + Vector3(1.4, 0, -5.4),
		"dandelion": Vector3(-1.5, 0, 9.0),
		"blueberries": Vector3(9.0, 0, 8.5),
	}
	_bench(spots["research"], Color("5a4a3a"), Color("e9e1cf"))          # the notebook, open
	_bench(spots["bench"], Color("4a5560"), Color("9fd3c7"))             # glassware
	_bench(spots["eggs"], Color("6b5a40"), Color("efe4cc"))              # a crate of eggs
	_tank(spots["crab"])
	_patch(spots["dandelion"], Color("f2c84b"))
	_patch(spots["blueberries"], Color("3d4f9a"))
	for i in 2:
		_worker(dome + Vector3(-1.5 + i * 3.0, 0, -3.0), i)


## The greenhouse: garlic beds, willow cuttings, a hive, kelp in a tank, a bench; and Barry Busch and Leif Green, grimed.
func setup_greenhouse(centre: Vector3, r: float) -> void:
	gh_centre = centre
	gh_r = r
	spots["dandelion_bed"] = centre + Vector3(-2.6, 0, 1.4)
	spots["blueberries_bed"] = centre + Vector3(2.4, 0, 1.8)
	spots["tank"] = centre + Vector3(2.6, 0, -1.8)
	spots["hive"] = centre + Vector3(-2.2, 0, -2.4)
	for b in ["dandelion_bed", "blueberries_bed"]:
		_box(Vector3(2.4, 0.3, 1.4), spots[b] + Vector3(0, 0.15, 0), Color("5a4030"))   # raised beds, empty soil
		_box(Vector3(2.2, 0.04, 1.2), spots[b] + Vector3(0, 0.31, 0), Color("3a2a20"))
		beds[b.trim_suffix("_bed")] = {"planted": false, "watered": 0, "last": -1}
	for k in 3:
		_box(Vector3(0.55, 0.25, 0.45), spots["hive"] + Vector3(0, 0.15 + k * 0.26, 0), Color("e8e2d2"))
	_tank(spots["tank"])
	var grow := OmniLight3D.new()           # the grow lights, still running
	grow.position = centre + Vector3(0, 3.6, 0)
	grow.omni_range = r + 1.0
	grow.light_color = Color("d7b8ff")
	grow.light_energy = 0.9
	add_child(grow)
	_worker(centre + Vector3(0.5, 0, 0.5), 2)
	_worker(centre + Vector3(-0.8, 0, -1.0), 5)


## The galley (part four): tables, a cold stove, the pantry (eggs, a second source); Juan Daysoon, grimed.
func setup_galley(centre: Vector3) -> void:
	for k in 2:
		_box(Vector3(2.4, 0.08, 0.9), centre + Vector3(-1.4 + k * 2.8, 0.78, 1.2), Color("8a6a4a"))
		_box(Vector3(2.2, 0.45, 0.3), centre + Vector3(-1.4 + k * 2.8, 0.22, 1.9), Color("6a4a32"))
	_box(Vector3(1.2, 0.9, 0.7), centre + Vector3(2.4, 0.45, -2.2), Color("2f3138"))      # the stove
	spots["pantry"] = centre + Vector3(-2.6, 0, -2.0)
	_box(Vector3(1.0, 1.6, 0.6), spots["pantry"] + Vector3(0, 0.8, 0), Color("7a5a3a"))
	_lamp(centre, Color("ffd9a0"))
	_worker(centre + Vector3(0.3, 0, -0.5), 3)


## The roost (part four; owner, 22 Dec 2026: no planes, only cliff swallows): Ben Lookin's cliff swallow Swell's roost,
## empty (Swell was grimed after Ben and flew home to Bird): straw, a perch beam, a feed trough, a saddle on its
## rack, claw marks. Ben, grimed, beside it.
func setup_hangar(centre: Vector3) -> void:
	var stall := centre + Vector3(0, 0, -0.8)
	_box(Vector3(3.2, 0.25, 2.6), stall + Vector3(0, 0.12, 0), Color("c8a85a"))           # the straw bed
	for sd in [-1.0, 1.0]:
		_box(Vector3(0.18, 2.4, 0.18), stall + Vector3(sd * 1.7, 1.2, -1.2), Color("6a5038"))   # the perch's posts
	_box(Vector3(3.6, 0.22, 0.22), stall + Vector3(0, 2.3, -1.2), Color("6a5038"))       # the perch beam
	_box(Vector3(1.4, 0.4, 0.5), stall + Vector3(2.4, 0.2, 0.6), Color("5a4a3a"))        # the feed trough (slop, cold)
	_box(Vector3(0.7, 0.9, 0.12), stall + Vector3(-2.5, 1.1, 0.8), Color("5a4030"))      # the saddle rack
	_box(Vector3(0.6, 0.3, 0.6), stall + Vector3(-2.5, 1.0, 1.0), Color("8e5a2a"))       # the saddle
	for k in 3:                                                                          # claw marks on the floor
		_box(Vector3(0.05, 0.02, 0.9), stall + Vector3(-0.3 + k * 0.25, 0.27, 0.4), Color("3a2a1a"))
	_lamp(centre, Color("cfe0ff"))
	_worker(centre + Vector3(2.0, 0, 1.2), 4)


## A dim work lamp still burning in a room (its people grimed, the power on).
func _lamp(centre: Vector3, col: Color) -> void:
	var l := OmniLight3D.new()
	l.position = centre + Vector3(0, 3.4, 0.5)
	l.omni_range = 8.0
	l.light_color = col
	l.light_energy = 1.4
	add_child(l)


func _box(size: Vector3, at: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	mi.position = at
	add_child(mi)
	return mi


func _bench(at: Vector3, wood: Color, top: Color) -> void:
	_box(Vector3(1.6, 0.9, 0.7), at + Vector3(0, 0.45, 0), wood)
	_box(Vector3(0.5, 0.06, 0.35), at + Vector3(0, 0.93, 0), top)


func _tank(at: Vector3) -> void:
	_box(Vector3(1.2, 0.6, 0.7), at + Vector3(0, 0.3, 0), Color("3a4048"))
	var glass := _box(Vector3(1.1, 0.5, 0.6), at + Vector3(0, 0.85, 0), Color(0.6, 0.85, 0.9, 0.35))
	(glass.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(Vector3(0.3, 0.08, 0.25), at + Vector3(0.1, 0.66, 0), Color("6b4a2a"))   # the crab


func _patch(at: Vector3, flower: Color) -> void:
	for i in 9:
		var a := i * 2.4
		var p := at + Vector3(cos(a), 0, sin(a)) * (0.3 + 0.12 * i)
		_box(Vector3(0.12, 0.25, 0.12), p + Vector3(0, 0.12, 0), Color("4c7a3a"))
		_box(Vector3(0.12, 0.08, 0.12), p + Vector3(0, 0.27, 0), flower)


## A barnacle cluster (the owner's photo, 17 Dec 2026: acorn barnacles on a rock): crowded volcano cones
## of ridged plates, each opening facing outward from the body, a dark slit of plates inside; pale tan and
## grey. Built along +Y, which cluster_on turns to point out of the body.
static func barnacles(n: int, r: RandomNumberGenerator) -> Node3D:
	var shells := [Color("e0cfaa"), Color("cdbd9c"), Color("bdb6a5"), Color("ece0c2")]   # pale: they must read in the dark dome
	var hollow := Color("2b241d")
	var parts: Array = []        # [mesh, transform, colour]: merged into one mesh (one draw call a cluster)
	var placed: Array = []
	for i in n:
		var br := r.randf_range(0.011, 0.02)
		var at := Vector2.ZERO
		for tries in 12:                 # crowded, but each its own cone
			at = Vector2(r.randf_range(-0.045, 0.045), r.randf_range(-0.045, 0.045))
			var ok := true
			for p in placed:
				if at.distance_to(p[0]) < (br + float(p[1])) * 0.8:
					ok = false
					break
			if ok:
				break
		placed.append([at, br])
		var base := Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.25, 0.25), r.randf_range(0, TAU), r.randf_range(-0.25, 0.25))), Vector3(at.x, 0, at.y))
		var h := br * r.randf_range(0.9, 1.4)
		var shell: Color = shells[r.randi() % shells.size()]
		var cm := CylinderMesh.new()
		cm.bottom_radius = br
		cm.top_radius = br * 0.5             # a volcano: wide at the base, open at the top
		cm.height = h
		cm.radial_segments = 6               # the plates
		cm.rings = 1
		cm.cap_top = false
		parts.append([cm, base * Transform3D(Basis(), Vector3(0, h / 2, 0)), shell])
		var mm := CylinderMesh.new()         # the opening: dark, sunk a little below the rim
		mm.top_radius = br * 0.48
		mm.bottom_radius = br * 0.3
		mm.height = h * 0.35
		mm.radial_segments = 6
		mm.rings = 1
		parts.append([mm, base * Transform3D(Basis(), Vector3(0, h - h * 0.35 / 2 - 0.001, 0)), hollow])
		var lm := BoxMesh.new()              # the slit of plates inside the opening
		lm.size = Vector3(br * 0.7, 0.002, br * 0.18)
		parts.append([lm, base * Transform3D(Basis(), Vector3(0, h - 0.004, 0)), shell])
	var mi := MeshInstance3D.new()
	mi.mesh = merged(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Node3D.new()
	c.add_child(mi)
	return c


## Many small meshes as one, each part its own vertex colour (one draw call instead of one a part).
static func merged(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in parts:
		var m: Mesh = pt[0]
		var t: Transform3D = pt[1]
		var col: Color = pt[2]
		var arr := m.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix = arr[Mesh.ARRAY_INDEX]
		var order: Array = []
		if ix != null and (ix as PackedInt32Array).size() > 0:
			order = Array(ix)
		else:
			order = range(vs.size())
		for k in order:
			st.set_color(col)
			st.set_normal((t.basis * ns[k]).normalized())
			st.add_vertex(t * vs[k])
	return st.commit()


## A cluster on a bone, at the body's surface, its openings facing outward (away from the bone).
static func cluster_on(sk: Skeleton3D, bone: String, r: RandomNumberGenerator) -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	sk.add_child(att)
	var depth := {"spine_03": 0.13, "spine_02": 0.12, "clavicle_l": 0.08, "clavicle_r": 0.08, "upperarm_l": 0.055,
		"upperarm_r": 0.055, "lowerarm_l": 0.045, "lowerarm_r": 0.045, "thigh_l": 0.075, "thigh_r": 0.075, "Head": 0.1}
	var ang := r.randf_range(0, TAU)
	var out := Vector3(cos(ang), 0, sin(ang))       # perpendicular to the bone (bones run along +Y)
	var cl := barnacles(r.randi_range(6, 10), r)
	att.add_child(cl)
	cl.position = out * float(depth.get(bone, 0.08)) * 0.92 + Vector3(0, r.randf_range(0.05, 0.16), 0)
	cl.basis = Basis(Quaternion(Vector3.UP, out)).scaled(Vector3.ONE * 1.5)   # +Y (the openings) turned to face out of the body
	return att


func _worker(at: Vector3, i: int) -> void:
	var who: Dictionary = PEOPLE[i % PEOPLE.size()]
	var fig := Appearance.make(who.look)
	fig.position = at
	add_child(fig)
	var lab := Label3D.new()
	lab.text = who.name
	lab.font_size = 36
	lab.outline_size = 8
	lab.pixel_size = 0.008
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = Vector3(0, 2.15, 0)
	lab.modulate = Color("d9b8ff")
	fig.add_child(lab)
	var w := {"node": fig, "pos": at, "hp": WORKER_HP, "state": "grimed", "barnacles": [], "cd": 1.0,
		"name": who.name, "who": who, "said": 0.0, "home": who.where}
	workers.append(w)
	_grow.call_deferred(w)


## The Grime grows on them: clusters on the shoulders, back, chest, arms, thighs and head.
func _grow(w: Dictionary) -> void:
	var sk: Skeleton3D = null
	for s in (w.node as Node).find_children("*", "Skeleton3D", true, false):
		sk = s
	if sk == null:
		return
	var bones := ["spine_03", "spine_02", "clavicle_l", "clavicle_r", "upperarm_l", "lowerarm_r", "thigh_l", "thigh_r"]
	for k in BARNACLES:
		if sk.find_bone(bones[k % bones.size()]) < 0:
			continue
		w.barnacles.append(cluster_on(sk, bones[k % bones.size()], rng))


func grimed_near(p: Vector3, d := 1.9) -> Dictionary:
	for w in workers:
		if w.state == "grimed" and (w.pos as Vector3).distance_to(p) < d:
			return w
	return {}


func subdued_near(p: Vector3, d := 2.0) -> Dictionary:
	for w in workers:
		if w.state == "subdued" and (w.pos as Vector3).distance_to(p) < d:
			return w
	return {}


func bag() -> PlantUse:
	return GameState.uses()


## What you can do here, for the station's prompt: {kind, text}.
func near(p: Vector3, inside: bool) -> Dictionary:
	if inside and gh_open and p.distance_to(gh_centre) < gh_r:
		var g2 := grimed_near(p)
		if not g2.is_empty():
			return {"kind": "lab_strike", "text": "[Shift] strike a barnacle off %s (%d left)" % [g2.name, g2.barnacles.size()]}
		var s2 := subdued_near(p)
		if not s2.is_empty():
			if bag().count(TONIC) > 0:
				return {"kind": "lab_cure", "text": "[Shift] give %s the Grime tonic" % s2.name}
			return {"kind": "", "text": "The barnacles are off, but the Grime is still in %s: only the cure will help" % s2.name}
		for b in beds:
			if p.distance_to(spots[b + "_bed"]) < 1.8:
				return bed_prompt(b)
		if p.distance_to(spots["tank"]) < 1.6:
			return tank_prompt()
		if p.distance_to(spots["hive"]) < 1.6:
			return {"kind": "", "text": "An empty hive. A queen and her colony could live here, if someone brought them (the west thinks the bees died out)."}
	if inside:
		var g := grimed_near(p)
		if not g.is_empty():
			return {"kind": "lab_strike", "text": "[Shift] strike a barnacle off %s (%d left)" % [g.name, g.barnacles.size()]}
		var s := subdued_near(p)
		if not s.is_empty():
			if bag().count(TONIC) > 0:
				return {"kind": "lab_cure", "text": "[Shift] give %s the Grime tonic" % s.name}
			return {"kind": "", "text": "The barnacles are off, but the Grime is still in them: only the cure will help"}
		if p.distance_to(spots["research"]) < 1.8 and not research:
			return {"kind": "lab_research", "text": "[Shift] read Jen's research"}
		if spots.has("pantry") and p.distance_to(spots["pantry"]) < 1.6 and research:
			return {"kind": "lab_eggs", "text": "[Shift] take eggs from the galley pantry"}
		if p.distance_to(spots["eggs"]) < 1.6 and research:
			return {"kind": "lab_eggs", "text": "[Shift] take eggs from the crate"}
		if p.distance_to(spots["crab"]) < 1.6 and research and bag().count("Horseshoe crab") == 0:
			return {"kind": "lab_crab", "text": "[Shift] lift the horseshoe crab from its tank"}
		if p.distance_to(spots["bench"]) < 1.8 and research:
			return {"kind": "lab_mix", "text": "[Shift] mix the Grime tonic" if has_all() else "The lab bench: %s" % missing()}
	else:
		if p.distance_to(spots["dandelion"]) < 1.8 and research:
			return {"kind": "lab_dandelion", "text": "[Shift] dig dandelion roots"}
		if p.distance_to(spots["blueberries"]) < 1.8 and research:
			return {"kind": "lab_blueberries", "text": "[Shift] pick blueberries"}
	if on_me > 0:
		return {"kind": "lab_rip", "text": "[Shift] rip a barnacle off yourself (%d on you; -%d HP)" % [on_me, int(RIP)]}
	return {}


func day() -> int:
	return GameState.g().day


func bed_prompt(b: String) -> Dictionary:
	var bd: Dictionary = beds[b]
	var it: String = BEDS[b].item
	if not bd.planted:
		if bag().count(it) > 0:
			return {"kind": "gh_plant:" + b, "text": "[Shift] plant %s in the bed (one from the bag)" % it.to_lower()}
		return {"kind": "", "text": "An empty bed. Plant %s here (from the tundra by the camp)." % it.to_lower()}
	if bd.watered >= int(BEDS[b].days):
		return {"kind": "gh_harvest:" + b, "text": "[Shift] harvest the %s" % it.to_lower()}
	if bd.last == day():
		return {"kind": "", "text": "The %s bed: watered today (%d of %d days). Rest at Bess's camp for the night." % [b, bd.watered, int(BEDS[b].days)]}
	return {"kind": "gh_water:" + b, "text": "[Shift] water the %s bed (%d of %d days)" % [b, bd.watered, int(BEDS[b].days)]}


func tank_prompt() -> Dictionary:
	if tank.crabs == 0:
		if bag().count("Horseshoe crab") > 0:
			return {"kind": "gh_tank_in", "text": "[Shift] put the horseshoe crab in the tank (it breeds there)"}
		return {"kind": "", "text": "A cold-water tank, empty: for horseshoe crabs and kelp."}
	var t := "The tank: %d horseshoe crab%s%s" % [tank.crabs, "" if tank.crabs == 1 else "s", ", kelp growing" if tank.kelp else "; no kelp yet (a start from the coast)"]
	if bag().count("Horseshoe crab") == 0:
		return {"kind": "gh_tank_out", "text": "[Shift] lift a horseshoe crab out (%s)" % t}
	return {"kind": "", "text": t}


## A night passes (Bess's camp): the tank's crabs breed.
func night() -> void:
	if tank.crabs > 0 and day() - int(tank.since) >= CRAB_DAYS:
		tank.crabs += 1
		tank.since = day()


func has_all() -> bool:
	return INGREDIENTS.all(func(i): return bag().count(i) > 0)


func missing() -> String:
	var m := INGREDIENTS.filter(func(i): return bag().count(i) == 0)
	return "still needs " + ", ".join(m) if not m.is_empty() else "ready"


func act(kind: String, p: Vector3) -> void:
	var g := GameState.g()
	var q: Quests = g.quests
	match kind:
		"lab_research":
			research = true
			bag().give("Cure recipe (tier I)", "Key items", 1)
			q.event("labs")
			st.say("Jen's notes, half in shorthand: a cure, \"down and dirty\": dandelion root, blueberries, a horseshoe crab to test it, eggs to grow it. Bess: \"It is down and dirty, but this recipe will work in a pinch- we can improve it once we have the team back.\"")
		"lab_eggs":
			bag().give("Eggs", "Food", 3)
			st.say("Three eggs from the crate, still good in the cold.")
			_check(q)
		"lab_crab":
			bag().give("Horseshoe crab", "Materials", 1)
			st.say("You lift the horseshoe crab from its tank. Its blue blood tests the cure; it goes back unharmed.")
			_check(q)
		"lab_dandelion":
			bag().give("Dandelion root", "Food", 3)
			st.say("You dig three dandelion roots from the summer tundra.")
			_check(q)
		"lab_blueberries":
			bag().give("Blueberries", "Food", 3)
			st.say("A handful of blueberries, sweet and dusty blue.")
			_check(q)
		"lab_mix":
			if not has_all():
				st.say("We found the recipe, but don't have the ingredients! (%s)" % missing())
				return
			for i in ["Dandelion root", "Blueberries", "Eggs"]:      # the crab only tests it: it is kept
				bag().give(i, "", -1)
			bag().give(TONIC, "Key items", 1)
			mixed += 1
			q.event("mixed")
			st.say("You grind, steep and test: the horseshoe crab's blood clears. One Grime tonic (tier I): it works for a week and brings a person back to 80% of their health.")
		var gp when String(gp).begins_with("gh_plant:"):
			var b := String(gp).trim_prefix("gh_plant:")
			bag().give(BEDS[b].item, "", -1)
			beds[b] = {"planted": true, "watered": 0, "last": -1}
			q.event("planted")
			st.say("You plant the %s in the bed. Water it each day; it's ready in %d days of watering." % [String(BEDS[b].item).to_lower(), int(BEDS[b].days)])
		var gw when String(gw).begins_with("gh_water:"):
			var b := String(gw).trim_prefix("gh_water:")
			beds[b].watered += 1
			beds[b].last = day()
			st.say("Watered (%d of %d days)." % [beds[b].watered, int(BEDS[b].days)])
		var gv when String(gv).begins_with("gh_harvest:"):
			var b := String(gv).trim_prefix("gh_harvest:")
			bag().give(BEDS[b].item, "Food", int(BEDS[b].yield))
			beds[b].watered = 0                 # it grows back: tend it again
			beds[b].last = day()
			q.event("harvested")
			st.say("%d %s from the bed. It will grow back if you keep tending it." % [int(BEDS[b].yield), String(BEDS[b].item).to_lower()])
			_check(q)
		"gh_tank_in":
			bag().give("Horseshoe crab", "", -1)
			tank.crabs = 1
			tank.since = day()
			st.say("The crab settles on the gravel. Given time, the tank will keep the station in crabs.")
		"gh_tank_out":
			tank.crabs -= 1
			bag().give("Horseshoe crab", "Materials", 1)
			st.say("You lift a horseshoe crab out.")
			_check(q)
		"lab_strike":
			var w := grimed_near(p)
			if w.is_empty():
				return
			var b: Node3D = w.barnacles.pop_back()
			b.queue_free()
			var fight: Array = st.lines.get("fight", ["We're trying to help you!", "Stop squirming!"])
			var cry := "Bess: \"%s\" " % fight[bess_line % fight.size()]
			bess_line += 1
			if w.barnacles.is_empty():
				w.state = "subdued"
				st.say(cry + "The last barnacle breaks. %s sinks down, shaking, out of the fight; the Grime is still in them. Only the cure will help." % w.name)
			else:
				st.say(cry + "A barnacle cracks off (%d left). While the barnacles armour them, they can't be hurt." % w.barnacles.size())
		"lab_cure":
			var w := subdued_near(p)
			if w.is_empty() or bag().count(TONIC) == 0:
				return
			bag().give(TONIC, "", -1)
			w.state = "cured"
			w.hp = WORKER_HP * 0.8
			w["cured_until"] = g.day + 7
			var pp: People = g.people
			pp.friendship["Bess Friend"] = clampi(int(pp.friendship.get("Bess Friend", 0)) + 30, 0, 100)
			q.event("degrime")
			if w.home == "greenhouse":
				q.event("degrime:greenhouse")
			q.event("degrime:" + String(w.name))
			if st.has_method("on_cured"):
				st.on_cured(w.name)
			st.say("You tip the tonic to %s's lips. The Grime eases out of their skin (80%% health; it holds for a week). %s: \"%s\" (+30 friendship with Bess)" % [w.name, w.name, said(w.name, "cured")])
		"lab_rip":
			if on_me > 0:
				on_me -= 1
				g.health = maxf(1.0, g.health - RIP)
				st.say("You tear the barnacle off (-%d HP). %s" % [int(RIP), "" if on_me == 0 else "%d more on you." % on_me])


func _check(q: Quests) -> void:
	if has_all():
		q.event("ingredients")
		st.say("That's everything the recipe needs: to the lab bench.")


## The grimed people shamble at you and strike; a blow can grow a barnacle on you.
func update(delta: float, p: Vector3, active: bool) -> void:
	for w in workers:
		var fig: Node3D = w.node
		var ap: AnimationPlayer = fig.find_children("*", "AnimationPlayer", true, false)[0] if fig else null
		var anim := "idle"
		var spd := 1.0
		if w.state == "grimed" and active:
			var to: Vector3 = p - w.pos
			to.y = 0
			var d := to.length()
			if d < 9.0 and d > 1.3:
				w.pos += to.normalized() * SHAMBLE * delta
				anim = "walk"
				spd = 0.7
			if d <= 1.4:
				anim = "interact"
				w.cd -= delta
				if w.cd <= 0.0:
					w.cd = 1.8
					var g := GameState.g()
					g.health = maxf(1.0, g.health - HIT)
					if not w.get("pleaded", false):      # the owner's line, the first time someone she knows turns on you
						w["pleaded"] = true
						st.say("%s: \"%s\"  Bess: \"%s\"" % [w.name, said(w.name, "grimed"), st.lines.get("plead", ["You're my friend- remember? Don't do this."])[0]])
					if rng.randf() < 0.35:
						on_me += 1
						st.say("A blow lands (-%d HP) and something hard takes hold on your arm: a barnacle. [Shift] to rip it off." % int(HIT))
			fig.rotation.y = lerp_angle(fig.rotation.y, atan2(-to.x, -to.z), clampf(delta * 4.0, 0, 1))
		elif w.state == "subdued":
			anim = "sit"
		fig.position = w.pos
		if ap and ap.has_animation(anim):
			if ap.assigned_animation != anim:
				ap.play(anim, 0.3)
			ap.speed_scale = spd
