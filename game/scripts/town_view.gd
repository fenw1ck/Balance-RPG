extends Node3D
## A town that isn't on the world map yet (the eastern continent is still to come), shown on its own to look
## round (Practice: "view:bird", "view:tidal", "view:basket"): drag or use the arrow keys to turn, the mouse wheel
## or +/- to come closer. Built by Bird3D, Tidal3D and Basket3D from the owner's notes.

var cam: Camera3D
var yaw := 0.35
var pitch := 0.32
var dist := 62.0
var focus := Vector3(-2, 11, 4)
var spin := true
const TOWNS := {
	"bird": {"title": "Bird", "focus": Vector3(-2, 11, 4), "dist": 62.0,
		"people": [["a fisher at the fish shop", Vector3(-1.0, 1.25, 6.3), 0.0], ["a climber on the face", Vector3(-11.0, 8.6, 0.45), PI],
			["a neighbour on her ledge", Vector3(12.0, 12.0, 1.2), 0.3], ["a walker on the moor", Vector3(0.0, 24.45, -3.0), 0.6]]},
	"tidal": {"title": "Tidal", "focus": Vector3(0, 6, 0), "dist": 70.0,
		"people": [["a swimmer on the landing", Vector3(1.0, 3.12, -12.0), 0.4], ["someone in linen on the boardwalk", Vector3(0.4, 3.1, -30.0), PI],
			["a clammer on the mud", Vector3(10.0, 0.6, 4.0), 0.9], ["a neighbour on her deck", Vector3(-2.0, 10.5, 0.0), 1.2]]},
	"basket": {"title": "Basket", "focus": Vector3(0, 3, -5), "dist": 48.0,
		"people": [["a shopkeeper on the boardwalk", Vector3(-4.4, 0.3, -12.0), PI * 0.5], ["a rider by the rail", Vector3(-1.0, 0, -8.0), 0.0],
			["a neighbour on the porch", Vector3(-12.0, 0.7, 14.0), -PI * 0.5]]},
}
var which := "bird"


func _ready() -> void:
	which = Practice.take().trim_prefix("view:")
	if not TOWNS.has(which):
		which = "bird"
	var cfg: Dictionary = TOWNS[which]
	focus = cfg.focus
	dist = cfg.dist
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("6f9fd6")
	sky.sky_horizon_color = Color("d6e4ee")
	var s := Sky.new()
	s.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, -30, 0)
	add_child(sun)
	FlatteringLight.apply(self, env, sun, 1.0, true)
	match which:
		"tidal":
			add_child(Tidal3D.town())
		"basket":
			add_child(Basket3D.town())
		_:
			add_child(Bird3D.town())
	for p in cfg.people:
		var fig := Appearance.make(Appearance.default_look())
		var k := String(p[0]).length()
		match which:
			"tidal":
				Tidal3D.dress(fig, k)
			"basket":
				Basket3D.dress(fig, k)
			_:
				Bird3D.dress(fig, k)
		fig.position = p[1]
		fig.rotation.y = p[2]
		fig.name = String(p[0]).validate_node_name()
		add_child(fig)
	cam = Camera3D.new()
	cam.far = 600.0
	add_child(cam)
	_place_cam()
	var layer := CanvasLayer.new()
	add_child(layer)
	var l := Label.new()
	l.text = "%s (not on the map yet). Drag or arrows: turn. Wheel or +/-: closer." % cfg.title
	l.position = Vector2(16, 12)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	layer.add_child(l)
	var back := Button.new()
	back.text = "Back"
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.offset_left = -110
	back.offset_top = 12
	back.offset_right = -14
	back.custom_minimum_size = Vector2(90, 48)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	layer.add_child(back)


func _place_cam() -> void:
	cam.position = focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.look_at(focus)


func _process(delta: float) -> void:
	var turn := Input.get_axis("ui_left", "ui_right")
	var tilt := Input.get_axis("ui_down", "ui_up")
	if turn != 0.0 or tilt != 0.0:
		spin = false
	yaw += (turn * 1.2 + (0.05 if spin else 0.0)) * delta
	yaw = clampf(yaw, -1.3, 1.3) if not spin else (yaw if yaw < 1.1 else -1.1)
	pitch = clampf(pitch + tilt * 0.8 * delta, 0.05, 1.2)
	_place_cam()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		spin = false
		yaw = clampf(yaw - e.relative.x * 0.005, -1.3, 1.3)
		pitch = clampf(pitch + e.relative.y * 0.004, 0.05, 1.2)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(14.0, dist * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(120.0, dist * 1.1)
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_EQUAL or e.keycode == KEY_KP_ADD:
			dist = maxf(14.0, dist * 0.9)
		elif e.keycode == KEY_MINUS or e.keycode == KEY_KP_SUBTRACT:
			dist = minf(120.0, dist * 1.1)
