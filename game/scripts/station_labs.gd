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
		"eggs": dome + Vector3(-1.2, 0, -5.4),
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
	var c := Node3D.new()
	var shells := [Color("e0cfaa"), Color("cdbd9c"), Color("bdb6a5"), Color("ece0c2")]   # pale: they must read in the dark dome
	var hollow := StandardMaterial3D.new()
	hollow.albedo_color = Color("2b241d")
	hollow.roughness = 1.0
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
		var col := Node3D.new()
		col.position = Vector3(at.x, 0, at.y)
		col.rotation = Vector3(r.randf_range(-0.25, 0.25), r.randf_range(0, TAU), r.randf_range(-0.25, 0.25))
		var h := br * r.randf_range(0.9, 1.4)
		var shell := StandardMaterial3D.new()
		shell.albedo_color = shells[r.randi() % shells.size()]
		shell.roughness = 0.95
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = br
		cm.top_radius = br * 0.5             # a volcano: wide at the base, open at the top
		cm.height = h
		cm.radial_segments = 6               # the plates
		cm.rings = 1
		cm.cap_top = false
		cone.mesh = cm
		cone.material_override = shell
		cone.position.y = h / 2
		col.add_child(cone)
		var mouth := MeshInstance3D.new()    # the opening: dark, sunk a little below the rim
		var mm := CylinderMesh.new()
		mm.top_radius = br * 0.48
		mm.bottom_radius = br * 0.3
		mm.height = h * 0.35
		mm.radial_segments = 6
		mouth.mesh = mm
		mouth.material_override = hollow
		mouth.position.y = h - h * 0.35 / 2 - 0.001
		col.add_child(mouth)
		var lid := MeshInstance3D.new()      # the slit of plates inside the opening
		var lm := BoxMesh.new()
		lm.size = Vector3(br * 0.7, 0.002, br * 0.18)
		lid.mesh = lm
		lid.material_override = shell
		lid.position.y = h - 0.004
		col.add_child(lid)
		c.add_child(col)
	return c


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
	var looks := [{"body": "m_medium", "hair_style": "pixie", "beard": "short", "outfit": "goodroad", "skin": 2, "hair": 1, "eyes": 6, "clothes": 6, "trousers": 1},
		{"body": "f_medium", "hair_style": "bun", "outfit": "goodroad", "skin": 6, "hair": 0, "eyes": 0, "clothes": 6, "trousers": 0}]
	var fig := Appearance.make(looks[i % looks.size()])
	fig.position = at
	add_child(fig)
	var w := {"node": fig, "pos": at, "hp": WORKER_HP, "state": "grimed", "barnacles": [], "cd": 1.0,
		"name": ["a station worker in a lab sweater", "a station scientist"][i % 2]}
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
		"lab_strike":
			var w := grimed_near(p)
			if w.is_empty():
				return
			var b: Node3D = w.barnacles.pop_back()
			b.queue_free()
			if w.barnacles.is_empty():
				w.state = "subdued"
				st.say("The last barnacle breaks. %s sinks down, shaking, out of the fight; the Grime is still in them. Only the cure will help." % String(w.name).capitalize())
			else:
				st.say("A barnacle cracks off (%d left). While the barnacles armour them, they can't be hurt; breaking them doesn't cure them." % w.barnacles.size())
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
			st.say("You tip the tonic to their lips. The Grime eases out of their skin; they blink at you, themselves again (80%% health; it holds for a week). Bess, crying: \"You're my friend- remember?\" (+30 friendship with Bess)")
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
