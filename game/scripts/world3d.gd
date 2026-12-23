extends Node3D
## The main world in 3D, first step (owner, 22 Dec 2026: "move the main world to 3D now"). A chunk of the
## 2D world (scripts/chunk_data.gd, unchanged) is built in 3D from the free kits: the ground from its tiles
## and levels, houses and props from KayKit's Medieval Hexagon Pack, trees and rocks from Quaternius, all
## in the shared toon finish (scripts/pack_look.gd). Land sides close with hills and spruce (the long view
## blocked); the sea stays open, the waterfront's reveal. Walk it from Practice ("world3d:<chunk>").
## The 2D world still runs the game; docs/world3d.md lays out the move, step by step.

const TILE := 1.0              # metres per tile
const LEVEL := 0.7             # metres per height level
const KAY := 4.5               # KayKit pieces are a hex tile across: scaled to metres
const WALK := 4.0
const MUSHER := "res://assets/props/musher.glb"

const GROUND := {"sea": "3f7ea6", "sand": "e2cf9a", "grass": "7fa35a", "rise": "6f9050", "lane": "b9a27a",
	"stairs": "a89068", "path": "c2a676", "pier": "8a6a48", "river": "4a8ab0", "stones": "9a968c",
	"bridge": "8a6a48", "rock": "7a7670"}
## Which KayKit building stands for a 2D house, by its name or style.
const HOUSE_FOR := {"grocery": "building_market_blue", "net shed": "building_lumbermill_blue",
	"smithy": "building_blacksmith_blue", "forge": "building_blacksmith_blue", "inn": "building_tavern_blue",
	"tavern": "building_tavern_blue", "mill": "building_watermill_blue", "barn": "building_home_B_blue"}
const PROP_FOR := {"firewood": "resource_lumber", "chest": "crate_B_big", "cauldron": "bucket_water",
	"kindling": "resource_lumber", "campfire": "resource_stone", "iron-ax": "crate_A_small"}

var chunk: ChunkData
var biome := "temperate"
var me: Node3D
var me_anim: AnimationPlayer
var pos := Vector3.ZERO
var facing := 0.0
var cam: Camera3D
var street: Node3D            # Phantom Camera (MIT): follows you, damped, from the land side
var reveal: Node3D            # takes over on the pier: the open sea, the waterfront's chosen reveal
const STREET_OFFSET := Vector3(0, 9.5, 11.5)
var stick: Control = null
var solid := {}                # Vector2i -> true: tiles you can't walk into
var _pieces := {}              # pack path -> {name: Mesh}


func _ready() -> void:
	var m := Practice.take()
	var which := m.trim_prefix("world3d").trim_prefix(":")
	chunk = ChunkData.good_road_waterfront() if which == "" or which == "waterfront" else ChunkData.good_road_inland()
	build(chunk)
	_light()
	_backdrop()
	_you()
	_ui()


# ---------- building a chunk ----------

func build(c: ChunkData) -> void:
	_ground(c)
	for t in c.things:
		_thing(t)


func height(x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= ChunkData.N or y >= ChunkData.N:
		return 0.0
	var k: String = chunk.tiles[y][x]
	if k == "sea" or k == "river":
		return -0.35
	return float(chunk.levels[y][x]) * LEVEL


func _ground(c: ChunkData) -> void:
	# one quad per tile at its level, coloured by kind, and a face down to each lower neighbour (the
	# lane's wall, the shore's edge); the sea is a sheet over the low tiles
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in ChunkData.N:
		for x in ChunkData.N:
			var k: String = c.tiles[y][x]
			var h := height(x, y)
			var col := Color(GROUND.get(k, "7fa35a"))
			col = col.lerp(Color(GROUND["grass"]).darkened(0.1), 0.08 * float((x * 7 + y * 13) % 3))   # a little variety
			_quad(st, Vector3(x, h, y) * Vector3(TILE, 1, TILE), TILE, col)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nh := height(x + d.x, y + d.y)
				if nh < h - 0.01:
					_wall(st, x, y, d, h, nh, col.darkened(0.25))
			if c.tiles[y][x] in ["sea", "river"] or (c.things.any(func(t): return t.blocks and t.kind == "house" and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.d)):
				solid[Vector2i(x, y)] = true
	st.generate_normals()
	var gm := MeshInstance3D.new()
	gm.name = "Ground"
	gm.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	gm.material_override = mat
	add_child(gm)
	var sea := MeshInstance3D.new()          # the sea, out past the chunk too: the open side
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 70)
	sea.mesh = pm
	sea.position = Vector3(16, -0.15, -22)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("3f7ea6")
	sm.roughness = 0.15
	sm.metallic_specular = 0.8
	sea.material_override = sm
	add_child(sea)


func _quad(st: SurfaceTool, at: Vector3, s: float, col: Color) -> void:
	st.set_color(col)
	var a := at
	var b := at + Vector3(s, 0, 0)
	var c2 := at + Vector3(s, 0, s)
	var d := at + Vector3(0, 0, s)
	for v in [a, b, c2, a, c2, d]:
		st.add_vertex(v)


func _wall(st: SurfaceTool, x: int, y: int, d: Vector2i, h: float, nh: float, col: Color) -> void:
	st.set_color(col)
	var p0: Vector3
	var p1: Vector3
	match d:
		Vector2i(1, 0):
			p0 = Vector3(x + 1, 0, y + 1); p1 = Vector3(x + 1, 0, y)
		Vector2i(-1, 0):
			p0 = Vector3(x, 0, y); p1 = Vector3(x, 0, y + 1)
		Vector2i(0, 1):
			p0 = Vector3(x, 0, y + 1); p1 = Vector3(x + 1, 0, y + 1)
		_:
			p0 = Vector3(x + 1, 0, y); p1 = Vector3(x, 0, y)
	p0 *= TILE
	p1 *= TILE
	var a := p0 + Vector3(0, h, 0)
	var b := p1 + Vector3(0, h, 0)
	var c2 := p1 + Vector3(0, nh, 0)
	var e := p0 + Vector3(0, nh, 0)
	for v in [a, b, c2, a, c2, e]:
		st.add_vertex(v)


func piece(path: String, named: String) -> Mesh:
	if not _pieces.has(path):
		var byname := {}
		for m in PackLook.meshes(path, biome):
			byname[(m as Mesh).resource_name] = m
		_pieces[path] = byname
	return _pieces[path].get(named)


func _thing(t: Dictionary) -> void:
	var at := Vector3((t.x + t.w * 0.5) * TILE, height(t.x, t.y), (t.y + t.d * 0.5) * TILE)
	var node: Node3D = null
	match t.kind:
		"house":
			var n := String(t.name)
			var which := "building_home_A_blue" if (t.x + t.y) % 2 == 0 else "building_home_B_blue"
			for key in HOUSE_FOR:
				if n.contains(key) or String(t.get("style", "")) == key:
					which = HOUSE_FOR[key]
			node = _fit(piece(PackLook.HOUSES, which), maxf(t.w, t.d) * TILE * 1.05, 0.0)
			if t.get("damaged", false):
				node.rotation = Vector3(0.04, 0.0, -0.05)     # sagging: the storm's damage (the 2D world patches it)
		"tree":
			node = _mesh(PackLook.meshes(PackLook.PINES, biome)[(t.x + t.y) % 3], float(t.h) / 4.5)
		"fence":
			node = Node3D.new()
			for i in int(t.w):
				var f := _mesh(piece(PackLook.TOWN_PROPS, "fence_wood_straight"), KAY * 0.5)
				f.position = Vector3((i - t.w * 0.5 + 0.5) * TILE, 0, 0)
				f.rotation.y = PI * 0.5             # the kit's fence runs along its depth
				node.add_child(f)
		"crate":
			node = _fit(piece(PackLook.TOWN_PROPS, "crate_A_big"), 0.0, float(t.h))
		"prop":
			node = _fit(piece(PackLook.TOWN_PROPS, PROP_FOR.get(String(t.sprite), "barrel")), 0.0, float(t.h))
		"boat":
			node = _boat()
		"plant":
			var path := "res://assets/plants3d/%s.glb" % t.sprite
			if ResourceLoader.exists(path):
				node = load(path).instantiate()
				node.scale = Vector3.ONE * float(t.h) / 1.5
		"npc":
			node = _npc(String(t.name), float(t.h))
	if node:
		node.position = at
		if t.kind in ["tree", "prop", "crate", "plant"]:      # houses face the lane; the rest turn at random
			node.rotation.y = float((t.x * 31 + t.y * 17) % 628) * 0.01
		node.name = String(t.name).validate_node_name()
		add_child(node)


## A kit piece sized to the 2D thing: to a footprint width (m) or, if that's 0, to a height (m).
func _fit(m: Mesh, width: float, tall: float) -> MeshInstance3D:
	if m == null:
		return _mesh(null, 1.0)
	var box := m.get_aabb()
	var s := width / maxf(maxf(box.size.x, box.size.z), 0.01) if width > 0.0 else tall / maxf(box.size.y, 0.01)
	return _mesh(m, s)


func _mesh(m: Mesh, s: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.scale = Vector3.ONE * s
	return mi


func _boat() -> Node3D:
	var b := Node3D.new()
	var hull := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.6, 3.4)
	hull.mesh = bm
	hull.position.y = 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("7a5236")
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	hull.material_override = mat
	b.add_child(hull)
	return b


## Good Road's people as figures from the character creator's kit. Their looks are proposed (the sheet has
## no looks yet), chosen to fit each one's work on the roster: for the owner to change.
const LOOKS := {
	"Bud Early": {"body": "m_large", "hair_style": "curly_short", "beard": "full", "skin": 4, "hair": 2, "eyes": 2, "clothes": 0, "trousers": 3},
	"Lee Starbeard": {"body": "m_medium", "hair_style": "ponytail", "beard": "full", "skin": 2, "hair": 1, "eyes": 5, "clothes": 1, "trousers": 1},
	"Bon Chance": {"body": "m_thin", "hair_style": "spiked", "beard": "short", "skin": 6, "hair": 0, "eyes": 1, "clothes": 3, "trousers": 0},
	"Quinn Tuple": {"body": "f_thin", "hair_style": "bun", "beard": "none", "skin": 1, "hair": 4, "eyes": 4, "clothes": 4, "trousers": 4},
	"Ida Knot": {"body": "f_large", "hair_style": "braid", "beard": "none", "skin": 5, "hair": 3, "eyes": 3, "clothes": 7, "trousers": 3},
	"Dale Ease": {"body": "m_medium", "hair_style": "straight", "beard": "short", "skin": 3, "hair": 5, "eyes": 0, "clothes": 2, "trousers": 2},
	"Hank O'Hare": {"body": "m_large", "hair_style": "curly", "beard": "none", "skin": 8, "hair": 0, "eyes": 1, "clothes": 6, "trousers": 1},
}
var people := {}               # name -> node, for talking


func _npc(who: String, h: float) -> Node3D:
	# the people stand where the 2D world puts them, when the story has them here (Quests.where)
	var q: Quests = _quests()
	if q and q.where(who) != chunk.piece:
		return null
	var look: Dictionary = Appearance.default_look()
	look.merge(LOOKS.get(who, {}), true)
	look["outfit"] = "goodroad"
	var n := Node3D.new()
	var fig := Appearance.make(look)
	fig.scale = Vector3.ONE * clampf(h / 1.75, 0.9, 1.1)
	n.add_child(fig)
	var l := Label3D.new()
	l.text = who
	l.font_size = 30
	l.outline_size = 8
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = h + 0.35
	n.add_child(l)
	people[who] = n
	return n


func _quests() -> Quests:
	var tree := get_tree()
	if tree and tree.root.has_node("Game"):
		return GameState.g().quests
	return null


# ---------- talking (the 2D world's talk, in 3D) ----------

## Choices the 3D world can play out itself; the rest still need the 2D world's scenes (the boat, the farm).
const HERE := ["", "closer", "likewhat", "reputation"]
var talk: CanvasLayer
var talk_btn: Button


func nearest_person(d := 2.4) -> String:
	var best := ""
	for who in people:
		var n: Node3D = people[who]
		var dist := Vector2(n.position.x - pos.x, n.position.z - pos.z).length()
		if dist < d:
			d = dist
			best = who
	return best


func talk_to(who: String) -> Array:
	var q := _quests()
	if q == null or talk == null or talk.open:
		return []
	var said: Array = q.talk(who)
	var lines: Array = said[0].duplicate()
	var ch: Array = []
	var later := false
	for c in said[1]:
		if String(c[1]) in HERE:
			ch.append(c)
		else:
			later = true
	if later:
		lines.append(["", "(What comes next plays in the 2D world for now: the boat, the farm, the road.)"])
	people[who].look_at(Vector3(pos.x, people[who].position.y, pos.z), Vector3.UP)
	talk.say(lines, ch)
	q.event("talk:" + who)
	return lines


func _chose(e: String) -> void:
	var q := _quests()
	match e:
		"closer":
			talk.say(Quests.CLOSER)
		"likewhat":
			talk.say(Quests.LIKE_WHAT)
		"reputation":
			q.start("Earning our Reputation")
			GameState.g().money += 500


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SHIFT, KEY_E, KEY_SPACE]:
		if talk and talk.open:
			return
		var who := nearest_person()
		if who != "":
			talk_to(who)
			get_viewport().set_input_as_handled()


# ---------- the view: light, and the land sides closed ----------

func _light() -> void:
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("6f9fd6")
	sky.sky_horizon_color = Color("cfe0ee")
	var s := Sky.new()
	s.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.45          # the toon steps need a darker shade side to read
	env.fog_enabled = true
	env.fog_light_color = Color("b9cfe2")
	env.fog_density = 0.005                  # the backdrop softens; the town stays clear
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	FlatteringLight.apply(self, env, sun, 1.0, true)    # the light every 3D scene shares
	env.adjustment_saturation = 1.2
	env.tonemap_exposure = 0.8               # toon light is all-or-nothing: brought down so colours hold
	sun.light_energy = 0.85
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _backdrop() -> void:
	# owner (22 Dec 2026): block the long view. Hills (KayKit) and spruce close the land sides; the sea's
	# side (north, low y) stays open as the waterfront's reveal. The 60: dark hills and spruce; the 30: the
	# lit town and its ground; the 10: the people, the boat, the things to use.
	var centre := Vector3(16, 0, 16)
	PackLook.ring(self, centre, 26.0, 34.0, PI * 0.02, PI * 0.98, biome, 3, 6.0, 12.0, 0.9, 0.55, PI * 0.5)
	var hills := ["hills_A", "hills_B", "hills_C", "mountain_A_grass", "mountain_B_grass"]
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 9:
		var a := lerpf(PI * -0.05, PI * 1.05, float(i) / 8.0)
		var m := piece(PackLook.MOUNTAINS, hills[i % hills.size()])
		if m == null:
			continue
		var h := _mesh(m, r.randf_range(9.0, 13.0))
		h.position = centre + Vector3(cos(a), 0, sin(a)) * r.randf_range(38.0, 44.0) - Vector3(0, 0.5, 0)
		h.rotation.y = r.randf() * TAU
		h.name = "Hill%d" % i
		add_child(h)
	# what the open side reveals (docs/story.md): far over the water, the far shore, and the glow where the
	# explosion was, low on the horizon
	var far := _mesh(piece(PackLook.MOUNTAINS, "hills_B"), 30.0)
	far.name = "FarShore"
	far.position = Vector3(48, -1.5, -150)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("6c7f99")
	far.material_override = fm
	add_child(far)
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	var sm := SphereMesh.new()
	sm.radius = 4.0
	sm.height = 4.0
	glow.mesh = sm
	glow.position = Vector3(6, 0.3, -140)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.0, 0.62, 0.32)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.5, 0.25)
	gm.emission_energy_multiplier = 2.0
	glow.material_override = gm
	add_child(glow)


# ---------- you ----------

func _you() -> void:
	var mp = load(MUSHER)
	me = mp.instantiate() if mp else Node3D.new()
	me.name = "You"
	add_child(me)
	for c in me.find_children("*", "AnimationPlayer", true, false):
		me_anim = c
		for k in ["run", "work"]:
			if me_anim.has_animation(k):
				me_anim.get_animation(k).loop_mode = Animation.LOOP_LINEAR
		break
	pos = Vector3(20.5, height(20, 14), 14.5)      # on the path, by the net sheds, the sea ahead
	facing = 0.0
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 200
	add_child(cam)
	_cameras()
	_place(true, 0.0)


## The camera as two shots blended by Phantom Camera (addons/phantom_camera): the street shot follows you,
## and on the pier a wider shot of the open sea takes over for as long as you stand there (owner, 22 Dec 2026:
## the long view kept for chosen reveals).
func _cameras() -> void:
	var host := PhantomCameraHost.new()
	cam.add_child(host)
	street = PhantomCamera3D.new()
	street.name = "StreetShot"
	add_child(street)
	street.follow_mode = PhantomCamera3D.FollowMode.SIMPLE
	street.follow_target = me
	street.follow_offset = STREET_OFFSET
	street.follow_damping = true
	street.follow_damping_value = Vector3(0.25, 0.25, 0.25)
	street.global_position = pos + STREET_OFFSET
	street.look_at(pos + Vector3(0, 0.8, -2.0))
	street.priority = 10
	reveal = PhantomCamera3D.new()
	reveal.name = "SeaReveal"
	add_child(reveal)
	reveal.global_position = Vector3(18.5, 3.6, 13.0)        # behind you on the pier, the sea ahead
	reveal.look_at(Vector3(22.0, 1.0, -60.0))
	reveal.priority = 0
	var tw = reveal.tween_resource
	if tw:
		tw.duration = 1.4


func on_pier() -> bool:
	var t := Vector2i(floori(pos.x / TILE), floori(pos.z / TILE))
	return t.x >= 0 and t.y >= 0 and t.x < ChunkData.N and t.y < ChunkData.N and String(chunk.tiles[t.y][t.x]) == "pier"


func can_walk(p: Vector3) -> bool:
	var t := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
	if t.x < 0 or t.y < 0 or t.x >= ChunkData.N or t.y >= ChunkData.N or solid.has(t):
		return false
	var here := Vector2i(floori(pos.x / TILE), floori(pos.z / TILE))
	var step := absf(height(t.x, t.y) - height(here.x, here.y))
	return step < LEVEL * 0.6 or chunk.stairs.has(t) or chunk.stairs.has(here)


func input_vector() -> Vector2:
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


func walk(v: Vector2, delta: float) -> void:
	var step := Vector3(v.x, 0, v.y) * WALK * delta
	if step.length() > 0.0:
		for s in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			if can_walk(pos + s):
				pos += s
				break
		facing = lerp_angle(facing, atan2(-v.x, -v.y), clampf(delta * 10.0, 0, 1))
	var t := Vector2i(floori(pos.x / TILE), floori(pos.z / TILE))
	pos.y = lerpf(pos.y, height(t.x, t.y), clampf(delta * 12.0, 0, 1))


func _process(delta: float) -> void:
	var v := input_vector() if not (talk and talk.open) else Vector2.ZERO
	walk(v, delta)
	if me_anim:
		var n := "run" if v.length() > 0.05 else "work"
		if me_anim.has_animation(n) and me_anim.assigned_animation != n:
			me_anim.play(n, 0.25)
		me_anim.speed_scale = 0.55 * v.length() if v.length() > 0.05 else 0.0
	_place(false, delta)
	if talk_btn:
		var who := nearest_person()
		talk_btn.visible = who != "" and not talk.open
		talk_btn.text = "Talk to " + who.get_slice(" ", 0) if who != "" else "Talk"


func _place(snap: bool, delta: float) -> void:
	me.position = pos
	me.rotation.y = facing
	if reveal:
		reveal.priority = 20 if on_pier() else 0
	if street:
		return
	var want := pos + STREET_OFFSET     # without the add-on: a plain follow
	cam.position = want if snap else cam.position.lerp(want, clampf(delta * 5.0, 0, 1))
	cam.look_at(pos + Vector3(0, 0.8, -2.0))


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var l := Label.new()
	l.text = "The main world in 3D (%s). Walk: WASD, arrows or the stick. Talk: Shift or the Talk button." % chunk.piece
	l.position = Vector2(16, 12)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	layer.add_child(l)
	var js = load("res://scripts/joystick.gd")
	if js:
		stick = js.new()
		stick.position = Vector2(30, 0)
		stick.anchor_top = 1.0
		stick.anchor_bottom = 1.0
		stick.offset_top = -170
		layer.add_child(stick)
	talk = preload("res://scripts/dialogue.gd").new()
	add_child(talk)
	talk.chosen.connect(_chose)
	talk_btn = Button.new()
	talk_btn.text = "Talk"
	talk_btn.anchor_left = 1.0
	talk_btn.anchor_right = 1.0
	talk_btn.anchor_top = 1.0
	talk_btn.anchor_bottom = 1.0
	talk_btn.offset_left = -150
	talk_btn.offset_top = -90
	talk_btn.offset_right = -20
	talk_btn.offset_bottom = -30
	talk_btn.visible = false
	talk_btn.pressed.connect(func(): talk_to(nearest_person()))
	layer.add_child(talk_btn)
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
