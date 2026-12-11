extends Node3D
## The first 3D test (docs/roadmap.md: one world, two views). The art engine's own 3D plants, as
## glTF from Art-Assets (art/plants/<id>/gltf/), at true size: the weeping willow with haircap moss
## breaking up the ground round its roots and nasturtiums beyond, as in the engine's willow garden scene,
## and a row of peas. Every model is within its game-model budget (Art-Assets engine/scene.py GAME_RULES). The engine models
## in centimetres and its glTF files carry a 0.01 scale, so they arrive in metres (1 unit = 1 m = 1 tile,
## as in the 2D view) and are placed as they are.
## Open it with ?view=3d. Drag to turn the camera, wheel or pinch to zoom, Esc or Back to leave.

const WILLOW := "res://assets/plants3d/weeping_willow-mature.glb"
const MOSS := "res://assets/plants3d/haircap_moss-mature.glb"
const NASTURTIUM := "res://assets/plants3d/nasturtium-mature.glb"
const PEA := "res://assets/plants3d/pea-mature.glb"

var cam := Camera3D.new()
var yaw := 0.6
var pitch := -0.28
var dist := 18.0
var target := Vector3(0, 3.5, 0)
var dragging := false
var auto_turn := true
var plants := 0  # how many plant models are standing (the test reads this)


func _ready() -> void:
	_environment()
	_ground()
	_place(WILLOW, Vector3.ZERO, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 26:  # moss patches in a broken ring between the roots and the open lawn
		var a := r.randf() * TAU
		var d := r.randf_range(1.2, 4.5)
		_place(MOSS, Vector3(cos(a) * d, 0, sin(a) * d), r.randf() * TAU, r.randf_range(0.8, 1.4))
	for i in 8:  # nasturtiums round the base, beyond the moss (the engine's willow garden)
		var a := i * TAU / 8 + 0.3
		_place(NASTURTIUM, Vector3(cos(a) * 5.4, 0, sin(a) * 5.4), r.randf() * TAU)
	for i in 3:  # a short row of peas on their supports, off to one side
		_place(PEA, Vector3(-6.5 + i * 0.6, 0, 4.0), 0.0)
	_person(Vector3(2.5, 0, 5.5))
	add_child(cam)
	cam.fov = 50
	_update_cam()
	_overlay()


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("6f9fd0")
	mat.sky_horizon_color = Color("d8e6ee")
	mat.ground_horizon_color = Color("8a9a78")
	mat.ground_bottom_color = Color("3f5a2e")
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _ground() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(60, 60)
	m.mesh = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3f5a2e")
	mat.roughness = 1.0
	m.material_override = mat
	add_child(m)
	# a faint 1 m grid near the tree, the same tiles as the 2D view
	var g := ImmediateMesh.new()
	g.surface_begin(Mesh.PRIMITIVE_LINES)
	for k in range(-8, 9):
		g.surface_add_vertex(Vector3(k, 0.01, -8))
		g.surface_add_vertex(Vector3(k, 0.01, 8))
		g.surface_add_vertex(Vector3(-8, 0.01, k))
		g.surface_add_vertex(Vector3(8, 0.01, k))
	g.surface_end()
	var gi := MeshInstance3D.new()
	gi.mesh = g
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1, 0.95, 0.8, 0.18)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gi.material_override = gm
	add_child(gi)


func _place(path: String, at: Vector3, turn: float, size := 1.0) -> void:
	var res = load(path)
	if res == null:
		push_warning("missing model " + path)
		return
	var n: Node3D = res.instantiate()
	n.scale = Vector3.ONE * size
	n.position = at
	n.rotation.y = turn
	_use_vertex_colours(n)
	add_child(n)
	plants += 1


## A 1.7 m figure, for scale.
func _person(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.22
	c.height = 1.7
	m.mesh = c
	m.position = at + Vector3(0, 0.85, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("e0a640")
	m.material_override = mat
	add_child(m)


func _overlay() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var l := Label.new()
	l.text = "3D test: the art engine's weeping willow, haircap moss, nasturtiums and peas at true size (grid: 1 m tiles; the figure is 1.7 m).\nDrag to turn, wheel or pinch to zoom. Esc or Back: the 2D game."
	l.position = Vector2(16, 12)
	l.add_theme_color_override("font_color", Color("fff3d6"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 4)
	ui.add_child(l)
	var b := Button.new()
	b.text = "Back"
	b.custom_minimum_size = Vector2(72, 48)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = Vector2(-96, -72)
	b.pressed.connect(_back)
	ui.add_child(b)


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _update_cam() -> void:
	var dir := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw))
	cam.position = target + dir * dist
	cam.look_at(target, Vector3.UP)


func _process(delta: float) -> void:
	if auto_turn:
		yaw += delta * 0.12
		_update_cam()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_back()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			dragging = e.pressed
			auto_turn = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist = clampf(dist * 0.9, 3.0, 50.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist = clampf(dist * 1.1, 3.0, 50.0)
		_update_cam()
	elif (e is InputEventMouseMotion and dragging) or e is InputEventScreenDrag:
		yaw -= e.relative.x * 0.008
		pitch = clampf(pitch - e.relative.y * 0.006, -1.3, 0.1)
		auto_turn = false
		_update_cam()
	elif e is InputEventMagnifyGesture:
		dist = clampf(dist / e.factor, 3.0, 50.0)
		_update_cam()


## The engine paints its plants in vertex colours (COLOR_0) with plain materials; Godot's import leaves
## them off, so turn them on for every surface.
func _use_vertex_colours(n: Node) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(k)
			var nm: StandardMaterial3D = m.duplicate() if m is StandardMaterial3D else StandardMaterial3D.new()
			nm.vertex_color_use_as_albedo = true
			nm.vertex_color_is_srgb = true
			nm.albedo_color = Color.WHITE
			nm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(k, nm)
