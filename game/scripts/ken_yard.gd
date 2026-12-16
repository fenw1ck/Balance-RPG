extends Node3D
## Ken's home and shop in Crystal, with his dog yard (owner, 16 Dec 2026).
## In front, between the shop and the home, the circles of the five dogs for sale: walk among them,
## meet each dog, buy it with the starting money (enough for five) and name it from its litter's names,
## by typing, or with the dice (seven names at a time). Behind the home, past the fence, Ken's own team
## of ten, named on a challenging-terrain theme; the gate opens once you are friends with Ken. The tenth,
## Ridge, is very old and follows Ken round the yard.
##
## Keys: WASD or arrows walk (or the on-screen stick), Shift does the thing the prompt names (owner:
## Shift for the Enter actions; Enter works too), Esc closes a panel, or goes back to the game.

const DOG := "res://assets/animals/alaskan_husky-rigged.glb"
const MUSHER := "res://assets/props/musher.glb"
const SPRUCE := "res://assets/props/spruce.glb"
const HOME := Vector3(-9, 0, -4)
const SHOP := Vector3(9, 0, -4)
const FENCE_Z := -12.0
const GATE_HALF := 1.6
const SALE_Z := 6.0
const CHAIN := 1.5
const WALK := 3.2              # the player's walking speed, m/s
const KEN_WALK := 1.1

var cam := Camera3D.new()
var me: Node3D
var me_anim: AnimationPlayer
var pos := Vector3(0, 0, 13)
var facing := PI               # radians about Y; PI faces -Z (into the yard)
var move_in := Vector2.ZERO    # tests set this; otherwise keys and the stick
var ken: Node3D
var ken_anim: AnimationPlayer
var ken_pos := Vector3(7, 0, 1.5)
var ken_way := 0
var ken_wait := 2.0
var ridge := {}
var sale: Array = []           # {node, player, centre, ang, mode, t, label}
var team: Array = []
var chains := MeshInstance3D.new()
var chain_mesh := ImmediateMesh.new()
var gate: Node3D
var gate_open := 0.0
var clock := 0.0
var colours: Dictionary = {}
var variants: Array = []
var near := {}                 # what Shift does here: {kind, i}
var prompt := Label.new()
var hud := Label.new()
var say_label := Label.new()
var say_time := 0.0
var panel := PanelContainer.new()
var panel_body := VBoxContainer.new()
var naming := -1               # the dog being named, or -1
var name_edit := LineEdit.new()
var dice_page := -1
var stick: Control = null


func _ready() -> void:
	Kennel.ensure_loaded()
	Kennel.talked = false
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alaskan_husky.json"))
	colours = data["coat"]["colours"]
	variants = data["coat"]["variants"]
	_environment()
	_ground()
	_buildings()
	_fence()
	_trees()
	_circles()
	_people()
	chains.mesh = chain_mesh
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.25, 0.25, 0.28)
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chains.material_override = cm
	add_child(chains)
	add_child(cam)
	cam.fov = 60
	_ui()
	_place_cam(true)


# ---------- the place ----------

func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("7d8fd8")
	sky.sky_horizon_color = Color("f3c9d9")
	sky.ground_horizon_color = Color("f3c9d9")
	var s := Sky.new()
	s.sky_material = sky
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -35, 0)
	sun.light_color = Color("ffe6cf")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _box(size: Vector3, at: Vector3, col: Color, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = _flat(col)
	parent.add_child(mi)
	return mi


func _ground() -> void:
	var g := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(90, 90)
	g.mesh = p
	g.material_override = _flat(Color("eef0ff"))
	add_child(g)
	for c in [Vector3(0, 0, 6), Vector3(0, 0, -20)]:     # the yards' trodden snow
		var t := MeshInstance3D.new()
		var tp := PlaneMesh.new()
		tp.size = Vector2(22, 9 if c.z > 0 else 14)
		t.mesh = tp
		t.position = c + Vector3(0, 0.01, 0)
		t.material_override = _flat(Color("d9dbef"))
		add_child(t)


func _house(at: Vector3, col: Color, sign: String) -> void:
	# an A-frame like Crystal's street, its gable and door facing the yard
	var h := Node3D.new()
	h.position = at
	add_child(h)
	var walls := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(6, 6.5, 8)
	walls.mesh = pr
	walls.position.y = 3.25
	walls.scale = Vector3(1, 1, 1.02)
	walls.material_override = _flat(col)
	h.add_child(walls)
	var roof := MeshInstance3D.new()
	var rp := PrismMesh.new()
	rp.size = Vector3(6.6, 6.9, 8.4)
	roof.mesh = rp
	roof.position.y = 3.3
	roof.scale = Vector3(1, 1, 0.94)
	roof.material_override = _flat(Color("f6f7ff"))
	h.add_child(roof)
	_box(Vector3(1.2, 2.0, 0.1), Vector3(0, 1.0, 4.1), Color("3a2a1e"), h)
	var l := Label3D.new()
	l.text = sign
	l.font_size = 64
	l.outline_size = 12
	l.modulate = Color("fff3d6")
	l.position = Vector3(0, 2.6, 4.2)
	h.add_child(l)


func _buildings() -> void:
	_house(HOME, Color("2f6fb5"), "Ken's home")
	_house(SHOP, Color("c8302c"), "Ken's Dogs")
	_box(Vector3(3.0, 1.0, 0.8), SHOP + Vector3(0, 0.5, 5.0), Color("8a5a32"))   # the shop's counter
	_booth()


func _booth() -> void:
	# owner: Ken lives near the gate booth to the pass. The road east from the yard runs out to it.
	var road := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(30, 4)
	road.mesh = rp
	road.position = Vector3(27, 0.012, 12)
	road.material_override = _flat(Color("d3d6ea"))
	add_child(road)
	var b := Node3D.new()
	b.position = Vector3(19, 0, 15)
	add_child(b)
	_box(Vector3(2.2, 2.4, 2.2), Vector3(0, 1.2, 0), Color("e8b437"), b)
	_box(Vector3(2.6, 0.25, 2.6), Vector3(0, 2.5, 0), Color("f6f7ff"), b)
	_box(Vector3(1.4, 0.8, 0.06), Vector3(0, 1.5, -1.12), Color("9fd2ff"), b)     # its window
	var arm := _box(Vector3(4.2, 0.14, 0.14), Vector3(2.1, 1.0, -2.6), Color("c8302c"), b)
	arm.name = "Barrier"
	_box(Vector3(0.25, 1.1, 0.25), Vector3(0, 0.55, -2.6), Color("4a4a52"), b)
	var l := Label3D.new()
	l.text = "Summer Passage"
	l.font_size = 48
	l.outline_size = 10
	l.pixel_size = 0.009
	l.position = Vector3(0, 3.1, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.add_child(l)


func _fence() -> void:
	var wood := Color("7a5236")
	for x in range(-18, 19, 3):
		if absf(x) < GATE_HALF:
			continue
		_box(Vector3(0.15, 1.3, 0.15), Vector3(x, 0.65, FENCE_Z), wood)
	for side in [-1.0, 1.0]:
		var span := 18.0 - GATE_HALF
		var cx: float = side * (GATE_HALF + span / 2.0)
		for y in [0.45, 1.05]:
			_box(Vector3(span, 0.1, 0.06), Vector3(cx, y, FENCE_Z), wood)
	gate = Node3D.new()
	gate.position = Vector3(-GATE_HALF, 0, FENCE_Z)       # hinged on the left post
	add_child(gate)
	for y in [0.45, 1.05]:
		_box(Vector3(GATE_HALF * 2.0, 0.1, 0.06), Vector3(GATE_HALF, y, 0), wood, gate)
	for x in [0.1, GATE_HALF * 2.0 - 0.1]:
		_box(Vector3(0.12, 1.2, 0.08), Vector3(x, 0.62, 0), wood, gate)


func _trees() -> void:
	var sp = load(SPRUCE)
	if sp == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(24.0, 38.0)
		var tp := Vector3(cos(a) * r, 0, sin(a) * r * 0.9 - 6.0)
		if absf(tp.x) < 23.0 and tp.z > -32.0:
			continue          # round the edges: none in the yards or between the camera and them
		var t: Node3D = sp.instantiate()
		t.position = tp
		t.scale = Vector3.ONE * rng.randf_range(0.9, 1.5)
		t.rotation.y = rng.randf() * TAU
		add_child(t)


func _doghouse(at: Vector3, face: float) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = face
	add_child(h)
	_box(Vector3(0.9, 0.7, 1.1), Vector3(0, 0.35, 0), Color("9a6a42"), h)
	var roof := MeshInstance3D.new()
	var rp := PrismMesh.new()
	rp.size = Vector3(1.1, 0.45, 1.25)
	roof.mesh = rp
	roof.position.y = 0.92
	roof.material_override = _flat(Color("f6f7ff"))
	h.add_child(roof)
	_box(Vector3(0.4, 0.45, 0.05), Vector3(0, 0.25, 0.56), Color("2a1d14"), h)


func _dog(v: Dictionary, seed: float) -> Dictionary:
	var packed = load(DOG)
	var dog: Node3D = packed.instantiate() if packed else Node3D.new()
	add_child(dog)
	DogLook.dress(dog, v, colours, seed, false)
	var pl: AnimationPlayer = null
	for c in dog.find_children("*", "AnimationPlayer", true, false):
		pl = c
	if pl:
		for g in ["walk", "trot", "walk_limp_hind", "wag", "wag_happy", "breathe"]:
			if pl.has_animation(g):
				pl.get_animation(g).loop_mode = Animation.LOOP_LINEAR
	return {"node": dog, "player": pl, "mode": "sit", "t": randf_range(1.0, 4.0), "ang": randf() * TAU}


func _circle(centre: Vector3, v: Dictionary, seed: float, text: String) -> Dictionary:
	var post := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.07
	cy.bottom_radius = 0.07
	cy.height = 0.9
	post.mesh = cy
	post.position = centre + Vector3(0, 0.45, 0)
	post.material_override = _flat(Color("6b4a30"))
	add_child(post)
	var ring := MeshInstance3D.new()                    # the circle the chain has trodden
	var tr := TorusMesh.new()
	tr.inner_radius = CHAIN - 0.25
	tr.outer_radius = CHAIN + 0.25
	ring.mesh = tr
	ring.scale = Vector3(1, 0.02, 1)
	ring.position = centre + Vector3(0, 0.01, 0)
	ring.material_override = _flat(Color("c9cbe2"))
	add_child(ring)
	_doghouse(centre + Vector3(0, 0, -1.9), 0.0)
	var d := _dog(v, seed)
	d["centre"] = centre
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.outline_size = 10
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = centre + Vector3(0, 1.6, 0)
	add_child(l)
	d["label"] = l
	return d


func _circles() -> void:
	for i in Kennel.for_sale.size():
		var s: Dictionary = Kennel.for_sale[i]
		var d := _circle(Vector3(-8.0 + 4.0 * i, 0, SALE_Z), variants[int(s["coat"]) % variants.size()], 3.3 * i, "")
		d["i"] = i
		sale.append(d)
		_sale_label(i)
	var kt: Array = Kennel.data().get("ken_team", [])
	var k := 0
	for t in kt:
		if t.get("old", false):
			continue
		var row := k / 5
		var col := k % 5
		var d := _circle(Vector3(-8.0 + 4.0 * col, 0, -17.0 - 6.0 * row), variants[int(t["coat"]) % variants.size()], 9.1 + k, t["name"])
		d["name"] = t["name"]
		d["traits"] = t["traits"]
		team.append(d)
		k += 1


func _sale_label(i: int) -> void:
	var s: Dictionary = Kennel.for_sale[i]
	var l: Label3D = sale[i]["label"]
	l.text = "Yours: %s" % s["name"] if s["sold"] else "For sale: %d" % Kennel.PRICE
	l.modulate = Color("bff5c4") if s["sold"] else Color("fff3d6")


func _people() -> void:
	var mp = load(MUSHER)
	me = mp.instantiate() if mp else Node3D.new()
	add_child(me)
	me_anim = _anim(me)
	ken = mp.instantiate() if mp else Node3D.new()
	add_child(ken)
	ken_anim = _anim(ken)
	for c in ken.find_children("*", "MeshInstance3D", true, false):   # Ken: a green kuspuk, tan trim
		var mi := c as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var nm := m.resource_name if m else ""
			if nm == "kuspuk":
				mi.set_surface_override_material(s, _flat(Color("3e6b3a")))
			elif nm == "kuspuk_trim":
				mi.set_surface_override_material(s, _flat(Color("c9a26b")))
	var kl := Label3D.new()
	kl.text = "Ken"
	kl.font_size = 40
	kl.outline_size = 10
	kl.pixel_size = 0.009
	kl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kl.position = Vector3(0, 2.2, 0)
	ken.add_child(kl)
	for t in Kennel.data().get("ken_team", []):
		if t.get("old", false):
			ridge = _dog(variants[int(t["coat"]) % variants.size()], 21.0)
			ridge["name"] = t["name"]
			ridge["pos"] = ken_pos + Vector3(1.2, 0, 1.0)
			ridge["node"].scale = Vector3.ONE * 0.97


func _anim(n: Node) -> AnimationPlayer:
	for c in n.find_children("*", "AnimationPlayer", true, false):
		var a := c as AnimationPlayer
		for k in ["run", "work"]:
			if a.has_animation(k):
				a.get_animation(k).loop_mode = Animation.LOOP_LINEAR
		return a
	return null


# ---------- the HUD and panels ----------

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for l in [prompt, hud, say_label]:
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		layer.add_child(l)
	prompt.add_theme_font_size_override("font_size", 24)
	prompt.add_theme_color_override("font_color", Color("ffe27a"))
	prompt.anchor_left = 0.5
	prompt.anchor_right = 0.5
	prompt.anchor_top = 1.0
	prompt.anchor_bottom = 1.0
	prompt.offset_top = -120
	prompt.offset_left = -400
	prompt.offset_right = 400
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 18)
	say_label.position = Vector2(16, 46)
	say_label.size = Vector2(760, 80)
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
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -220
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.visible = false
	panel.add_child(panel_body)
	panel_body.add_theme_constant_override("separation", 8)
	layer.add_child(panel)
	var js = load("res://scripts/joystick.gd")
	if js:
		stick = js.new()
		stick.position = Vector2(30, 0)
		stick.anchor_top = 1.0
		stick.anchor_bottom = 1.0
		stick.offset_top = -170
		layer.add_child(stick)
	var act := Button.new()                   # touch: the Shift action
	act.text = "Do it"
	act.custom_minimum_size = Vector2(120, 70)
	act.anchor_left = 1.0
	act.anchor_right = 1.0
	act.anchor_top = 1.0
	act.anchor_bottom = 1.0
	act.offset_left = -150
	act.offset_top = -100
	act.pressed.connect(_act)
	layer.add_child(act)


func say(t: String) -> void:
	say_label.text = t
	say_time = 6.0


func _text(t: String, sz := 16, col := Color("f4efe4")) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	panel_body.add_child(l)
	return l


func _button(t: String, f: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(f)
	(parent if parent else panel_body).add_child(b)
	return b


func _clear_panel() -> void:
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		c.queue_free()


func _coat_words(v: Dictionary) -> String:
	return String(v.get("id", "")).replace("_", " ")


## Meeting a dog for sale: its litter, coat, traits, how it takes to you, the price.
func show_dog(i: int) -> void:
	_clear_panel()
	naming = -1
	var s: Dictionary = Kennel.for_sale[i]
	var v: Dictionary = variants[int(s["coat"]) % variants.size()]
	if s["sold"]:
		_text(String(s["name"]), 22, Color("f3d27a"))
		_text("Yours, from the %s litter. It stays in Ken's yard until your team runs." % s["litter"])
	else:
		_text("A dog from the %s litter" % s["litter"], 22, Color("f3d27a"))
		_text("Coat: %s" % _coat_words(v))
	for t in s["traits"]:
		_text("%s: %s" % [t, Kennel.TRAITS.get(t, "")], 15)
	_text("Takes to you: %d of 100" % int(s["affinity"]), 15)
	if not s["sold"]:
		_text("Price %d. You have %d." % [Kennel.PRICE, Kennel.money], 16, Color("bff5c4") if Kennel.money >= Kennel.PRICE else Color("ff9b8a"))
		var b := _button("Buy and name it (Shift)", func(): start_naming(i))
		b.disabled = not Kennel.can_buy(i)
	_button("Close (Esc)", close_panel)
	panel.visible = true


## Naming a bought dog (owner): its litter's names, a typed name, or the dice (seven at a time).
func start_naming(i: int) -> void:
	if not Kennel.can_buy(i):
		return
	_clear_panel()
	naming = i
	var s: Dictionary = Kennel.for_sale[i]
	_text("Name your dog", 22, Color("f3d27a"))
	_text("From the %s litter:" % s["litter"], 15)
	var row := HFlowContainer.new()
	panel_body.add_child(row)
	for n in Kennel.litter_names(s["litter"]):
		_button(n, func(): name_edit.text = n, row)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "or type a name"
	name_edit.custom_minimum_size = Vector2(0, 36)
	name_edit.text_submitted.connect(func(_t): confirm_name())
	panel_body.add_child(name_edit)
	var dice_row := HBoxContainer.new()
	panel_body.add_child(dice_row)
	var dice := _button("  Roll for 7 more names", roll_dice, dice_row)
	dice.icon = _die_icon()
	dice.name = "Dice"
	var names_row := HFlowContainer.new()
	names_row.name = "DiceNames"
	panel_body.add_child(names_row)
	var err := _text("", 14, Color("ff9b8a"))
	err.name = "Problem"
	var ok_row := HBoxContainer.new()
	panel_body.add_child(ok_row)
	_button("Name it (Enter)", confirm_name, ok_row)
	_button("Back (Esc)", func(): show_dog(i), ok_row)
	panel.visible = true
	name_edit.grab_focus.call_deferred()


func roll_dice() -> void:
	dice_page += 1
	var row := panel_body.get_node_or_null("DiceNames")
	if row == null:
		return
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for n in Kennel.dice(dice_page):
		_button(n, func(): name_edit.text = n, row)


func confirm_name() -> String:
	if naming < 0:
		return "not naming"
	var why := Kennel.buy(naming, name_edit.text)
	if why != "":
		var p := panel_body.get_node_or_null("Problem") as Label
		if p:
			p.text = why
		return why
	var i := naming
	_sale_label(i)
	say("%s is yours. Ken: \"Good choice. %s will settle in fine.\"" % [Kennel.for_sale[i]["name"], Kennel.for_sale[i]["name"]])
	close_panel()
	return ""


func close_panel() -> void:
	panel.visible = false
	naming = -1


func _die_icon() -> ImageTexture:
	# a white die showing five, drawn once
	var n := 26
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in n:
		for x in n:
			var dx := maxf(0.0, absf(x - 12.5) - 9.0)
			var dy := maxf(0.0, absf(y - 12.5) - 9.0)
			if dx * dx + dy * dy <= 9.0:
				img.set_pixel(x, y, Color("fbf6ea"))
	for p in [Vector2(7, 7), Vector2(18, 7), Vector2(12.5, 12.5), Vector2(7, 18), Vector2(18, 18)]:
		for y in n:
			for x in n:
				if Vector2(x, y).distance_to(p) <= 2.3:
					img.set_pixel(x, y, Color("1d1a2e"))
	return ImageTexture.create_from_image(img)


# ---------- what Shift does ----------

func _find_near() -> Dictionary:
	if pos.distance_to(SHOP + Vector3(0, 0, 5.6)) < 1.6:   # standing at the counter: the team, even with Ken by
		return {"kind": "counter"}
	if pos.distance_to(ken_pos) < 2.6:
		return {"kind": "ken"}
	for d in sale:
		if pos.distance_to(d["centre"]) < CHAIN + 1.3:
			return {"kind": "sale", "i": d["i"]}
	for k in team.size():
		if pos.distance_to(team[k]["centre"]) < CHAIN + 1.3:
			return {"kind": "team", "i": k}
	if not ridge.is_empty() and pos.distance_to(ridge["pos"]) < 1.8:
		return {"kind": "ridge"}
	if gate_open < 0.5 and absf(pos.z - FENCE_Z) < 2.2 and absf(pos.x) < 3.0:
		return {"kind": "gate"}
	return {}


func _prompt_text() -> String:
	match near.get("kind", ""):
		"ken":
			return "[Shift] talk to Ken"
		"counter":
			return "[Shift] choose your team for a run (at the shop counter)"
		"sale":
			var s: Dictionary = Kennel.for_sale[near["i"]]
			return "[Shift] see %s" % s["name"] if s["sold"] else "[Shift] meet the dog from the %s litter" % s["litter"]
		"team":
			return "[Shift] pat %s" % team[near["i"]]["name"]
		"ridge":
			return "[Shift] pat %s" % ridge["name"]
		"gate":
			return "Ken's team is behind this gate. Get to know Ken: run courses with your team (%d of %d hearts)." % [Kennel.hearts(), Kennel.FRIENDS / 10]
	return ""


func _act() -> void:
	if panel.visible:
		if naming >= 0:
			confirm_name()
		else:
			for c in panel_body.get_children():   # Shift on a dog's panel: Buy and name it
				if c is Button and (c as Button).text.begins_with("Buy") and not (c as Button).disabled:
					(c as Button).pressed.emit()
					return
		return
	match near.get("kind", ""):
		"ken":
			talk_ken()
		"counter":
			show_team()
		"sale":
			show_dog(near["i"])
		"team":
			var d: Dictionary = team[near["i"]]
			say("You pat %s (%s). Ken: \"%s\"" % [d["name"], ", ".join(d["traits"]), _ken_on(d["name"])])
			d["mode"] = "wag"
			d["t"] = 3.0
		"ridge":
			say("You pat Ridge. His muzzle is white; he leans his whole weight on your knees. Ken: \"He ran lead for me for eleven years.\"")


## Your team for a run (owner: positions chosen in Ken's yard): eight places, lead pair to wheel pair,
## from your bought dogs and Crystal's team. Then run the course with them.
const PLACES := ["Lead, left", "Lead, right", "Swing, left", "Swing, right", "Team, left", "Team, right",
	"Wheel, left", "Wheel, right"]
var team_pick: Array = []


func team_choices() -> Array:
	var out: Array = []
	for d in Kennel.dogs:
		out.append(d["name"])
	for n in Kennel.data().get("tutorial_team", []):
		out.append(n)
	return out


func default_team() -> Array:
	# course order: 0-1 wheel ... 6-7 lead; your dogs first into the places, Crystal's team after
	var mine: Array = Kennel.dogs.map(func(d): return d["name"])
	var t: Array = Kennel.data().get("tutorial_team", []).duplicate()
	var k := 0
	for i in [6, 7, 4, 5, 2, 3, 0, 1]:
		if k < mine.size():
			t[i] = mine[k]
			k += 1
	return t


func show_team() -> void:
	_clear_panel()
	naming = -1
	team_pick = Kennel.team.duplicate() if Kennel.team.size() == 8 else default_team()
	_text("Your team for a run", 22, Color("f3d27a"))
	_text("Pick a dog for each place. Your own dogs, and Crystal's team to fill the rest.", 14)
	var choices := team_choices()
	var grid := GridContainer.new()
	grid.columns = 2
	panel_body.add_child(grid)
	for row in 8:
		var ci: int = [6, 7, 4, 5, 2, 3, 0, 1][row]      # shown lead first
		var l := Label.new()
		l.text = PLACES[row]
		l.custom_minimum_size = Vector2(130, 0)
		grid.add_child(l)
		var ob := OptionButton.new()
		for n in choices:
			ob.add_item(n)
		ob.select(maxi(0, choices.find(team_pick[ci])))
		ob.item_selected.connect(func(k): team_pick[ci] = choices[k])
		ob.name = "Place%d" % ci
		grid.add_child(ob)
	var err := _text("", 14, Color("ff9b8a"))
	err.name = "Problem"
	var row2 := HBoxContainer.new()
	panel_body.add_child(row2)
	_button("Run the course with this team", run_team, row2)
	_button("Close (Esc)", close_panel, row2)
	panel.visible = true


func run_team() -> String:
	var seen := {}
	for n in team_pick:
		if seen.has(n):
			var p := panel_body.get_node_or_null("Problem") as Label
			if p:
				p.text = "%s is in two places." % n
			return "twice"
		seen[n] = true
	Kennel.team = team_pick.duplicate()
	Kennel.save()
	Practice.start(get_tree(), "sled:team")
	return ""


func _ken_on(n: String) -> String:
	return {"Switch": "My lead. Knows every fork from here to the passage.",
		"Back": "Switch's sister. Steady as a post.",
		"White": "Never minds a whiteout. Keeps the line.",
		"Out": "Would run all day if I let her.",
		"Over": "Keeps the peace in the middle.",
		"Flow": "Everybody's friend.",
		"Rock": "Wheel dog. Hauls like a truck.",
		"Slide": "Rock's brother. Strong as he is.",
		"Crag": "The spare. Too much energy for his own good."}.get(n, "A good dog.")


func talk_ken() -> void:
	if not Kennel.talk():
		say("Ken: \"Come back after a run. Tell me how the dogs did.\"")
		return
	var lines := [
		"Ken: \"Five for sale out front. Meet them. Pick the ones that pick you.\"",
		"Ken: \"Booties on the ice, always. Feet are everything.\"",
		"Ken: \"A dog that eats is a dog that runs. Meat and fat, and water in the food.\"",
		"Ken: \"You're getting the hang of it. Stay for tea next time.\"",
	]
	var line: String = lines[clampi(Kennel.hearts() - 1, 0, lines.size() - 1)]
	if Kennel.friends():
		line = "Ken: \"You're all right. Come round the back and meet my team. Ridge'll show you the way.\""
	say("%s (%d of %d hearts to his team: +1 for a new course run, half for a rerun)" % [line, Kennel.hearts(), Kennel.FRIENDS / 10])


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
	for h in [HOME, SHOP]:
		if absf(p.x - h.x) < 3.4 and absf(p.z - h.z) < 4.4:
			return true
	if absf(p.z - FENCE_Z) < 0.35 and absf(p.x) <= 18.5:
		if absf(p.x) > GATE_HALF - 0.2 or gate_open < 0.8:
			return true
	return absf(p.x) > 21.0 or p.z > 18.0 or p.z < -30.0


func _process(delta: float) -> void:
	clock += delta
	gate_open = move_toward(gate_open, 1.0 if Kennel.friends() else 0.0, delta)
	gate.rotation.y = -gate_open * 1.7
	var v := _input_vector() if not panel.visible else Vector2.ZERO
	var step := Vector3(v.x, 0, v.y) * WALK * delta
	if step.length() > 0.0:
		for s in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:   # slide along walls
			if not _blocked(pos + s):
				pos += s
				break
		facing = lerp_angle(facing, atan2(-v.x, -v.y), clampf(delta * 10.0, 0, 1))
	me.position = pos
	me.rotation.y = facing
	_play(me_anim, "run" if v.length() > 0.05 else "work", 0.55 * v.length() if v.length() > 0.05 else 0.0)
	_ken(delta)
	_dogs(delta)
	near = _find_near()
	prompt.text = _prompt_text() if not panel.visible else ""
	hud.text = "Money %d   Your dogs %d   Ken %s" % [Kennel.money, Kennel.dogs.size(), "♥".repeat(Kennel.hearts()) if Kennel.hearts() > 0 else "(not met)"]
	say_time = maxf(0.0, say_time - delta)
	say_label.visible = say_time > 0.0
	_place_cam(false)


func _play(a: AnimationPlayer, n: String, speed: float) -> void:
	if a == null or not a.has_animation(n):
		return
	if a.assigned_animation != n:
		a.play(n, 0.25)
	a.speed_scale = speed


func _ken_route() -> Array:
	var r := [Vector3(7, 0, 1.6), Vector3(4, 0, 9.5), Vector3(-4, 0, 9.5), Vector3(-7, 0, 1.6)]
	if Kennel.friends():
		r += [Vector3(0, 0, -9.5), Vector3(-6, 0, -20), Vector3(6, 0, -20), Vector3(0, 0, -9.5)]
	return r


func _ken(delta: float) -> void:
	var route := _ken_route()
	ken_way %= route.size()
	var goal: Vector3 = route[ken_way]
	var talking := pos.distance_to(ken_pos) < 2.6
	if ken_wait > 0.0 or talking:
		ken_wait -= delta
		_play(ken_anim, "work", 0.4)
		if talking:      # Ken turns to the player
			ken.rotation.y = lerp_angle(ken.rotation.y, atan2(-(pos.x - ken_pos.x), -(pos.z - ken_pos.z)), clampf(delta * 5.0, 0, 1))
	else:
		var to := goal - ken_pos
		if to.length() < 0.2:
			ken_way = (ken_way + 1) % route.size()
			ken_wait = randf_range(2.0, 5.0)
		else:
			ken_pos += to.normalized() * minf(KEN_WALK * delta, to.length())
			ken.rotation.y = lerp_angle(ken.rotation.y, atan2(-to.x, -to.z), clampf(delta * 6.0, 0, 1))
			_play(ken_anim, "run", 0.32)
	ken.position = ken_pos
	# Ridge, very old, follows Ken: a stiff, slow walk, then down in the snow when Ken stops
	if ridge.is_empty():
		return
	var back := ken_pos - Vector3(sin(ken.rotation.y + PI), 0, cos(ken.rotation.y + PI)) * 1.5 + Vector3(0.6, 0, 0)
	var rp: Vector3 = ridge["pos"]
	var to_r := back - rp
	var pl: AnimationPlayer = ridge["player"]
	var node: Node3D = ridge["node"]
	if to_r.length() > 0.6:
		rp += to_r.normalized() * minf(0.95 * delta * clampf(to_r.length(), 0.6, 1.4), to_r.length())
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-to_r.x, -to_r.z), clampf(delta * 4.0, 0, 1))
		_play(pl, "walk_limp_hind", 0.6)
		ridge["still"] = 0.0
	else:
		ridge["still"] = float(ridge.get("still", 0.0)) + delta
		_play(pl, "pose_lie_straight" if ridge["still"] > 3.0 else "pose_sit_straight", 1.0)
	ridge["pos"] = rp
	node.position = rp


func _dogs(delta: float) -> void:
	chain_mesh.clear_surfaces()
	chain_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for d in sale + team:
		var c: Vector3 = d["centre"]
		var node: Node3D = d["node"]
		var pl: AnimationPlayer = d["player"]
		var near_me := pos.distance_to(c) < 4.0
		d["t"] = float(d["t"]) - delta
		if near_me and d["mode"] != "wag":       # a dog comes to the end of its chain to meet you
			d["mode"] = "greet"
		elif not near_me and d["mode"] == "greet":
			d["mode"] = "sit"
			d["t"] = 2.0
		elif d["t"] <= 0.0:
			d["mode"] = ["sit", "walk", "lie", "walk"][randi() % 4]
			d["t"] = randf_range(3.0, 7.0)
		var at: Vector3
		match d["mode"]:
			"greet", "wag":
				var to := pos - c
				var a := atan2(to.z, to.x)
				d["ang"] = lerp_angle(float(d["ang"]), a, clampf(delta * 3.0, 0, 1))
				at = c + Vector3(cos(d["ang"]), 0, sin(d["ang"])) * (CHAIN - 0.1)
				node.rotation.y = atan2(-(pos.x - at.x), -(pos.z - at.z))   # models face -Z
				var aff := 60
				if d.has("i"):
					aff = int(Kennel.for_sale[d["i"]]["affinity"])
				_play(pl, "wag_happy" if aff >= 50 or d["mode"] == "wag" else "wag", 1.0)
				if d["mode"] == "wag" and d["t"] <= 0.0:
					d["mode"] = "sit"
			"walk":
				d["ang"] = float(d["ang"]) + delta * 0.8
				at = c + Vector3(cos(d["ang"]), 0, sin(d["ang"])) * (CHAIN - 0.15)
				node.rotation.y = atan2(sin(d["ang"]), -cos(d["ang"]))
				_play(pl, "walk", 0.9)
			_:
				at = c + Vector3(cos(d["ang"]), 0, sin(d["ang"])) * 0.9
				_play(pl, "pose_lie_straight" if d["mode"] == "lie" else "pose_sit_straight", 1.0)
		node.position = at
		chain_mesh.surface_add_vertex(c + Vector3(0, 0.85, 0))
		chain_mesh.surface_add_vertex(at + Vector3(0, 0.42, 0) - node.global_basis.z * 0.45)
	chain_mesh.surface_end()


func _place_cam(snap: bool) -> void:
	var want := pos + Vector3(0, 3.6, 6.2)
	cam.position = want if snap else cam.position.lerp(want, 0.08)
	cam.look_at(pos + Vector3(0, 0.9, -2.5), Vector3.UP)


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_SHIFT, KEY_ENTER, KEY_KP_ENTER:
			if naming >= 0 and e.keycode == KEY_SHIFT:
				return            # typing a name: Shift makes capitals
			_act()
		KEY_ESCAPE:
			if naming >= 0:
				show_dog(naming)
			elif panel.visible:
				close_panel()
			else:
				get_tree().change_scene_to_file("res://scenes/main.tscn")
