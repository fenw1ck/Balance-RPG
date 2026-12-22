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
const DETAILS := preload("res://shaders/dog_details.gdshader")   # eyes, mouth, nose, pads, teeth: one draw
const HARNESS_COLOUR := Color(0.75, 0.1, 0.1)
const TEAM_COATS := [3, 7, 4, 5, 9, 2, 8, 0]   # heart pair nearest the sled (data/alaskan_husky.json)
const HARNESS := [Color("b8262b"), Color("1f4fa0")]
const SLED := "res://assets/props/sled.glb"          # Art-Assets engine/props/sledding.py
const SPRUCE := PackLook.PINES      # Quaternius pines and birches (CC0), in the arctic finish (owner, 22 Dec 2026)
const BIRCH := PackLook.BIRCHES
const MUSHER := "res://assets/props/musher.glb"

var course := SledCourse.new()
var cam := Camera3D.new()
var sled := Node3D.new()
var dogs: Array = []          # {node, player, pair, side}
var gang := MeshInstance3D.new()
var brake: Node3D = null      # the drag mat (pressed onto the snow when braking)
var teeth: Node3D = null      # the ice teeth, the emergency claw brake
var musher: Node3D = null      # Art-Assets engine/props/musher.py: ride, duck, run, work
var musher_anim: AnimationPlayer = null
var bag := preload("res://scripts/bag.gd").new()
var prompt_label := Label.new()
var training := true           # the tutorial is training: key prompts always show
var hazard_nodes := {}         # visual hazards and pickups by key ("h0", "p1")
var camp := Node3D.new()       # the cook stop: fire and pot beside the sled
var post := Node3D.new()       # the post the sled is tied to with a slipped clove hitch
var gang_mesh := ImmediateMesh.new()
var sun := DirectionalLight3D.new()
var sky := ProceduralSkyMaterial.new()
var env := Environment.new()
var props := {}               # obstacle nodes by branch
var shown := 0
var chud := CrystalHud.new(false)   # the Bag button is this scene's own (below), in the same place
var log_label := Label.new()
var status := Label.new()
var cam_pos := Vector3.ZERO


func _ready() -> void:
	SceneBudget.apply.call_deferred(self)   # inside the browser's frame (scripts/scene_budget.gd)
	practice = Practice.take()     # opened from the bag's Practice tab (owner): set up that part
	SledCourse.load_course("steps_and_gorge" if practice in ["sled:expert", "passage:run"] else "crystal_tutorial")
	course.events = true         # calm-running events (a dog crabbing) in play
	course.hazards_on = true     # branches, rocks, water, the low log, hills, the ideal path's upgrades
	course.rng.seed = 7
	var lit = JSON.parse_string(FileAccess.get_file_as_string("res://data/litters.json"))
	if lit is Dictionary and lit.has("tutorial_team"):
		course.names = lit["tutorial_team"]    # littermates run as pairs: Snow and Shoe in wheel
		course.load_dogs(lit.get("tutorial_dogs", {}))
	Kennel.ensure_loaded()            # training and each dog's affinity, kept between runs (owner)
	course.training = maxi(course.training, Kennel.training)
	for i in course.names.size():
		if Kennel.affinity.has(course.names[i]):
			course.affinity[i] = int(Kennel.affinity[course.names[i]])
	course.puzzle_on = true
	course.donut_on = true       # owner (16 Dec 2026): untangling as rings round circles, first person
	course.lesson_fight = true
	course.tie_knot = true        # tie the snub line to the post yourself (owner: knot tying)    # a staged fight on the second straight, to learn the tangle (owner)      # tangles are untangled by hand: hold one dog at a time
	course.by_hand = true        # walk each dog to the line against its pull, then clip it in
	course.describe = false      # the tangle's lines are drawn: over or under is read from the picture
	if practice != "" and practice != "sled:run":
		course.tie_knot = practice.begins_with("knot:") or practice.begins_with("tangle:")
		course.by_hand = not practice in ["sled:expert", "passage:run"]
		course.lesson_fight = practice == "sled:fight"
	if practice == "sled:team" or practice == "passage:run":
		_own_team()
	course.quiet_finish = practice == "passage:run"
	course.start_hookup()        # the yard: bring the dogs out one at a time
	GameSettings.ensure_loaded()
	_environment()
	_snow()
	_trails()
	_forest()
	_spurs()
	_crystal()
	_obstacles()
	_hazard_props()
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
	cam.far = 260                # the valley walls and fog hide the rest
	_ui()
	_build_sound()
	comic = Comic.new()
	comic.name = "Comic"
	add_child(comic)
	knot_rods.name = "KnotRods"
	add_child(knot_rods)
	rope_rig.name = "RopeRig"
	rope_rig.visible = false
	add_child(rope_rig)
	rope_rig.moved.connect(_on_rope_move)
	knot_view.anchor_left = 0.5
	knot_view.anchor_right = 0.5
	knot_view.anchor_top = 0.5
	knot_view.anchor_bottom = 0.5
	knot_view.offset_left = -400
	knot_view.offset_right = 400
	knot_view.offset_top = -260
	knot_view.offset_bottom = 230
	knot_view.visible = false
	knot_view.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the mouse is for the rope (owner: click and drag the end)
	prompt_label.get_parent().add_child(knot_view)
	ghost.mesh = ghost_mesh
	var ghm := StandardMaterial3D.new()
	ghm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghm.albedo_color = Color(1.0, 0.95, 0.7, 0.38)
	ghm.render_priority = 7          # the ghost goes round the pole too: hidden behind it

	ghost.material_override = ghm
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	add_child(bag)
	add_child(camp)
	camp.visible = false
	tangle.mesh = tangle_mesh
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 0.7
	# owner (16 Dec 2026): depth-tested: the leg or neck hides the line that goes behind it
	tangle.material_override = tm
	tangle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tangle)
	_build_post()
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
	env.fog_density = 0.006     # the far layer fades: the spurs close the view in steps (owner, 22 Dec 2026)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	FlatteringLight.apply(self, env, sun, 1.0, true)
	sun.directional_shadow_max_distance = 55.0   # performance: shadows only near the team (16 Dec 2026)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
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
	# the snow, raised into the course's hills (SledCourse.ground): a grid 240 m wide, 2 m rows
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 24
	var span := 80.0 - (SledCourse.z_end() - 80.0)       # the whole course and a margin (courses are data)
	var rows := int(ceil(span / 2.0))
	for r in rows:
		for c in cols:
			var quad := []
			for q in [[c, r], [c + 1, r], [c, r + 1], [c + 1, r + 1]]:
				var x: float = -120.0 + 240.0 * q[0] / cols
				var z: float = 80.0 - span * q[1] / rows
				quad.append(Vector3(x, SledCourse.ground(z) + _wall(x), z))
			for k in [0, 2, 1, 1, 2, 3]:
				var hgt: float = _wall(quad[k].x)   # high on the walls the snow gives way to blue ice
				st.set_color(Color("f4f6ff").lerp(Color("9fc4e6"), clampf((hgt - 6.0) / 14.0, 0.0, 1.0)))
				st.add_vertex(quad[k])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Snow"
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.32               # glossy enough to throw the sky's colours back (glare)
	mat.metallic_specular = 0.7
	m.material_override = mat
	add_child(m)


func _wall(x: float) -> float:
	# the valley's sides (owner, 16 Dec 2026: hills and ice cliffs the team can't get past, which also
	# hide everything beyond them): level out to 42 m from the trail, then a steep rise to 26 m
	var t := clampf((absf(x) - SledCourse.VALLEY_HALF) / 26.0, 0.0, 1.0)   # a narrow gorge on the expert course
	return SledCourse.WALL_HEIGHT * t * t * (3.0 - 2.0 * t)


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
	for i in out.size():    # on the ground's hills
		out[i].y = SledCourse.ground(out[i].z)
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
	"""The meshes in a props glb, one per variant (a free pack: in the arctic finish)."""
	if path.begins_with("res://assets/packs/"):     # not the windswept pine (PineTree_4): it reads as a fallen tree
		return PackLook.meshes(path, "arctic").filter(func(m): return m.resource_name != "PineTree_4")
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


const NEAR := 70.0             # trees nearer the camera than this get full detail and shadows
const STRIP := 40.0            # the forest is cut into strips along the trail, so far strips go simple


func _forest() -> void:
	# arctic black spruce and winter birch (Art-Assets props). Performance (owner, 16 Dec 2026): the
	# forest is cut into 40 m strips along the trail; in each, every variant is one MultiMesh (one draw)
	# at full detail with shadows, out to NEAR, and beyond that a simple stand-in (a cone, or a stick
	# with a crown) without shadows: level of detail by visibility range
	var r := RandomNumberGenerator.new()
	r.seed = 15
	var spruce := _meshes(SPRUCE)
	var birch := _meshes(BIRCH)
	var kinds := spruce + birch
	var n_spruce := spruce.size()
	if kinds.is_empty():
		return
	var far_spruce := _far_spruce()
	var far_birch := _far_birch()
	var strips := {}              # strip index -> {kind index -> [transforms]}
	var placed := 0
	var zend := SledCourse.z_end()
	var count := int(620.0 * (25.0 - zend + 30.0) / 455.0)   # as dense on any course
	while placed < count:
		var p := Vector3(r.randf_range(-58, 58), 0, r.randf_range(25, zend - 30.0))   # the valley floor and lower walls
		if _near_trail(p, 4.5) or p.distance_to(Vector3(0, 0, 8)) < 16:
			continue
		if SledCourse.TOWN_END and p.distance_to(Vector3(0, 0, zend - 8.0)) < 16:
			continue
		if absf(p.x) < 21.0 and (p.z > -30.0 or (SledCourse.TOWN_END and p.z < zend + 12.0)):   # the town streets
			continue
		# birch in stands (patches), spruce elsewhere: about a third birch
		var birchy := sin(p.x * 0.05) * cos(p.z * 0.04) > 0.35
		var k := (n_spruce + r.randi() % (kinds.size() - n_spruce)) if birchy and kinds.size() > n_spruce else r.randi() % n_spruce
		p.y = SledCourse.ground(p.z) + _wall(p.x)
		var st := int(floor(p.z / STRIP))
		if not strips.has(st):
			strips[st] = {}
		if not strips[st].has(k):
			strips[st][k] = []
		strips[st][k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.25)), p))
		placed += 1
	for st in strips:
		var centre := Vector3(0, 0, (float(st) + 0.5) * STRIP)
		var groups := {}           # detail per variant; stand-ins merged: all spruce, all birch
		for k in strips[st]:
			groups[k] = strips[st][k]
			var g: int = -2 if k >= n_spruce else -1
			if not groups.has(g):
				groups[g] = []
			groups[g] += strips[st][k]
		for k in groups:
			var list: Array = groups[k]
			for far in ([false] if k >= 0 else [true, "shadow"]):   # detail; far stand-in; its shadow near
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = kinds[k] if k >= 0 else (far_birch if k == -2 else far_spruce)
				mm.instance_count = list.size()
				for i in list.size():
					var t: Transform3D = list[i]
					t.origin -= centre
					mm.set_instance_transform(i, t)
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.position = centre
				if far is String:     # near trees cast their shadow from the cheap stand-in
					mmi.visibility_range_end = NEAR
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				elif far:
					mmi.visibility_range_begin = NEAR
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					far_nodes.append(mmi)
				else:
					mmi.visibility_range_end = NEAR
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_begin_margin = 6.0
				mmi.visibility_range_end_margin = 6.0
				add_child(mmi)


# ---------- blocking the long view (owner, 22 Dec 2026) ----------
# "buildings, mountains, cliffs block out the long view more of the time, like how the road switchbacks":
# every SPUR_EVERY metres a spur of rock and spruce juts in from alternate valley walls, stopping short of
# the trail, so the valley reads as a run of closed rooms. The 60 (dark spur) stands against the 30 (light
# snow); the trail and the team are the 10. Rocks and pines: Quaternius (CC0) in the arctic finish.

const SPUR_EVERY := 55.0
var spurs: Array = []        # [{"z", "side", "reach", "rocks": [[centre, radius]]}]: where each spur stands


func _spurs() -> void:
	var rocks := PackLook.meshes(PackLook.ROCKS, "arctic")
	var pines := _meshes(PackLook.PINES)
	if rocks.is_empty() or pines.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 22
	var zend := SledCourse.z_end()
	var side := 1.0
	var z := -SPUR_EVERY * 0.6
	var per := {}             # mesh -> [transforms]
	while z > zend + 25.0:
		var wall_x := side * (SledCourse.VALLEY_HALF + 8.0)
		var x := wall_x
		var reach := 0.0
		var blocks := []
		while absf(x) > 4.0 and not _near_trail(Vector3(x, 0, z), 7.0):
			# a rock block, taller toward the wall, with spruce behind and between
			var t := clampf(absf(x - wall_x) / SledCourse.VALLEY_HALF, 0.0, 1.0)
			var h := lerpf(11.0, 5.0, t) * r.randf_range(0.85, 1.2)
			var p := Vector3(x, SledCourse.ground(z) + _wall(x) - 0.5, z + r.randf_range(-3.0, 3.0))
			if _near_trail(Vector3(p.x, 0, p.z), 3.0 + h * 0.45):   # the block's own width stays off the trail
				break
			blocks.append([p, h * 0.45])
			var rk: Mesh = rocks[r.randi() % rocks.size()]
			per[rk] = per.get(rk, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(h * 0.9, h, h * 0.9)), p)]
			for k in 2:
				var tp := p + Vector3(r.randf_range(-2.5, 2.5), 0, r.randf_range(4.0, 9.0) * (1.0 if k == 0 else -1.0))
				var pm: Mesh = pines[r.randi() % pines.size()]
				per[pm] = per.get(pm, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.3, 1.9)), tp)]
			x -= side * 3.4
			reach = absf(x - wall_x)
		spurs.append({"z": z, "side": side, "reach": reach, "rocks": blocks})
		side = -side
		z -= SPUR_EVERY
	for m in per:
		var list: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Spur"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # big and far: the sun's 55 m covers the team
		add_child(mmi)


func _far_spruce() -> Mesh:
	# a far spruce: two cones, dark needles and a snowy top (about 30 triangles)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# narrow and tiered like a black spruce, not one wide cone (owner: no "tiny mountains")
	_cone_into(st, Vector3(0, 0.5, 0), 0.95, 2.0, Color("17302a"), 5)
	_cone_into(st, Vector3(0, 1.7, 0), 0.75, 1.9, Color("1b362f"), 5)
	_cone_into(st, Vector3(0, 2.9, 0), 0.55, 1.7, Color("17302a"), 5)
	_cone_into(st, Vector3(0, 4.1, 0), 0.32, 1.3, Color("e9ecf8"), 5)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m


func _far_birch() -> Mesh:
	# a far birch: a white stick and a thin purple-brown crown
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone_into(st, Vector3(0, 0, 0), 0.09, 5.5, Color("ece8df"), 4)
	_cone_into(st, Vector3(0, 2.6, 0), 0.9, 3.6, Color("6a4a50"), 5)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m


func _cone_into(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color, sides := 6) -> void:
	var tip := base + Vector3(0, h, 0)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := base + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := base + Vector3(cos(a1) * r, 0, sin(a1) * r)
		for v in [p0, tip, p1]:
			st.set_color(col)
			st.add_vertex(v)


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
	# a street of houses on both sides of the trail out of town and at the finish (owner, 16 Dec 2026:
	# houses block the view, so the forest behind them need not be drawn while the team is in town)
	var spots := []
	for z in [22.0, 13.0, 4.0, -5.0, -14.0, -23.0]:
		spots.append(Vector3(-13.0 - fmod(absf(z), 3.0), 0, z))
		spots.append(Vector3(13.0 + fmod(absf(z) + 1.0, 3.0), 0, z))
	if SledCourse.TOWN_END:            # the expert course ends at the gorge's mouth, not in town
		for dz in [4.0, -5.0, -14.0, -23.0]:
			spots.append(Vector3(-13.0, 0, SledCourse.z_end() + dz))
			spots.append(Vector3(13.0, 0, SledCourse.z_end() + dz))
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
		house.position = spots[i] + Vector3(0, SledCourse.ground(spots[i].z), 0)
		house.rotation.y = -PI / 2.0 if spots[i].x < 0 else PI / 2.0   # gable ends toward the street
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
			var at := (poly[i - 1] as Vector3).lerp(poly[i], want / l)
			at.y = SledCourse.ground(at.z)
			return {"pos": at, "dir": (poly[i] - poly[i - 1]).normalized()}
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
				var moose := RiggedAnimal.make("moose")     # the rigged moose (Art-Assets engine/animals/ungulate.py)
				moose.rotation.y = randf_range(-0.6, 0.6)
				node.add_child(moose)
				moose.act("graze")
		add_child(node)
		SceneBudget.apply(node)
		props[seg] = node


func _hazard_props() -> void:
	# the trail's hazards and the ideal path's upgrades (scripts/sled_course.gd HAZARDS, PICKUPS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var bark := _flat(Color("5a4030"))
	for i in SledCourse.HAZARDS.size():
		var h: Dictionary = SledCourse.HAZARDS[i]
		var at := _point_on(h["seg"], h["at"])
		var node := Node3D.new()
		node.look_at_from_position(at["pos"], at["pos"] + at["dir"], Vector3.UP)
		match h["kind"]:
			"low_branch":   # a spruce at the trail's edge with a bough across it at chest height
				_box(node, Vector3(0.14, 3.2, 0.14), Vector3(2.0, 1.6, 0), bark)
				_box(node, Vector3(3.6, 0.09, 0.09), Vector3(0.4, 1.35, 0), bark)
				var sp := _meshes(SPRUCE)
				if sp.size() > 0:
					var t := MeshInstance3D.new()
					t.mesh = sp[0]
					t.position = Vector3(2.3, 0, 0)
					node.add_child(t)
				for k in 5:
					var c := MeshInstance3D.new()
					c.mesh = _cone(0.0, 0.35, 0.5)
					c.rotation_degrees = Vector3(0, 0, 90)
					c.position = Vector3(1.4 - k * 0.6, 1.3, 0)
					c.material_override = _flat(Color("1f3b33"))
					node.add_child(c)
			"branches":
				for k in 9:
					_box(node, Vector3(rng.randf_range(0.6, 1.4), 0.05, 0.05),
						Vector3(rng.randf_range(-1.2, 1.2), 0.04, rng.randf_range(-1.5, 1.5)), bark)
					node.get_child(node.get_child_count() - 1).rotation.y = rng.randf() * PI
			"rocks":
				for k in 4:
					var r := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = rng.randf_range(0.2, 0.35)
					sm.height = sm.radius * 1.2
					sm.radial_segments = 7
					sm.rings = 3
					r.mesh = sm
					r.position = Vector3(rng.randf_range(-1.0, 1.0), 0.05, rng.randf_range(-1.2, 1.2))
					r.material_override = _flat(Color("6d6a70"))
					node.add_child(r)
			"water":
				var w := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(4.5, 6)
				w.mesh = pm
				w.position.y = 0.03
				var wm := StandardMaterial3D.new()
				wm.albedo_color = Color("4d6f9a")
				wm.roughness = 0.05
				wm.metallic = 0.2
				w.material_override = wm
				node.add_child(w)
			"log":   # a log across the trail on the diagonal, held up at chest height by two stumps
				var lg := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.17
				cm.bottom_radius = 0.2
				cm.height = 6.5
				lg.mesh = cm
				lg.rotation_degrees = Vector3(0, 35, 90)
				lg.position.y = 0.85
				lg.material_override = bark
				node.add_child(lg)
				for sx in [-1.0, 1.0]:
					_box(node, Vector3(0.35, 0.85, 0.35), Vector3(sx * 2.4, 0.42, -sx * 1.7), bark)
		add_child(node)
		hazard_nodes["h%d" % i] = node
	var colours := {"booties": Color("a6e22e"), "meat": Color("b8323a"), "sprint": Color("ffcc33"), "pause": Color("5aa9ff")}
	for i in SledCourse.PICKUPS.size():
		var p: Dictionary = SledCourse.PICKUPS[i]
		var at := _point_on(p["seg"], p["at"])
		var node := Node3D.new()
		node.position = at["pos"] + Vector3(0, 0.6, 0)
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.4, 0.4, 0.4)
		m.mesh = b
		var mat := _flat(colours[p["item"]])
		mat.emission_enabled = true
		mat.emission = colours[p["item"]]
		mat.emission_energy_multiplier = 0.6
		m.material_override = mat
		node.add_child(m)
		add_child(node)
		hazard_nodes["p%d" % i] = node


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
	var mp = load(MUSHER)         # on the foot boards, hands in the giant mittens on the handlebar
	musher = mp.instantiate() if mp else Node3D.new()
	musher.position = Vector3(0, 0.06, 1.45)
	for c in musher.find_children("*", "AnimationPlayer", true, false):
		musher_anim = c
	if musher_anim:
		for a in ["ride", "run", "work"]:
			if musher_anim.has_animation(a):
				musher_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		musher_anim.play("ride")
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
		var v: Dictionary = coats["variants"][_coat_for(i) % coats["variants"].size()]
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
		var ears: EarMood = null
		for sk in dog.find_children("*", "Skeleton3D", true, false):
			ears = EarMood.new()
			ears.name = "EarMood"
			ears.player = player
			sk.add_child(ears)
			sk.move_child(ears, 0)              # before a bent ear's fold
			var paw := PawLift.new()
			paw.name = "PawLift"
			sk.add_child(paw)
		dogs.append({"node": dog, "player": player, "pair": i / 2, "side": -0.38 if i % 2 == 0 else 0.38,
			"offset": randf() * 0.4, "ears": ears})


func _dress(dog: Node, v: Dictionary, colours: Dictionary, seed: float) -> void:
	DogLook.dress(dog, v, colours, seed, true)


func _place_all(delta: float, snap := false) -> void:
	var here := course.locate(course.dist)
	if here.is_empty():
		return
	var p: Vector3 = here["pos"]
	var d: Vector3 = here["dir"]
	var ahead := course.locate(minf(course.dist + 1.5, course.total_length()))
	var slope_d: Vector3 = ((ahead["pos"] as Vector3) - p).normalized() if not ahead.is_empty() and (ahead["pos"] as Vector3).distance_to(p) > 0.1 else d
	sled.look_at_from_position(p, p + slope_d, Vector3.UP)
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
		var i_: int = dogs.find(dg)
		if course.tangled:   # a tangle: the pairs swing off line
			pos += side * sin(float(dg["pair"]) * 1.7) * 0.6 + ad * cos(float(i_) * 2.3) * 0.4
		if course.stage == "hookup" and not course.hooked[i_]:   # still staked out in the yard
			pos = Vector3(-6.0, 0.0, 1.0 - i_ * 1.6)
		elif course.tied_off[i_] and course.tree_of.has(i_):     # clipped to a tree with a short tree line
			var ts := _tree_spot(int(course.tree_of[i_]))
			pos = ts + (Vector3(p.x, ts.y, p.z) - ts).normalized() * 0.0 + (at["pos"] - ts).normalized() * 0.9
			pos.y = at["pos"].y
		elif course.tied_off[i_]:                                # tied to a tree beside the trail
			pos = at["pos"] + side * -3.2
		elif course.loose[i_]:
			pos = at["pos"] + side * (8.0 + i_) + ad * 4.0
		elif i_ == course.walking and course.to_tree >= 0:       # walked to a tree, as far as the lean has got
			var ts2 := _tree_spot(course.to_tree)
			var by_tree: Vector3 = ts2 + (at["pos"] - ts2).normalized() * 0.9
			pos = pos.lerp(Vector3(by_tree.x, pos.y, by_tree.z), course.walk_progress)
		var node: Node3D = dg["node"]
		var at2 := course.locate(course.dist + 4.0 + dg["pair"] * 2.3)
		var up_d: Vector3 = ad
		if not at2.is_empty():
			up_d = Vector3(ad.x, (float(at2["pos"].y) - float(at["pos"].y)), ad.z).normalized()
		node.look_at_from_position(pos, pos + up_d, Vector3.UP)
		var hitch: Vector3 = pos - ad * 0.42 + Vector3(0, 0.44, 0)     # the back of the X-back harness
		if course.hooked[i_] or course.stage == "":
			if not course.tied_off[i_] and not course.loose[i_] and not (i_ == course.walking and course.to_tree >= 0):
				_line(hitch, mid - ad * 0.75, 0.018)
			pass
		if dg["side"] > 0:
			_line(prev, mid, 0.028)
			prev = mid
		_animate(dg)
	gang_mesh.surface_end()
	var in_tangle := not course.crossings.is_empty()
	if musher and in_tangle:      # owner: the musher walks up and down the line to the dogs
		var la := course.locate(course.dist + 3.0 + course.line_at * 2.3)
		if not la.is_empty():
			var lside: Vector3 = (la["dir"] as Vector3).cross(Vector3.UP).normalized()
			var mp: Vector3 = la["pos"] + lside * 1.0
			if course.walking >= 0 and course.to_tree >= 0:      # beside the dog being walked to a tree
				mp = (dogs[course.walking]["node"] as Node3D).global_position + lside * 0.5
			for ti in tie_anim:                                    # clipping a dog on at its tree
				if clock - float(tie_anim[ti]) < 1.4 and course.tree_of.has(ti):
					var tsp := _tree_spot(int(course.tree_of[ti]))
					mp = tsp.lerp((dogs[ti]["node"] as Node3D).global_position, 0.5) + lside * 0.3
			var was_at := musher.global_position
			musher.global_position = mp if snap else was_at.lerp(mp, clampf(delta * 5.0, 0.0, 1.0))
			var face: Vector3 = la["pos"] if course.walking < 0 else (dogs[course.walking]["node"] as Node3D).global_position
			face.y = musher.global_position.y
			if face.distance_to(musher.global_position) > 0.1:
				musher.look_at(face, Vector3.UP)
			if musher_anim:
				var moving := was_at.distance_to(musher.global_position) > delta * 0.4
				var clipping_on := tie_anim.values().any(func(t0): return clock - float(t0) < 1.4)
				var wa := "run" if moving else ("duck" if course.held >= 0 and not clipping_on else "work")
				if musher_anim.current_animation != wa and musher_anim.has_animation(wa):
					musher_anim.play(wa, 0.15)
				musher_anim.speed_scale = 0.6 if wa == "run" else 1.0
	elif musher:    # weight on a runner (that side), ducking, running behind the sled, or at the cook stop
		musher.rotation.x = 0.0
		musher.rotation.y = 0.0
		var side := {"both": 0.0, "left": -0.14, "right": 0.14}[course.runner] as float
		var back := 0.0 if course.on_runners else 0.6
		var lean := {"both": 0.0, "left": 8.0, "right": -8.0}[course.runner] as float
		musher.position = musher.position.lerp(Vector3(side, 0.06, 1.45 + back), clampf(delta * 8.0, 0.0, 1.0))
		musher.rotation.z = lerp_angle(musher.rotation.z, deg_to_rad(lean), clampf(delta * 8.0, 0.0, 1.0))
		if musher_anim:
			var want_a := "ride"
			if course.cook in ["fire", "snow", "meat", "stir", "serve"]:
				want_a = "work"
			elif course.held >= 0 and not course.crossings.is_empty():   # crouched, holding a dog
				want_a = "duck"
			elif course.ducking > 0.0 or course.tipped:   # ducking, or crouched by the sled on its side
				want_a = "duck"
			elif not course.on_runners:
				want_a = "run"
			if musher_anim.current_animation != want_a and musher_anim.has_animation(want_a):
				musher_anim.play(want_a, 0.15)
			musher_anim.speed_scale = clampf(course.speed / 4.0, 0.6, 1.8) if want_a == "run" else 1.0
	var braking := course.speed > 0.2 and (course.target < course.speed - 0.5 or course.braking)
	if brake:     # the drag mat: pressed flat when braking, its tail lifted off the snow otherwise
		brake.rotation.x = deg_to_rad(4.0 if braking else -12.0)
	if teeth:     # the ice teeth stamped in for a hard stop from speed (the emergency brake)
		teeth.rotation.x = deg_to_rad(0.0 if braking and course.target == 0.0 and course.speed > 4.0 else -40.0)
	# the camera above and behind the sled, looking down the trail
	var want := p - d * 6.5 + Vector3(0, 6.4, 0)    # high enough to see the team over the musher
	var look := p + d * 10.0
	if course.knot_open and not GameSettings.rope_diagram and knot_target != Vector3.ZERO:   # a knot by hand
		var sv := d.cross(Vector3.UP).normalized()
		look = knot_target + Vector3(0, 0.05, 0)
		want = look - d * 0.35 - sv * 1.25 + Vector3(0, 0.35, 0)
	elif donut_view.visible and musher and course.held >= 0:   # owner: first person, looking down at the dog in your hands
		var side_f := d.cross(Vector3.UP).normalized()
		look = _bone_pos(dogs[course.held], "spine1")
		want = look - side_f * 0.75 - d * 0.25 + Vector3(0, 1.05, 0)
	elif in_tangle and musher:   # the tangle: over the musher's shoulder, on the loop at hand
		var side_v := d.cross(Vector3.UP).normalized()
		var mp2 := musher.global_position
		want = mp2 - d * 2.4 - side_v * 3.2 + Vector3(0, 2.6, 0)    # across the line from the musher
		look = mp2 - side_v * 1.0 + Vector3(0, 0.3, 0)
		if course.held >= 0:
			var k := course.next_crossing(course.held)
			var bone := "spine2"
			if k >= 0:
				bone = ["forearm.L", "shin.L", "neck1", "spine2"][int(course.crossings[k].get("part", 0))]
			look = _bone_pos(dogs[course.held], bone)
			want = look - d * 1.0 - side_v * 1.6 + Vector3(0, 1.0, 0)
			if rope_rig.visible:          # the rope in hand: right in on the leg
				want = look - d * 0.55 - side_v * 0.95 + Vector3(0, 0.6, 0)
	if not course.knot_open and course.crossings.is_empty():   # steep ground: keep the camera clear of the slope
		want.y = maxf(want.y, SledCourse.ground(want.z) + _wall(want.x) + 2.2)
	cam_pos = want if snap else cam_pos.lerp(want, clampf(delta * 3.0, 0.0, 1.0))
	cam.position = cam_pos
	cam_look = look if snap else cam_look.lerp(look, clampf(delta * 4.0, 0.0, 1.0))
	cam.look_at(cam_look, Vector3.UP)
	_tangle_view(in_tangle or not course.tree_of.is_empty())
	_draw_tangle()
	_donut_frame()


func _bone_pos(dg: Dictionary, bone: String) -> Vector3:
	if not dg.has("skel"):
		dg["skel"] = null
		for c in (dg["node"] as Node).find_children("*", "Skeleton3D", true, false):
			dg["skel"] = c
	var sk: Skeleton3D = dg["skel"]
	if sk == null:
		return (dg["node"] as Node3D).global_position + Vector3(0, 0.4, 0)
	var b := sk.find_bone(bone)
	if b < 0:
		return (dg["node"] as Node3D).global_position + Vector3(0, 0.4, 0)
	return sk.global_transform * sk.get_bone_global_pose(b).origin


# ---- the donut untangling game (owner, 16 Dec 2026) ----
var donut_view := DonutView.new()
var see_through := {}          # dog -> true while drawn see-through


func _donut_frame() -> void:
	donut_view.donut = course.donut
	donut_view.visible = course.donut != null and course.held >= 0 and course.walking < 0 and not bag.shown and not course.knot_open
	prompt_label.visible = not donut_view.visible     # the puzzle says what to do at its top
	if musher:
		musher.visible = not donut_view.visible      # first person: no musher in front of the camera
	var want := {}
	if donut_view.visible:
		for i in course.donut.dogs():
			want[i] = true
		_donut_place()
	for i in dogs.size():          # owner: the dog see-through, like the rope, to see what you untie
		var on := want.has(i)
		if on == see_through.has(i):
			continue
		for m in (dogs[i]["node"] as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if on:
				var keep: Array = []
				for k in mi.get_surface_override_material_count():
					var was := mi.get_surface_override_material(k)
					keep.append(was)
					var mat := mi.get_active_material(k)
					if mat is ShaderMaterial:
						var g := (mat as ShaderMaterial).duplicate() as ShaderMaterial
						g.shader = _ghost_shader(g.shader)
						mi.set_surface_override_material(k, g)
					elif mat is BaseMaterial3D:
						var b := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
						b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						b.albedo_color.a = 0.38
						mi.set_surface_override_material(k, b)
				mi.set_meta("solid", keep)
			elif mi.has_meta("solid"):
				var keep: Array = mi.get_meta("solid")
				for k in keep.size():
					mi.set_surface_override_material(k, keep[k])
				mi.remove_meta("solid")
		if on:
			see_through[i] = true
		else:
			see_through.erase(i)


## Each circle over the part it stands for (owner: the art says what you're untying), kept apart.
func _donut_place() -> void:
	var dn: Donut = course.donut
	var c := donut_view.centre()
	var goal: Array = []
	for k in dn.circles.size():
		var p: Dictionary = dn.circles[k]
		var at: Vector2 = p["pos"]
		if int(p["dog"]) >= 0 and int(p["dog"]) < dogs.size():
			var bone: String = ["forearm.L", "shin.L", "neck1", "spine2"][int(p["part"])]
			var w := _bone_pos(dogs[int(p["dog"])], bone)
			if not cam.is_position_behind(w):
				at = cam.unproject_position(w) - c
		goal.append(at)
	for it in 8:                  # push overlapping circles apart
		for a in goal.size():
			for b in range(a + 1, goal.size()):
				var need: float = float(dn.circles[a]["r"]) + float(dn.circles[b]["r"]) + 70.0
				var d: Vector2 = goal[b] - goal[a]
				if d.length() < need:
					var push := (d.normalized() if d.length() > 0.1 else Vector2.RIGHT) * (need - d.length()) / 2.0
					goal[a] -= push
					goal[b] += push
	var lo := Vector2(-donut_view.size.x / 2.0 + 120, -donut_view.size.y / 2.0 + 230)   # clear of the status lines
	var hi := Vector2(donut_view.size.x / 2.0 - 120, donut_view.size.y / 2.0 - 150)     # and the buttons
	for k in goal.size():
		var gk: Vector2 = (goal[k] as Vector2).clamp(lo, hi)
		dn.circles[k]["pos"] = (dn.circles[k]["pos"] as Vector2).lerp(gk, 0.15)


var _ghosts := {}


## The dog's own shader, see-through (the Compatibility renderer has no per-object transparency).
func _ghost_shader(sh: Shader) -> Shader:
	if not _ghosts.has(sh):
		var g := Shader.new()
		g.code = sh.code.replace("void fragment() {", "void fragment() {\n\tALPHA = 0.38;")
		_ghosts[sh] = g
	return _ghosts[sh]


func _on_donut(res: String) -> void:
	if res in ["wrong", "tight"] and course.held >= 0:
		_cry("yelp%d" % course.held, "yelp", course.held, 0.6, -2.0)
	course.donut_event(res)


func _draw_tangle() -> void:
	# owner (16 Dec 2026): each catch is an overhand loop, an underhand loop or a turn round a leg, neck
	# or back, drawn so the knot can be read: the strand on top is whole and bright, the strand beneath
	# is broken where it passes under (as knot diagrams do), and the rope shows through the dog's body.
	# The standing part comes from the gangline; the running end goes on to the dog. The one at hand is
	# yellow, a tightened twist red, the main line's own wraps blue-grey.
	tangle_mesh.clear_surfaces()
	if course.crossings.is_empty() and course.tree_of.is_empty():
		return
	tangle_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# the short tree lines: run out from the trunk to the collar as the musher clips them on, then the clip
	for i in course.tree_of:
		if not tie_anim.has(i):
			tie_anim[i] = clock
		var f := clampf((clock - float(tie_anim[i])) / 1.2, 0.0, 1.0)
		var trunk := _tree_spot(int(course.tree_of[i])) + Vector3(0, 0.5, 0)
		var dn: Node3D = dogs[i]["node"]
		var collar := _bone_pos(dogs[i], "neck1")
		var end := trunk.lerp(collar, f)
		_tube([trunk, trunk.lerp(end, 0.5) + Vector3(0, -0.08 * f, 0), end], 0.018, Color("c84a2a"))
		if f >= 1.0:
			_tube([collar - dn.global_basis.z * 0.03, collar + dn.global_basis.z * 0.05], 0.028, Color("c9ccd6"))   # the clip
	for k in tie_anim.keys():
		if not course.tree_of.has(k):
			tie_anim.erase(k)
	var cur := course.next_crossing(course.held) if course.held >= 0 else -1
	var to_cam := cam.global_basis.z          # toward the viewer
	for k in course.crossings.size():
		var c: Dictionary = course.crossings[k]
		if c["done"]:
			continue
		var col := Color("f3e4b8")
		if k == cur:
			col = Color("ffd23a")
		if c["twisted"]:
			col = Color("d8322a")
		var dog: int = c["dog"]
		var at: Vector3
		var axis: Vector3
		var from: Vector3
		if dog < 0:                 # a wrap of the main line round itself, ahead of the wheel dogs
			var a0: Vector3 = (dogs[0]["node"] as Node3D).global_position
			var a1: Vector3 = (dogs[2]["node"] as Node3D).global_position
			at = a0.lerp(a1, 0.5) + Vector3(0, 0.4, 0)
			axis = (a1 - a0).normalized()
			from = at - axis * 0.6
			if k != cur and not c["twisted"]:
				col = Color("9fb4dc")
		else:
			var dg: Dictionary = dogs[dog]
			var node: Node3D = dg["node"]
			var part: int = int(c.get("part", 0))
			at = _bone_pos(dg, ["forearm.L", "shin.L", "neck1", "spine2"][part])
			axis = Vector3.UP if part <= 1 else -node.global_basis.z    # a leg stands; a neck or back runs along
			from = node.global_position + node.global_basis.x * -0.35 * signf(float(dg["side"]) + 0.001) + Vector3(0, 0.42, 0)
		if k == cur and rope_rig.visible:
			continue               # the rope rig draws the one at hand
		var r := 0.045 if k == cur else 0.032
		match c["kind"]:
			"turn":
				_turn(at, axis, int(c["dir"]), from, col, r, to_cam)
			_:
				_rope_loop(at, axis, c["kind"] == "overhand", from, col, r, to_cam)
	tangle_mesh.surface_end()


func _turn(at: Vector3, axis: Vector3, dir: int, from: Vector3, col: Color, r: float, to_cam: Vector3) -> void:
	# one turn round the limb, clockwise (+1) or not as seen by the viewer: the near half bright, the far
	# half dim and thin, so which way it goes round can be read
	var u := axis.cross(to_cam).normalized()
	if u.length() < 0.1:
		u = axis.cross(Vector3.RIGHT).normalized()
	var w := axis.cross(u).normalized()
	if w.dot(to_cam) < 0.0:
		w = -w
	var rad := 0.09
	var pts: Array = [from]
	var flags: Array = [true]
	var steps := 18
	for t in steps + 1:
		var a := float(t) / steps * TAU * float(dir) * (1.0 if axis.dot(to_cam.cross(u)) >= 0.0 else -1.0)
		var p := at + (u * cos(a) + w * sin(a)) * rad + axis * (float(t) / steps - 0.5) * 0.12
		pts.append(p)
		flags.append((p - at).dot(to_cam) >= -0.01)
	pts.append(at + axis * 0.25 + u * 0.25)
	flags.append(true)
	for q in pts.size() - 1:
		var front: bool = flags[q] and flags[q + 1]
		_tube([pts[q], pts[q + 1]], r if front else r * 0.55, col if front else col.darkened(0.55))
	# an arrowhead on the near side shows the way the line went round
	var mid_i := steps / 4 + 1
	var dpt: Vector3 = (pts[mid_i + 1] - pts[mid_i]).normalized()
	var tip: Vector3 = pts[mid_i] + dpt * 0.05
	var sidev := dpt.cross(to_cam).normalized() * 0.035
	_tube([tip - dpt * 0.06 + sidev, tip], r * 0.7, col)
	_tube([tip - dpt * 0.06 - sidev, tip], r * 0.7, col)


func _rope_loop(at: Vector3, axis: Vector3, overhand: bool, from: Vector3, col: Color, r: float, to_cam: Vector3) -> void:
	# a loop in front of the limb, facing the viewer: the standing part comes in from the gangline, goes
	# round, and the running end crosses it, on top (overhand) or beneath (underhand), then on to the dog
	var u := axis.cross(to_cam).normalized()
	if u.length() < 0.1:
		u = Vector3.RIGHT
	var v := to_cam.cross(u).normalized()
	var c := at + to_cam * 0.12
	var rad := 0.1
	var cross := c - v * rad                       # where the running end crosses the standing part
	var pts: Array = []
	for t in 21:
		var a := -PI / 2.0 + float(t) / 20.0 * TAU
		pts.append(c + (u * cos(a) + v * sin(a)) * rad)
	var standing: Array = [from, cross - u * 0.16, cross]
	var running: Array = [cross, cross + u * 0.16, at + axis * 0.02]
	var lift := to_cam * 0.025
	# the strand beneath is drawn first, broken at the crossing; the one on top whole
	if overhand:
		_tube([standing[0], standing[1]], r, col)
		_tube([standing[1], standing[2] - u * 0.04], r, col.darkened(0.25))
		_tube(pts, r, col)
		_tube([running[0] + lift, running[1] + lift, running[2]], r, col.lightened(0.15))
	else:
		_tube([standing[0], standing[1], standing[2] + lift], r, col.lightened(0.15))
		_tube(pts, r, col)
		_tube([running[0] + u * 0.04, running[1]], r, col.darkened(0.25))
		_tube([running[1], running[2]], r, col)


func _tube(pts: Array, r: float, col: Color) -> void:
	# a rope through the points: a square tube, smooth enough at this size
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
		var v := d.cross(u).normalized()
		var ring := [u, v, -u, -v]
		for q in 4:
			var o0: Vector3 = ring[q] * r
			var o1: Vector3 = ring[(q + 1) % 4] * r
			for pnt in [a + o0, b + o0, b + o1, a + o0, b + o1, a + o1]:
				tangle_mesh.surface_set_color(col)
				tangle_mesh.surface_set_normal((pnt - (a + b) / 2.0).normalized())
				tangle_mesh.surface_add_vertex(pnt)


func _line(a: Vector3, b: Vector3, w: float) -> void:
	"""A rope as a flat ribbon facing up (the camera looks down on the team)."""
	var s := (b - a).cross(Vector3.UP).normalized() * w * 0.5
	for v in [a - s, a + s, b + s, a - s, b + s, b - s]:
		gang_mesh.surface_set_normal(Vector3.UP)
		gang_mesh.surface_add_vertex(v)


func _build_post() -> void:
	# a stout post behind the sled; the slipped clove hitch's rope runs from it to the sled
	var wood := _flat(Color("6b4a30"))
	_box(post, Vector3(0.22, 1.2, 0.22), Vector3(0, 0.6, 0), wood)
	var rope := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.03, 0.03, 1.4)
	rope.mesh = rm
	rope.position = Vector3(0, 0.35, -0.7)
	rope.rotation_degrees = Vector3(10, 0, 0)
	rope.material_override = _flat(Color("d8c27a"))
	rope.name = "rope"
	post.add_child(rope)
	post.position = Vector3(0, 0, 3.2)
	add_child(post)


func _build_camp() -> void:
	# the cook stop: a small fire of split wood with the pot on it
	for k in 4:
		var l := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.05
		c.bottom_radius = 0.05
		c.height = 0.6
		l.mesh = c
		l.rotation_degrees = Vector3(80, k * 45, 0)
		l.position.y = 0.06
		l.material_override = _flat(Color("5a4030"))
		camp.add_child(l)
	var flame := MeshInstance3D.new()
	flame.mesh = _cone(0.0, 0.22, 0.5)
	flame.position.y = 0.3
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("ff9a3c")
	fm.emission_enabled = true
	fm.emission = Color("ff7a1c")
	fm.emission_energy_multiplier = 2.5
	flame.material_override = fm
	camp.add_child(flame)
	var pot := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.24
	pc.bottom_radius = 0.2
	pc.height = 0.3
	pot.mesh = pc
	pot.position.y = 0.6
	pot.material_override = _flat(Color("2b2b2e"))
	camp.add_child(pot)


func _mood_anim(i: int) -> String:
	# what this dog shows (owner): angry snarls; friendly dogs near a fight flinch with a paw circling;
	# the dog down with the line round its neck; waiting on the line, a low-affinity dog screams and lunges
	if course.down == i:
		return "pose_tangled_down"
	if course.mood[i] == "angry" or i == course.nipping:
		return "snarl"
	if not course.crossings.is_empty() and course.mood.has("angry"):
		for j in course.mood.size():
			if course.mood[j] == "angry" and absi(j - i) <= 2 and course.has_trait(i, "Friendly"):
				return "flinch_paw"
	if course.stage == "hookup" and not course.hooked[i]:
		return "pose_sit_straight"
	if course.stage != "" and course.hooked[i]:
		return "run" if course.affinity[i] < 70 else ""    # lunging in place, screaming to go
	return ""


func _hackles(dg: Dictionary, up: bool) -> void:
	# the body mesh with the hackles blend shape, found once; set only while it is changing
	if not dg.has("hk"):
		dg["hk"] = null
		for c in (dg["node"] as Node).find_children("*", "MeshInstance3D", true, false):
			var k := (c as MeshInstance3D).find_blend_shape_by_name("hackles")
			if k >= 0:
				dg["hk"] = [c, k]
	if dg["hk"] == null:
		return
	var mi: MeshInstance3D = dg["hk"][0]
	var cur := mi.get_blend_shape_value(dg["hk"][1])
	var want := 1.0 if up else 0.0
	if absf(cur - want) > 0.01:
		mi.set_blend_shape_value(dg["hk"][1], lerpf(cur, want, 0.2))


func _animate(dg: Dictionary) -> void:
	var pl: AnimationPlayer = dg["player"]
	if pl == null:
		return
	var v := course.speed
	var idx: int = dogs.find(dg)
	var mood_anim := _mood_anim(idx)
	_hackles(dg, course.mood[idx] == "angry" or idx == course.nipping)
	if dg["ears"] != null:
		(dg["ears"] as EarMood).want = _ear_want(idx, mood_anim)
	if mood_anim != "" and pl.has_animation(mood_anim):
		# compare with the assigned animation: a one-frame pose stops at once, and restarting it
		# (with a blend) every frame for every dog was what made the yard slow before the first move
		if pl.assigned_animation != mood_anim:
			pl.play(mood_anim, 0.2)
			if mood_anim in ["snarl", "flinch_paw", "run"]:
				pl.get_animation(mood_anim).loop_mode = Animation.LOOP_LINEAR
		pl.speed_scale = 1.6 if mood_anim == "run" else 1.0
		return
	if course.sleeping and pl.has_animation("pose_curl"):   # curled up in their circles after the meal
		if pl.assigned_animation != "pose_curl":
			pl.play("pose_curl")
		pl.speed_scale = 1.0
		return
	if (idx == course.crabbing or (course.drawn and dg["side"] > 0)) and v > 1.0 and pl.has_animation("crab"):   # off the line, or drawn toward a moose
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
	if course.dog_hp[idx] < 100 and not course.booties_on and want in ["walk", "trot"] and pl.has_animation(want + "_limp"):
		want += "_limp"      # sore feet without booties
	if not pl.has_animation(want):
		return
	if pl.current_animation != want:
		pl.play(want)
		pl.seek(dg["offset"], true)
	if rate == 0.0:              # standing: hold the first frame (seek once, then pause)
		if pl.is_playing():
			pl.seek(0.0, true)
			pl.pause()
		return
	if not pl.is_playing():
		pl.play(want)
	pl.speed_scale = rate


# ---------- the screen ----------

func _ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(chud)               # Balance's layout (owner): minimap, health and energy
	chud.attach_bag(bag)
	chud.ate.connect(func(item):     # eaten on the trail: the musher's health now (it is Balance's health)
		course.health["musher"] = mini(100, int(course.health["musher"]) + Economy.heal(item))
		course.say("You eat the %s (+%d HP)." % [item.to_lower(), Economy.heal(item)]))
	for l in [log_label, status]:
		l.add_theme_color_override("font_color", Color("fff6e8"))
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.85))
		l.add_theme_constant_override("outline_size", 5)
		ui.add_child(l)
	prompt_label.add_theme_color_override("font_color", Color("ffe27a"))
	prompt_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.9))
	prompt_label.add_theme_constant_override("outline_size", 7)
	prompt_label.add_theme_font_size_override("font_size", 26)
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.offset_left = -400
	prompt_label.offset_right = 400
	prompt_label.offset_top = 210
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # owner: never cut off at the screen's edge
	ui.add_child(prompt_label)
	ui.add_child(donut_view)       # under the prompt and the lesson, over the scene
	ui.move_child(donut_view, 0)
	donut_view.event.connect(_on_donut)
	hand.custom_minimum_size = HAND_SIZE
	hand.size = HAND_SIZE
	hand.anchor_left = 1.0
	hand.anchor_right = 1.0
	hand.offset_left = -HAND_SIZE.x - 16
	hand.offset_top = 280
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.draw.connect(_draw_hand)
	ui.add_child(hand)
	var bag_btn := Button.new()     # the bag, bottom right (I or Tab); time stops while it is open
	bag_btn.text = "Bag"
	bag_btn.custom_minimum_size = Vector2(84, 54)
	bag_btn.focus_mode = Control.FOCUS_NONE
	bag_btn.anchor_left = 1.0
	bag_btn.anchor_right = 1.0
	bag_btn.anchor_top = 1.0
	bag_btn.anchor_bottom = 1.0
	bag_btn.offset_left = CrystalHud.BAG_AT.position.x     # where the main world's Bag button is
	bag_btn.offset_top = CrystalHud.BAG_AT.position.y
	bag_btn.offset_right = CrystalHud.BAG_AT.end.x
	bag_btn.offset_bottom = CrystalHud.BAG_AT.end.y
	bag_btn.pressed.connect(_toggle_bag)
	ui.add_child(bag_btn)
	log_label.position = Vector2(160, 12)       # beside the minimap
	log_label.size = Vector2(700, 120)
	log_label.add_theme_font_size_override("font_size", 14)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.position = Vector2(16, 150)          # under the minimap and the messages
	status.add_theme_font_size_override("font_size", 14)
	var bar := HBoxContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -70
	bar.offset_left = 12
	bar.add_theme_constant_override("separation", 8)
	ui.add_child(bar)
	for c in [["Haw", "haw"], ["Hike/Whoa", "toggle"], ["Easy", "easy"], ["Gee", "gee"], ["On by", "on by"],
			["Duck", "duck"], ["Hook", "snow_hook"], ["Stop", "stop"]]:
		var b := Button.new()
		b.text = c[0]
		b.custom_minimum_size = Vector2(70, 54)
		b.focus_mode = Control.FOCUS_NONE
		var cmd: String = c[1]
		b.pressed.connect(func(): course.command(cmd))
		bar.add_child(b)
		drive_buttons.append(b)
	# touch (owner: controls throughout): the Shift action, and a brake to hold
	var doit := Button.new()
	doit.text = "Do it"
	doit.custom_minimum_size = Vector2(80, 54)
	doit.focus_mode = Control.FOCUS_NONE
	doit.pressed.connect(func(): if _enter_context(): _do_enter() else: course.command("clear"))
	bar.add_child(doit)
	for pc in [["Good dog", true], ["No!", false]]:   # praise and scolding (owner); tap a dog first to aim it
		var pb := Button.new()
		pb.text = pc[0]
		pb.custom_minimum_size = Vector2(76, 54)
		pb.focus_mode = Control.FOCUS_NONE
		var good: bool = pc[1]
		pb.pressed.connect(func():
			if good:
				course.praise()
			else:
				course.scold()
			course.picked = -1)
		bar.add_child(pb)
	var brk := Button.new()
	brk.text = "Brake"
	brk.custom_minimum_size = Vector2(70, 54)
	brk.focus_mode = Control.FOCUS_NONE
	brk.button_down.connect(func():
		if not course.brake_down:
			course.command("brake_hook")
		touch_brake = true)
	brk.button_up.connect(func(): touch_brake = false)
	bar.add_child(brk)
	drive_buttons.append(brk)
	# in a tangle: walk the line, hold a dog (press and hold: to a tree)
	for c in [["< Sled", -1.0], ["Leaders >", 1.0]]:
		var tb := Button.new()
		tb.text = c[0]
		tb.custom_minimum_size = Vector2(90, 54)
		tb.focus_mode = Control.FOCUS_NONE
		var dx: float = c[1]
		tb.pressed.connect(func(): course.walk_line(dx * 1.0))
		tb.visible = false
		bar.add_child(tb)
		tangle_buttons.append(tb)
	var hb := Button.new()
	hb.text = "Hold dog"
	hb.custom_minimum_size = Vector2(96, 54)
	hb.focus_mode = Control.FOCUS_NONE
	hb.button_down.connect(func(): touch_hold = true)
	hb.button_up.connect(func(): touch_hold = false)
	hb.visible = false
	bar.add_child(hb)
	tangle_buttons.append(hb)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(84, 54)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_back)
	bar.add_child(back)


func _toggle_bag() -> void:
	bag.extra = _bag_items()
	bag.toggle()


func _bag_items() -> Array:
	# the sled's bag: booties, food for the cook stop, the time pause (with what each is for)
	var out := []
	var b: Dictionary = course.bag
	if b["booties"] > 0 or course.booties_on:
		out.append({"n": "Booties", "t": "Key items", "q": "", "c": b["booties"], "ledger": [
			["Use", "Put on while stopped: no limping on ice and crust (bright lime green)"],
			["Now", "on every paw" if course.booties_on else "in the bag"]],
			"act": ["Put on", func(): course.command("booties")]})
	for k in ["meat", "fish", "rancid meat", "rancid fish"]:
		if b[k] > 0:
			out.append({"n": "Frozen " + k if not k.begins_with("rancid") else k.capitalize(), "t": "Food", "q": "", "c": b[k],
				"ledger": [["Cook", "At a stop: in the pot with snow water, stirred, served in bowls (%s HP a dog)" % ("100" if k.begins_with("rancid") else "150")]]})
	if b["packed food"] > 0:
		out.append({"n": "Packed food", "t": "Food", "q": "", "c": b["packed food"], "ledger": [["Eat", "The musher's own meal at a stop (rancid meat would make you sick: 70%)"]]})
	if b["pause"] > 0:
		out.append({"n": "Time pause", "t": "Key items", "q": "", "c": b["pause"], "ledger": [["Use", "Stops the run for 3 seconds"]],
			"act": ["Use", func(): course.command("use_pause")]})
	return out


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


var show_debug := false      # F3: what a frame costs (to compare machines)
var far_nodes: Array = []
var tangle := MeshInstance3D.new()   # the tangle's lines in 3D (owner: a jump-rope maze)
var tangle_mesh := ImmediateMesh.new()     # the far stand-in strips (skipped while the houses hide them in town)
var hand := Control.new()      # the hook-up panel: walking a dog to the line, or catching it when loose
var touch_vec := Vector2.ZERO  # a finger's drag from the panel centre (touch)
const HAND_SIZE := Vector2(320, 240)
var hold_stop := 0.0          # seconds Shift or the right mouse button has been held
var shift_used := false        # this Shift press did an Enter action (owner: Shift, nearer than Enter)
var right_down := false


func _distraction_ahead() -> bool:
	var o := course.obstacle_ahead()
	return not o.is_empty() and o["kind"] == "moose" and float(o["d"]) - course.dist < 40.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed:
		if _pad(e.button_index):
			return
	if rope_rig.visible and (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag):
		return                 # the rope rig takes the mouse, the finger and the stick
	if course.catching >= 0:      # catch the loose dog: click, tap, Space or a trigger
		var go: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
			or (e is InputEventScreenTouch and e.pressed) \
			or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE) \
			or (e is InputEventJoypadButton and e.pressed)
		if go:
			course.catch_try(_aim())
			return
	if e is InputEventScreenDrag or (e is InputEventScreenTouch and e.pressed):
		touch_vec = (e.position - (hand.global_position + HAND_SIZE / 2.0)) / 110.0
	if e is InputEventScreenTouch and not e.pressed:
		touch_vec = Vector2.ZERO
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F3:
		show_debug = not show_debug
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_I or e.keycode == KEY_TAB):
		_toggle_bag()
		return
	if bag.shown:   # time is stopped while the bag is open; Esc closes it
		if e.is_action_pressed("ui_cancel"):
			bag.toggle()
		return
	if e.is_action_pressed("ui_cancel"):
		_back()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if (e.keycode in [KEY_ENTER, KEY_KP_ENTER] or (e.keycode == KEY_SHIFT and _enter_context())) and course.crossings.is_empty():
			if e.keycode == KEY_SHIFT:
				shift_used = true
			_do_enter()
			return
		if course.knot_open:                  # the knot close-up: each key a term of knot tying
			var km := ""
			match e.keycode:            # owner: W overhand, S underhand, A / D the left hand's bight, E throw over
				KEY_W: km = "over"
				KEY_S: km = "under"
				KEY_A, KEY_D:
					km = "bight"
					bight_dir = -1.0 if e.keycode == KEY_A else 1.0
				KEY_E: km = "turn_cw"
				KEY_Q: km = "turn_ccw"
				KEY_ESCAPE:
					course.knot_open = false
					return
			if km != "":
				if not course.knot_move(km):
					knot_view.wrong()
			return
		if not course.crossings.is_empty():   # the tangle: walk the line, hold a dog, undo each loop
			if course.held >= 0 and course.donut != null:   # the donut: the mouse works the rope (owner)
				if e.keycode == KEY_ESCAPE:
					course.held = -1
					return
			elif course.held >= 0:                # a dog held: the WASD hand works the rope
				match e.keycode:
					KEY_W:
						course.command("over")
						return
					KEY_S:
						course.command("under")
						return
					KEY_Q:
						course.command("turn_ccw")
						return
					KEY_E:
						course.command("turn_cw")
						return
					KEY_ESCAPE:
						course.held = -1             # put the dog down: walk the line again
						return
			match e.keycode:
				KEY_SPACE, KEY_W, KEY_S, KEY_UP, KEY_DOWN:
					return            # handled while held (_tangle_keys)
				KEY_K:
					course.command("stake")
					return
				KEY_O:
					course.command("over")
					return
				KEY_U:
					course.command("under")
					return
				KEY_Z:
					course.command("undo")
					return
				KEY_L:
					course.command("release")
					return
			if e.keycode == KEY_1 or e.keycode == KEY_2:     # praise or scold the dog in hand
				course.picked = course.held
				if e.keycode == KEY_1:
					course.praise()
				else:
					course.scold()
				course.picked = -1
				return
		if course.cook != "":
			match e.keycode:
				KEY_ENTER, KEY_KP_ENTER:
					course.command("cook")
					return
				KEY_SPACE:
					course.command("shovel")
					return
				KEY_1, KEY_2, KEY_3, KEY_4:
					if course.cook == "meat":
						course.choose_food(e.keycode - KEY_0)
						return
		match e.keycode:
			KEY_T: course.command("tip")
			KEY_A: course.command("runner_left")
			KEY_D: course.command("runner_right")
			KEY_W: course.command("brake_hook")
			KEY_S:                       # S is the drag mat (owner, 17 Dec 2026): knock it down to press
				if not course.brake_down:
					course.command("brake_hook")
			KEY_SPACE:                   # Space steps off to run, and runs (owner, 17 Dec 2026); the stamina bar shows when to stop
				if _distraction_ahead() and course.on_runners:
					course.command("on by")
				elif course.on_runners and not course.brake_down:
					course.command("step_off")
					course.command("run")
				else:
					course.command("run")
			KEY_C: course.command("duck")
			KEY_R: course.command("snow_hook")
			KEY_Q: course.command("haw")
			KEY_E: course.command("gee")
			KEY_F: course.command("toggle")
			KEY_ENTER, KEY_KP_ENTER: course.command("clear")
			_:
				if e.keycode == KEY_1:            # owner: 1 praise, 2 scold (not a key for each dog)
					course.praise()
				elif e.keycode == KEY_2:
					course.scold()
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			var pk := _dog_under(e.position)
			if pk >= 0:                  # a tap or click on a dog picks it: praise and scolding go to it
				course.picked = pk
				course.say("%s: picked. 1 (Good dog) to praise, 2 (No!) to scold." % course.names[pk])
				return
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


func _counter() -> Vector2:
	# the player's lean against the dog: arrow keys or WASD, a stick, a finger, or the mouse from the
	# panel's centre (whichever is strongest)
	var k := Vector2(float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)))
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var mouse := (get_viewport().get_mouse_position() - (hand.global_position + HAND_SIZE / 2.0)) / 110.0
	var best := mouse.limit_length(1.4)
	for v in [k, stick, touch_vec]:
		if v.length() > 0.2:
			best = v.limit_length(1.4)
	return best


func _aim() -> Vector2:
	# where the snap is: the mouse (or finger, or stick) in the clip box, -1..1
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.2:
		return stick
	var p := get_viewport().get_mouse_position() - (hand.global_position + HAND_SIZE / 2.0)
	return (p / (HAND_SIZE / 2.0 - Vector2(20, 20))).clamp(Vector2(-1, -1), Vector2(1, 1))


func _draw_hand() -> void:
	if course.walking >= 0:
		var c := HAND_SIZE / 2.0
		hand.draw_rect(Rect2(Vector2.ZERO, HAND_SIZE), Color(0.08, 0.07, 0.15, 0.75))
		hand.draw_circle(c, 92.0, Color(1, 1, 1, 0.08))
		# the zone opposite the pull where a lean counts: wider the more the dog likes you
		var tol := deg_to_rad(course.lean_tolerance(course.walking))
		var opp := course.pull_angle + PI
		var wedge := PackedVector2Array([c])
		for k in 13:
			wedge.append(c + Vector2.from_angle(opp - tol + 2.0 * tol * k / 12.0) * 92.0)
		hand.draw_colored_polygon(wedge, Color(0.5, 0.83, 0.42, 0.35 if course.leaning else 0.18))
		hand.draw_line(c, c + course.pull * 90.0, Color("e2534b"), 6.0)       # the dog's pull
		var lean := _counter()
		if lean.length() > 0.05:
			hand.draw_line(c, c + lean.normalized() * 90.0, Color("7fd36a") if course.leaning else Color("c9e8bd"), 6.0)   # your lean
		hand.draw_circle(c, 9.0, Color("ffe27a") if course.leaning else Color("ff8a5c"))
		hand.draw_rect(Rect2(Vector2(16, HAND_SIZE.y - 22), Vector2((HAND_SIZE.x - 32) * course.walk_progress, 10)), Color("7fd36a"))
		if course.to_tree < 0:     # the time before the dog gets loose (owner), draining
			var left := clampf(1.0 - course.walk_time / course.walk_limit(course.walking), 0.0, 1.0)
			hand.draw_rect(Rect2(Vector2(16, HAND_SIZE.y - 9), Vector2((HAND_SIZE.x - 32) * left, 4)), Color("f0a04b"))
		hand.draw_string(ThemeDB.fallback_font, Vector2(14, 22), "Walking %s to the %s: lean into the green zone, opposite the red pull" % [course.names[course.walking], "tree" if course.to_tree >= 0 else "line"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	elif course.catching >= 0:
		var c := HAND_SIZE / 2.0
		var half := HAND_SIZE / 2.0 - Vector2(20, 20)
		hand.draw_rect(Rect2(Vector2.ZERO, HAND_SIZE), Color(0.08, 0.07, 0.15, 0.75))
		hand.draw_rect(Rect2(Vector2(8, 30), HAND_SIZE - Vector2(16, 38)), Color(0.85, 0.88, 0.95, 0.25))   # the yard's snow
		var lp: Vector2 = c + course.loop_pos * half
		var hd := course.loop_vel.normalized() if course.loop_vel.length() > 0.01 else Vector2.RIGHT
		var body := PackedVector2Array()
		for k in 16:                                                              # the loose dog, running
			var a := TAU * k / 16.0
			body.append(lp + hd * cos(a) * 20.0 + hd.orthogonal() * sin(a) * 10.0)
		hand.draw_colored_polygon(body, Color("8a6a4a"))
		hand.draw_circle(lp + hd * 22.0, 7.0, Color("8a6a4a"))
		hand.draw_arc(lp, 30.0, 0, TAU, 24, Color(1, 1, 1, 0.25), 2.0)            # within reach
		var ap := c + _aim() * half
		hand.draw_line(ap - Vector2(10, 0), ap + Vector2(10, 0), Color("ffe27a"), 2.0)   # the snap
		hand.draw_line(ap - Vector2(0, 10), ap + Vector2(0, 10), Color("ffe27a"), 2.0)
		hand.draw_string(ThemeDB.fallback_font, Vector2(14, 22), "%s is loose: catch it, click it" % course.names[course.catching], HORIZONTAL_ALIGNMENT_LEFT, -1, 13)


func _enter_context() -> bool:
	# Shift does the Enter actions whenever there is one at hand; held while moving it calls a stop
	return course.finished or course.stage != "" or course.cook != "" or not course.crossings.is_empty() or course.speed < 0.1


func _do_enter() -> void:
	if practice.begins_with("knot:") and not course.knot_open:   # practice: tie it again
		course.knot = Knot.new(practice.get_slice(":", 1))
		course.knot_goal = "practice"
		course.knot_open = true
		rope_knot_step = -1
		return
	if course.finished and practice == "passage:run":
		_to_vista()
		return
	if course.finished:       # owner: the tutorial ends at Ken's house, by the pass's gate booth
		get_tree().change_scene_to_file("res://scenes/ken_yard.tscn")
		return
	if course.stage != "":
		course.command("hookup_next")
	elif not course.crossings.is_empty():
		course.command("select")
	elif course.cook != "":
		course.command("cook")
	else:
		course.command("clear")


func _held(delta: float) -> void:
	if bag.shown:
		return
	_tangle_keys(delta)
	if course.walking >= 0:
		course.walk_step(_counter(), delta)
	hand.visible = course.walking >= 0 or course.catching >= 0
	hand.queue_redraw()
	var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5 and not rope_rig.visible
	course.braking = (Input.is_key_pressed(KEY_S) or touch_brake or rt) and course.brake_down
	course.teeth = Input.is_key_pressed(KEY_X) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if not Input.is_key_pressed(KEY_SHIFT):
		shift_used = false
	if ((Input.is_key_pressed(KEY_SHIFT) and not shift_used) or right_down) and course.crossings.is_empty():
		hold_stop += delta
		if hold_stop >= 0.5 and not course.stop_called:
			course.command("stop")
	else:
		hold_stop = 0.0



## The minimap (Balance's layout): the course from above, start on the left, the sled the gold dot.
## The owner's playtest (17 Dec 2026): prompts to eat when your HP is low and to stop when a dog's is,
## and the stamina bar while running behind the sled.
func _alerts() -> void:
	var t := ""
	var hp := int(course.health["musher"])
	if hp < 35 and not course.finished:
		var f := CrystalHud.best_food()
		t = ("Your HP is low (%d): [H] or Eat to eat the %s" % [hp, f.to_lower()]) if f != "" else "Your HP is low (%d) and there is nothing to eat: slow down" % hp
	for i in course.dog_hp.size():
		if course.speed > 0.5 and course.dog_hp[i] < course.dog_max[i] * 0.3:
			t = (t + "\n" if t != "" else "") + "%s is hurt (%d HP): stop the team and let the dogs rest: [W] drag mat, [R] snow hook" % [course.names[i], course.dog_hp[i]]
			break
	chud.set_alert(t)
	chud.show_stamina(not course.on_runners or course.meter < course.meter_max - 0.01, course.meter / maxf(course.meter_max, 0.01))


func _course_map() -> void:
	var ze := SledCourse.z_end()
	var m := func(p: Vector3) -> Vector2: return Vector2(clampf(p.z / ze, 0.0, 1.0) * 2.0 - 1.0, clampf(p.x / (SledCourse.VALLEY_HALF * 1.6), -1.0, 1.0))
	if chud.lines.is_empty():
		for k in SledCourse.SEGMENTS:
			var pts := PackedVector2Array()
			for p in SledCourse.SEGMENTS[k]:
				pts.append(m.call(p as Vector3))
			chud.lines.append([pts, Color("6f7fa8")])
	chud.marks = [{"p": m.call(sled.global_position), "c": Color("ffd27a"), "r": 3.5}]
	var g := GameState.g()        # the musher's health is Balance's health (owner: the same HP everywhere)
	if not hp_taken:
		hp_taken = true
		course.health["musher"] = int(g.health)
	g.health = float(course.health["musher"])


var hp_taken := false


func _process(delta: float) -> void:
	_course_map()
	_held(delta)
	if not bag.shown:              # time stops while the bag is open
		course.step(delta)
	prompt_label.text = course.prompt() if (training or GameSettings.show_prompts) and not bag.shown else ""
	_alerts()
	for k in hazard_nodes:         # picked-up upgrades vanish; the others turn slowly
		var n: Node3D = hazard_nodes[k]
		if k.begins_with("p"):
			n.visible = not course.passed.has(k)
			n.rotate_y(delta * 1.5)
	(post.get_node("rope") as Node3D).visible = course.post_tied
	var in_town := course.dist < 40.0 or (SledCourse.TOWN_END and course.dist > course.total_length() - 40.0)
	for n in far_nodes:          # in town the street's houses hide the far forest: skip drawing it
		(n as Node3D).visible = not in_town or absf((n as Node3D).position.z - sled.position.z) < 110.0
	camp.visible = course.cook in ["snow", "meat", "stir", "serve", "sleep", "done"]
	if camp.visible and camp.get_child_count() == 0:
		_build_camp()
	if camp.visible:
		camp.global_position = sled.global_position + sled.global_basis.x * 1.5 - sled.global_basis.z * 2.2
		camp.global_position.y = SledCourse.ground(camp.global_position.z)
	if sled.get_child_count() > 0:  # the sled on its side to slide under a low log
		var model: Node3D = sled.get_child(0)
		model.rotation.z = lerp_angle(model.rotation.z, deg_to_rad(80.0) if course.tipped else 0.0, clampf(delta * 6.0, 0.0, 1.0))
	_dawn(course.dist / course.total_length())
	clock += delta
	if not practice_done:
		practice_done = true
		_practice_setup()
	_ear_notes()
	_sound(delta)
	_lesson()
	_rope()
	_touch_bar()
	knot_view.visible = course.knot_open and not bag.shown
	knot_view.strip = not GameSettings.rope_diagram    # by hand in 3D: one step, in a card beside the rod
	if knot_view.strip:
		var vp := get_viewport().get_visible_rect().size
		var sp := cam.unproject_position(knot_target) if knot_target != Vector3.ZERO else vp * 0.5
		var w := 360.0
		var x := sp.x + 160.0 if sp.x + 160.0 + w < vp.x - 10.0 else sp.x - w - 260.0   # the right: the wedges open left
		var y := clampf(sp.y - 110.0, 110.0, vp.y - 300.0)
		knot_view.offset_left = x - vp.x * 0.5
		knot_view.offset_right = x + w - vp.x * 0.5
		knot_view.offset_top = y - vp.y * 0.5
		knot_view.offset_bottom = y + 150.0 - vp.y * 0.5
	else:
		knot_view.offset_left = -400
		knot_view.offset_right = 400
		knot_view.offset_top = -260
		knot_view.offset_bottom = 230
	if knot_view.visible:
		prompt_label.text = ""
	if knot_view.visible:
		knot_view.knot = course.knot
		knot_view.show_hint = not Knot.known(course.knot.recipe) and (training or GameSettings.show_prompts)
	_paws()
	for seg in props:   # a spruce dealt with lies off to the side
		if course.cleared.has(seg) and SledCourse.OBSTACLES[seg]["kind"] == "tree":
			var n: Node3D = props[seg]
			n.position = n.position.lerp(_point_on(seg, 0.5)["pos"] + (_point_on(seg, 0.5)["dir"] as Vector3).cross(Vector3.UP) * 4.0, clampf(delta * 2.0, 0, 1))
	_place_all(delta)
	if course.messages.size() != shown:
		shown = course.messages.size()
		log_label.text = "\n".join(course.messages.slice(maxi(0, shown - 2)))
	var hill_txt: String = {2: "   STEEP CLIMB", 1: "   uphill", -1: "   downhill", -2: "   STEEP DROP: drag mat or ice teeth", 0: ""}.get(course.hill, "")
	if show_debug:
		hill_txt += "\n%d triangles   %d draw calls   %.1f ms a frame" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			1000.0 / maxf(1.0, Engine.get_frames_per_second())]
	var where: String = "running" if not course.on_runners else {"both": "both runners", "left": "left runner", "right": "right runner"}[course.runner]
	status.text = "%d km/h   team %d   sled %d   musher %d   %d fps\n%s   sprint %d%%   drag mat %s%s%s" % [
		round(course.speed * 3.6), course.health["team"], course.health["sled"], course.health["musher"],
		Engine.get_frames_per_second(), where, round(course.meter * 100), "down" if course.brake_down else "hooked up",
		"   SNOW HOOK SET" if course.hook_set else "", ("   ducking" if course.ducking > 0.0 else "") + hill_txt]


# ---- ears (owner, 16 Dec 2026): focused on a distraction, back when upset, a twitch when unsure ----
var clock := 0.0               # seconds since the scene opened (the ears' and the voices' timers)
var ear_note := {}             # dog -> [ear action, until]: a brief reaction to the musher
var heard_seen := 0
var scolded_seen := 0
var praised_seen := 0


func _ear_notes() -> void:
	if course.heard != heard_seen:
		heard_seen = course.heard
		if course.last_heard in ["hike", "whoa", "easy", "gee", "haw", "on by", "toggle"]:
			for i in [6, 7]:     # the leaders listen: sure of it, ears forward; still green, an ear twitches
				var green := course.training < 50 and not course.has_trait(i, "Quick Learner")
				ear_note[i] = ["ear_twitch" if green else "ears_focused", clock + (1.0 if green else 0.8)]
	if course.praised_n != praised_seen:
		praised_seen = course.praised_n
		var who: Array = range(dogs.size()) if course.praised == -2 else [course.praised]
		for i in who:
			if i >= 0 and course.mood[i] != "angry":
				ear_note[i] = ["ears_focused", clock + 1.2]
	if course.scolded_n != scolded_seen:
		scolded_seen = course.scolded_n
		ear_note[course.scolded] = ["ears_back", clock + 1.5]   # "[name], no"


func _ear_want(i: int, mood_anim: String) -> String:
	if mood_anim == "snarl":            # the snarl lays its own ears back
		return ""
	if mood_anim in ["flinch_paw", "pose_tangled_down"]:
		return "ears_back"
	if ear_note.has(i) and clock < float(ear_note[i][1]):
		return ear_note[i][0]
	if course.sleeping:
		return ""
	if not course.crossings.is_empty():
		if i == course.held:
			return "ears_back"
		for c in course.crossings:
			if int(c["dog"]) == i and not c.get("done", false):
				return "ear_twitch"     # caught in the lines and unsure
		return ""
	if course.dog_hp[i] < course.dog_max[i] * 0.5:
		return "ears_back"              # hurting
	if course.drawn:                    # the approach to a distraction
		return "ears_focused"
	if course.stage != "":
		if course.hooked[i] or course.walking == i:
			return "ears_focused"       # on the line, waiting to go
		return ""
	return ""


# ---- sounds (owner, 16 Dec 2026), made by tools/sled_sounds.py ----
const SFX_DIR := "res://assets/sounds/sled/"
var sfx := {}
var angry_voices: Array = []   # the recorded growl and bark (Mixkit), for an angry dog
var whimper_voices: Array = [] # the recorded whimpers (Freesound), one or another
var loops := {}                # runner_hiss, panting, screaming: always playing, faded in and out
var voices: Array = []         # one-shot players, used in turn
var voice_i := 0
var sfx_log: Array = []        # what has played (tests read it)
var sfx_next := {}             # earliest time each repeating cry may come again
var pant := 0.0
var last_v := 0.0
var was_running := false
var was := {}                  # last frame's state, to hear what changed


func _build_sound() -> void:
	for n in ["runner_hiss", "howl"]:   # made fallbacks; the dogs' own sounds are all recordings (below)
		var st = load(SFX_DIR + n + ".wav")
		if st == null:
			continue
		if n in ["runner_hiss", "panting", "screaming"] and st is AudioStreamWAV and st.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD    # in case the file's loop was not read
			st.loop_end = int(st.get_length() * st.mix_rate)
		sfx[n] = st
	for pair in [["runner_hiss", "mixkit/runners"], ["panting", "mixkit/team_panting_run"], ["panting_rest", "mixkit/team_panting_rest"], ["howl", "mixkit/team_howl"], ["yelp", "freesound/yelp"],
			["screaming", "mixkit/team_screaming"], ["stop", "mixkit/team_stop"]]:
		var mk = load(SFX_DIR + pair[1] + ".wav")    # owner's Mixkit picks, made into loops (tools/sled_recordings.py)
		if mk is AudioStreamWAV:
			if mk.loop_mode == AudioStreamWAV.LOOP_DISABLED and not pair[0] in ["howl", "yelp", "stop"]:
				mk.loop_mode = AudioStreamWAV.LOOP_FORWARD
				mk.loop_end = int(mk.get_length() * mk.mix_rate)
			sfx[pair[0]] = mk
	whimper_voices = []               # owner's pick: three phrases of one recorded whimper (Freesound, CC0)
	for k in 3:
		var wv = load(SFX_DIR + "freesound/whimper_%d.wav" % (k + 1))
		if wv:
			whimper_voices.append(wv)
	angry_voices = []                 # owner's Mixkit picks: an angry dog growls or barks
	for f in ["mixkit/mixkit_growl", "mixkit/mixkit_bark"]:
		var st = load(SFX_DIR + f + ".wav")
		if st:
			angry_voices.append(st)
	if not angry_voices.is_empty():
		sfx["growl_bark"] = angry_voices[0]
	if not whimper_voices.is_empty():
		sfx["whimper"] = whimper_voices[0]
	for n in ["runner_hiss", "panting", "panting_rest", "screaming"]:
		# owner (16 Dec 2026): the passage's "erererer" was the screaming through the browser's positional
		# audio; the team is always beside the camera, so its loops play unpositioned
		var pl := AudioStreamPlayer.new()
		pl.name = n
		pl.stream = sfx.get(n)
		pl.volume_db = -80.0
		add_child(pl)
		loops[n] = pl
	for k in 6:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 10.0
		add_child(v)
		voices.append(v)


func _dog_pitch(i: int) -> float:
	return 0.9 + 0.035 * float((i * 5) % 8)    # each dog its own voice


func _dog_at(i: int) -> Vector3:
	return (dogs[i]["node"] as Node3D).global_position + Vector3(0, 0.5, 0)


func _sfx(n: String, at: Vector3, pitch := 1.0, db := 0.0, who: Node3D = null) -> void:
	sfx_log.append(n)
	if GameSettings.written_sounds and comic:
		comic.word(n, who if who else sled, Vector3(0, 0.6, 0) if who else Vector3(0, 1.4, -3.0))
	if GameSettings.vibration:
		_buzz(n)
	if not GameSettings.sound or not sfx.has(n) or voices.is_empty():
		return
	var v: AudioStreamPlayer3D = voices[voice_i]
	voice_i = (voice_i + 1) % voices.size()
	v.stream = sfx[n]
	if n == "growl_bark" and not angry_voices.is_empty():
		v.stream = angry_voices[randi() % angry_voices.size()]
	if n == "whimper" and not whimper_voices.is_empty():
		v.stream = whimper_voices[randi() % whimper_voices.size()]
	v.global_position = at
	v.pitch_scale = pitch * randf_range(0.96, 1.04)
	v.volume_db = db
	v.play()


func _cry(key: String, n: String, i: int, every: float, db := 0.0) -> void:
	# a cry that repeats while its cause lasts, no more often than every few seconds
	if clock < float(sfx_next.get(key, 0.0)):
		return
	sfx_next[key] = clock + every * randf_range(0.8, 1.25)
	_sfx(n, _dog_at(i), _dog_pitch(i), db, dogs[i]["node"])


var sounds_paused := false
var snd_dt := 0.016
var decel := 0.0
var slow_hold := 0.0
var loop_starts := {}          # how often each loop started (tests: a loop must not stutter)
var loop_quiet := {}           # seconds each loop has been silent


## A loop at a level (0 to 1). Owner (16 Dec 2026, the passage's "erererer"): a loop is never cut and
## restarted from its first moment as the level comes and goes; it fades, and stops only after a quiet second.
func _loop(n: String, at: Vector3, level: float, pitch := 1.0) -> void:
	var pl: AudioStreamPlayer = loops.get(n)
	if pl == null or pl.stream == null:
		return
	if absf(pl.pitch_scale - pitch) > 0.02:       # set only on a real change (no per-frame updates)
		pl.pitch_scale = pitch
	var dt := snd_dt
	var want := linear_to_db(maxf(level, 0.0001)) if GameSettings.sound and level > 0.001 else -80.0
	var vol := move_toward(pl.volume_db, want, dt * 120.0)      # a quick fade, no click
	if absf(vol - pl.volume_db) > 0.25 or (want <= -80.0 and vol != pl.volume_db):
		pl.volume_db = vol
	if level > 0.001:
		loop_quiet[n] = 0.0
		if not pl.playing:
			pl.play()
			loop_starts[n] = int(loop_starts.get(n, 0)) + 1
	elif pl.playing:
		loop_quiet[n] = float(loop_quiet.get(n, 0.0)) + dt
		if loop_quiet[n] > 1.0:
			pl.stop()


func _sound(delta: float) -> void:
	snd_dt = delta
	if dogs.size() < 8 or sled == null:
		return
	if bag.shown != sounds_paused:      # time stops in the bag, and so do the sounds. Set only when the bag
		sounds_paused = bag.shown       # opens or closes: set every frame, the browser restarts each sound
		for pl in loops.values() + voices:   # from its start (the passage's "erererer", 16 Dec 2026)
			pl.stream_paused = bag.shown
	if bag.shown:
		return
	var v := course.speed
	var mid := Vector3.ZERO
	var on_line := 0
	for i in 8:
		mid += _dog_at(i)
		if course.hooked[i]:
			on_line += 1
	mid /= 8.0
	# the runners hiss with speed; panting builds while running and fades slowly at rest
	var hiss := clampf((v - 0.3) / 8.0, 0.0, 1.0)
	_loop("runner_hiss", sled.global_position, 0.15 + 0.6 * hiss if v > 0.3 else 0.0, 0.8 + 0.35 * hiss)
	# owner (16 Dec 2026): hard and fast while running; steady and slower while the brakes slow the team;
	# and coming to a stop is not steady: it rises, then falls away to nothing (a one-shot)
	# slowing is judged over a moment, not frame by frame (hills make the speed rise and fall every frame)
	decel = lerpf(decel, (last_v - v) / maxf(delta, 0.001), clampf(delta * 3.0, 0.0, 1.0))
	last_v = v
	var slow_now: bool = v > 0.3 and (course.braking or course.teeth or decel > 0.6)
	slow_hold = 0.8 if slow_now else maxf(0.0, slow_hold - delta)
	var slowing: bool = v > 0.3 and slow_hold > 0.0
	pant = move_toward(pant, 1.0 if v > 1.5 else 0.0, delta * (0.3 if v > 1.5 else 0.08))
	var awake := 0.0 if course.sleeping else 1.0
	if v < 0.3 and was_running and pant > 0.35 and not course.sleeping:
		_sfx("stop", mid, 1.0, -2.0)
		pant = 0.0
	was_running = v > 1.0 or (was_running and v >= 0.3)
	_loop("panting", mid, 0.55 * pant * awake if v > 1.5 and not slowing else 0.0)
	_loop("panting_rest", mid, 0.45 * maxf(pant, 0.5) * awake if slowing else 0.0)
	# the hooked-up team screams to go: while hooking up, or stopped on the snow hook
	var waiting := on_line >= 2 and course.crossings.is_empty() and not course.sleeping and \
		(course.stage != "" or (course.hook_set and v < 0.1 and course.cook == ""))
	_loop("screaming", mid, 0.7 * float(on_line) / 8.0 if waiting else 0.0)
	if waiting and on_line >= 6:
		course.ken("racket", 60.0)
	# the loops written out now and then: the screaming over a dog on the line, panting, the runners
	if GameSettings.written_sounds and comic:
		if waiting and clock > float(sfx_next.get("w_scream", 0.0)):
			sfx_next["w_scream"] = clock + randf_range(0.7, 1.3) * (8.0 / float(on_line))
			var on: Array = range(8).filter(func(k): return course.hooked[k])
			comic.word("screaming", dogs[on[randi() % on.size()]]["node"])
		if pant > 0.6 and not course.sleeping and clock > float(sfx_next.get("w_pant", 0.0)):
			sfx_next["w_pant"] = clock + randf_range(2.5, 4.0)
			comic.word("panting", dogs[randi() % 8]["node"], Vector3(0, 0.55, -0.5))
		if v > 2.5 and clock > float(sfx_next.get("w_hiss", 0.0)):
			sfx_next["w_hiss"] = clock + randf_range(2.0, 3.5)
			comic.word("runner_hiss", sled, Vector3(0, 0.15, 0.6))
	_marks()
	# the cries, from what changed
	for i in 8:
		var angry: bool = course.mood[i] == "angry"
		if angry and not was.get("angry%d" % i, false):
			sfx_next["growl%d" % i] = 0.0
		if angry:
			_cry("growl%d" % i, "growl_bark", i, 3.0)
		was["angry%d" % i] = angry
		var hp: int = course.dog_hp[i]
		if hp <= int(was.get("hp%d" % i, hp)) - 5:
			_cry("yelp%d" % i, "yelp", i, 1.0)       # hurt: a nip, a fight, a rock
		was["hp%d" % i] = hp
		var ma := _mood_anim(i)
		if ma == "flinch_paw":
			_cry("whine%d" % i, "whimper", i, 3.5, -4.0)
		elif ma == "pose_tangled_down":
			_cry("whine%d" % i, "whimper", i, 2.2)
		elif hp < 100 and not course.booties_on and v > 0.15 and v < 4.2:
			_cry("whine%d" % i, "whimper", i, 9.0, -8.0)   # sore feet
	if course.nipping >= 0 and course.nipping != int(was.get("nip", -1)):
		_cry("growl%d" % course.nipping, "growl_bark", course.nipping, 1.0)
		_cry("yelp%d" % (course.nipping ^ 1), "yelp", course.nipping ^ 1, 1.0)
	was["nip"] = course.nipping
	var tangled := not course.crossings.is_empty()
	var twists := 0
	for c in course.crossings:
		twists += int(c.get("twisted", 0))
	if tangled and not was.get("tangled", false):
		var told := 0
		for c in course.crossings:
			if told < 2 and int(c["dog"]) >= 0:
				_cry("yelp%d" % int(c["dog"]), "yelp", int(c["dog"]), 1.0)
				told += 1
	if twists > int(was.get("twists", 0)) and course.held >= 0:
		_cry("yelp%d" % course.held, "yelp", course.held, 0.5, -3.0)   # a wrong guess pulls the bind tighter
	was["tangled"] = tangled
	was["twists"] = twists
	# the howl: the team at the finish, and at camp before they curl up to sleep
	if course.finished and not was.get("finished", false):
		_sfx("howl", mid, 1.0)
	if course.sleeping and not was.get("sleeping", false):
		_sfx("howl", mid, 0.95, -3.0)
	if course.finished and not was.get("finished", false):
		Kennel.remember_run(course.training, course.names, course.affinity, SledCourse.COURSE)
		if practice == "passage:run":     # owner: the far side opens on a vista
			get_tree().create_timer(1.2).timeout.connect(_to_vista)   # straight to the vista, no text box (owner)
	was["finished"] = course.finished
	was["sleeping"] = course.sleeping


# ---- the tutorial's text box (owner, 16 Dec 2026): the steps to untangle, one at a time ----
var lesson_box := PanelContainer.new()
var lesson_title := Label.new()
var lesson_body := Label.new()


func _lesson() -> void:
	if lesson_box.get_parent() == null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.09, 0.2, 0.88)
		sb.border_color = Color("f3d27a")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(14)
		lesson_box.add_theme_stylebox_override("panel", sb)
		lesson_box.anchor_left = 1.0
		lesson_box.anchor_right = 1.0
		lesson_box.offset_left = -440
		lesson_box.offset_right = -16
		lesson_box.anchor_top = 1.0
		lesson_box.anchor_bottom = 1.0
		lesson_box.offset_top = -86
		lesson_box.offset_bottom = -86
		lesson_box.grow_vertical = Control.GROW_DIRECTION_BEGIN   # above the bag button, clear of the prompt
		lesson_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := VBoxContainer.new()
		lesson_box.add_child(col)
		lesson_title.add_theme_color_override("font_color", Color("f3d27a"))
		lesson_title.add_theme_font_size_override("font_size", 18)
		lesson_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lesson_body.custom_minimum_size = Vector2(396, 0)
		lesson_body.add_theme_font_size_override("font_size", 17)
		lesson_body.max_lines_visible = 4      # never off the screen (owner)
		col.add_child(lesson_title)
		col.add_child(lesson_body)
		var layer := prompt_label.get_parent()
		layer.add_child(lesson_box)
	var l := course.untangle_lesson()
	lesson_box.visible = training and not l.is_empty() and not bag.shown
	if lesson_box.visible:
		lesson_title.text = l[0]
		lesson_body.text = l[1]


# ---- written sounds, vibration and manga marks (owner, 16 Dec 2026) ----
var comic: Comic = null
var mark_note := {}            # "musher" -> [kind, until]
var musher_hp_seen := 100
var knot_seen := 0


func _buzz(n: String) -> void:
	# a phone's vibration (where the browser allows it) and a controller's rumble
	match n:
		"growl_bark":
			Input.vibrate_handheld(350)
			Input.start_joy_vibration(0, 0.25, 0.8, 0.4)   # a low rumble: grrr
		"yelp":
			Input.vibrate_handheld(80)
			Input.start_joy_vibration(0, 0.9, 0.1, 0.1)


func _marks() -> void:
	if comic == null:
		return
	for i in dogs.size():
		var kind := ""
		var ma := _mood_anim(i)
		if course.mood[i] == "angry" or i == course.nipping:
			kind = "anger"                                    # anger, an attack
		elif ma == "flinch_paw" or (dogs[i]["ears"] != null and (dogs[i]["ears"] as EarMood).want == "ear_twitch"):
			kind = "drop"                                     # confusion
		elif ear_note.has(i) and ear_note[i][0] == "ears_back" and clock < float(ear_note[i][1]):
			kind = "drop"                                     # disappointment: "[name], no"
		comic.mark(dogs[i]["node"], kind)
	# the musher: frustration when hurt or fighting a cinched knot; confusion at a wrong guess
	var hp: int = course.health["musher"]
	if hp < musher_hp_seen or course.knot_work > knot_seen:
		mark_note["musher"] = ["anger", clock + 1.6]
	musher_hp_seen = hp
	knot_seen = course.knot_work
	var tw := 0
	for c in course.crossings:
		tw += int(c["twisted"])
	if tw > int(mark_note.get("tw", 0)):
		mark_note["musher"] = ["drop", clock + 1.6]
	mark_note["tw"] = tw
	var mk := ""
	if mark_note.has("musher") and clock < float(mark_note["musher"][1]):
		mk = mark_note["musher"][0]
	if musher:
		comic.mark(musher, mk, Vector3(0, 1.85, 0))


# ---- the tangle's view (owner, 16 Dec 2026): white snow, the team, the sled, and trees to tie to, one
# fewer than every two dogs (the team less two); the rest of the scenery is hidden while it lasts ----
var cam_look := Vector3.ZERO
var tangle_trees: Array = []
var hidden_scenery := {}       # node -> its visibility before the tangle


func _tree_spot(t: int) -> Vector3:
	# tree t stands beside pair t / 2, left for even, right for odd, a little ahead of the dogs
	var at := course.locate(course.dist + 3.0 + float(t / 2) * 3.45 + 0.6)
	if at.is_empty():
		return Vector3.ZERO
	var side: Vector3 = (at["dir"] as Vector3).cross(Vector3.UP).normalized()
	return at["pos"] + side * (2.6 if t % 2 == 1 else -2.6)


func _tangle_view(on: bool) -> void:
	if on and tangle_trees.is_empty():
		for t in course.names.size() - 2:
			var tr: Node3D = PackLook.piece(SPRUCE, t, "arctic")
			tr.scale = Vector3.ONE * 0.75
			tr.name = "TangleTree%d" % t
			add_child(tr)
			tangle_trees.append(tr)
	for t in tangle_trees.size():
		var tr: Node3D = tangle_trees[t]
		tr.visible = on
		if on:
			tr.global_position = _tree_spot(t)
	if on:
		var keep := [sled, gang, tangle, cam, sun, comic, camp, rope_rig, ghost] + tangle_trees
		for dg in dogs:
			keep.append(dg["node"])
		for ch in get_children():
			if ch is Node3D and not keep.has(ch) and ch.name != "Snow" and not (ch is AudioStreamPlayer3D):
				if not hidden_scenery.has(ch):
					hidden_scenery[ch] = (ch as Node3D).visible
				(ch as Node3D).visible = false
	elif not hidden_scenery.is_empty():
		for ch in hidden_scenery:
			if is_instance_valid(ch):
				(ch as Node3D).visible = hidden_scenery[ch]
		hidden_scenery = {}


var space_down := 0.0          # how long Space has been held in a tangle (held: walk the dog to a tree)
var space_led := false


func _tangle_keys(delta: float) -> void:
	# W/S (or up/down) walk the line, unless the lean game is on; Space tap holds, Space held leads to a tree
	if course.crossings.is_empty():
		space_down = 0.0
		return
	if donut_view.visible:        # the donut: the right stick swings the hand, the right trigger holds
		var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		donut_view.pad(rs, Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5, delta)
	if rope_rig.visible:          # a controller works the rope: left stick the hand, right trigger (or A) holds
		var jv := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		var hold := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		if jv.length() > 0.2 or hold or rope_rig.grab >= 0:
			rope_rig.stick(jv if jv.length() > 0.2 else Vector2.ZERO, hold, delta)
	if course.walking < 0 and course.held < 0:
		var dx := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var joy := -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		if absf(joy) > 0.3:
			dx = joy
		if dx != 0.0 and not Input.is_key_pressed(KEY_SHIFT):
			course.walk_line(dx * delta * 1.6)
	if Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A) or touch_hold:
		space_down += delta
		if space_down >= 0.45 and not space_led:
			space_led = true
			if course.held < 0:
				course.command("select")
			course.command("lead")
	else:
		if space_down > 0.0 and space_down < 0.45 and not space_led:
			course.command("select")
		space_down = 0.0
		space_led = false


# ---- the tree line's clip-on, and a paw lifted for the rope (owner, 16 Dec 2026) ----
var tie_anim := {}             # dog -> when its tree line started being clipped on
var knot_view := KnotView.new()
var paw_heard := 0


func _paws() -> void:
	var turned := false
	if course.heard != paw_heard:
		paw_heard = course.heard
		turned = course.last_heard in ["turn_cw", "turn_ccw"]
	for i in dogs.size():
		var pl: PawLift = null
		for sk in (dogs[i]["node"] as Node).find_children("*", "Skeleton3D", true, false):
			pl = sk.get_node_or_null("PawLift")
		if pl == null:
			continue
		pl.want = 0.0
		if i == course.held:
			var k := course.next_crossing(i)
			if k >= 0 and course.crossings[k]["kind"] == "turn" and int(course.crossings[k].get("part", 0)) <= 1:
				pl.leg = "fore" if int(course.crossings[k]["part"]) == 0 else "hind"
				pl.want = 1.0
			if turned:
				pl.wiggle = 1.0


# ---- the rope you take hold of (owner, 16 Dec 2026): a finger, a stick or the mouse on the dog's leg ----
var rope_rig := RopeRig.new()
var rope_for := -1             # the crossing the rig is laid for


func _limb(dog: int, part: int) -> Array:
	# [centre, axis, radius] of what the rope is caught on: a leg stands, a neck or back runs along
	var dg: Dictionary = dogs[dog]
	var node: Node3D = dg["node"]
	var at := _bone_pos(dg, ["forearm.L", "shin.L", "neck1", "spine2"][part])
	var axis: Vector3 = Vector3.UP if part <= 1 else -node.global_basis.z
	return [at, axis, 0.045 if part <= 1 else 0.075]


func _rope() -> void:
	if course.knot_open and course.knot != null and not GameSettings.rope_diagram and not bag.shown:
		_knot_rope()
		return
	knot_target = Vector3.ZERO
	knot_rods.visible = false
	ghost.visible = false
	var k := course.next_crossing(course.held) if course.held >= 0 else -1
	var show: bool = k >= 0 and course.donut == null and not course.crossings[k]["twisted"] and not bag.shown and course.walking < 0 and not course.knot_open
	if not show:
		rope_rig.visible = false
		rope_for = -1
		return
	rope_rig.cam = cam
	rope_rig.gravity = not GameSettings.rope_diagram
	rope_rig.visible = true
	var c: Dictionary = course.crossings[k]
	var dog: int = c["dog"]
	var lim := _limb(dog, int(c.get("part", 0)))
	var at: Vector3 = lim[0]
	var axis: Vector3 = lim[1]
	var r: float = lim[2]
	var node: Node3D = dogs[dog]["node"]
	var from: Vector3 = node.global_position + node.global_basis.x * -0.35 * signf(float(dogs[dog]["side"]) + 0.001) + Vector3(0, 0.42, 0)
	if rope_for == k:
		var moved := (at - axis * 0.14).distance_to(rope_rig.limb_a)
		if moved < 0.3:            # follow the leg as the dog shifts; the rope settles round it
			var shift := (at - axis * 0.14) - rope_rig.limb_a
			rope_rig.limb_a += shift
			rope_rig.limb_b = at + axis * 0.14
			rope_rig.anchor = from
			return
	rope_for = k
	rope_rig.limb_a = at - axis * 0.14
	rope_rig.limb_b = at + axis * 0.14
	rope_rig.limb_r = r
	var to_cam := cam.global_basis.z
	var u := axis.cross(to_cam).normalized()
	if u.length() < 0.1:
		u = Vector3.RIGHT
	var w := axis.cross(u).normalized()
	if w.dot(to_cam) < 0.0:
		w = -w
	var path: Array = []
	if c["kind"] == "turn":       # once round the leg, the way it went; the free end out to the side
		var dir := float(c["dir"])
		for t in 17:
			var a := float(t) / 16.0 * TAU * dir
			path.append(at + (u * cos(a) + w * sin(a)) * (r + 0.03) + axis * (float(t) / 16.0 - 0.5) * 0.1)
		path.append(at + u * 0.22 + axis * 0.06)
		path.append(at + u * 0.36 + axis * 0.02)
		rope_rig.wedges = false
	else:                         # a loop in front of the leg; the running end crosses the standing part
		var lift := 0.03 if c["kind"] == "overhand" else -0.03
		var cc := at + to_cam * 0.14
		var v := to_cam.cross(u).normalized()
		var cross := cc - v * 0.1
		path.append(cross - u * 0.12)
		for t in 17:
			var a := -PI / 2.0 + float(t) / 16.0 * TAU
			path.append(cc + (u * cos(a) + v * sin(a)) * 0.1)
		path.append(cross + to_cam * lift)
		path.append(cross + u * 0.14)
		path.append(at + u * 0.3)
		rope_rig.cross_at = cross
		rope_rig.wedges = true
	rope_rig.colour = Color("ffd23a")
	rope_rig.lay(path, from)


func _on_rope_move(m: String) -> void:
	if course.knot_open:           # a knot by hand: every term is a move
		if not course.knot_move(m):
			knot_view.wrong()
		rope_knot_step = -1        # lay the rope again to show the knot so far
		return
	if not m in ["over", "under", "turn_cw", "turn_ccw"]:
		return                     # the standing part, the running end and a bight: for knots
	course.command(m)
	rope_for = -1                  # lay it again for the next loop (or show the twist)


# ---- Practice (owner, 16 Dec 2026): opened from the bag; and knots tied by hand in 3D ----
var practice := ""
var practice_done := false
var knot_target := Vector3.ZERO
var knot_rods := Node3D.new()
var rope_knot_step := -1


func _own_team() -> void:
	# a run with the team chosen in Ken's yard: its names, traits and affinity (owner)
	Kennel.ensure_loaded()
	if Kennel.team.size() != 8:
		return
	var lit = JSON.parse_string(FileAccess.get_file_as_string("res://data/litters.json"))
	var info: Dictionary = lit.get("tutorial_dogs", {}).duplicate()
	for d in Kennel.dogs:
		info[d["name"]] = {"traits": d["traits"], "affinity": int(Kennel.affinity.get(d["name"], d["affinity"]))}
	course.names = Kennel.team.duplicate()
	course.load_dogs(info)
	var tr := 0    # the team's training: its dogs' own, by name (owner: training grows by name)
	for n in course.names:
		tr += int(Kennel.trained.get(n, 0))
	course.training = maxi(course.training, tr / 8)
	for i in 8:
		if Kennel.affinity.has(course.names[i]):
			course.affinity[i] = int(Kennel.affinity[course.names[i]])
	course.lesson_fight = false


func _practice_setup() -> void:
	match practice.get_slice(":", 0):
		"knot":
			course.stage = "hookup"          # the yard, the dogs still on their circles: nothing runs
			course.post_tied = true
			course.knot = Knot.new(practice.get_slice(":", 1))
			course.knot_goal = "practice"
			course.knot_open = true
			course.say("Practice: %s. Take the rope: a finger, the stick and trigger, the mouse, or the keys." % course.knot.title())
		"tangle":       # owner: each kind of tangle, as rings round circles
			_quick_hookup()
			course.dist = 25.0
			course.puzzle_on = true
			course._start_tangle([2, 3], -1)
			course.command("stake")
			course.donut_practice = practice.get_slice(":", 1)
			course.hold(2)
			course.say("Practice: drag each running end round its circle.")
		"passage":       # the summer passage (owner): your team, Ken along behind
			_quick_hookup()
			course.lesson_fight = false
			course.say("The summer passage. Ken follows on his own sled with his team. [R] pull the hook, [F] Hike!")
		"sled":
			match practice:
				"sled:hookup":
					course.say("Practice: hooking up. Shift brings out each dog.")
				"sled:fight":
					_quick_hookup()
					course.dist = course.hazard_d({"seg": "s1", "at": 0.55}) - 25.0
					course.command("snow_hook")
					course.command("hike")
					course.say("Practice: the staged fight is just ahead.")
				"sled:expert":
					_quick_hookup()
					course.lesson_fight = false
					course.say("%s: about 2000 ft of climb and drop. Hold the drag mat (S) or the ice teeth (X) on the steps. [R] pull the hook, [F] Hike!" % SledCourse.TITLE)
				"sled:team":
					if Kennel.team.size() != 8:
						course.say("Choose your team in Ken's yard first (Team, by the shop); this run uses Crystal's team.")


func _to_vista() -> void:
	if not is_inside_tree() or get_tree().current_scene != self:
		return
	Expedition.ensure_loaded()
	Expedition.crossed = true
	Expedition.save()
	var q: Quests = GameState.g().quests
	if int(q.step.get("Summer Passage", -1)) >= 0:
		q.event("crossed")
	get_tree().change_scene_to_file("res://scenes/vista.tscn")


func _quick_hookup() -> void:
	# every dog on the line at once, then parked on the snow hook (no timer to pull it, nobody bolts)
	var bh := course.by_hand
	course.by_hand = false
	for i in 10:
		if course.stage == "" or course.stage == "pull":
			break
		course.command("hookup_next")
	course.by_hand = bh
	course.stage = ""
	course.post_tied = false
	course.hook_set = true
	course.speed = 0.0
	course.target = 0.0


func _knot_spot() -> Array:
	# where a knot is tied, and its rods: [centre, radius, two rods?]
	match course.knot_goal:
		"post":
			return [post.global_position + Vector3(0, 0.75, 0), 0.11, false]
		"tree":
			return [_tree_spot(course.to_tree) + Vector3(0, 0.6, 0), 0.16, false]
	var at := course.locate(course.dist + 1.0)
	var side: Vector3 = (at["dir"] as Vector3).cross(Vector3.UP).normalized() if not at.is_empty() else Vector3.RIGHT
	var base: Vector3 = (at["pos"] if not at.is_empty() else Vector3.ZERO) + side * 1.4
	var two: bool = course.knot.recipe == "square_lashing"
	var r := 0.16 if course.knot.recipe.begins_with("round_turn") else 0.05
	return [base + Vector3(0, 0.6, 0), r, two]


func _rods(centre: Vector3, r: float, two: bool) -> void:
	for ch in knot_rods.get_children():
		ch.queue_free()
	var wood := _flat(Color("6b4a30"))
	var up := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = 1.2
	up.mesh = cy
	up.material_override = wood
	knot_rods.add_child(up)
	up.global_position = centre
	if two:
		var cross := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = r
		c2.bottom_radius = r
		c2.height = 0.9
		cross.mesh = c2
		cross.material_override = wood
		knot_rods.add_child(cross)
		var u := cam.global_basis.x
		u.y = 0.0
		u = u.normalized()
		var wz := cam.global_basis.z
		wz.y = 0.0
		wz = wz.normalized()
		cross.global_position = centre + wz * (r * 2.0) + Vector3(0, 0.05, 0)   # the crossbar, in front
		var bx := Vector3.UP
		cross.global_basis = Basis(bx, u, bx.cross(u))


func _knot_rope() -> void:
	var spot := _knot_spot()
	var centre: Vector3 = spot[0]
	var r: float = spot[1]
	var two: bool = spot[2]
	knot_target = centre
	rope_rig.cam = cam
	rope_rig.gravity = true
	rope_rig.visible = true
	var need_rods: bool = course.knot_goal == "practice" or course.knot_goal == "lash"
	knot_rods.visible = need_rods
	if need_rods and knot_rods.get_child_count() == 0:
		_rods(centre, r, two)
	_ghost_draw(centre, r)
	if rope_knot_step == course.knot.step and rope_for == -2:
		return
	rope_knot_step = course.knot.step
	rope_for = -2
	var lay_out := _knot_path(centre, r, course.knot.step)
	ghost_path = _knot_path(centre, r, course.knot.step + 1)
	ghost_from = maxi(0, (lay_out[1] as Array).size() - 3)
	ghost_start = clock
	var nm0 := course.knot.next_move()
	rope_rig.limb_a = centre - Vector3.UP * 0.6
	rope_rig.limb_b = centre + Vector3.UP * 0.6
	rope_rig.limb_r = r
	rope_rig.wedges = nm0 == "over" or nm0 == "under"
	rope_rig.cross_at = lay_out[2]
	rope_rig.colour = Color("ffd23a")
	rope_rig.lay(lay_out[1], lay_out[0])


## The knot after n moves, laid in 3D: [anchor, path, the crossing point]. The standing part comes from the
## left; each turn a wrap down the rod, each over or under a crossing of the standing part (lifted toward
## the camera, or behind), a bight a fold (the way the left hand moved it); then the free end hangs off.
func _knot_path(centre: Vector3, r: float, n: int) -> Array:
	# the knot so far, in 3D: the standing part from the left, each turn a wrap down the rod, each over or
	# under a crossing of the standing part (lifted toward the camera, or behind it), a bight a fold; then
	# the free running end hanging off
	var u := cam.global_basis.x
	u.y = 0.0
	u = u.normalized()
	var w := cam.global_basis.z
	w.y = 0.0
	w = w.normalized()
	var up := Vector3.UP
	var rr := r + 0.03
	var h := 0.15
	var anchor := centre - u * 0.75 + up * h
	var path: Array = [centre - u * (rr + 0.02) + up * h]
	var done: Array = course.knot.steps().slice(0, mini(n, course.knot.steps().size()))
	for st in done:
		var mv: String = st[0]
		if mv.begins_with("turn"):
			var dir := 1.0 if mv == "turn_cw" else -1.0
			for t in range(1, 13):
				var a := TAU * t / 12.0
				path.append(centre + (-u * cos(a) + w * sin(a) * dir) * rr + up * (h - 0.06 * t / 12.0))
			h -= 0.06
		elif mv == "over":
			path.append(centre + w * (rr + 0.05) + up * (h + 0.04))
			path.append(centre - u * (rr + 0.14) + w * 0.05 + up * (0.15 + 0.01))
		elif mv == "under":
			path.append(centre - u * (rr + 0.16) - w * 0.04 + up * (0.15 - 0.01))
			path.append(centre - u * (rr + 0.02) + up * (h - 0.03))
			h -= 0.03
		elif mv == "bight":
			var last: Vector3 = path[path.size() - 1]
			var bd := u * bight_dir
			path += [last + bd * 0.1 + up * 0.02, last + bd * 0.16 - up * 0.04, last + bd * 0.08 - up * 0.08]
	var last2: Vector3 = path[path.size() - 1]
	path.append(last2 + u * 0.18 - up * 0.1)
	path.append(last2 + u * 0.24 - up * 0.32)
	return [anchor, path, centre - u * (rr + 0.12) + up * 0.15]


# ---- the ghost: a transparent rope goes through the next step ahead of you (owner, 16 Dec 2026) ----
var ghost := MeshInstance3D.new()
var ghost_mesh := ImmediateMesh.new()
var ghost_path: Array = []
var ghost_from := 0
var ghost_start := 0.0
var bight_dir := 1.0


func _ghost_draw(_centre: Vector3, _r: float) -> void:
	ghost_mesh.clear_surfaces()
	ghost.visible = knot_view.show_hint and course.knot_open and not course.knot.done and not ghost_path.is_empty() \
		and course.knot.learning() == "movements"      # the ghost teaches the movements; then the combo
	if not ghost.visible:
		return
	var pts: Array = (ghost_path[1] as Array).slice(ghost_from)
	if pts.size() < 2:
		return
	var t := clampf(fmod(clock - ghost_start, 2.0) / 1.4, 0.0, 1.0)   # it goes through the move, then again
	var upto := maxi(1, int(round(t * (pts.size() - 1))))
	ghost_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in upto:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var uu := d.cross(Vector3.UP)
		if uu.length() < 0.1:
			uu = d.cross(Vector3.RIGHT)
		uu = uu.normalized() * 0.02
		var ww := d.cross(uu).normalized() * 0.02
		var ring := [uu, ww, -uu, -ww]
		for k in 4:
			var p0: Vector3 = ring[k]
			var p1: Vector3 = ring[(k + 1) % 4]
			for v in [a + p0, b + p0, b + p1, a + p0, b + p1, a + p1]:
				ghost_mesh.surface_add_vertex(v)
	var tip: Vector3 = pts[upto]                  # the ghost hand at the end
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var cam_r := cam.global_basis.x * 0.035
		var cam_u := cam.global_basis.y * 0.035
		ghost_mesh.surface_add_vertex(tip)
		ghost_mesh.surface_add_vertex(tip + cam_r * cos(a0) + cam_u * sin(a0))
		ghost_mesh.surface_add_vertex(tip + cam_r * cos(a1) + cam_u * sin(a1))
	ghost_mesh.surface_end()


func _coat_for(i: int) -> int:
	# the tutorial team's coats; a bought dog keeps the coat it had in Ken's yard
	var nm: String = course.names[i] if i < course.names.size() else ""
	for d in Kennel.dogs:
		if d["name"] == nm:
			return int(d["coat"])
	var lit = JSON.parse_string(FileAccess.get_file_as_string("res://data/litters.json"))
	var k: int = lit.get("tutorial_team", []).find(nm)
	return TEAM_COATS[k] if k >= 0 else TEAM_COATS[i]


# ---- controller and touch (owner, 16 Dec 2026: controls throughout) ----
var touch_brake := false
var touch_hold := false
var drive_buttons: Array = []
var tangle_buttons: Array = []


func _touch_bar() -> void:
	var tangled := not course.crossings.is_empty()
	for b in drive_buttons:
		(b as Button).visible = not tangled
	for b in tangle_buttons:
		(b as Button).visible = tangled


## A controller button: true when it was used. A hike/whoa (a tangle: hold the dog), B the Shift action,
## X the snow hook, Y duck, LB / RB the runners, the D-pad haw / gee / easy / the mat off its hook (with a
## rope in hand: over, under and the turns), Back on by, Start the bag; RT presses the mat (a rope: take
## hold), LT the ice teeth; the left stick walks a dog, the line, the hand.
func _pad(b: int) -> bool:
	if b == JOY_BUTTON_START:
		_toggle_bag()
		return true
	if bag.shown:
		return false
	var rope_on := course.knot_open or (not course.crossings.is_empty() and course.held >= 0)
	if rope_on and b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		var m: String = {JOY_BUTTON_DPAD_UP: "over", JOY_BUTTON_DPAD_DOWN: "under", JOY_BUTTON_DPAD_LEFT: "turn_ccw", JOY_BUTTON_DPAD_RIGHT: "turn_cw"}[b]
		if course.knot_open:
			if not course.knot_move(m):
				knot_view.wrong()
		else:
			course.command(m)
		return true
	if course.cook != "":
		match b:
			JOY_BUTTON_B:
				course.command("cook")
				return true
			JOY_BUTTON_A:
				course.command("shovel")
				return true
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
				if course.cook == "meat":
					course.choose_food({JOY_BUTTON_DPAD_LEFT: 1, JOY_BUTTON_DPAD_UP: 2, JOY_BUTTON_DPAD_RIGHT: 3, JOY_BUTTON_DPAD_DOWN: 4}[b])
					return true
	match b:
		JOY_BUTTON_A:
			if not course.crossings.is_empty():
				return true          # held in _tangle_keys: tap holds a dog, hold walks it to a tree
			course.command("toggle")
		JOY_BUTTON_B:
			if _enter_context():
				_do_enter()
			else:
				course.command("clear")
		JOY_BUTTON_X:
			course.command("snow_hook")
		JOY_BUTTON_Y:
			course.command("duck")
		JOY_BUTTON_LEFT_SHOULDER:
			course.command("runner_left")
		JOY_BUTTON_RIGHT_SHOULDER:
			course.command("runner_right")
		JOY_BUTTON_DPAD_LEFT:
			course.command("haw")
		JOY_BUTTON_DPAD_RIGHT:
			course.command("gee")
		JOY_BUTTON_DPAD_UP:
			course.command("easy")
		JOY_BUTTON_DPAD_DOWN:
			course.command("brake_hook")
		JOY_BUTTON_BACK:
			course.command("on by")
		JOY_BUTTON_LEFT_STICK:
			course.praise()
		JOY_BUTTON_RIGHT_STICK:
			course.scold()
		_:
			return false
	return true


func _dog_under(sp: Vector2) -> int:
	# the dog drawn nearest a screen point, within a finger's width
	var best := -1
	var bd := 46.0
	for i in dogs.size():
		var p: Vector3 = (dogs[i]["node"] as Node3D).global_position + Vector3(0, 0.45, 0)
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(sp)
		if d < bd:
			bd = d
			best = i
	return best
