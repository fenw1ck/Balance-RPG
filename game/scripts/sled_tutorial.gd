extends Node3D
## Crystal: the first dogsledding map (docs/roadmap.md, Dogsledding game; owner, 15 Dec 2026). A tutorial
## run out of Crystal with three forks; at each, one branch skips an obstacle and the other teaches how
## to deal with it (the rules are in scripts/sled_course.gd). Opened from the title page ("Crystal: dog
## sledding") or with ?view=crystal.
##
## The camera is fixed above and behind the sled, looking down the trail at the team. The dogs are the
## Art-Assets Alaskan husky (art/animals/alaskan_husky/: rigged, with walk, trot and run), eight in pairs
## on a gangline, each in its own coat (shaders/dog_coat.gdshader with the painted fur strokes). The light
## is a long polar dawn on reflective snow: blues and purples early, pinks, yellows and whites as it
## brightens (owner).
##
## The sled has three brakes: the rubber drag mat for ordinary slowing, the ice teeth (a steel arch with two claws)
## for "I said STOP", and the snow hook on the handlebar as the parking brake.
##
## Keys (docs/dogsledding.md, Controls): A / D ride the left / right runner (weight on the inside runner
## through a turn; also hops back on), W knocks the drag mat off its hook, hold S to press it (with the
## mat up, S steps off to run), hold X for the ice teeth, Space taps to run behind the sled (and is On by
## when a distraction is ahead), C duck, R snow hook, Q / E haw / gee (or left / right click), F or middle
## click hike / whoa, hold Shift or the right mouse button to call a stop, 1 to 8 "[name], no", Enter
## clears an obstacle when stopped beside it, Esc back. Every command also has a button.

const DOG := "res://assets/animals/alaskan_husky-rigged.glb"
const STROKES := preload("res://assets/animals/alaskan_husky-strokes.png")
const COAT := preload("res://shaders/dog_coat.gdshader")
const EYES := preload("res://shaders/dog_eyes.gdshader")
const HARNESS_COLOUR := Color(0.75, 0.1, 0.1)
const TEAM_COATS := [3, 7, 4, 5, 9, 2, 8, 0]   # heart pair nearest the sled (data/alaskan_husky.json)
const HARNESS := [Color("b8262b"), Color("1f4fa0")]
const SLED := "res://assets/props/sled.glb"          # Art-Assets engine/props/sledding.py
const SPRUCE := "res://assets/props/spruce.glb"
const BIRCH := "res://assets/props/birch.glb"

var course := SledCourse.new()
var cam := Camera3D.new()
var sled := Node3D.new()
var dogs: Array = []          # {node, player, pair, side}
var gang := MeshInstance3D.new()
var brake: Node3D = null      # the drag mat (pressed onto the snow when braking)
var teeth: Node3D = null      # the ice teeth, the emergency claw brake
var musher: MeshInstance3D = null
var gang_mesh := ImmediateMesh.new()
var sun := DirectionalLight3D.new()
var sky := ProceduralSkyMaterial.new()
var env := Environment.new()
var props := {}               # obstacle nodes by branch
var shown := 0
var log_label := Label.new()
var status := Label.new()
var cam_pos := Vector3.ZERO


func _ready() -> void:
	course.events = true         # calm-running events (a dog crabbing) in play
	course.rng.seed = 7
	_environment()
	_snow()
	_trails()
	_forest()
	_crystal()
	_obstacles()
	_build_sled()
	_team()
	gang.mesh = gang_mesh
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("1b2440")
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gang.material_override = gm
	add_child(gang)
	add_child(cam)
	cam.fov = 55
	cam.far = 600
	_ui()
	_place_all(0.0, true)


# ---------- the light: a long polar dawn on reflective snow ----------

func _environment() -> void:
	var s := Sky.new()
	s.sky_material = sky
	sky.sun_angle_max = 12.0
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.25
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	_dawn(0.0)


func _dawn(t: float) -> void:
	# t 0..1 along the run: blues and purples early, then pinks and yellows, then whites in the glare
	var top := _ramp(t, [Color("2b2a6b"), Color("5a4a9a"), Color("7a8fd0")])
	var horizon := _ramp(t, [Color("b27ab8"), Color("f4a8b8"), Color("fbe3c4")])
	var light := _ramp(t, [Color("c79be0"), Color("ffb3a0"), Color("fff1d8")])
	sky.sky_top_color = top
	sky.sky_horizon_color = horizon
	sky.ground_horizon_color = horizon
	sky.ground_bottom_color = top.lerp(Color.WHITE, 0.4)
	sky.sun_angle_max = 14.0
	env.fog_light_color = horizon
	sun.light_color = light
	sun.light_energy = lerpf(0.7, 1.35, t)
	sun.rotation_degrees = Vector3(lerpf(-5.0, -14.0, t), -62.0, 0.0)   # low, off to the side


func _ramp(t: float, c: Array) -> Color:
	var x := clampf(t, 0.0, 1.0) * (c.size() - 1)
	var i := mini(int(x), c.size() - 2)
	return (c[i] as Color).lerp(c[i + 1], x - i)


# ---------- the land ----------

func _snow() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(240, 560)
	m.mesh = p
	m.position = Vector3(0, 0, -200)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("f4f6ff")
	mat.roughness = 0.32               # glossy enough to throw the sky's colours back (glare)
	mat.metallic_specular = 0.7
	m.material_override = mat
	add_child(m)


func _trails() -> void:
	var mat := StandardMaterial3D.new()          # packed trail, a little bluer and duller than fresh snow
	mat.albedo_color = Color("c4cde6")
	mat.roughness = 0.6
	var tracks := StandardMaterial3D.new()       # the runners' two grooves
	tracks.albedo_color = Color("a9b4d6")
	tracks.roughness = 0.7
	for name in SledCourse.SEGMENTS:
		for off in [-0.32, 0.32]:
			_ribbon(_dense(SledCourse.SEGMENTS[name], 1.0), off, 0.07, 0.03, tracks)
		var pts := _dense(SledCourse.SEGMENTS[name], 1.0)
		var am := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		for i in pts.size():
			var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side := d.cross(Vector3.UP).normalized() * 1.3
			v.append(pts[i] - side + Vector3(0, 0.02, 0))
			v.append(pts[i] + side + Vector3(0, 0.02, 0))
		var idx := PackedInt32Array()
		for i in pts.size() - 1:
			idx.append_array([2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 1, 2 * i + 3, 2 * i + 2])
		var n := PackedVector3Array()
		n.resize(v.size())
		n.fill(Vector3.UP)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = mat
		add_child(mi)


func _ribbon(pts: Array, off: float, half: float, lift: float, mat: Material) -> void:
	var v := PackedVector3Array()
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := d.cross(Vector3.UP).normalized()
		v.append(pts[i] + side * (off - half) + Vector3(0, lift, 0))
		v.append(pts[i] + side * (off + half) + Vector3(0, lift, 0))
	var idx := PackedInt32Array()
	for i in pts.size() - 1:
		idx.append_array([2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 1, 2 * i + 3, 2 * i + 2])
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	add_child(mi)


func _dense(poly: Array, step: float) -> Array:
	var out := []
	for i in range(1, poly.size()):
		var a: Vector3 = poly[i - 1]
		var b: Vector3 = poly[i]
		var n := maxi(1, int((b - a).length() / step))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	out.append(poly[-1])
	return out


func _near_trail(p: Vector3, r: float) -> bool:
	for name in SledCourse.SEGMENTS:
		var poly: Array = SledCourse.SEGMENTS[name]
		for i in range(1, poly.size()):
			var q := Geometry3D.get_closest_point_to_segment(p, poly[i - 1], poly[i])
			if (q - p).length() < r:
				return true
	return false


func _meshes(path: String) -> Array:
	"""The meshes in a props glb, one per variant."""
	var out := []
	var packed = load(path)
	if packed == null:
		push_warning("missing " + path)
		return out
	var root: Node = packed.instantiate()
	for c in root.find_children("*", "MeshInstance3D", true, false):
		out.append((c as MeshInstance3D).mesh)
	root.free()
	return out


func _forest() -> void:
	# arctic black spruce and winter birch (Art-Assets props), drawn as one MultiMesh per variant
	var r := RandomNumberGenerator.new()
	r.seed = 15
	var kinds := _meshes(SPRUCE) + _meshes(BIRCH)
	var n_spruce := _meshes(SPRUCE).size()
	if kinds.is_empty():
		return
	var spots := {}
	var placed := 0
	while placed < 620:
		var p := Vector3(r.randf_range(-90, 90), 0, r.randf_range(25, -430))
		if _near_trail(p, 4.5) or p.distance_to(Vector3(0, 0, 8)) < 16 or p.distance_to(Vector3(0, 0, -408)) < 16:
			continue
		# birch in stands (patches), spruce elsewhere: about a third birch
		var birchy := sin(p.x * 0.05) * cos(p.z * 0.04) > 0.35
		var k := (n_spruce + r.randi() % (kinds.size() - n_spruce)) if birchy and kinds.size() > n_spruce else r.randi() % n_spruce
		if not spots.has(k):
			spots[k] = []
		spots[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.25)), p))
		placed += 1
	for k in spots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kinds[k]
		mm.instance_count = spots[k].size()
		for i in spots[k].size():
			mm.set_instance_transform(i, spots[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func _crystal() -> void:
	# Crystal: bright Norwegian colours on A-frame houses (docs/world.md), at the start and the finish
	var colours := [Color("c8302c"), Color("e8b437"), Color("2f6fb5"), Color("3c8a55"), Color("d9673a")]
	var spots := [Vector3(-9, 0, 6), Vector3(9, 0, 10), Vector3(-15, 0, 16), Vector3(-9, 0, -410), Vector3(10, 0, -414)]
	for i in spots.size():
		var house := Node3D.new()
		var walls := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(6, 6.5, 8)
		walls.mesh = pr
		walls.position.y = 3.25
		var wm := StandardMaterial3D.new()
		wm.albedo_color = colours[i % colours.size()]
		walls.material_override = wm
		house.add_child(walls)
		var roof := MeshInstance3D.new()
		var rp := PrismMesh.new()
		rp.size = Vector3(6.6, 6.9, 8.4)
		roof.mesh = rp
		roof.position.y = 3.3
		roof.scale = Vector3(1, 1, 1)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color("f6f7ff")
		roof.material_override = rm
		roof.transparency = 0.0
		house.add_child(roof)
		walls.scale = Vector3(1.0, 1.0, 1.02)
		var door := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(1.2, 2.0, 0.1)
		door.mesh = dm
		door.position = Vector3(0, 1.0, 4.1)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color("3a2a1e")
		door.material_override = dmat
		house.add_child(door)
		house.position = spots[i]
		house.rotation.y = PI if spots[i].z > 0 else 0.0
		add_child(house)
		# the snowy roof is a white prism just larger than the walls, cut to show the coloured gables
		roof.scale = Vector3(1.0, 1.0, 0.94)


func _point_on(seg: String, frac: float) -> Dictionary:
	var poly: Array = SledCourse.SEGMENTS[seg]
	var total := 0.0
	for i in range(1, poly.size()):
		total += (poly[i] - poly[i - 1]).length()
	var want := total * frac
	for i in range(1, poly.size()):
		var l: float = (poly[i] - poly[i - 1]).length()
		if want <= l:
			return {"pos": (poly[i - 1] as Vector3).lerp(poly[i], want / l), "dir": (poly[i] - poly[i - 1]).normalized()}
		want -= l
	return {"pos": poly[-1], "dir": Vector3.FORWARD}


func _obstacles() -> void:
	for seg in SledCourse.OBSTACLES:
		var o: Dictionary = SledCourse.OBSTACLES[seg]
		var at := _point_on(seg, o["at"])
		var p: Vector3 = at["pos"]
		var d: Vector3 = at["dir"]
		var side := d.cross(Vector3.UP).normalized()
		var node := Node3D.new()
		node.position = p
		node.look_at_from_position(p, p + d, Vector3.UP)
		match o["kind"]:
			"tree":   # a fallen spruce across the trail
				var fallen := MeshInstance3D.new()
				var sp := _meshes(SPRUCE)
				if sp.size() > 0:
					fallen.mesh = sp[0]
				fallen.rotation_degrees = Vector3(0, 0, -90)
				if fallen.mesh:   # centre the lying tree across the trail
					var c: Vector3 = fallen.basis * fallen.mesh.get_aabb().get_center()
					fallen.position = Vector3(-c.x, 0.45, -c.z)
				node.add_child(fallen)
			"ice":    # the creek, frozen over: glossy blue across the trail
				var ice := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(9, 5)
				ice.mesh = pm
				ice.position.y = 0.04
				var im := StandardMaterial3D.new()
				im.albedo_color = Color("a9d4ee")
				im.roughness = 0.04
				im.metallic = 0.3
				ice.material_override = im
				node.add_child(ice)
			"moose":  # a moose beside the trail
				node.position = p + side * 4.5
				var brown := _flat(Color("4b3527"))
				_box(node, Vector3(0.9, 1.0, 2.3), Vector3(0, 1.75, 0), brown)
				for lx in [-0.3, 0.3]:
					for lz in [-0.85, 0.85]:
						_box(node, Vector3(0.18, 1.3, 0.18), Vector3(lx, 0.65, lz), brown)
				_box(node, Vector3(0.45, 0.5, 0.9), Vector3(0, 2.2, -1.45), brown)
				_box(node, Vector3(1.4, 0.12, 0.45), Vector3(0, 2.55, -1.2), _flat(Color("c9b48a")))
		add_child(node)
		props[seg] = node


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = mat
	parent.add_child(m)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


# ---------- the sled and the team ----------

func _build_sled() -> void:
	# the basket sled from Art-Assets: runners, brushbow, basket and bag, handlebar, the brake with its
	# ice teeth (its own node, swung down when braking) and the snow hook
	var packed = load(SLED)
	if packed:
		var model: Node3D = packed.instantiate()
		sled.add_child(model)
		var found := model.find_child("sled_brake", true, false)
		if found:
			brake = found as Node3D
		found = model.find_child("ice_teeth", true, false)
		if found:
			teeth = found as Node3D
	else:
		push_warning("missing " + SLED)
	musher = MeshInstance3D.new()                                                        # on the runners
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 1.65
	musher.mesh = cap
	musher.position = Vector3(0, 0.9, 1.35)
	musher.material_override = _flat(Color("b23a48"))
	sled.add_child(musher)
	add_child(sled)


func _team() -> void:
	var packed = load(DOG)
	if packed == null:
		push_warning("missing " + DOG)
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alaskan_husky.json"))
	var coats: Dictionary = data["coat"]
	for i in 8:
		var dog: Node3D = packed.instantiate()
		add_child(dog)
		var v: Dictionary = coats["variants"][TEAM_COATS[i]]
		_dress(dog, v, coats["colours"], float(i) * 1.7)
		if v.has("ear_bent"):                 # a bent ear tip, this dog's own look
			for sk in dog.find_children("*", "Skeleton3D", true, false):
				var fold := EarFold.new()
				fold.name = "EarFold"
				fold.bone_name = "ear_tip." + str(v["ear_bent"])
				sk.add_child(fold)
		var player: AnimationPlayer = null
		for c in dog.find_children("*", "AnimationPlayer", true, false):
			player = c
		if player:
			for g in ["walk", "trot", "run", "crab"]:
				if player.has_animation(g):
					player.get_animation(g).loop_mode = Animation.LOOP_LINEAR
		dogs.append({"node": dog, "player": player, "pair": i / 2, "side": -0.38 if i % 2 == 0 else 0.38,
			"offset": randf() * 0.4})


func _dress(dog: Node, v: Dictionary, colours: Dictionary, seed: float) -> void:
	for c in dog.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s)
			var nm := base.resource_name if base else ""
			if nm.begins_with("coat"):
				var m := ShaderMaterial.new()
				m.shader = COAT
				m.set_shader_parameter("coat_colour", Color(colours[v["coat"]]))
				for k in ["points", "socks", "tail_tip", "patches", "heart"]:
					if v.has(k):
						m.set_shader_parameter("use_" + k, true)
						m.set_shader_parameter(k + "_colour", Color(colours[v[k]]))
				if v.has("socks_height"):
					m.set_shader_parameter("socks_height", float(v["socks_height"]))
				m.set_shader_parameter("patch_seed", seed)
				m.set_shader_parameter("use_strokes", true)
				m.set_shader_parameter("strokes", STROKES)
				mi.set_surface_override_material(s, m)
			elif nm.begins_with("eyes"):
				var e := ShaderMaterial.new()
				e.shader = EYES
				e.set_shader_parameter("left_eye", Color(colours[v["eyes"][0]]))
				e.set_shader_parameter("right_eye", Color(colours[v["eyes"][1]]))
				mi.set_surface_override_material(s, e)
			elif nm.begins_with("nose"):
				mi.set_surface_override_material(s, _flat(Color(colours[v["nose"]])))
			elif nm.begins_with("pads"):
				mi.set_surface_override_material(s, _flat(Color(colours[v["pads"]])))
			elif nm.begins_with("collar"):      # the collar is for the yard and the chain, not the trail
				mi.visible = false
			elif nm.begins_with("harness"):     # the X-back harness: the team colour
				mi.set_surface_override_material(s, _flat(HARNESS_COLOUR))


func _place_all(delta: float, snap := false) -> void:
	var here := course.locate(course.dist)
	if here.is_empty():
		return
	var p: Vector3 = here["pos"]
	var d: Vector3 = here["dir"]
	sled.look_at_from_position(p, p + d, Vector3.UP)
	# the team ahead on the trail, in pairs. The main line runs out from the centre of the sled
	# between the pairs; each dog has its own short tug line from the back of its harness to the main line
	gang_mesh.clear_surfaces()
	gang_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := p + d * 0.95 + Vector3(0, 0.22, 0)
	for dg in dogs:
		var at := course.locate(course.dist + 3.0 + dg["pair"] * 2.3)
		if at.is_empty():
			continue
		var ad: Vector3 = at["dir"]
		var side := ad.cross(Vector3.UP).normalized()
		var mid: Vector3 = at["pos"] + Vector3(0, 0.38, 0)
		var pos: Vector3 = at["pos"] + side * dg["side"]
		if course.tangled:   # a tangle: the pairs swing off line
			pos += side * sin(float(dg["pair"]) * 1.7) * 0.6
		var node: Node3D = dg["node"]
		node.look_at_from_position(pos, pos + ad, Vector3.UP)
		var hitch: Vector3 = pos - ad * 0.42 + Vector3(0, 0.44, 0)     # the back of the X-back harness
		_line(hitch, mid - ad * 0.75, 0.018)
		if dg["side"] > 0:
			_line(prev, mid, 0.028)
			prev = mid
		_animate(dg)
	gang_mesh.surface_end()
	if musher:    # on a runner (weight to that side), ducking low, or running behind the sled
		var side := {"both": 0.0, "left": -0.2, "right": 0.2}[course.runner] as float
		var back := 0.0 if course.on_runners else 0.55
		var low := 0.45 if course.ducking > 0.0 else 0.0
		musher.position = musher.position.lerp(Vector3(side, 0.9 - low, 1.35 + back), clampf(delta * 8.0, 0.0, 1.0))
		musher.scale = Vector3(1, 1.0 - low * 0.6, 1)
	var braking := course.speed > 0.2 and (course.target < course.speed - 0.5 or course.braking)
	if brake:     # the drag mat: pressed flat when braking, its tail lifted off the snow otherwise
		brake.rotation.x = deg_to_rad(4.0 if braking else -12.0)
	if teeth:     # the ice teeth stamped in for a hard stop from speed (the emergency brake)
		teeth.rotation.x = deg_to_rad(0.0 if braking and course.target == 0.0 and course.speed > 4.0 else -40.0)
	# the camera above and behind the sled, looking down the trail
	var want := p - d * 6.5 + Vector3(0, 6.4, 0)    # high enough to see the team over the musher
	cam_pos = want if snap else cam_pos.lerp(want, clampf(delta * 3.0, 0.0, 1.0))
	cam.position = cam_pos
	cam.look_at(p + d * 10.0, Vector3.UP)


func _line(a: Vector3, b: Vector3, w: float) -> void:
	"""A rope as a flat ribbon facing up (the camera looks down on the team)."""
	var s := (b - a).cross(Vector3.UP).normalized() * w * 0.5
	for v in [a - s, a + s, b + s, a - s, b + s, b - s]:
		gang_mesh.surface_set_normal(Vector3.UP)
		gang_mesh.surface_add_vertex(v)


func _animate(dg: Dictionary) -> void:
	var pl: AnimationPlayer = dg["player"]
	if pl == null:
		return
	var v := course.speed
	var idx: int = dogs.find(dg)
	if idx == course.crabbing and v > 1.0 and pl.has_animation("crab"):   # off the line until "[name], no"
		if pl.current_animation != "crab":
			pl.play("crab")
		pl.speed_scale = v / 3.5
		return
	var want := "walk"
	var rate := 0.0
	if v > 4.2:
		want = "run"
		rate = v / SledCourse.HIKE_SPEED
	elif v > 1.8:
		want = "trot"
		rate = v / 3.5
	elif v > 0.15:
		want = "walk"
		rate = v / 1.4
	if not pl.has_animation(want):
		return
	if pl.current_animation != want:
		pl.play(want)
		pl.seek(dg["offset"], true)
	pl.speed_scale = rate
	if rate == 0.0:
		pl.seek(0.0, true)           # standing


# ---------- the screen ----------

func _ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	for l in [log_label, status]:
		l.add_theme_color_override("font_color", Color("fff6e8"))
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.85))
		l.add_theme_constant_override("outline_size", 5)
		ui.add_child(l)
	log_label.position = Vector2(16, 12)
	log_label.size = Vector2(760, 120)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.position = Vector2(16, 140)
	var bar := HBoxContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -70
	bar.offset_left = 12
	bar.add_theme_constant_override("separation", 8)
	ui.add_child(bar)
	for c in [["Haw", "haw"], ["Hike/Whoa", "toggle"], ["Easy", "easy"], ["Gee", "gee"], ["On by", "on by"], ["Clear", "clear"],
			["Duck", "duck"], ["Hook", "snow_hook"], ["Stop", "stop"]]:
		var b := Button.new()
		b.text = c[0]
		b.custom_minimum_size = Vector2(76, 54)
		b.focus_mode = Control.FOCUS_NONE
		var cmd: String = c[1]
		b.pressed.connect(func(): course.command(cmd))
		bar.add_child(b)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(84, 54)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_back)
	bar.add_child(back)


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


var hold_stop := 0.0          # seconds Shift or the right mouse button has been held
var right_down := false


func _distraction_ahead() -> bool:
	var o := course.obstacle_ahead()
	return not o.is_empty() and o["kind"] == "moose" and float(o["d"]) - course.dist < 40.0


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_back()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_A: course.command("runner_left")
			KEY_D: course.command("runner_right")
			KEY_W: course.command("brake_hook")
			KEY_S:
				if not course.brake_down:
					course.command("step_off")
			KEY_SPACE: course.command("on by" if _distraction_ahead() and course.on_runners else "run")
			KEY_C: course.command("duck")
			KEY_R: course.command("snow_hook")
			KEY_Q: course.command("haw")
			KEY_E: course.command("gee")
			KEY_F: course.command("toggle")
			KEY_ENTER, KEY_KP_ENTER: course.command("clear")
			_:
				if e.keycode >= KEY_1 and e.keycode <= KEY_8:
					course.correct(e.keycode - KEY_1)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			course.command("haw")
		elif e.button_index == MOUSE_BUTTON_MIDDLE and e.pressed:
			course.command("toggle")
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if e.pressed:
				right_down = true
				hold_stop = 0.0
			else:
				if right_down and hold_stop < 0.5:    # a click is gee; a hold calls a stop
					course.command("gee")
				right_down = false


func _held(delta: float) -> void:
	course.braking = Input.is_key_pressed(KEY_S) and course.brake_down
	course.teeth = Input.is_key_pressed(KEY_X)
	if Input.is_key_pressed(KEY_SHIFT) or right_down:
		hold_stop += delta
		if hold_stop >= 0.5 and not course.stop_called:
			course.command("stop")
	else:
		hold_stop = 0.0



func _process(delta: float) -> void:
	_held(delta)
	course.step(delta)
	_dawn(course.dist / course.total_length())
	for seg in props:   # a spruce dealt with lies off to the side
		if course.cleared.has(seg) and SledCourse.OBSTACLES[seg]["kind"] == "tree":
			var n: Node3D = props[seg]
			n.position = n.position.lerp(_point_on(seg, 0.5)["pos"] + (_point_on(seg, 0.5)["dir"] as Vector3).cross(Vector3.UP) * 4.0, clampf(delta * 2.0, 0, 1))
	_place_all(delta)
	if course.messages.size() != shown:
		shown = course.messages.size()
		log_label.text = "\n".join(course.messages.slice(maxi(0, shown - 3)))
	var where: String = "running" if not course.on_runners else {"both": "both runners", "left": "left runner", "right": "right runner"}[course.runner]
	status.text = "%d km/h   team %d   sled %d   musher %d\n%s   sprint %d%%   drag mat %s%s%s" % [
		round(course.speed * 3.6), course.health["team"], course.health["sled"], course.health["musher"],
		where, round(course.meter * 100), "down" if course.brake_down else "hooked up",
		"   SNOW HOOK SET" if course.hook_set else "", "   ducking" if course.ducking > 0.0 else ""]
