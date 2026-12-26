extends Node3D
## The main world in 3D (owner, 22 Dec 2026: "move the main world to 3D now"; "let's finish the 3D transfer").
## The whole world of the 2D game (scripts/world.gd: Good Road, the road to the Capital, the towns, the roads
## on to Cotyledon, Acorn, Ruby and Crystal) is built in 3D around you, a chunk at a time as you walk, from the
## same data: the ground from its tiles and levels, houses and props from KayKit's Medieval Hexagon Pack,
## trees and rocks from Quaternius, all in the shared toon finish (scripts/pack_look.gd). Walking follows
## the 2D world's rules (World.can_step: stairs, water, anything solid). The world's edges are closed by hills
## and spruce, a valley the road winds down (the long view blocked); the sea stays open, Good Road's reveal.
## docs/world3d.md lays out the move, step by step.

const TILE := 1.0              # metres per tile
const A3 := preload("res://scripts/acorn3d.gd")   # the shared toon pieces
const LEVEL := 0.7             # metres per height level
const KAY := 4.5               # KayKit pieces are a hex tile across: scaled to metres
const WALK := 4.0
const MUSHER := "res://assets/props/musher.glb"

const GROUND := {"turf": "86a454", "prairie": "a4a05a", "boardwalk": "8a6a48", "dock": "8a8278", "alley": "b8aa8c", "mud": "6f5f44",
	"snow": "eef3f6", "ice": "bcdcea", "sea": "3f7ea6", "sand": "e2cf9a", "grass": "7fa35a", "rise": "6f9050", "lane": "b9a27a",
	"stairs": "a89068", "path": "c2a676", "pier": "8a6a48", "river": "4a8ab0", "stones": "9a968c",
	"bridge": "8a6a48", "rock": "7a7670", "cave": "3a332d", "pave": "cdbfa6", "plaza": "dcc69a", "ledge": "5e544a", "gravel": "8a7f72"}
## Which KayKit building stands for a 2D house, by its name or style.
const HOUSE_FOR := {"grocery": "building_market_blue", "net shed": "building_lumbermill_blue",
	"smithy": "building_blacksmith_blue", "forge": "building_blacksmith_blue", "inn": "building_tavern_blue",
	"tavern": "building_tavern_blue", "mill": "building_watermill_blue", "barn": "building_home_B_blue"}
const PROP_FOR := {"firewood": "resource_lumber", "chest": "crate_B_big", "cauldron": "bucket_water",
	"kindling": "resource_lumber", "campfire": "resource_stone", "iron-ax": "crate_A_small"}

var world := World.new()     # the main scene hands its own world over when the game is played in 3D
var embedded := false        # true inside the main game: it moves you, talks, saves; this only shows the world
var host: Node = null         # the main game (its crops, its day, its fishing), when embedded
var chunk: ChunkData          # the chunk you are in
var here := Vector2i(1 << 20, 0)
var built := {}               # chunk -> its Node3D
const KEEP := 1               # chunks built around you: 3 by 3
var biome := "temperate"
var me: Node3D
var me_anim: AnimationPlayer
var pos := Vector3.ZERO
var facing := 0.0
var cam: Camera3D
var street: Node3D            # Phantom Camera (MIT): follows you, damped, from the land side
var reveal: Node3D            # takes over on the pier: the open sea, the waterfront's chosen reveal
const STREET_OFFSET := Vector3(0, 11.0, 8.5)      # steep enough that houses rarely stand between you and it
var stick: Control = null
var _pieces := {}              # pack path -> {name: Mesh}


func _ready() -> void:
	if embedded:                 # the main game's view (scripts/main.gd): it gives the place, the time and you
		_light()
		_sea()
		_reveal_props()
		stream(true)
		_you()
		return
	var m := Practice.take()
	var which := m.trim_prefix("world3d").trim_prefix(":")
	var start := Vector3(20.5, 0, 14.5)                          # the waterfront, by the net sheds
	if which == "inland":
		start = Vector3(16.5, 0, ChunkData.N + 18.5)
	elif which.begins_with("town:"):
		var c: Vector2i = world.towns.get(which.trim_prefix("town:"), Vector2i.ZERO)
		start = Vector3(c.x * ChunkData.N + ChunkData.PATH_X + 0.5, 0, c.y * ChunkData.N + 16.5)
	pos = start
	_light()
	_sea()
	_reveal_props()
	stream(true)
	_you()
	_ui()


# ---------- building a chunk ----------

## Build the chunks around you and let the far ones go (the 2D world's data, built in 3D).
func stream(force := false) -> void:
	var c := world.chunk_of(floori(pos.x / TILE), floori(pos.z / TILE))
	if c == here and not force:
		return
	here = c
	chunk = world.get_chunk(c)
	var want := []
	for dy in range(-KEEP, KEEP + 1):
		for dx in range(-KEEP, KEEP + 1):
			want.append(c + Vector2i(dx, dy))
	for k in built.keys():
		if not want.has(k):
			built[k].queue_free()
			built.erase(k)
			for who in people.keys():
				if not is_instance_valid(people[who]) or (people[who] as Node).is_queued_for_deletion():
					people.erase(who)
	queue = []
	for k in want:
		if not built.has(k) and world.get_chunk(k) != null:
			if k == c or force:
				built[k] = build_chunk(k)      # where you stand: at once
			else:
				queue.append(k)                # the rest a chunk a frame (no hitch as you cross)
	world.forget_far(want + built.keys() + queue)


var queue: Array = []


## Build again what is around you (the main game changed the land: a crop planted, the road mended).
func rebuild() -> void:
	if not is_inside_tree():
		return
	for k in built.keys():
		built[k].queue_free()
	built.clear()
	people.clear()
	houses.clear()
	stream(true)


func build_next() -> void:
	if queue.is_empty():
		return
	var k: Vector2i = queue.pop_front()
	if not built.has(k) and world.get_chunk(k) != null:
		built[k] = build_chunk(k)


func build_all() -> void:
	while not queue.is_empty():
		build_next()


func build_chunk(c: Vector2i) -> Node3D:
	var cd: ChunkData = world.get_chunk(c)
	var node := Node3D.new()
	node.name = "Chunk_%d_%d" % [c.x, c.y]
	node.position = Vector3(c.x * ChunkData.N, 0, c.y * ChunkData.N) * TILE
	add_child(node)
	_ground(node, c)
	for t in cd.things:
		_thing(node, c, cd, t)
	_wild(node, cd)
	_crops(node, c)
	if cd.piece == "town: Acorn":       # the canopy town (owner's notes, 22 Dec 2026)
		Acorn3D.build(self, node, c, cd)
	if cd.piece == "town: Ruby":        # the cone (owner's notes, 22 Dec 2026)
		Ruby3D.build(self, node, c, cd)
	if cd.piece == "town: Cotyledon":   # the hanging-garden town (owner's notes, 22 Dec 2026)
		Cotyledon3D.build(self, node, c, cd)
	if cd.piece == "town: Capital":     # the hill city (owner's notes, 19 Dec 2026)
		Capital3D.build(self, node, c, cd)
	if cd.piece == "town: Crystal":     # A-frames on the flood wall (owner's notes, 10 Dec 2026)
		Crystal3D.build(self, node, c, cd)
	if cd.piece.begins_with("Good Road"):   # the run-down fishing village (owner's notes, 10 Dec 2026)
		GoodRoad3D.build(self, node, c, cd)
	# the eastern continent and the islands (owner, 23 Dec 2026: on the map now)
	match cd.piece:
		"town: Bird":
			Bird3D.build(self, node, c, cd)
		"town: Coldspot":
			Coldspot3D.build(self, node, c, cd)
		"the passage ice":
			node.add_child(Coldspot3D.ice_walls(cd, 3.0, 7.0))
		"town: Research Station":
			Station3D.build(self, node, c, cd)
		"town: Pirate's Cove":
			Cove3D.build(self, node, c, cd)
	_edges(node, c)
	return node


## Height in metres of a tile anywhere in the world.
func height(x: int, y: int) -> float:
	var k := world.kind(x, y)
	if k == "sea" or k == "river":
		return -0.35
	return float(world.level(x, y)) * LEVEL * level_scale(x, y)


## Metres per level are taller in Ruby (owner, 22 Dec 2026: steep lanes up the cone's inner wall).
var _scales := {}


func level_scale(x: int, y: int) -> float:
	var c := world.chunk_of(x, y)
	if not _scales.has(c):
		var tn: String = world.town_at(c)
		_scales[c] = Ruby3D.SCALE if tn == "Ruby" else (Capital3D.SCALE if tn == "Capital" else (Bird3D.SCALE if tn == "Bird" else 1.0))
	return _scales[c]


func _ground(node: Node3D, c: Vector2i) -> void:
	# one quad per tile at its level, coloured by kind, and a face down to each lower neighbour (the
	# lane's wall, the shore's edge, a cliff); water sits low, under the sea sheet
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ox := c.x * ChunkData.N
	var oy := c.y * ChunkData.N
	for y in ChunkData.N:
		for x in ChunkData.N:
			var gx := ox + x
			var gy := oy + y
			var k := world.kind(gx, gy)
			var h := height(gx, gy)
			var col := Color(GROUND.get(k, "7fa35a"))
			col = col.lerp(Color(GROUND["grass"]).darkened(0.1), 0.08 * float((gx * 7 + gy * 13) % 3))   # a little variety
			_quad(st, Vector3(x, h, y) * Vector3(TILE, 1, TILE), TILE, col)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nh := height(gx + d.x, gy + d.y)
				if nh < h - 0.01:              # the face below: Bird's ledges show warm, mossy rock
					_wall(st, x, y, d, h, nh, Color("a08c6e").lerp(Color("6f8f3f"), 0.15 * float((gx + gy) % 3)) if k == "turf" else col.darkened(0.25))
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
	node.add_child(gm)


func _sea() -> void:
	var sea := MeshInstance3D.new()          # the sea north of Good Road, far out: the open side
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 260)
	sea.mesh = pm
	sea.position = Vector3(16, -0.15, -110)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("3f7ea6")
	sm.roughness = 0.35
	sm.metallic_specular = 0.4
	sea.material_override = sm
	add_child(sea)
	var low := MeshInstance3D.new()          # under the rivers and fords inland too
	var lp := PlaneMesh.new()
	lp.size = Vector2(7000, 6000)           # the whole world, the east and the islands too
	low.mesh = lp
	low.position = Vector3(600, -0.3, 2900)
	low.material_override = sm
	add_child(low)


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


func _thing(parent: Node3D, c: Vector2i, cd: ChunkData, t: Dictionary) -> void:
	var at := Vector3((t.x + t.w * 0.5) * TILE, height(c.x * ChunkData.N + t.x, c.y * ChunkData.N + t.y), (t.y + t.d * 0.5) * TILE)
	var node: Node3D = null
	if t.kind == "tree" and cd.piece == "town: Acorn" and Acorn3D.is_deck_fir(cd, t):
		return                            # a fir with a tree house: Acorn3D draws it, bare below and crowned above
	if cd.piece == "town: Cotyledon":
		if t.kind == "bedplant" and String(t.name) == "wheat":
			return                        # the fields' wheat is one multimesh (Cotyledon3D.build)
		if t.kind == "house":
			var ch := Cotyledon3D.house(float(t.w) * TILE * 0.9, float(t.d) * TILE * 0.85, t.x * 3 + t.y, String(t.name))
			ch.position = at
			if t.y + t.d * 0.5 > ChunkData.PATH_Y:
				ch.rotation.y = PI             # the houses face the square
			ch.name = String(t.name).validate_node_name()
			parent.add_child(ch, true)
			houses.append(ch.get_node("Walls"))
			return
	var en := _east_thing(cd, t)
	if en:
		en.position += at
		en.name = String(t.name).validate_node_name()
		parent.add_child(en, true)
		for wn in en.find_children("Walls", "", true, false):
			houses.append(wn)
		return
	if t.kind == "house" and cd.piece == "town: Crystal":
		var an := Crystal3D.a_frame(float(t.w) * TILE * 1.05, float(t.d) * TILE * 0.95, float(t.h), t.x + t.y * 3)
		an.position = at
		an.name = String(t.name).validate_node_name()
		parent.add_child(an, true)
		houses.append(an.get_node("Walls"))
		var sl := Crystal3D.sled()                 # a sled leaning by the door
		sl.position = at + Vector3(float(t.w) * TILE * 0.42, 0, float(t.d) * TILE * 0.5 + 0.4)
		parent.add_child(sl)
		return
	if t.kind == "house" and cd.piece.begins_with("Good Road"):
		var n2 := String(t.name)
		var gn: Node3D
		if n2.contains("net shed"):
			gn = GoodRoad3D.net_shed(float(t.w) * TILE * 0.95, float(t.d) * TILE * 0.95, float(t.h), t.x + t.y)
		else:
			gn = GoodRoad3D.shack(float(t.w) * TILE * 0.9, float(t.d) * TILE * 0.85, float(t.h), t.x * 3 + t.y, bool(t.get("damaged", false)))
		gn.position = at
		gn.name = n2.validate_node_name()
		parent.add_child(gn, true)
		houses.append(gn.get_node("Walls"))
		return
	if cd.piece == "town: Capital":      # the Capital's own pieces
		var cn: Node3D = null
		match t.kind:
			"house":
				match String(t.get("style", "")):
					"grand":
						cn = Capital3D.grand(float(t.w) * TILE * 0.95, float(t.d) * TILE * 0.9, float(t.h))
					"castle":
						cn = Capital3D.castle(float(t.w) * TILE * 0.85, float(t.d) * TILE * 0.85, float(t.h))
					_:
						cn = Capital3D.house(float(t.w) * TILE * 0.96, float(t.d) * TILE * 0.96, float(t.h), t.x * 5 + t.y * 3, String(t.get("shop", "")))
				cn.rotation.y = _capital_face(cd, t)
			"wall":
				cn = Capital3D.wall(float(t.h), t.x + t.y)
			"arcade":
				cn = Capital3D.arcade(float(t.w) * TILE, float(t.d) * TILE, float(t.h))
			"fountain":
				cn = Capital3D.fountain()
		if cn:
			cn.position = at
			cn.name = String(t.name).validate_node_name()
			parent.add_child(cn, true)
			if String(t.get("style", "")) in ["grand", "castle"]:   # the whole building steps aside, towers and all
				_add_blocker(cn)
			elif cn.get_node_or_null("Walls"):
				houses.append(cn.get_node("Walls"))
			return
	if cd.piece == "town: Ruby":         # Ruby's own pieces
		var rn: Node3D = null
		match t.kind:
			"cliff":
				return                    # the rim is drawn whole by Ruby3D
			"rock":
				if String(t.name) == "stalagmite":
					rn = Ruby3D.stalagmite(float(t.h))
			"house":
				if t.has("face"):
					rn = Ruby3D.ledge_home(t.x + t.y)
					var f: Array = t.face
					rn.position = at + Vector3(0, 0, 0)
					rn.rotation.y = atan2(float(f[0]), float(f[1]))
					rn.name = ("Ruby home %d %d" % [t.x, t.y])
					parent.add_child(rn)
					return
				rn = Ruby3D.floor_house(float(t.w) * TILE * 0.95, float(t.d) * TILE * 0.95, String(t.name) == "the forge")
			"tube":
				rn = Ruby3D.tube(not t.get("closed", false))
				var tv := Vector2(ChunkData.RUBY_C.x - t.x, ChunkData.RUBY_C.y - t.y).normalized()
				rn.rotation.y = atan2(tv.x, tv.y)
			"ladder":
				if String(t.name) == "the old mine":
					rn = Ruby3D.mine_head()
		if rn:
			rn.position = at
			rn.name = String(t.name).validate_node_name()
			parent.add_child(rn, true)        # readable names even when repeated (three tubes, many stalagmites)
			return
	match t.kind:
		"house":
			var n := String(t.name)
			var which := "building_home_A_blue" if (t.x + t.y) % 2 == 0 else "building_home_B_blue"
			for key in HOUSE_FOR:
				if n.contains(key) or String(t.get("style", "")) == key:
					which = HOUSE_FOR[key]
			node = _fit(piece(PackLook.HOUSES, which), maxf(t.w, t.d) * TILE * 1.05, 0.0)
			houses.append(node)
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
			if t.has("sp") and host != null:     # your crops: drawn at their stage by _crops
				return
			var path := "res://assets/plants3d/%s.glb" % t.sprite
			if ResourceLoader.exists(path):
				node = load(path).instantiate()
				node.scale = Vector3.ONE * float(t.h) / 1.5
		"npc":
			node = _npc(String(t.name), float(t.h), cd.piece)
		"rock":
			node = _fit(PackLook.meshes(PackLook.ROCKS, biome)[(t.x * 3 + t.y) % 5], 0.0, float(t.h) * 1.4)
		"bedplant":
			node = _fit(PackLook.meshes(PackLook.BUSHES, biome)[(t.x + t.y) % 3], 0.0, 0.5)   # a low clump in its bed
		"bigtree":            # Acorn's great tree
			if cd.piece == "town: Acorn":
				node = Acorn3D.great_tree(self, float(t.h))
			else:
				node = _fit(PackLook.meshes(PackLook.BIRCHES, biome)[1], 0.0, maxf(float(t.h), 24.0))
		"cliff":              # Ruby's cone: dark rock in strata
			node = _cliff(t)
		"tube":               # a lava tube's mouth
			node = _arch(Color("2a1e1a"), Color("c0582a"), 2.2)
		"way":                # the way into a town's own scene: a painted arch over the path
			node = _arch(Color("c8463a"), Color("f2c94c"), 3.0)
		"ring":               # the town's standing ring (fast travel)
			node = _ring()
		"zipline":
			if cd.piece == "town: Acorn":     # drawn by Acorn3D from the great tree's upper platform
				return
			node = _pole(6.0)
		"ladder":
			node = _fit(piece(PackLook.TOWN_PROPS, "ladder"), 0.0, 2.5)
		"damage":             # the storm's damage on the road: a fallen log and stones across it
			node = Node3D.new()
			var lg := _fit(piece(PackLook.TOWN_PROPS, "resource_lumber"), 0.0, 0.8)
			node.add_child(lg)
			var stn := _fit(piece(PackLook.TOWN_PROPS, "resource_stone"), 0.0, 0.7)
			stn.position = Vector3(1.2, 0, 0.6)
			node.add_child(stn)
	if node:
		node.position = at
		if t.kind in ["tree", "prop", "crate", "plant", "rock", "bedplant"]:      # houses face the lane; the rest turn at random
			node.rotation.y = float((t.x * 31 + t.y * 17) % 628) * 0.01
		node.name = String(t.name).validate_node_name()
		parent.add_child(node)


## The eastern towns' and the islands' own pieces, by the chunk and the thing's kind (null: drawn as usual).
## Positioned relative to the footprint's centre.
func _east_thing(cd: ChunkData, t: Dictionary) -> Node3D:
	var k := int(t.x) * 3 + int(t.y)
	var w := float(t.w) * TILE
	var d := float(t.d) * TILE
	match cd.piece:
		"town: Basket", "a Basket farm":
			match String(t.kind):
				"store":
					var holder := Node3D.new()
					var st := Basket3D.store(String(t.name).trim_prefix("the ").to_upper(), k)
					st.scale = Vector3(d / 7.6, 0.85, w / 9.6)
					holder.add_child(st)
					var west := int(t.x) < ChunkData.PATH_X
					holder.rotation.y = PI * 0.5 if west else -PI * 0.5
					holder.position = Vector3((w * 0.5 - 0.2) * (1.0 if west else -1.0), 0, 0)
					return holder
				"porch":
					var ph := Basket3D.porch_house(k)
					ph.scale = Vector3.ONE * 0.72
					return ph
				"tower":
					return Basket3D.water_tower()
				"windmill":
					return Basket3D.windmill()
		"town: Bird":
			if t.kind == "flat":
				var f := Bird3D.thing(t, k)
				f.position.z = -d * 0.5 + 0.05             # carved into the face above the ledge
				return f
			if t.kind in ["shop", "house"]:
				var b := Bird3D.thing(t, k)
				if t.kind == "house":
					b.rotation.y = PI                      # doors toward the sea and the camera
				return b
			if t.kind == "boat":
				var bt := Bird3D.boat(k)
				bt.rotation.y = PI * 0.5
				return bt
		"town: Tidal":
			if t.kind == "ship":
				var sh := Tidal3D.ship_home(d, k, 3 if d > 9.0 else 2)
				sh.rotation.y = PI * 0.5                  # bow to the north, along the boardwalk
				return sh
			if t.kind == "rack":
				return GoodRoad3D.drying_rack()
		"town: Coldspot":
			match String(t.kind):
				"temple":
					return Coldspot3D.temple(w, d, float(t.h))
				"icehome":
					return Coldspot3D.ice_home(w, d, float(t.h), k)
				"crater":
					return Coldspot3D.crater(w, d)
		"town: Research Station":
			if t.kind == "dome":
				return Station3D.dome(w * 0.5, 1 if String(t.name).ends_with("dome 2") else 0)
		"town: Pirate's Cove":
			match String(t.kind):
				"cave":
					return Cove3D.cave(w, d, float(t.h))
				"hut":
					return Cove3D.hut(w, d, float(t.h), k)
				"ship":
					var sb := Tidal3D.ship_home(d, k, 2)
					sb.scale = Vector3.ONE * 0.8
					sb.rotation.y = PI * 0.5
					return sb
				"nest":
					return Cove3D.nest(float(t.h))
				"palm":
					return Cove3D.palm(float(t.h), k)
	return null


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
	"Philip Tank": {"body": "m_large", "hair_style": "bald", "beard": "full", "skin": 6, "hair": 6, "eyes": 3, "clothes": 7, "trousers": 0},   # proposed (22 Dec 2026)
	"Walter Log": {"body": "m_medium", "hair_style": "curly_short", "beard": "short", "skin": 5, "hair": 3, "eyes": 4, "clothes": 0, "trousers": 3},   # proposed (22 Dec 2026)
	"Bud Early": {"body": "m_large", "hair_style": "curly_short", "beard": "full", "skin": 4, "hair": 2, "eyes": 2, "clothes": 0, "trousers": 3},
	"Lee Starbeard": {"body": "m_medium", "hair_style": "ponytail", "beard": "full", "skin": 2, "hair": 1, "eyes": 5, "clothes": 1, "trousers": 1},
	"Bon Chance": {"body": "m_thin", "hair_style": "spiked", "beard": "short", "skin": 6, "hair": 0, "eyes": 1, "clothes": 3, "trousers": 0},
	"Quinn Tuple": {"body": "m_thin", "hair_style": "bun", "beard": "none", "skin": 1, "hair": 4, "eyes": 4, "clothes": 4, "trousers": 4},
	"Ida Knot": {"body": "f_large", "hair_style": "braid", "beard": "none", "skin": 5, "hair": 3, "eyes": 3, "clothes": 7, "trousers": 3},
	"Dale Ease": {"body": "m_medium", "hair_style": "straight", "beard": "short", "skin": 3, "hair": 5, "eyes": 0, "clothes": 2, "trousers": 2},
	"Hank O'Hare": {"body": "m_large", "hair_style": "curly", "beard": "none", "skin": 8, "hair": 0, "eyes": 1, "clothes": 6, "trousers": 1},
}
var people := {}               # name -> node, for talking
var houses: Array = []         # house nodes: one that stands between the camera and you steps aside


func _toon(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _cliff(t: Dictionary) -> Node3D:
	var n := Node3D.new()
	var rocks := PackLook.meshes(PackLook.ROCKS, "station")
	for i in maxi(1, int(t.w)):
		var r := _fit(rocks[i % rocks.size()], 0.0, maxf(float(t.h), 4.0))
		r.position = Vector3((i - t.w * 0.5) * TILE, 0, 0)
		r.rotation.y = i * 1.7
		n.add_child(r)
	return n


func _arch(post: Color, lip: Color, h: float) -> Node3D:
	var n := Node3D.new()
	for x in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, h, 0.3)
		p.mesh = bm
		p.position = Vector3(x, h * 0.5, 0)
		p.material_override = _toon(post)
		n.add_child(p)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(2.6, 0.35, 0.4)
	top.mesh = tm
	top.position.y = h
	top.material_override = _toon(lip)
	n.add_child(top)
	return n


func _ring() -> Node3D:
	var n := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.1
	tm.outer_radius = 1.35
	n.mesh = tm
	n.rotation.x = PI * 0.5
	n.position.y = 1.4
	n.material_override = _toon(Color("b9a27a"))
	var root := Node3D.new()
	root.add_child(n)
	return root


func _pole(h: float) -> Node3D:
	var n := Node3D.new()
	var p := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.15
	cm.bottom_radius = 0.2
	cm.height = h
	p.mesh = cm
	p.position.y = h * 0.5
	p.material_override = _toon(Color("6a5038"))
	n.add_child(p)
	return n


## Your crops (the main game's PlantUse): each drawn at its stage from the art engine's crop pictures
## (assets/crops/<crop>/<stage>.webp, at true size from their px_per_cm), standing up to face the camera.
const CROP_STAGE := {"seedling": "seedling", "growing": "young", "ripe": "mature", "past": "past", "dead": "past"}


func _crops(node: Node3D, c: Vector2i) -> void:
	if host == null or not ("uses" in host):
		return
	var uses: PlantUse = host.uses
	for at in uses.planted:
		if world.chunk_of(at.x, at.y) != c:
			continue
		var sp: String = uses.planted[at]
		var stage := String(CROP_STAGE.get(uses.stage(at, sp, int(host.day)), "young"))
		var crop := crop_sprite(sp, stage)
		crop.name = "Crop_%d_%d" % [at.x, at.y]
		crop.position = Vector3(at.x - c.x * ChunkData.N + 0.5, height(at.x, at.y), at.y - c.y * ChunkData.N + 0.5) * Vector3(TILE, 1, TILE)
		node.add_child(crop)


static var _crop_info := {}


func crop_sprite(sp: String, stage: String) -> Node3D:
	var path := "res://assets/crops/%s/%s.webp" % [sp, stage]
	if not ResourceLoader.exists(path):                 # a crop without pictures: a clump by stage
		var k := {"seedling": 0.25, "young": 0.5, "mature": 0.8, "past": 0.6}.get(stage, 0.5) as float
		var b := _fit(PackLook.meshes(PackLook.BUSHES, biome)[0], 0.0, k)
		return b
	if not _crop_info.has(sp):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/crops/%s/index.json" % sp))
		_crop_info[sp] = j if j is Dictionary else {}
	var info: Dictionary = (_crop_info[sp] as Dictionary).get("stages", {}).get(stage, {})
	var spr := Sprite3D.new()
	spr.texture = load(path)
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = false
	spr.pixel_size = 0.025 / float(info.get("px_per_cm", 4.0))     # true size x 2.5: crops read at the game camera
	var size: Array = info.get("size", [64, 64])
	var anchor: Array = info.get("anchor", [32, 64])
	spr.offset = Vector2(float(size[0]) * 0.5 - float(anchor[0]), float(anchor[1]) - float(size[1]) * 0.5)   # the plant's base on the ground
	return spr


## The fishing float (the main game's cast): on the water where it landed, bobbing; a bite pulls it under.
var bobber: Node3D


func set_bobber(at: Variant, biting := false) -> void:
	if at == null:
		if bobber:
			bobber.visible = false
		return
	if bobber == null:
		bobber = Node3D.new()
		bobber.name = "Bobber"
		var top := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		top.mesh = sm
		top.material_override = _toon(Color("e0402a"))
		bobber.add_child(top)
		var bot := MeshInstance3D.new()
		bot.mesh = sm
		bot.position.y = -0.08
		bot.scale = Vector3(1, 0.6, 1)
		bot.material_override = _toon(Color("f4f0e8"))
		bobber.add_child(bot)
		add_child(bobber)
	bobber.visible = true
	var p: Vector2 = at
	var bob := sin(Time.get_ticks_msec() / 300.0) * 0.03
	bobber.position = Vector3(p.x * TILE, -0.12 + bob - (0.12 if biting else 0.0), p.y * TILE)


## The wild: grass and bushes where the 2D world grows its wild plants (Nature), and its deer.
func _wild(node: Node3D, cd: ChunkData) -> void:
	var grass := PackLook.meshes(PackLook.GRASS, biome)
	var bushes := PackLook.meshes(PackLook.BUSHES, biome)
	if grass.is_empty():
		return
	var per := {}
	for w in cd.wild_plants:
		var m: Mesh = grass[int(w[2]) % grass.size()] if int(w[3]) < 4 else bushes[int(w[2]) % bushes.size()]
		var p := Vector3(float(w[0]) + 0.5, 0, float(w[1]) + 0.5) * TILE
		p.y = height(int(node.position.x / TILE) + int(w[0]), int(node.position.z / TILE) + int(w[1]))
		per[m] = per.get(m, []) + [Transform3D(Basis(Vector3.UP, float(w[0] * 7 + w[1])).scaled(Vector3.ONE * (0.8 + 0.1 * float(w[3]))), p)]
	for m in per:
		var list: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
	_forest(node, cd)
	for a in cd.wild3d:          # the zone's modelled animals (Ecology): the art that's finished, in its zone
		var flying: bool = a.size() > 3 and a[3] == "air"
		var critter: bool = a.size() > 3 and (a[3] == "critter" or a[3] == "perch")
		if a.size() > 3 and a[3] == "swarm":         # krill or plankton: a swarm just under the surface
			var sw := Node3D.new()
			sw.name = String(a[0]).validate_node_name()
			sw.position = Vector3(float(a[1]) + 0.5, -0.12, float(a[2]) + 0.5) * Vector3(TILE, 1, TILE)
			var info: Array = Ecology.SWIMMERS[a[0]]
			var rs := RandomNumberGenerator.new()
			rs.seed = int(a[1]) * 31 + int(a[2])
			for i in int(info[1]):
				var one := RiggedAnimal.make(String(info[0]))
				one.position = Vector3(rs.randf_range(-0.6, 0.6), rs.randf_range(-0.05, 0.03), rs.randf_range(-0.6, 0.6))
				one.rotation.y = rs.randf_range(0, TAU)
				sw.add_child(one)
				one.act("walk" if i % 2 == 0 else "idle")
			node.add_child(sw, true)
			continue
		var m := RiggedAnimal.make(String((Ecology.CRITTERS.get(a[0], Ecology.PERCHERS.get(a[0], ""))) if critter else (Ecology.FLYING[a[0]][0] if flying else Ecology.MODELS[a[0]])))
		m.name = String(a[0]).validate_node_name()
		m.position = Vector3(float(a[1]) + 0.5, 0, float(a[2]) + 0.5) * TILE
		m.rotation.y = float(a[1] * 7 % 6)
		if flying:                                    # circling high: a pivot turning slowly, the bird out on its arm
			var pivot := Node3D.new()
			pivot.name = "Circling"
			pivot.position = m.position + Vector3(0, 9.0, 0)
			m.position = Vector3(7.0, 0, 0)
			m.rotation = Vector3(0, 0, deg_to_rad(-18))     # banked into the turn
			pivot.add_child(m)
			var ap := AnimationPlayer.new()
			var lib := AnimationLibrary.new()
			var an := Animation.new()
			an.length = 14.0
			an.loop_mode = Animation.LOOP_LINEAR
			var tr := an.add_track(Animation.TYPE_VALUE)
			an.track_set_path(tr, ".:rotation:y")
			an.track_insert_key(tr, 0.0, 0.0)
			an.track_insert_key(tr, 14.0, -TAU)
			lib.add_animation("circle", an)
			ap.add_animation_library("", lib)
			ap.autoplay = "circle"
			pivot.add_child(ap)
			node.add_child(pivot, true)
			m.act("glide")
			continue
		if String(a[0]) == "Magellanic woodpecker":  # on a dead snag, as it would be on a beech
			var snag := A3.rod(m.position, m.position + Vector3(0.15, 3.2, 0.05), 0.22, Color("6a5a48"))
			node.add_child(snag)
			m.position += Vector3(0, 1.2, 0.24)
		node.add_child(m, true)
		if critter:                                  # insects go about their business
			if a[3] == "perch":
				m.act("peck" if (a[1] + a[2]) % 2 == 0 else "idle")
			else:
				m.act("walk" if (a[1] + a[2]) % 2 == 0 else "idle")
			continue
		m.act("graze")
		if m.current == "":                          # birds idle, peck and walk rather than graze
			m.act("peck" if (a[1] + a[2]) % 3 == 0 else "idle")
		if m.current == "":                          # the fox (the dog rig): breathing, or on the move
			m.act("breathe" if (a[1] + a[2]) % 2 == 0 else "trot")
	for a in cd.animals:
		if String(a[0]) == "deer" and cd.wild3d.is_empty():
			var d := RiggedAnimal.make("deer")
			d.position = Vector3(float(a[1]) + 0.5, 0, float(a[2]) + 0.5) * TILE
			d.rotation.y = float(a[1] * 13 % 6)
			node.add_child(d)
			d.act("graze")


## Off the road the land is wooded (3D only, owner 22 Dec 2026: block the long view): spruce and birch on
## open grass more than a few tiles from any path or building, so the road runs as a corridor through the
## trees, turning out of sight. Towns and Good Road stay open. Trees are scenery: you walk the road.
func _forest(node: Node3D, cd: ChunkData) -> void:
	for open in ["Good Road", "Bud", "town:", "the Capital", "the mine", "rock"]:
		if cd.piece.begins_with(open):
			return
	var keep := {}
	for y in ChunkData.N:
		for x in ChunkData.N:
			var k := String(cd.tiles[y][x])
			if k != "grass" and k != "rise":
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						keep[Vector2i(x + dx, y + dy)] = true
	for t in cd.things:
		for dy in range(-2, t.d + 2):
			for dx in range(-2, t.w + 2):
				keep[Vector2i(t.x + dx, t.y + dy)] = true
	for a in cd.wild3d:          # a clearing round each animal
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				keep[Vector2i(int(a[1]) + dx, int(a[2]) + dy)] = true
	var pines := PackLook.meshes(PackLook.PINES, biome).filter(func(m): return m.resource_name != "PineTree_4")
	var birches := PackLook.meshes(PackLook.BIRCHES, biome)
	var r := RandomNumberGenerator.new()
	r.seed = hash(node.name)
	var per := {}
	var ox := int(node.position.x / TILE)
	var oy := int(node.position.z / TILE)
	for y in range(1, ChunkData.N, 3):
		for x in range(1, ChunkData.N, 3):
			if keep.has(Vector2i(x, y)) or r.randf() < 0.25:
				continue
			var m: Mesh = (birches if sin((ox + x) * 0.07) * cos((oy + y) * 0.05) > 0.4 else pines)[r.randi() % 3]
			var p := Vector3(x + r.randf_range(-1.0, 1.0), 0, y + r.randf_range(-1.0, 1.0)) * TILE
			p.y = height(ox + x, oy + y)
			per[m] = per.get(m, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.2, 1.9)), p)]
	for m in per:
		var list: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Forest"
		mmi.multimesh = mm
		node.add_child(mmi)


## Which way a Capital building faces: toward the street, lane or square beside it (its front is at +z).
func _capital_face(cd: ChunkData, t: Dictionary) -> float:
	if String(t.get("style", "")) == "castle":
		return 0.0
	var best := 0.0
	var score := -1
	for side in [[0, 1, 0.0], [0, -1, PI], [1, 0, PI / 2], [-1, 0, -PI / 2]]:
		var n := 0
		for i in range(-1, maxi(int(t.w), int(t.d)) + 1):
			var x: int = (t.x + i) if side[0] == 0 else (t.x + t.w if side[0] > 0 else t.x - 1)
			var y: int = (t.y + i) if side[1] == 0 else (t.y + t.d if side[1] > 0 else t.y - 1)
			if cd.inside(x, y) and String(cd.tiles[y][x]) in ["path", "lane", "plaza", "stairs"]:
				n += 1
		if n > score:
			score = n
			best = side[2]
	return best


func _npc(who: String, h: float, piece_name: String) -> Node3D:
	# the people stand where the 2D world puts them, when the story has them here (Quests.where)
	var q: Quests = _quests()
	if q and q.where(who) != "" and q.where(who) != piece_name:     # "": not one of the story's movers (Walter in Acorn)
		return null
	var look: Dictionary = Appearance.default_look()
	look.merge(LOOKS.get(who, {}), true)
	look["outfit"] = "goodroad"
	var n := Node3D.new()
	var fig := Appearance.make(look)
	if piece_name == "town: Acorn":
		Acorn3D.dress(fig, who.length())
	elif piece_name == "town: Cotyledon":
		Cotyledon3D.dress(fig, who.length())
	elif piece_name == "town: Ruby":
		Ruby3D.dress(fig, 0 if who == "Philip Tank" else who.length())   # Philip at his anvil: work clothes
	elif piece_name == "town: Capital":
		Capital3D.dress(fig, who.length())
	elif piece_name == "town: Bird":
		Bird3D.dress(fig, who.length())
	elif piece_name == "town: Tidal":
		Tidal3D.dress(fig, who.length())
	elif piece_name == "town: Basket":
		Basket3D.dress(fig, who.length())
	elif piece_name == "town: Coldspot":
		Coldspot3D.dress(fig, who.length())
	elif piece_name == "town: Pirate's Cove":
		Cove3D.dress(fig, who.length())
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
	for who in people.keys():
		var n = people[who]
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree() or n.is_queued_for_deletion():
			people.erase(who)
			continue
		var dist := Vector2(n.global_position.x - pos.x, n.global_position.z - pos.z).length()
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
	people[who].look_at(Vector3(pos.x, people[who].global_position.y, pos.z), Vector3.UP)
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
	if embedded:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SHIFT, KEY_E, KEY_SPACE]:
		if talk and talk.open:
			return
		var who := nearest_person()
		if who != "":
			talk_to(who)
			get_viewport().set_input_as_handled()


# ---------- the view: light, and the land sides closed ----------

func _light() -> void:
	env = Environment.new()
	sky = ProceduralSkyMaterial.new()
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
	env.fog_density = 0.010                  # beyond the chunks around you the world fades: the next turn hidden
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	FlatteringLight.apply(self, env, sun, 1.0, true)    # the light every 3D scene shares
	env.adjustment_saturation = 1.2
	env.tonemap_exposure = 0.8               # toon light is all-or-nothing: brought down so colours hold
	sun.light_energy = 0.85
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


## The world's edges closed (owner, 22 Dec 2026: block the long view): where the world ends beside a chunk,
## a wall of rock and spruce with hills behind runs along that side, so the road winds down a valley. The 60:
## the dark hills and spruce; the 30: the lit ground; the 10: the people, the boats, the things to use.
func _edges(node: Node3D, c: Vector2i) -> void:
	var n := float(ChunkData.N) * TILE
	var sides := {Vector2i(-1, 0): [Vector3(0, 0, 0), Vector3(0, 0, n), Vector3(-1, 0, 0)],
		Vector2i(1, 0): [Vector3(n, 0, 0), Vector3(n, 0, n), Vector3(1, 0, 0)],
		Vector2i(0, 1): [Vector3(0, 0, n), Vector3(n, 0, n), Vector3(0, 0, 1)]}
	for d in sides:
		var nb := c + (d as Vector2i)
		if nb.x >= world.west and nb.x <= world.east and nb.y >= 0 and nb.y <= world.south + 1:
			continue
		var s0: Vector3 = sides[d][0]
		var s1: Vector3 = sides[d][1]
		var out: Vector3 = sides[d][2]
		_wall_line(node, s0 + out * 3.0, s1 + out * 3.0, out, c.x * 7919 + c.y * 104729 + d.x * 13 + d.y)


func _wall_line(node: Node3D, a: Vector3, b: Vector3, out: Vector3, seed: int) -> void:
	var rocks := PackLook.meshes(PackLook.ROCKS, biome)
	var trees := PackLook.meshes(PackLook.PINES, biome).filter(func(m): return m.resource_name != "PineTree_4")
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var per := {}
	var steps := int(a.distance_to(b) / 3.0)
	for i in steps:
		var p := a.lerp(b, (float(i) + r.randf()) / steps) + out * r.randf_range(0.0, 4.0)
		var h := r.randf_range(6.0, 12.0)
		var m: Mesh = rocks[r.randi() % rocks.size()]
		per[m] = per.get(m, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(h, h, h)), p - Vector3(0, 0.4, 0))]
		var tp := p - out * r.randf_range(1.5, 4.0)
		var tm: Mesh = trees[r.randi() % trees.size()]
		per[tm] = per.get(tm, []) + [Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.2, 1.8)), tp)]
	var line := Node3D.new()
	line.name = "Backdrop"
	node.add_child(line)
	for m in per:
		var list: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.add_child(mmi)
	var hills := ["hills_A", "hills_B", "hills_C", "mountain_A_grass", "mountain_B_grass"]
	for k in 2:                                  # hills behind the wall
		var hm := piece(PackLook.MOUNTAINS, hills[r.randi() % hills.size()])
		if hm == null:
			continue
		var hl := _mesh(hm, r.randf_range(10.0, 14.0))
		hl.position = a.lerp(b, 0.25 + 0.5 * k) + out * r.randf_range(14.0, 18.0) - Vector3(0, 0.5, 0)
		hl.rotation.y = r.randf() * TAU
		hl.name = "Hill%d" % k
		line.add_child(hl)


## What Good Road's open side reveals (docs/story.md): far over the water, the far shore, and the glow
## where the explosion was, low on the horizon.
func _reveal_props() -> void:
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
	pos.y = ground_at(pos)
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


func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))


func on_pier() -> bool:
	var t := tile_of(pos)
	return world.kind(t.x, t.y) == "pier"


## The ground's height under a point (the 2D world's height, stairs rising smoothly), in metres.
func ground_at(p: Vector3) -> float:
	return world.height_at(Vector2(p.x / TILE, p.z / TILE)) * LEVEL * level_scale(floori(p.x / TILE), floori(p.z / TILE))


## Can you walk to p? The 2D world's rule: water and solid things block, levels change only on stairs.
func can_walk(p: Vector3) -> bool:
	var a := tile_of(pos)
	var b := tile_of(p)
	if a == b:
		return true
	if absi(a.x - b.x) + absi(a.y - b.y) == 1:
		return world.can_step(a, b)
	return world.can_step(a, Vector2i(b.x, a.y)) and world.can_step(Vector2i(b.x, a.y), b) \
		or world.can_step(a, Vector2i(a.x, b.y)) and world.can_step(Vector2i(a.x, b.y), b)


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
	pos.y = lerpf(pos.y, ground_at(pos), clampf(delta * 12.0, 0, 1))
	stream()
	build_next()


## The main game moves you (tiles, its rules); the 3D view follows: where you are, which way you face, and
## whether you are walking.
func follow(tile_pos: Vector2, heading: Vector2, moving: bool, delta: float, boating := false) -> void:
	pos = Vector3(tile_pos.x * TILE, 0, tile_pos.y * TILE)
	pos.y = ground_at(pos)
	_boat_ride(boating)
	if heading.length() > 0.01:
		facing = lerp_angle(facing, atan2(-heading.x, -heading.y), clampf(delta * 10.0, 0, 1))
	if me_anim:
		var n := "run" if moving else "work"
		if me_anim.has_animation(n) and me_anim.assigned_animation != n:
			me_anim.play(n, 0.25)
		me_anim.speed_scale = 0.55 if moving else 0.0
	stream()
	build_next()
	_place(false, delta)
	_face_you(delta)


## People nearby turn to face you (owner, 22 Dec 2026: the pictures showed Walter's back); farther off they
## keep the way the town stood them.
func _face_you(delta: float) -> void:
	for who in people:
		var n = people[who]
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			continue
		var fig := (n as Node3D).get_node_or_null("Figure") as Node3D
		var d: Vector3 = pos - (n as Node3D).global_position
		if fig == null or Vector2(d.x, d.z).length() > 7.0 or Vector2(d.x, d.z).length() < 0.2:
			continue
		fig.rotation.y = lerp_angle(fig.rotation.y, atan2(-d.x, -d.z) - (n as Node3D).global_rotation.y, clampf(delta * 4.0, 0, 1))


## Lee's boat (Closer Look): you and Lee in it, out on the water, while the main game rows it.
var ride: Node3D


func _boat_ride(on: bool) -> void:
	if on and ride == null:
		ride = Node3D.new()
		ride.name = "LeesBoat"
		var hull := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.5, 0.55, 3.8)
		hull.mesh = bm
		hull.material_override = _toon(Color("7a5236"))
		ride.add_child(hull)
		var lee := Appearance.make(_look_of("Lee Starbeard"))
		lee.position = Vector3(0, 0.1, -1.0)
		ride.add_child(lee)
		add_child(ride)
	elif not on and ride != null:
		ride.queue_free()
		ride = null
	if ride:
		ride.position = Vector3(pos.x, -0.05 + sin(Time.get_ticks_msec() / 600.0) * 0.05, pos.z)
		ride.rotation.z = sin(Time.get_ticks_msec() / 900.0) * 0.04
		pos.y = 0.15


func _look_of(who: String) -> Dictionary:
	var look: Dictionary = Appearance.default_look()
	look.merge(LOOKS.get(who, {}), true)
	look["outfit"] = "goodroad"
	return look


## The time of day on the 3D world (the main game's clock): night dark blue, dawn and dusk warm.
var sun: DirectionalLight3D
var env: Environment
var sky: ProceduralSkyMaterial


func set_hour(hr: float) -> void:
	if sun == null:
		return
	var day := clampf(sin((hr - 6.0) / 12.0 * PI), -1.0, 1.0)      # 1 at noon, below 0 at night
	var light := clampf(day * 1.4, 0.0, 1.0)
	var warm := clampf(1.0 - absf(day) * 2.5, 0.0, 1.0) * float(day > -0.2)
	sun.light_energy = lerpf(0.08, 0.85, light)
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY if day > 0.0 else DirectionalLight3D.SKY_MODE_LIGHT_ONLY   # no sun disk at night
	sun.light_color = Color(0.55, 0.62, 0.95).lerp(Color(1.0, 0.95, 0.86), light).lerp(Color(1.0, 0.62, 0.38), warm * 0.7)
	sky.sky_top_color = Color("0b1430").lerp(Color("6f9fd6"), light)
	sky.sky_horizon_color = Color("1b2448").lerp(Color("cfe0ee"), light).lerp(Color("f2a46a"), warm * 0.6)
	env.fog_light_color = sky.sky_horizon_color
	env.ambient_light_energy = lerpf(0.18, 0.38, light)
	env.fog_density = lerpf(0.016, 0.009, light)      # night closes in; the day sees a little further


## A house between the camera and you is hidden while it blocks the view (a roof never hides you).
## Big buildings that step aside whole (the Capital's castle and museum: their towers stood between the camera
## and you; owner, 23 Dec 2026): each with its box in its own space, worked out once.
var blockers: Array = []


func _add_blocker(n: Node3D) -> void:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var tr := Transform3D()
		var cur: Node = mi
		while cur != n and cur != null:
			tr = (cur as Node3D).transform * tr
			cur = cur.get_parent()
		var b: AABB = tr * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	blockers.append([n, box])


func _unblock() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null:
		return
	var eye := c.global_position
	var you := pos + Vector3(0, 1.0, 0)
	var keep := []
	for h in houses:
		if not is_instance_valid(h) or (h as Node).is_queued_for_deletion():
			continue
		keep.append(h)
		var mi := h as MeshInstance3D
		if mi.global_position.distance_to(pos) > (70.0 if _in_capital else 18.0):
			mi.visible = true
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		mi.visible = not box.intersects_segment(eye, you)
	houses = keep
	var still := []
	for b in blockers:
		var bn: Node3D = b[0]
		if not is_instance_valid(bn) or bn.is_queued_for_deletion():
			continue
		still.append(b)
		var gb: AABB = bn.global_transform * (b[1] as AABB)
		bn.visible = not gb.grow(0.5).intersects_segment(eye, you)
	blockers = still


## Three camera distances, as the 2D zoom's three steps: far, normal, close.
var zoom_k := 1.0


func set_zoom(i: int) -> void:
	zoom_k = [1.55, 1.0, 0.6][clampi(i, 0, 2)]
	_camera_reach()


## The camera's distance: the zoom step, and drawn back further in the Capital (owner, 23 Dec 2026: pull the
## camera back there; its houses stay tall, which sets it apart from the other towns).
const CAPITAL_PULL := 1.7
var _in_capital := false


func _camera_reach() -> void:
	var k := zoom_k * (CAPITAL_PULL if _in_capital else 1.0)
	if street:
		street.follow_offset = STREET_OFFSET * k


func screen_to_tile(p: Vector2) -> Vector2:
	var vp := get_viewport()
	var c := vp.get_camera_3d()
	if c == null:
		return Vector2(pos.x, pos.z)
	var o := c.project_ray_origin(p)
	var d := c.project_ray_normal(p)
	var t := 0.0
	for i in 3:                               # the ground is not flat: refine on its height
		var gy := ground_at(o + d * t) if t > 0.0 else pos.y
		t = (gy - o.y) / d.y if absf(d.y) > 0.001 else 0.0
	var hit := o + d * t
	return Vector2(hit.x / TILE, hit.z / TILE)


func _process(delta: float) -> void:
	if embedded:
		return
	var v := input_vector() if not (talk and talk.open) else Vector2.ZERO
	walk(v, delta)
	if me_anim:
		var n := "run" if v.length() > 0.05 else "work"
		if me_anim.has_animation(n) and me_anim.assigned_animation != n:
			me_anim.play(n, 0.25)
		me_anim.speed_scale = 0.55 * v.length() if v.length() > 0.05 else 0.0
	_place(false, delta)
	_face_you(delta)
	if talk_btn:
		var who := nearest_person()
		talk_btn.visible = who != "" and not talk.open
		talk_btn.text = "Talk to " + who.get_slice(" ", 0) if who != "" else "Talk"


func _place(snap: bool, delta: float) -> void:
	var cap := world.town_at(world.chunk_of(floori(pos.x / TILE), floori(pos.z / TILE))) == "Capital"
	if cap != _in_capital:
		_in_capital = cap
		_camera_reach()
	me.position = pos
	me.rotation.y = facing
	_unblock()
	if reveal:
		reveal.priority = 20 if on_pier() else 0
	if street:
		return
	var want := pos + STREET_OFFSET * zoom_k * (CAPITAL_PULL if _in_capital else 1.0)   # without the add-on: a plain follow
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
