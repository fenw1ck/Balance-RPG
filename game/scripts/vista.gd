extends Node3D
## The far side of the summer passage (owner, 16 Dec 2026): it opens out on a vista of the eastern
## continent's northern region: the research station, distant mountains, the near tundra turning into
## prairie. An alpaca scampers up a slope away from grazing, and the cut scene is over, revealing the
## snowy slopes and the research station. Esc or Shift skips; Shift at the end goes on.
## The alpaca is built from the owner's photos: a fluffy topknot, a long neck, a shorn body, fluffy legs.

const LENGTH := 16.0           # seconds of cut scene
const KNOLL := Vector3(34, 0, 22)
const STATION := Vector3(330, 0, -10)

var t := 0.0
var done := false
var cam := Camera3D.new()
var alpaca := Node3D.new()
var neck := Node3D.new()
var legs: Array = []
var bars: Array = []
var fade := ColorRect.new()
var caption := Label.new()
var hint := Label.new()
var graze_at := Vector3.ZERO
var flee_to := Vector3.ZERO


static func h(x: float, z: float) -> float:
	# the slope down from the pass, the station's bench, the plain, the northern range, the knoll
	var y := 0.0
	if x < 300.0:
		y = 120.0 * pow(1.0 - clampf(x, -40.0, 300.0) / 300.0, 1.3)
	y += 4.0 * sin(x * 0.03) * cos(z * 0.025) + 2.0 * sin(z * 0.07 + x * 0.01)
	var north := clampf((-z - 700.0) / 600.0, 0.0, 1.0)
	var peaks := absf(sin(x * 0.006 + 0.4)) * 0.6 + absf(sin(x * 0.017 + z * 0.004)) * 0.4
	y += 900.0 * north * north * (0.45 + 0.55 * peaks)
	var k := Vector2(x - KNOLL.x, z - KNOLL.z).length()
	y += 16.0 * exp(-k * k / 500.0)
	return y


static func ground_colour(x: float, z: float, y: float) -> Color:
	var snow := Color("f2f5fb")
	var tundra := Color("6f6a45")
	var prairie := Color("b39d58")
	if y > 420.0 + 60.0 * sin(x * 0.02):     # the range's caps
		return snow
	var k := Vector2(x - KNOLL.x, z - (KNOLL.z - 6.0)).length()
	if k < 24.0:                  # summer has opened the knoll: grass for the alpaca
		return Color("7d8a4a").lerp(snow, clampf((k - 17.0) / 7.0, 0.0, 1.0))
	if x < 250.0 - z * 0.15:
		return snow
	if y > 50.0 and z < -500.0:
		return Color("5a5b63").lerp(Color("8a8b92"), clampf((y - 50.0) / 400.0, 0.0, 1.0))   # the range's rock
	var s := clampf((x - 300.0) / 1800.0 + (z - 50.0) / 1400.0, 0.0, 1.0)
	var c := tundra.lerp(prairie, s)
	return c.lerp(Color("8f8a52"), 0.25 * (0.5 + 0.5 * sin(x * 0.011) * sin(z * 0.013)))   # patches


func _ready() -> void:
	_sky()
	_land()
	_station()
	_alpaca()
	add_child(cam)
	cam.fov = 58
	cam.far = 9000
	_ui()
	advance(0.0)


func _sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6f9ccf")
	sm.sky_horizon_color = Color("d7e3ee")
	sm.ground_horizon_color = Color("d7e3ee")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color("d9e4ef")
	env.fog_density = 0.00022
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -70, 0)
	sun.light_energy = 1.1
	add_child(sun)


func _land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 200
	var x0 := -60.0
	var size := 6000.0
	for i in n:
		for j in n:
			var quad := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for q in quad:
				# finer near the camera: squeeze the grid toward the pass
				var u: float = float(q.x) / n
				var x: float = x0 + size * (0.9 * u * u * u + 0.1 * u)
				var v: float = float(q.y) / n * 2.0 - 1.0     # finer across the middle, where the station is
				var z: float = -100.0 + 3100.0 * (0.8 * v * v * v + 0.2 * v)
				var y: float = h(x, z)
				st.set_color(ground_colour(x, z, y))
				st.add_vertex(Vector3(x, y, z))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


func _mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	return m


func _box(size: Vector3, at: Vector3, c: Color, parent: Node3D, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = _mat(c, glow)
	parent.add_child(mi)
	return mi


func _station() -> void:
	# the Research Station (docs/world.md): about ten domes joined by corridors on the ground, a mast,
	# lit windows. Dead Space-quiet from up here.
	var st := Node3D.new()
	st.position = STATION + Vector3(0, h(STATION.x, STATION.z), 0)
	add_child(st)
	var domes := [Vector3(0, 0, 0), Vector3(26, 0, -8), Vector3(-22, 0, 12), Vector3(8, 0, 28), Vector3(34, 0, 20),
		Vector3(-8, 0, -26), Vector3(-30, 0, -10), Vector3(18, 0, -32), Vector3(48, 0, -2), Vector3(-14, 0, 38)]
	var size := [11.0, 8.0, 8.0, 7.0, 7.0, 6.0, 6.5, 6.0, 5.5, 6.0]
	var links := [[0, 1], [0, 2], [0, 3], [3, 4], [0, 5], [2, 6], [5, 7], [1, 8], [3, 9], [1, 4]]
	for k in domes.size():
		var dm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = size[k]
		sm.height = size[k] * 1.4
		sm.is_hemisphere = true
		sm.radial_segments = 24
		sm.rings = 8
		dm.mesh = sm
		dm.position = domes[k]
		dm.material_override = _mat(Color("e9ecf1") if k % 3 else Color("d9dde4"))
		st.add_child(dm)
		for w in 3:        # a band of lit windows round each dome
			var a := TAU * (w / 3.0 + k * 0.17)
			_box(Vector3(1.6, 0.9, 0.2), domes[k] + Vector3(cos(a), 0, sin(a)) * (size[k] * 0.97) + Vector3(0, 2.0, 0), Color("ffd98a"), st, true)
	for l in links:        # corridors on the ground between them
		var a: Vector3 = domes[l[0]]
		var b: Vector3 = domes[l[1]]
		var mid := (a + b) / 2.0 + Vector3(0, 1.4, 0)
		var c := _box(Vector3(3.0, 2.8, a.distance_to(b)), mid, Color("b9bec8"), st)
		c.look_at_from_position(mid + st.position, b + Vector3(0, 1.4, 0) + st.position, Vector3.UP)
		c.position = mid
	_box(Vector3(0.6, 30, 0.6), Vector3(4, 15, 4), Color("c8cbd2"), st)      # the mast
	_box(Vector3(1.2, 1.2, 1.2), Vector3(4, 30.5, 4), Color("ff5040"), st, true)


func _ellipsoid(r: Vector3, at: Vector3, c: Color, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.scale = r * 2.0
	mi.position = at
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _alpaca() -> void:
	# owner's photos: a shorn tan-brown body, a long neck, a small head under a fluffy topknot,
	# short spear ears, legs left fluffy, a puff of a tail
	var coat := Color("a7703f")
	var fluff := Color("b98250")
	add_child(alpaca)
	_ellipsoid(Vector3(0.62, 0.36, 0.3), Vector3(0, 1.05, 0), coat, alpaca)          # body (x: nose-ward)
	_ellipsoid(Vector3(0.16, 0.2, 0.17), Vector3(-0.62, 1.15, 0), fluff, alpaca)       # the tail's puff
	neck.position = Vector3(0.48, 1.2, 0)
	alpaca.add_child(neck)
	var nk := _ellipsoid(Vector3(0.11, 0.42, 0.11), Vector3(0, 0.38, 0), coat, neck)
	nk.rotation.z = -0.18
	var head := Node3D.new()
	head.position = Vector3(0.1, 0.8, 0)
	neck.add_child(head)
	_ellipsoid(Vector3(0.2, 0.11, 0.1), Vector3(0.1, 0, 0), coat, head)
	_ellipsoid(Vector3(0.07, 0.06, 0.07), Vector3(0.27, -0.02, 0), Color("4a2f20"), head)   # muzzle
	_ellipsoid(Vector3(0.15, 0.13, 0.15), Vector3(0.02, 0.12, 0), fluff, head)            # the topknot
	for s in [-1, 1]:
		var ear := _ellipsoid(Vector3(0.03, 0.09, 0.03), Vector3(-0.04, 0.22, 0.06 * s), coat, head)
		ear.rotation.x = -0.25 * s
	for lp in [Vector3(0.4, 0.8, 0.17), Vector3(0.4, 0.8, -0.17), Vector3(-0.4, 0.8, 0.17), Vector3(-0.4, 0.8, -0.17)]:
		var pivot := Node3D.new()
		pivot.position = lp
		alpaca.add_child(pivot)
		_ellipsoid(Vector3(0.1, 0.42, 0.1), Vector3(0, -0.38, 0), fluff, pivot)       # fluffy legs
		_ellipsoid(Vector3(0.07, 0.05, 0.08), Vector3(0.03, -0.78, 0), Color("3a2a20"), pivot)
		legs.append(pivot)
	graze_at = Vector3(KNOLL.x + 2.0, 0, KNOLL.z - 16.0)
	flee_to = Vector3(KNOLL.x + 1.0, 0, KNOLL.z + 1.0)       # up the knoll and away over its top


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if top else 1.0
		b.anchor_bottom = 0.0 if top else 1.0
		b.offset_bottom = 90 if top else 0
		b.offset_top = 0 if top else -90
		layer.add_child(b)
		bars.append(b)
	fade.color = Color.WHITE
	fade.anchor_right = 1.0
	fade.anchor_bottom = 1.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	caption.anchor_left = 0.5
	caption.anchor_right = 0.5
	caption.anchor_top = 0.08
	caption.offset_left = -400
	caption.offset_right = 400
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	caption.add_theme_constant_override("outline_size", 8)
	layer.add_child(caption)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 0.9
	hint.offset_left = -300
	hint.offset_right = 300
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hint.add_theme_constant_override("outline_size", 6)
	layer.add_child(hint)


static func _ease(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, h(p.x, p.z), p.z)


## The cut scene at time t (tests step it without frames).
func advance(dt: float) -> void:
	t = minf(LENGTH, t + dt)
	# the alpaca: grazing, head down; at 8 s its head comes up; from 9 s it scampers up the knoll
	var run := _ease(9.0, 12.5, t)
	var p := graze_at.lerp(flee_to, run)
	var bound := 0.0
	if t > 9.0 and t < 12.8:
		bound = absf(sin(t * 11.0)) * 0.25
	alpaca.position = _ground(p) + Vector3(0, bound, 0)
	var dir := flee_to - graze_at
	var face := atan2(-dir.z, dir.x) if t > 8.6 else 0.7
	alpaca.rotation.y = face
	alpaca.rotation.z = 0.2 * run * (1.0 - run) * 4.0          # leaning into the climb
	var lift := _ease(7.8, 8.6, t)
	neck.rotation.z = lerpf(-2.5 + 0.08 * sin(t * 2.3), 0.15, lift)   # head down in the grass, then up
	for k in legs.size():
		var swing := 0.0
		if t > 9.0 and t < 12.8:
			swing = 0.7 * sin(t * 11.0 + (0.0 if k < 2 else PI))   # a bounding gait: fronts, then hinds
		(legs[k] as Node3D).rotation.z = swing
	alpaca.visible = t < 13.2
	# the camera: the range to the north, across to the prairie, down to the alpaca, then the reveal
	var eye := Vector3(-30, h(-30, 0) + 4.0, 2)
	var mountains := Vector3(900, 350, -1500)
	var prairie := Vector3(1600, 0, 900)
	var grazer := alpaca.position + Vector3(0, 1.0, 0)
	var station := STATION + Vector3(0, h(STATION.x, STATION.z) + 8.0, 0)
	var look := mountains.lerp(prairie, _ease(0.5, 5.0, t))
	look = look.lerp(grazer, _ease(5.0, 7.5, t))
	look = look.lerp(station + Vector3(-10, -6, 0), _ease(12.6, 15.0, t))
	var fov := lerpf(58.0, 22.0, _ease(5.0, 7.5, t) - _ease(12.0, 14.5, t))
	var near_st := Vector3(170, h(170, -30) + 22.0, -30)      # down the snowy slope toward the station
	var pos := eye.lerp(near_st, _ease(12.6, 16.0, t))
	cam.position = pos
	cam.fov = fov
	if pos.distance_to(look) > 0.1:
		cam.look_at(look, Vector3.UP)
	fade.color.a = 1.0 - _ease(0.0, 1.8, t)
	var bar := 90.0 * (1.0 - _ease(14.0, 15.5, t))
	(bars[0] as ColorRect).offset_bottom = bar
	(bars[1] as ColorRect).offset_top = -bar
	if t < 4.5:
		caption.text = "The eastern continent, the far north" if t > 1.0 else ""
	elif t < 12.0:
		caption.text = ""
	else:
		caption.text = "The Research Station"
	done = t >= LENGTH
	hint.text = "[Shift] go on" if done else "[Esc] skip"


func _process(delta: float) -> void:
	advance(delta)


func skip() -> void:
	advance(LENGTH)


func _unhandled_input(e: InputEvent) -> void:
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		go = e.keycode in [KEY_SHIFT, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]
	elif e is InputEventJoypadButton and e.pressed:
		go = e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]
	elif e is InputEventScreenTouch and e.pressed:
		go = true
	if not go:
		return
	if not done:
		skip()
	else:
		get_tree().change_scene_to_file("res://scenes/station.tscn")   # Bess Friend's camp, by the station
