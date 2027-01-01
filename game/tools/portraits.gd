extends SceneTree
## Proposed pictures of the Characters sheet's people (tools/character_looks.py makes their looks): for each, a
## full-length picture from the front, a full-length side profile, a close-up of the face, the back, a
## three-quarter view and the feet, and what they wear, written to the folder in the PORTRAITS_OUT
## environment variable. PORTRAITS_NAMES: names separated by "|" (default: everyone).
##   xvfb-run -a godot --path game --rendering-driver opengl3 -s tools/portraits.gd

var names: Array = []
var i := -1
var f := 0
var fig: Node3D
var cam: Camera3D
var out := "/tmp/portraits"
var stage: Node3D
var turn := 0.0


func _initialize():
	root.size = Vector2i(600, 900)
	out = OS.get_environment("PORTRAITS_OUT") if OS.get_environment("PORTRAITS_OUT") != "" else out
	DirAccess.make_dir_recursive_absolute(out)
	var want := OS.get_environment("PORTRAITS_NAMES")
	names = want.split("|") if want != "" else TownDress.people().keys()
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# (the measured checks render on a background no cloth is: a garment's light inside had read as a gap)
	env.background_color = Color(OS.get_environment("PORTRAITS_BG")) if OS.get_environment("PORTRAITS_BG") != "" else Color("e9e4da")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	# (exposed a little under, so a light skin isn't washed out where the light falls fullest: 30 Dec 2026, Joy
	# Walking's upper chest had clipped to a pale patch on the card)
	if OS.get_environment("PORTRAITS_ID") == "":          # (the identification renders keep their exact colours)
		env.tonemap_mode = Environment.TONE_MAPPER_REINHARDT   # (its highlights rolled off, its darks as they were:
		env.tonemap_white = 1.6                                # no light skin clipped to a pale patch)
		env.tonemap_exposure = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.2
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, -140, 0)
	fill.light_energy = 0.45
	stage.add_child(fill)
	cam = Camera3D.new()
	cam.fov = 28
	stage.add_child(cam)
	_next()


func _next() -> void:
	if fig:
		fig.queue_free()
	i += 1
	f = 0
	if i >= names.size():
		quit(0)
		return
	fig = TownDress.figure(String(names[i]))
	if fig == null:                                          # (stop with an error, not spin on it till the timeout)
		printerr("no figure for ", names[i])
		quit(1)
		return
	stage.add_child(fig)


## The views of each person (owner, 26 Dec 2026: the sheet shows every check view): name, camera offset from
## the look-at point (before turning to the way the body faces), and the look-at point.
const VIEWS := [
	["full", Vector3(0, 0.98, -4.3), Vector3(0, 0.95, 0)],
	["profile", Vector3(4.3, 0.98, 0), Vector3(0, 0.95, 0)],
	["face", Vector3(-0.35, 1.68, -1.05), Vector3(0, 1.6, 0)],
	["back", Vector3(0, 0.98, 4.3), Vector3(0, 0.95, 0)],
	["side", Vector3(-1.9, 1.45, -1.2), Vector3(0, 1.3, 0)],
	["feet", Vector3(0.9, 0.4, -2.9), Vector3(0, 0.2, 0)],
]


func _process(_d) -> bool:
	if i >= names.size():
		return false
	f += 1
	var fn := "%s/%s" % [out, String(names[i]).validate_filename()]
	# (the idle held at one moment for every view and every run, so the checks see the same pose each time: played on
	# in real time, where the hands and hems lay changed from run to run with the machine's speed; 31 Dec 2026)
	if f >= 1:
		var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.current_animation != "":
			ap.seek(float(OS.get_environment("PORTRAITS_T")) if OS.get_environment("PORTRAITS_T") != "" else 0.6, true)
			ap.speed_scale = 0.0
	if f == 2 and OS.get_environment("PORTRAITS_ID") != "":
		_id_colours()
	if f == 2:                                               # square to the way the body faces (the idle turns a little)
		turn = Vector3(0, 0, -1).signed_angle_to(_facing(), Vector3.UP)
		_info(fn)
	var k := (f - 2) / 3                                     # a view every 3 frames: aim, wait, save
	if f >= 2 and (f - 2) % 3 == 0 and k < VIEWS.size():
		var v: Array = VIEWS[k]
		var off: Vector3 = v[1]
		cam.position = Vector3(0, off.y, 0) + Vector3(off.x, 0, off.z).rotated(Vector3.UP, turn)
		var at: Vector3 = v[2]
		cam.look_at(Vector3(0, at.y, 0) + Vector3(at.x, 0, at.z).rotated(Vector3.UP, turn))
	if f > 2 and (f - 2) % 3 == 2 and k < VIEWS.size():
		root.get_texture().get_image().save_png("%s_%s.png" % [fn, VIEWS[k][0]])
		if k == VIEWS.size() - 1:
			_next()
	return false


## What the person wears and in which colours, beside their pictures (for the sheet's text).
func _info(fn: String) -> void:
	var d := {"wear": String(fig.get_meta("wear", "")), "colours": {}}
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var sm := body.get_surface_override_material(0) as ShaderMaterial if body else null
	if sm:
		var t: Color = sm.get_shader_parameter("top_col")
		d.colours = {"top": Color(t.r * 0.64, t.g * 0.64, t.b * 0.64).to_html(false),
			"trousers": (sm.get_shader_parameter("trouser_col") as Color).to_html(false),
			"boots": (sm.get_shader_parameter("boot_col") as Color).to_html(false)}
	# (each garment worn as its own piece by its own colour, as it shows: owner, 30 Dec 2026, Carla DeWilde's card
	# gave the body's red for a sweater worn in brown)
	var worn := {}
	var order := []
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var gname := String(mi.name).trim_prefix("garment_") if String(mi.name).begins_with("garment_") else ""
		if gname == "" or gname.begins_with("hair_") or not (mi as MeshInstance3D).is_visible_in_tree():
			continue
		var gm := (mi as MeshInstance3D).material_override as ShaderMaterial
		if gm == null or gm.get_shader_parameter("col") == null:
			continue
		var gc: Color = gm.get_shader_parameter("col")
		var shown := Color(gc.r * 0.64, gc.g * 0.64, gc.b * 0.64) if gm.get_shader_parameter("flat_plain") != null \
			and float(gm.get_shader_parameter("flat_plain")) < 0.99 else gc
		if not worn.has(gname):
			order.append(gname)
		worn[gname] = shown.to_html(false)
	if order.size() > 0:
		var lst := []
		for gname in order:
			lst.append([gname.replace("_", " "), worn[gname]])
		d["worn_colours"] = lst
	var fa := FileAccess.open(fn + "_info.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(d))
	fa.close()


## Which way the body faces, flat: the idle's turn of the hips (and chest) from the bind pose.
func _facing() -> Vector3:
	var skel := fig.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return Vector3(0, 0, -1)
	var acc := Vector3.ZERO
	for b in skel.get_bone_count():
		var n := skel.get_bone_name(b).to_lower()
		if n in ["pelvis", "spine_01", "spine_02", "spine_03"]:
			var delta := skel.get_bone_global_pose(b).basis * skel.get_bone_global_rest(b).basis.inverse()
			acc += skel.global_transform.basis * (delta * Vector3(0, 0, 1))
	var d := Vector3(acc.x, 0, acc.z)
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, -1)


## The identification pass (PORTRAITS_ID=1; owner 28 Dec 2026): every garment in one flat, unlit colour (green for
## garments built as one piece, blue for layers on the body, red for the body, black for the rest), so
## tools/garment_check.py knows exactly which pixels are which, instead of guessing from the shaded colours.
func _id_colours() -> void:
	if OS.get_environment("PORTRAITS_ID") == "3":
		_layer_colours()
		return
	for c in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var col := Color(0, 0, 0)
		var nm := String(mi.name)
		if nm.begins_with("garment_") and OS.get_environment("PORTRAITS_ID") == "2":
			# (the second identification image: the garment's own baked shade, unlit, so a shadow meant to be there
			# can be told from a dark mistake)
			var m2 := StandardMaterial3D.new()
			m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m2.vertex_color_use_as_albedo = true
			m2.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m2
			continue
		if nm.begins_with("garment_hair"):
			col = Color(0, 1, 1)                             # (a hairstyle as a layer: its own colour, not a garment's)
		elif nm.begins_with("garment_"):
			col = Color(0, 1, 0)
		elif nm.begins_with("layer_"):
			var lm := mi.get_surface_override_material(0) as ShaderMaterial
			if lm == null:
				lm = mi.material_override as ShaderMaterial
			if lm:                                           # (only where it's drawn)
				var im := ShaderMaterial.new()
				im.shader = load("res://shaders/id_layer.gdshader")
				for p in ["garment_tex", "hide_tex", "hide_on"]:
					im.set_shader_parameter(p, lm.get_shader_parameter(p))
				mi.material_override = im
				continue
			col = Color(0, 0, 1)
		elif nm == "body":
			col = Color(1, 0, 0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m


## The third identification pass (PORTRAITS_ID=3; owner, 30 Dec 2026): every garment its own flat colour, with a
## list of which colour is which and what each is fitted over, so tools/garment_check.py can find any piece showing
## through the one over it, by eye's measure, rolled edges and all.
func _layer_colours() -> void:
	var key := {}
	var gi := 0
	for c in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		var col := Color(0, 0, 0)
		if nm == "body":
			col = Color(1, 0, 0)
		elif nm.begins_with("garment_") and not nm.begins_with("garment_hair"):
			gi += 1
			col = Color8((gi * 53) % 200 + 40, (gi * 97) % 200 + 40, (gi * 151) % 200 + 40)
			var hx := col.to_html(false)
			var wc := ""
			var om := mi.material_override as ShaderMaterial
			if om != null and om.get_shader_parameter("col") != null:
				wc = (om.get_shader_parameter("col") as Color).to_html(false)
			key[hx] = {"name": nm.trim_prefix("garment_"), "under": mi.get_meta("under", []), "worn": wc}
		elif nm.begins_with("garment_hair"):
			col = Color(0, 1, 1)
		if nm.begins_with("garment_") and not nm.begins_with("garment_hair"):
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/id_front.gdshader")
			sm.set_shader_parameter("col", col)
			mi.material_override = sm
			continue
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
	var fh := FileAccess.open("%s/%s_layers.json" % [out, String(names[i]).validate_filename()], FileAccess.WRITE)
	if fh:
		fh.store_string(JSON.stringify(key))
