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


## A barnacle cluster: hollow columns pointing skyward (the owner's turtle reference).
static func barnacles(n: int, r: RandomNumberGenerator) -> Node3D:
	var c := Node3D.new()
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("c2bea3")   # pale, chalky: they must read in the dark dome
	shell.roughness = 0.85
	var hollow := StandardMaterial3D.new()
	hollow.albedo_color = Color("1c1f1a")
	for i in n:
		var col := Node3D.new()
		col.position = Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05))
		var h := r.randf_range(0.04, 0.08)
		var outer := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r.randf_range(0.014, 0.02)
		cm.bottom_radius = cm.top_radius * 1.5
		cm.height = h
		cm.radial_segments = 10
		cm.rings = 1
		outer.mesh = cm
		outer.material_override = shell
		outer.position.y = h / 2
		col.add_child(outer)
		var inner := MeshInstance3D.new()                 # the hollow centre, dark
		var im := CylinderMesh.new()
		im.top_radius = cm.top_radius * 0.6
		im.bottom_radius = im.top_radius
		im.height = 0.004
		im.radial_segments = 10
		inner.mesh = im
		inner.material_override = hollow
		inner.position.y = h + 0.001
		col.add_child(inner)
		c.add_child(col)
	return c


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
	var bones := ["spine_03", "spine_02", "clavicle_l", "clavicle_r", "upperarm_l", "lowerarm_r", "thigh_l", "Head"]
	for k in BARNACLES:
		var b := sk.find_bone(bones[k % bones.size()])
		if b < 0:
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = bones[k % bones.size()]
		sk.add_child(att)
		var cl := barnacles(rng.randi_range(4, 6), rng)
		cl.scale = Vector3.ONE * 2.0
		att.add_child(cl)
		cl.position = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.02, 0.12), rng.randf_range(-0.12, 0.12))
		w.barnacles.append(att)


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
