class_name ChunkData
## One chunk of the world: 32 by 32 tiles, each with a ground kind and a height level,
## plus the things standing on it. Coordinates here are local (0 to 31); World adds the
## chunk's offset. Chunks are made by hand (the Good Road waterfront, as in the Art-Assets
## wireframe) or from reusable route pieces (switchback, ford, bridge, overlook, camp, ruin),
## so a long road is quick to build.

const N := 32
const PATH_X := 22  # where the road crosses every route chunk's north and south edges

var tiles: Array = []   # tiles[y][x]: sea, sand, grass, rise (wild raised ground), lane (the town's raised lane), stairs, path, pier, river, stones, bridge, rock
var levels: Array = []  # levels[y][x]: height level 0 to 5
var stairs := {}        # Vector2i -> direction of the higher tile (one step of the climb)
var things: Array = []  # dictionaries: kind, x, y, w, d, h, level, name, blocks, hides, damaged, sprite
var piece := ""
var grime := {}         # Vector2i -> 0..1: how much Grime lies on the tile
var _worked := {}       # cache: Vector2i -> 0..1


## How worked the ground is (0 wild, 1 fully worked): the town lane, the edges of roads, around buildings.
func worked_at(x: int, y: int) -> float:
	var key := Vector2i(x, y)
	if _worked.has(key):
		return _worked[key]
	var w := 0.0
	if kind(x, y) == "lane":
		w = 0.9
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := kind(x + dx, y + dy)
			if k == "path" or k == "stairs":
				w = maxf(w, 0.55)
	for t in things:
		if t.kind == "house" or t.kind == "fence":
			var ddx := maxf(0.0, maxf(t.x - x, x - (t.x + t.w - 1)))
			var ddy := maxf(0.0, maxf(t.y - y, y - (t.y + t.d - 1)))
			var dist := maxf(ddx, ddy)
			if dist <= 2.0:
				w = maxf(w, 0.85 - dist * 0.15)
	_worked[key] = w
	return w


## A patch of Grime: full in the middle, thinning to nothing at radius r.
func grime_patch(cx: float, cy: float, r: float) -> void:
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
			if d < r:
				grime[Vector2i(x, y)] = maxf(grime.get(Vector2i(x, y), 0.0), clampf(1.3 - d / r * 1.3, 0.0, 1.0))


func _init() -> void:
	for y in N:
		var rt: Array = []
		var rl: Array = []
		for x in N:
			rt.append("grass")
			rl.append(0)
		tiles.append(rt)
		levels.append(rl)


func setv(x: int, y: int, t: String, l := -1) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		tiles[y][x] = t
		if l >= 0:
			levels[y][x] = l


func add(kind: String, x: int, y: int, w: int, d: int, h: float, level: int, name: String, hides := false, damaged := false, sprite := "") -> void:
	things.append({"kind": kind, "x": x, "y": y, "w": w, "d": d, "h": h, "level": level, "name": name,
		"blocks": kind != "npc" and kind != "plant", "hides": hides, "damaged": damaged, "sprite": sprite})


func stair(x: int, y: int, dir: Vector2i) -> void:
	setv(x, y, "stairs")
	stairs[Vector2i(x, y)] = dir


static func good_road_waterfront() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "Good Road waterfront"
	for ty in N:
		for tx in N:
			var shore := 7.0 + sin(tx * 0.35) * 1.2 + sin(tx * 0.9 + 1.0) * 0.6
			c.setv(tx, ty, "sea" if ty < shore else ("sand" if ty < shore + 3.5 else "grass"))
			if tx <= 10 and ty >= 14:
				c.setv(tx, ty, "lane", 1)
			if c.tiles[ty][tx] == "grass" and ((ty == 12 and tx > 10) or (tx == PATH_X and ty > 12)):
				c.setv(tx, ty, "path")
	c.stair(11, 20, Vector2i(-1, 0))
	c.stair(11, 21, Vector2i(-1, 0))
	for ty in 10:
		for tx in [18, 19]:
			if c.tiles[ty][tx] == "sea" or c.tiles[ty][tx] == "sand":
				c.setv(tx, ty, "pier")
	c.add("house", 3, 16, 4, 4, 3.6, 1, "home (repaired)", true)
	c.add("house", 14, 14, 5, 4, 3.2, 0, "home (damaged)", true, true)
	c.add("house", 24, 16, 4, 4, 3.4, 0, "grocery (damaged)", true, true)
	c.add("tree", 27, 24, 1, 1, 7.0, 0, "spruce", true)
	c.add("tree", 29, 12, 1, 1, 6.0, 0, "spruce", true)
	c.add("tree", 6, 26, 1, 1, 6.5, 1, "spruce", true)
	c.add("tree", 20, 25, 1, 1, 5.5, 0, "spruce", true)
	c.add("fence", 12, 24, 6, 1, 1.0, 0, "fence")
	c.add("plant", 13, 25, 1, 1, 1.5, 0, "garden pea (on the fence)", false, false, "pea-mature")
	c.add("plant", 15, 25, 1, 1, 1.5, 0, "garden pea (on the fence)", false, false, "pea-mature")
	c.add("plant", 7, 18, 1, 1, 0.6, 1, "nasturtium (flower bed)", false, false, "nasturtium-mature")
	c.add("boat", 23, 3, 3, 1, 0.8, 0, "Lee's boat")
	c.add("npc", 13, 9, 1, 1, 1.7, 0, "townsfolk")
	c.add("npc", 15, 8, 1, 1, 1.6, 0, "townsfolk")
	c.add("npc", 16, 10, 1, 1, 1.7, 0, "Bud Early")
	c.add("crate", 21, 10, 1, 1, 0.8, 0, "crate")
	return c


## Wild land with a few trees: what lies beside the road. seed makes each chunk its own.
static func wild(seed: int, road := false) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "wild"
	var r := RandomNumberGenerator.new()
	r.seed = seed
	if road:
		for y in N:
			c.setv(PATH_X, y, "path")
	for i in r.randi_range(10, 18):
		var x := r.randi_range(0, N - 1)
		var y := r.randi_range(0, N - 1)
		if abs(x - PATH_X) > 1 or not road:
			c.add("tree", x, y, 1, 1, r.randf_range(5.0, 7.5), 0, "spruce", true)
	return c


## A route piece: the road enters at the north edge and leaves at the south edge, both at PATH_X, level 0.
static func route(kind: String, seed: int) -> ChunkData:
	var c := wild(seed, false)
	c.piece = kind
	var P := PATH_X
	match kind:
		"switchback":  # a ridge across the way: up at the road, along the top to the west, down again
			for y in range(12, 20):
				for x in N:
					c.setv(x, y, "rise", 1)
			for y in range(0, 11):
				c.setv(P, y, "path")
			c.stair(P, 11, Vector2i(0, 1))
			for x in range(10, P + 1):
				c.setv(x, 13, "path", 1)
			for y in range(13, 20):
				c.setv(10, y, "path", 1)
			c.stair(10, 20, Vector2i(0, -1))
			for x in range(10, P + 1):
				c.setv(x, 22, "path")
			for y in range(21, 22):
				c.setv(10, y, "path")
			for y in range(22, N):
				c.setv(P, y, "path")
			c.add("rock", 26, 14, 2, 2, 1.2, 1, "boulder")
		"ford":  # a shallow river crossed on stepping stones
			for y in N:
				c.setv(P, y, "path")
			for x in N:
				for y in range(14, 17):
					c.setv(x, y + int(round(sin(x * 0.4) * 1.5)), "river")
			for y in range(10, 22):
				if c.tiles[y][P] == "river":
					c.setv(P, y, "stones")
		"bridge":  # a wider river and a wooden bridge
			for y in N:
				c.setv(P, y, "path")
			for x in N:
				for y in range(13, 19):
					c.setv(x, y + int(round(sin(x * 0.3 + 1.0) * 1.0)), "river")
			for y in range(10, 22):
				for x in [P - 1, P, P + 1]:
					if c.tiles[y][x] == "river":
						c.setv(x, y, "bridge")
		"overlook":  # a raised lookout beside the road, with a bench
			for y in N:
				c.setv(P, y, "path")
			for y in range(8, 22):
				for x in range(P + 3, N):
					c.setv(x, y, "rise", 1)
			c.stair(P + 2, 15, Vector2i(1, 0))
			c.setv(P + 1, 15, "path")
			c.add("crate", P + 6, 12, 2, 1, 0.5, 1, "bench (the view over the sea)")
		"camp":  # a clearing: tent, fire, a traveller
			for y in N:
				c.setv(P, y, "path")
			for y in range(12, 20):
				for x in range(P - 8, P):
					c.setv(x, y, "sand")
			c.add("house", P - 7, 13, 3, 3, 1.6, 0, "tent", true)
			c.add("crate", P - 3, 16, 1, 1, 0.3, 0, "campfire")
			c.add("npc", P - 2, 18, 1, 1, 1.7, 0, "traveller")
		"ruin":  # walls of a house broken by the explosion
			for y in N:
				c.setv(P, y, "path")
			c.add("fence", P - 9, 10, 6, 1, 2.2, 0, "broken wall", true, true)
			c.add("fence", P - 9, 11, 1, 5, 1.6, 0, "broken wall", true, true)
			c.add("crate", P - 6, 13, 1, 1, 0.6, 0, "fallen stones", false, true)
			c.grime_patch(P - 6, 14, 9.0)  # the Grime has found the ruin first: a glimpse of what is coming
	# keep the trees off the road and off the piece's own ground
	c.things = c.things.filter(func(t): return t.kind != "tree" or (c.tiles[t.y][t.x] == "grass" and abs(t.x - P) > 1))
	return c


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < N and y < N


func kind(x: int, y: int) -> String:
	return tiles[y][x] if inside(x, y) else "sea"


func level(x: int, y: int) -> int:
	return levels[y][x] if inside(x, y) else 0


## Can someone stand on this tile? (Water and anything solid block it.)
func standable(x: int, y: int) -> bool:
	if not inside(x, y):
		return false
	var k := kind(x, y)
	if k == "sea" or k == "river":
		return false
	for t in things:
		if t.blocks and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.d:
			return false
	return true
