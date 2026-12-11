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


## A prop drawn from the Euclid art (Art-Assets tools/game-props.py: chest, firewood, kindling,
## cauldron, campfire, iron-ax), h metres tall.
func add_prop(k: String, x: int, y: int, h: float, name: String, level := 0) -> void:
	add("prop", x, y, 1, 1, h, level, name, false, false, k)
	things[-1]["blocks"] = k != "kindling"


## How a place builds (10 Dec 2026), from each town's style in Art-Assets wireframes section 14:
## "goodroad" (a run-down fishing village: patched boards, thick sagging seaweed thatch; "netshed" its
## tarred sheds), "turf" (unused for now), "farm" (shingles,
## bigger windows), "barn" (red boards, a gambrel roof, the big doors).
func style_houses(style: String) -> void:
	for t in things:
		if t.kind == "house" and not t.has("style") and t.name != "tent" and t.name != "gate tower":
			t["style"] = style


## A usable plant (scripts/plant_use.gd): `sp` is its species there.
func add_plant(sp: String, x: int, y: int, h: float, name: String, sprite := "") -> void:
	add("plant", x, y, 1, 1, h, 0, name, false, false, sprite)
	things[-1]["sp"] = sp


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
	# the people of Good Road (docs/story.md): on the shore the night of the explosion (Bud, Ida, Quinn,
	# Dale and Hank go home after; Lee and Bon stay by the water). Quests.where() decides who shows.
	for p in [["Bud Early", 19, 8, 1.8], ["Lee Starbeard", 18, 6, 1.8], ["Bon Chance", 13, 9, 1.7], ["Quinn Tuple", 15, 8, 1.6],
			["Ida Knot", 14, 10, 1.65], ["Dale Ease", 11, 10, 1.75], ["Hank O'Hare", 20, 11, 1.85]]:
		c.add("npc", p[1], p[2], 1, 1, p[3], 0, p[0])
	c.add("crate", 21, 10, 1, 1, 0.8, 0, "crate")
	# Euclid props (10 Dec 2026): every home keeps a woodpile; a chest on the porch, the fish-stew pot
	c.add_prop("firewood", 8, 18, 0.7, "woodpile", 1)
	c.add("crate", 7, 18, 1, 1, 1.0, 1, "ice box")  # your home's ice box (docs/mechanics.md)
	c.add_prop("chest", 7, 16, 0.6, "chest", 1)
	c.add_prop("firewood", 19, 16, 0.7, "woodpile")
	c.add_prop("firewood", 28, 18, 0.7, "woodpile")
	c.add_prop("cauldron", 16, 12, 0.8, "the fish-stew pot")
	# tarred net sheds on the shore (section 14)
	c.add("house", 22, 12, 2, 2, 3.4, 0, "net shed", true)
	c.things[-1]["style"] = "netshed"
	c.add("house", 25, 12, 2, 2, 3.0, 0, "net shed", true)
	c.things[-1]["style"] = "netshed"
	c.style_houses("goodroad")
	return c


## Wild land with a few trees: what lies beside the road. seed makes each chunk its own.
var _moist: PackedFloat32Array = PackedFloat32Array()

## How wet a tile's ground is, 0 far from water to 1 beside it: from the distance (in tiles) to the
## nearest sea, river or ford in this chunk, falling off over about six tiles. Computed once per chunk.
func moisture(x: int, y: int) -> float:
	if _moist.is_empty():
		_moist.resize(N * N)
		var dist := PackedInt32Array()
		dist.resize(N * N)
		dist.fill(999)
		var q: Array[Vector2i] = []
		for yy in N:
			for xx in N:
				if tiles[yy][xx] in ["sea", "river", "stones", "pond"]:
					dist[yy * N + xx] = 0
					q.append(Vector2i(xx, yy))
		var head := 0
		while head < q.size():
			var c := q[head]
			head += 1
			var d0 := dist[c.y * N + c.x]
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n2: Vector2i = c + o
				if n2.x < 0 or n2.y < 0 or n2.x >= N or n2.y >= N or dist[n2.y * N + n2.x] <= d0 + 1:
					continue
				dist[n2.y * N + n2.x] = d0 + 1
				q.append(n2)
		for i in N * N:
			_moist[i] = exp(-float(dist[i] - 1) / 3.0) if dist[i] < 999 else 0.0
	if x < 0 or y < 0 or x >= N or y >= N:
		return 0.0
	return clampf(_moist[y * N + x], 0.0, 1.0)


## A planted bed (planned planting, 10 Dec 2026; Art-Assets research/rendering/planting-rules.md):
## low plants at the front (the side people see it from), medium in the middle, tall at the back; each
## kind in an odd-numbered group (3, 5 or 7) and the groups repeated along the bed; colours from one
## scheme. front: the direction of the viewer (path) from the bed, e.g. Vector2i(0, 1) when the path is south.
## scheme: "analogous" (neighbours on the colour wheel, calm) or "complementary" (opposites, lively).
const BED_SCHEMES := {
	"analogous": [Color("6a5acd"), Color("8f6fd8"), Color("b06fc8"), Color("5a7ad8")],
	"complementary": [Color("f2b630"), Color("7a5ad0"), Color("f2d060"), Color("9a7ae0")],
	"warm": [Color("e8553e"), Color("f28a30"), Color("f2c81e"), Color("e87a5a")],
}
func plant_bed(x0: int, y0: int, w: int, d: int, front: Vector2i, scheme: String, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var cols: Array = BED_SCHEMES.get(scheme, BED_SCHEMES["analogous"])
	for y in range(y0, y0 + d):
		for x in range(x0, x0 + w):
			setv(x, y, "bed")
	# rows from the front: low, medium, tall (a bed one or two deep drops the tall row)
	var along_x := front.y != 0
	var rows := d if along_x else w
	var length := w if along_x else d
	for row in rows:
		var tier := 0 if row == 0 else (2 if row == rows - 1 and rows >= 3 else 1)
		var groups := [3, 5, 3, 7, 5]
		var i := 0
		var g := 0
		while i < length:
			var n: int = mini(groups[g % groups.size()], length - i)
			if n % 2 == 0 and n > 1:
				n -= 1  # keep groups odd
			var col: Color = cols[(g + tier) % cols.size()]
			for k in n:
				var off := row
				var tx := (x0 + i + k) if along_x else (x0 + (w - 1 - off if front.x > 0 else off))
				var ty := (y0 + (d - 1 - off if front.y > 0 else off)) if along_x else (y0 + i + k)
				add("bedplant", tx, ty, 1, 1, [0.3, 0.65, 1.2][tier], 0, "bed plant (%s)" % ["low", "medium", "tall"][tier])
				things[-1]["colour"] = col.lightened(r.randf_range(-0.05, 0.08))
				things[-1]["tier"] = tier
			i += n
			g += 1


## Wild plants and animals as objects (10 Dec 2026), by nature's rules: wetland plants only near water
## and in bands, clonal plants in stands, others scattered singly (Nature.community); none on worked
## or planned ground, on things, or right in front of trees. At most MAX_WILD clumps and 4 animals.
var wild_plants: Array = []   # [tx, ty, flower index, stems], back to front
var animals: Array = []       # [kind, tx, ty]
const MAX_WILD := 70


func place_wild(cpos: Vector2i) -> void:
	if piece.begins_with("Good Road") or piece.begins_with("Bud") or piece.begins_with("the Capital") or piece.begins_with("the mine") or piece == "rock":
		return  # planned spaces: their plants are planted (beds, fields), not wild
	_crag(cpos)
	_ore(cpos)
	var taken := {}
	for t in things:
		for yy in range(t.y - (1 if t.kind == "tree" else 0), t.y + t.d + (1 if t.kind == "tree" else 0)):
			for xx in range(t.x - (1 if t.kind == "tree" else 0), t.x + t.w + (1 if t.kind == "tree" else 0)):
				taken[Vector2i(xx, yy)] = true
	var found: Array = []
	var wet := 0.0
	var dry: Array = []
	var damp: Array = []
	var sandy: Array = []
	for ty in N:
		for tx in N:
			var k := kind(tx, ty)
			if k == "sand":
				sandy.append(Vector2i(tx, ty))
			if (k != "grass" and k != "lane" and k != "rise") or taken.has(Vector2i(tx, ty)) or worked_at(tx, ty) > 0.3 or grime.has(Vector2i(tx, ty)):
				continue
			var m := moisture(tx, ty)
			wet = maxf(wet, m)
			(damp if m > 0.6 else dry).append(Vector2i(tx, ty))
			var counts := Nature.community(cpos.x * N + tx, cpos.y * N + ty, m)
			var best := -1
			for i in counts.size():
				if counts[i] > 0 and (best < 0 or counts[i] > counts[best]):
					best = i
			if best >= 0:
				found.append([tx, ty, best, mini(counts[best], 6)])
	var r := RandomNumberGenerator.new()
	r.seed = hash(cpos) + 77
	var keep := minf(1.0, float(MAX_WILD) / maxf(1.0, found.size()))
	for w in found:
		if r.randf() < keep:
			wild_plants.append(w)
	# animals where they belong: rabbits in dry meadow, deer by the woods, herons and frogs at the water,
	# gulls on the shore, a raven anywhere
	var trees := things.filter(func(t): return t.kind == "tree").size()
	var want: Array = []
	if dry.size() > 40:
		for i in r.randi_range(0, 2):
			want.append(["rabbit", dry])
	if trees >= 8 and dry.size() > 40 and r.randf() < 0.5:
		want.append(["deer", dry])
	if wet > 0.8 and damp.size() > 4:
		if r.randf() < 0.6:
			want.append(["heron", damp])
		for i in r.randi_range(1, 2):
			want.append(["frog", damp])
	if sandy.size() > 10:
		for i in r.randi_range(1, 2):
			want.append(["gull", sandy])
	if r.randf() < 0.35 and dry.size() > 0:
		want.append(["raven", dry])
	if cpos.y > 90 and trees >= 4 and dry.size() > 40 and r.randf() < 0.3:  # wolves in the north (predators)
		want.append(["wolf", dry])
	for a in want.slice(0, 4):
		var spot: Vector2i = a[1][r.randi_range(0, a[1].size() - 1)]
		animals.append([a[0], spot.x, spot.y])
	# hunting (owner): ravens lead to what a predator left: a carcass (rancid meat), or an injured animal
	if dry.size() > 40 and absi(cpos.x) + absi(cpos.y) > 2 and r.randf() < 0.18:
		var spot: Vector2i = dry[r.randi_range(0, dry.size() - 1)]
		if r.randf() < 0.7:
			add("carcass", spot.x, spot.y, 1, 1, 0.3, 0, "a carcass (ravens)")
			things[-1]["blocks"] = false
		else:
			animals.append(["deer", spot.x, spot.y, "injured"])
		animals.append(["raven", clampi(spot.x + 1, 0, N - 1), spot.y])


## Ore (10 Dec 2026), by the land (docs/world.md, Geology): around Good Road, the southern polar coast
## with the marsh to the north, coal and copper show in outcrops, bog iron lies in wet ground near water,
## and iron veins hide under the turf (the dip needle shows them). No starmetal: that is Ruby's.
func _ore(cpos: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(cpos) + 777
	var kinds := ["copper_rock", "coal_rock", "coal_rock", "iron_vein", "bog_iron"]
	for k in r.randi_range(0, 3):
		for attempt in 16:
			var x := r.randi_range(2, N - 3)
			var y := r.randi_range(2, N - 3)
			if kind(x, y) != "grass" or level(x, y) != 0:
				continue
			var sp: String = kinds[r.randi_range(0, kinds.size() - 1)]
			var wet := moisture(x, y)
			if sp == "bog_iron" and wet < 0.6:
				continue  # bog iron forms only where groundwater seeps
			if sp != "bog_iron" and wet > 0.8:
				continue
			var clear := true
			for t in things:
				if Rect2(t.x - 1, t.y - 1, t.w + 2, t.d + 2).has_point(Vector2(x, y)):
					clear = false
			for py in range(y - 2, y + 3):
				for px in range(x - 2, x + 3):
					if kind(px, py) == "path":
						clear = false
			if clear:
				add_plant(sp, x, y, 0.8, "ore")
				things[-1]["blocks"] = true
				break
	for t in things.duplicate():  # a crag's cache shares its ledge with a copper outcrop, sometimes
		if String(t.name).begins_with("an old cache") and r.randf() < 0.6:
			add_plant("copper_rock", t.x + 1, t.y, 0.8, "ore")
			things[-1]["level"] = 1
			things[-1]["blocks"] = true


## The broken road (Fix the Road): one damage in each of the first five road chunks, across the path.
## [name, what fixes it, logs, tool, skill]
const DAMAGE := [
	["a fallen spruce across the road", "Clear", 0, "axe", ""],
	["the road washed out at the ford", "Mend", 4, "", ""],
	["a rockfall on the road", "Break up", 0, "Pickaxe", ""],
	["a mud hole by the camp", "Fill", 4, "", ""],
	["the bridge's broken planks", "Replank", 6, "", "Joinery and building › Pegs and joints"],
]


func add_damage(i: int) -> void:
	for y in range(12, 22):  # the first path (or bridge) tile across the middle of the chunk
		for x in N:
			var k := kind(x, y)
			if (k == "path" and i != 4) or (k == "bridge" and i == 4):
				add("damage", x, y, 1, 1, 0.6, level(x, y), DAMAGE[i][0])
				things[-1]["blocks"] = true
				things[-1]["dmg"] = i
				return


func remove_damage() -> void:
	things = things.filter(func(t): return t.kind != "damage")


## Solid rock between mine levels.
static func solid_rock() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "rock"
	for y in N:
		for x in N:
			c.setv(x, y, "wall")
	return c


## A mine level (10 Dec 2026): tunnels and chambers dug by random walks out from the middle, where you
## arrive; a ladder down at the far end of the longest tunnel; ore by depth (copper near the top, iron
## from level 5, coal all through); every 5th level a lift stop.
static func mine_level(level: int) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the mine, level %d" % level
	for y in N:
		for x in N:
			c.setv(x, y, "wall", 1)  # rock walls stand a level above the tunnel floor
	var r := RandomNumberGenerator.new()
	r.seed = level * 7919 + 17
	var mid := Vector2i(N / 2, N / 2)
	var far := mid
	var far_d := 0.0
	for walk in 5 + level / 5:
		var p := mid
		var dir: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][r.randi_range(0, 3)]
		for k in 70:
			for oy in range(-1, 1):
				for ox in range(-1, 1):
					var q := p + Vector2i(ox, oy)
					if q.x > 1 and q.y > 1 and q.x < N - 2 and q.y < N - 2:
						c.setv(q.x, q.y, "cave", 0)
			if r.randf() < 0.25:
				dir = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][r.randi_range(0, 3)]
			var nx: Vector2i = p + dir
			if nx.x > 2 and nx.y > 2 and nx.x < N - 3 and nx.y < N - 3:
				p = nx
			if Vector2(p - mid).length() > far_d:
				far_d = Vector2(p - mid).length()
				far = p
	for y in range(mid.y - 2, mid.y + 3):  # a chamber where you arrive
		for x in range(mid.x - 2, mid.x + 3):
			c.setv(x, y, "cave", 0)
	c.add("ladder", mid.x, mid.y - 2, 1, 1, 2.0, 0, "the ladder up")
	c.things[-1]["blocks"] = false
	c.add("ladder", far.x, far.y, 1, 1, 0.3, 0, "the ladder down")
	c.things[-1]["blocks"] = false
	if level % 5 == 0:
		c.add("ladder", mid.x + 2, mid.y + 2, 1, 1, 2.2, 0, "the lift")
		c.things[-1]["blocks"] = false
	var kinds: Array = ["coal_rock"]
	if level < 10:
		kinds.append("copper_rock")
	if level >= 5:
		kinds.append("iron_rock")
	var n := 0
	for attempt in 200:
		if n >= 6 + level / 3:
			break
		var x := r.randi_range(3, N - 4)
		var y := r.randi_range(3, N - 4)
		if c.kind(x, y) != "cave" or Vector2(Vector2i(x, y) - mid).length() < 3 or Vector2i(x, y) == far:
			continue
		var sp: String = kinds[r.randi_range(0, kinds.size() - 1)]
		# Good Road's old mine: coal throughout, copper above 10, iron from 5; no starmetal (Ruby's)
		c.add_plant(sp, x, y, 0.8, "ore")
		c.things[-1]["blocks"] = true
		n += 1
	return c


## A crag (10 Dec 2026): a 4 x 3 ledge one level up with no stairs, in some wild chunks, on open grass
## at least 3 tiles from any path, water or thing; an old cache on top that only a climber can reach
## (Knots and rope › Climbing rope).
func _crag(cpos: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(cpos) + 4242
	if r.randf() > 0.4:
		return
	for attempt in 12:
		var lx := r.randi_range(3, N - 8)
		var ly := r.randi_range(3, N - 7)
		var ok := true
		for yy in range(ly - 3, ly + 6):
			for xx in range(lx - 3, lx + 7):
				if kind(xx, yy) != "grass" or level(xx, yy) != 0:
					ok = false
		for t in things:
			if Rect2(lx - 2, ly - 2, 8, 7).intersects(Rect2(t.x, t.y, t.w, t.d)):
				ok = false
		if not ok:
			continue
		for yy in range(ly, ly + 3):
			for xx in range(lx, lx + 4):
				setv(xx, yy, "rise", 1)
		add_prop("chest", lx + 1, ly + 1, 0.6, "an old cache (climbers only)", 1)
		return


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
		if (abs(x - PATH_X) > 1 or not road) and c.level(x, y) == 0:
			c.add("tree", x, y, 1, 1, r.randf_range(5.0, 7.5), 0, "spruce", true)
	return c


## A route piece. Straight pieces enter at the north edge and leave at the south edge, both at PATH_X,
## level 0. A bend joins any two edges through the middle (PATH_X across, PATH_Y down), so the road
## can step east or west where the map road drifts.
const PATH_Y := 16

static func edge_point(d: Vector2i) -> Vector2i:
	if d == Vector2i(0, -1):
		return Vector2i(PATH_X, 0)
	if d == Vector2i(0, 1):
		return Vector2i(PATH_X, N - 1)
	if d == Vector2i(-1, 0):
		return Vector2i(0, PATH_Y)
	return Vector2i(N - 1, PATH_Y)


## Carve a path from an edge to the middle of the chunk (PATH_X, PATH_Y).
func path_to_middle(d: Vector2i) -> void:
	var a := edge_point(d)
	var m := Vector2i(PATH_X, PATH_Y)
	var p := a
	while p != m:
		if tiles[p.y][p.x] == "grass":
			setv(p.x, p.y, "path")
		p += Vector2i(signi(m.x - p.x), 0) if p.x != m.x else Vector2i(0, signi(m.y - p.y))
	setv(m.x, m.y, "path")


static func route(kind: String, seed: int, entry := Vector2i(0, -1), exit := Vector2i(0, 1)) -> ChunkData:
	var c := wild(seed, false)
	c.piece = kind
	var P := PATH_X
	if entry != Vector2i(0, -1) or exit != Vector2i(0, 1):
		kind = "bend"
		c.piece = "bend"
	match kind:
		"bend":  # the road turns: in from one edge, out of another, through the middle
			c.path_to_middle(entry)
			if exit != Vector2i.ZERO:
				c.path_to_middle(exit)
			c.add("rock", PATH_X + 3, PATH_Y + 3, 1, 1, 0.8, 0, "waymarker stone")
		"woods":  # deep spruce wood close on both sides
			for y in N:
				c.setv(P, y, "path")
			var r := RandomNumberGenerator.new()
			r.seed = seed + 17
			for i in 36:
				var x := r.randi_range(0, N - 1)
				var y := r.randi_range(0, N - 1)
				if abs(x - P) > 1:
					c.add("tree", x, y, 1, 1, r.randf_range(6.0, 8.5), 0, "spruce", true)
		"meadow":  # an open clearing: wildflowers, a few boulders
			for y in N:
				c.setv(P, y, "path")
			c.things.clear()
			c.add("rock", P - 6, 9, 2, 1, 0.9, 0, "boulder")
			c.add("rock", P + 4, 21, 1, 1, 0.7, 0, "boulder")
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
			c.add_prop("campfire", P - 3, 16, 0.9, "campfire")
			c.add("npc", P - 2, 18, 1, 1, 1.7, 0, "traveller")
		"ruin":  # walls of a house broken by the explosion
			for y in N:
				c.setv(P, y, "path")
			c.add("fence", P - 9, 10, 6, 1, 2.2, 0, "broken wall", true, true)
			c.add("fence", P - 9, 11, 1, 5, 1.6, 0, "broken wall", true, true)
			c.add("crate", P - 6, 13, 1, 1, 0.6, 0, "fallen stones", false, true)
			c.grime_patch(P - 6, 14, 9.0)  # the Grime has found the ruin first: a glimpse of what is coming
	# keep the trees off the road and off the piece's own ground
	c.things = c.things.filter(func(t): return t.kind != "tree" or (c.tiles[t.y][t.x] == "grass" and (kind == "bend" or abs(t.x - P) > 1) and not c._near_path(t.x, t.y)))
	return c


func _near_path(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var k := kind(x + dx, y + dy)
			if k == "path" or k == "stairs" or k == "bridge" or k == "stones":
				return true
	return false


## Good Road's inland side: the road climbs out of the waterfront past the townsfolk's homes (the
## explosion broke most of them), the smithy and the ranch yard; a lane turns east to Bud's farm.
static func good_road_inland() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "Good Road inland"
	for y in N:
		c.setv(PATH_X, y, "path")
	for x in range(PATH_X, N):
		c.setv(x, PATH_Y, "path")  # the lane to Bud's farm
	for x in range(4, PATH_X):
		c.setv(x, 8, "path")  # the town's back street
	c.add("house", 4, 3, 4, 4, 3.2, 0, "Bon Chance's house (damaged)", true, true)
	c.add("house", 10, 3, 5, 4, 3.6, 0, "Ida Knot's smithy (damaged)", true, true)
	c.add("crate", 15, 6, 1, 1, 0.9, 0, "anvil")
	c.add("house", 16, 2, 4, 4, 3.0, 0, "Quinn Tuple's house", true)
	c.add("house", 4, 11, 4, 4, 3.4, 0, "Dale Ease's house (damaged)", true, true)
	c.add("house", 24, 4, 5, 4, 3.4, 0, "Hank O'Hare's house", true)
	c.add("fence", 24, 9, 6, 1, 1.0, 0, "ranch yard fence")
	c.add("fence", 29, 10, 1, 4, 1.0, 0, "ranch yard fence")
	c.add("crate", 12, 10, 1, 1, 1.0, 0, "well")
	c.plant_bed(16, 6, 5, 2, Vector2i(0, 1), "analogous", 61)   # Quinn Tuple's front bed, seen from the back street
	c.add("npc", 13, 9, 1, 1, 1.7, 0, "Ida Knot")
	c.add("npc", 26, 11, 1, 1, 1.8, 0, "Hank O'Hare")
	c.add("ladder", 6, 27, 2, 1, 2.4, 0, "the old mine")  # Dale and Ida's old mine (10 Dec 2026)
	c.add("npc", 21, 7, 1, 1, 1.6, 0, "Quinn Tuple")
	c.add("npc", 9, 13, 1, 1, 1.75, 0, "Dale Ease")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Bud's farm (east), the Capital (inland)")
	for p in [[2, 20], [8, 24], [12, 28], [3, 29], [28, 26], [26, 22], [30, 30], [16, 22]]:
		c.add("tree", p[0], p[1], 1, 1, 6.5, 0, "spruce", true)
	c.add_prop("firewood", 9, 5, 0.7, "the smithy's charcoal wood")
	c.add_prop("firewood", 8, 13, 0.7, "woodpile")
	c.add_prop("chest", 20, 3, 0.6, "Quinn's chest")
	c.style_houses("goodroad")
	return c


## Bud Early's farm, east of the inland town: farmhouse, barn, the fields (your own western field and
## the southern field you must never enter), beehives and a small orchard.
static func buds_farm() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "Bud's farm"
	for x in range(0, 14):
		c.setv(x, PATH_Y, "path")
	for y in range(6, PATH_Y + 1):
		c.setv(13, y, "path")
	c.add("house", 11, 1, 5, 4, 3.6, 0, "Bud Early's farmhouse", true)
	c.add("house", 18, 1, 6, 5, 4.4, 0, "barn", true)
	c.things[-1]["style"] = "budbarn"   # section 14, Bud's farm: farm shapes built Good Road's way
	c.things[-2]["style"] = "budfarm"
	c.add_prop("iron-ax", 9, 7, 1.0, "the chopping block (Bud's axe)")
	c.add_prop("firewood", 10, 5, 0.7, "woodpile")
	c.add_prop("kindling", 6, 8, 0.3, "kindling")
	c.add_prop("chest", 17, 6, 0.6, "the shipping chest")
	c.add("crate", 16, 3, 1, 1, 1.0, 0, "ice box")  # Bud's ice box
	c.add("crate", 11, 21, 2, 2, 1.0, 0, "compost heap")  # by the western field: greens and browns in layers
	c.add("npc", 14, 7, 1, 1, 1.8, 0, "Bud Early")
	# the western field (the player's own bed), worked rows
	for y in range(19, 27):
		for x in range(2, 10):
			c.setv(x, y, "field")
	c.add("fence", 1, 18, 10, 1, 1.0, 0, "field fence")
	# the southern field: fenced off (never enter; it opens the quest Don't go South)
	for y in range(28, 32):
		for x in range(12, 30):
			c.setv(x, y, "field")
	c.add("fence", 12, 27, 18, 1, 1.2, 0, "the southern field's fence (keep out)")
	# beehives and the orchard
	for i in 4:
		c.add("crate", 22 + i * 2, 10, 1, 1, 0.9, 0, "beehive")
	for p in [[18, 16], [21, 16], [24, 16], [18, 20], [21, 20], [24, 20], [27, 18]]:
		c.add("tree", p[0], p[1], 1, 1, 4.5, 0, "apple tree", true)
	c.plant_bed(14, 8, 3, 7, Vector2i(-1, 0), "complementary", 71)  # the kitchen-garden border along the path
	c.add_plant("pea", 18, 12, 1.5, "garden pea (Bud's trellis)", "pea-mature")
	c.add_plant("nasturtium", 19, 12, 0.6, "nasturtium (by the door)", "nasturtium-mature")
	# wild corners (10 Dec 2026, plant actions): blueberries to forage, birches to cut
	for p in [[28, 4], [29, 6], [30, 3], [27, 7]]:
		c.add_plant("blueberry", p[0], p[1], 0.6, "wild blueberries")
	for p in [[3, 6], [5, 9], [2, 11], [7, 4], [4, 13]]:
		c.add_plant("birch", p[0], p[1], 6.0, "silver birch")
	return c


## The road's end for now: the Capital's outer wall across the way, with its gate (the city itself is
## still to build). The road comes in from the north.
static func capital_gate(entry: Vector2i) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the Capital's outer gate"
	c.path_to_middle(entry)
	for y in range(PATH_Y, 24):
		c.setv(PATH_X, y, "path")
	c.add("fence", 0, 24, PATH_X - 1, 1, 6.0, 0, "the Capital's outer wall", true)
	c.add("fence", PATH_X + 2, 24, N - PATH_X - 2, 1, 6.0, 0, "the Capital's outer wall", true)
	c.add("house", PATH_X - 2, 25, 1, 2, 8.0, 0, "gate tower", true)
	c.add("house", PATH_X + 2, 25, 1, 2, 8.0, 0, "gate tower", true)
	c.add("npc", PATH_X + 1, 22, 1, 1, 1.8, 0, "gate warden")
	for y in range(24, N):
		c.setv(PATH_X, y, "path")
		c.setv(PATH_X + 1, y, "path")
	return c


## The Capital, inside the outer gate (owner, 10 Dec 2026; section 14: an old European city, Prague and
## Budapest facades, pale limestone, copper roofs). Concentric walls: the outer wall is the gate chunk's;
## here the street runs to the inner wall and its gate, then opens into the square. The stalls are under
## the ground-floor arcades all round, none in the middle. Carrie Drop's grocery is on the west side.
static func capital_square() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the Capital"
	for y in N:
		for x in N:
			if y >= 9 and x >= 3:
				c.setv(x, y, "flags")
	for y in 9:
		c.setv(PATH_X, y, "flags")
		c.setv(PATH_X + 1, y, "flags")
	# the outer ring: tall houses along the street in from the gate
	c.add("house", 14, 0, 6, 5, 8.5, 0, "a merchant's house", true)
	c.add("house", 25, 0, 6, 5, 9.0, 0, "the toll house", true)
	# the inner wall and its gate
	c.add("fence", 0, 7, PATH_X - 1, 1, 5.0, 0, "the inner wall", true)
	c.add("fence", PATH_X + 3, 7, N - PATH_X - 3, 1, 5.0, 0, "the inner wall", true)
	c.add("house", PATH_X - 1, 6, 1, 2, 7.0, 0, "gate tower", true)
	c.add("house", PATH_X + 2, 6, 1, 2, 7.0, 0, "gate tower", true)
	# the square: arcaded houses on the north and west sides face it; the east side closes it
	c.add("house", 4, 9, 5, 4, 8.0, 0, "the guildhall", true)
	c.add("house", 10, 9, 5, 4, 9.0, 0, "the council house", true)
	c.add("house", 16, 9, 5, 4, 8.0, 0, "a chandler's", true)
	c.add("house", 25, 9, 5, 4, 8.5, 0, "a draper's", true)
	c.add("house", 0, 14, 5, 5, 8.0, 0, "a baker's", true)
	c.add("house", 0, 20, 5, 5, 8.5, 0, "Carrie Drop's grocery", true)
	c.add("house", 0, 26, 5, 5, 8.0, 0, "an apothecary", true)
	c.add("house", 28, 16, 4, 5, 8.0, 0, "a counting house", true)
	c.add("house", 28, 23, 4, 5, 8.5, 0, "a printer's", true)
	c.style_houses("capital")
	c.add("npc", 6, 22, 1, 1, 1.7, 0, "Carrie Drop")
	c.add("npc", 6, 15, 1, 1, 1.7, 0, "a stallholder")
	c.add("npc", 18, 14, 1, 1, 1.7, 0, "a council clerk")
	c.add("npc", 13, 25, 1, 1, 1.7, 0, "a carter")
	return c


## A junction on the north road (owner, 10 Dec 2026): a road leaves west, to Acorn or to Ruby.
static func junction(name: String) -> ChunkData:
	var c := wild(name.hash() & 0xffff, false)
	c.piece = name
	for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)]:
		c.path_to_middle(d)
	c.clear_paths()
	c.add("crate", PATH_X + 1, PATH_Y - 2, 1, 1, 2.4, 0, "signpost")
	c.things[-1]["arms"] = [["%s, WEST" % ("ACORN" if name.contains("Acorn") else "RUBY"), 0], ["CRYSTAL, NORTH", 0]]
	return c


## Where the Acorn and Ruby roads stop for now: the road runs on into a barrier and a sign.
static func road_end(entry: Vector2i, name: String) -> ChunkData:
	var c := wild(name.hash() & 0xffff, false)
	c.piece = name + " (to come)"
	c.path_to_middle(entry)
	c.clear_paths()
	c.add("fence", PATH_X - 1, PATH_Y + 1, 3, 1, 1.0, 0, "a barrier: the road beyond is to come")
	return c


## The north road climbs: at the foot of the mountains the land rises in rock on both sides; beyond,
## the mountain road winds between rock faces (levels you can climb with Knots and rope).
static func mountain_road(seed: int, foot: bool) -> ChunkData:
	var c := route("switchback" if not foot else "meadow", seed)
	c.piece = "the foot of the mountains" if foot else "the mountain road"
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for y in N:
		var wl := (10 if foot else 13) + r.randi_range(-1, 1)
		var wr := (28 if foot else 26) + r.randi_range(-1, 1)
		for x in N:
			if (x < wl or x > wr) and abs(x - PATH_X) > 2:
				c.setv(x, y, "rock")
				var into: int = (wl - x) if x < wl else (x - wr)  # how far into the rock: it climbs in steps
				c.levels[y][x] = clampi(1 + into / (3 if foot else 2), 1, 5)
	c.things = c.things.filter(func(t): return c.kind(t.x, t.y) != "rock")
	return c


## The edge of Crystal: tundra and snow, the road on into town.
static func crystal_edge() -> ChunkData:
	var c := wild(97, false)
	c.piece = "the edge of Crystal"
	_snow(c, 0.5)
	c.path_to_middle(Vector2i(0, -1))
	for y in range(PATH_Y, N):
		c.setv(PATH_X, y, "path")
	c.clear_paths()
	c.add("crate", PATH_X + 1, PATH_Y - 2, 1, 1, 2.4, 0, "signpost")
	c.things[-1]["arms"] = [["CRYSTAL", 0]]
	return c


static func _snow(c: ChunkData, share: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for y in N:
		for x in N:
			if c.kind(x, y) == "grass" and r.randf() < share + y * 0.5 / N:
				c.setv(x, y, "snow")


## Crystal (section 14: bright Norwegian colours on A-frame houses in a row along the flood wall; hygge,
## snow and warmth). The street runs in from the road and east to the summer passage gate. The bard
## Chance Encounter is here (owner).
static func crystal_street() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "Crystal"
	for y in N:
		for x in N:
			c.setv(x, y, "snow")
	for y in range(0, PATH_Y + 1):
		c.setv(PATH_X, y, "path")
	for x in range(PATH_X, N):
		c.setv(x, PATH_Y, "path")
	for x in range(2, N):
		c.setv(x, 13, "path")  # the street along the houses
	c.add("fence", 0, 4, PATH_X, 1, 3.0, 0, "the flood wall", true)
	c.add("fence", PATH_X + 2, 4, N - PATH_X - 2, 1, 3.0, 0, "the flood wall", true)
	var cols := [Color("b8362a"), Color("e0a832"), Color("3a6a9a"), Color("3a7a5a"), Color("f0ece0"), Color("c85a2a")]
	var k := 0
	for x in [2, 7, 12, 17, 25]:
		c.add("house", x, 6, 4, 5, 5.5, 0, ["the Lindqvist house", "a bakery", "the bards' house", "a lens grinder's", "the ice-cutters' hall"][k], true)
		c.things[-1]["style"] = "aframe"
		c.things[-1]["paint"] = cols[k % cols.size()]
		k += 1
	c.add("npc", 15, 15, 1, 1, 1.7, 0, "Chance Encounter")
	dog_yard(c, 3, 20, 4, 2)  # the dog yard (owner): eight circles below the street
	c.add("npc", 19, 21, 1, 1, 1.7, 0, "Ken Nell")
	c.add("npc", 21, 14, 1, 1, 1.7, 0, "Stu Potts")
	return c


## A dog yard (owner, 10 Dec 2026): each dog's circle is a pole with a chain; inside it a bowl and a dog
## box (a dog house on short feet). Circles never overlap: poles 4 tiles apart, chains 1.5 long.
static func dog_yard(c: ChunkData, x0: int, y0: int, cols: int, rows: int) -> void:
	var k := 0
	for j in rows:
		for i in cols:
			c.add("dogcircle", x0 + i * 4, y0 + j * 4, 1, 1, 1.2, 0, DOGS[k % DOGS.size()])
			c.things[-1]["blocks"] = true
			k += 1


const DOGS := ["Juniper", "Tok", "Birch", "Sable", "Kodiak", "Moss", "Flint", "Aurora"]  # proposed names


## Acorn (section 14): old-growth oaks, treehouses and ziplines. Spiral stairs round each great trunk rise
## to a railed platform with the canopy houses; ground-floor homes have their doors in the great roots.
## Oaks round about for hardwood (the summer passage gate asks for 100).
static func acorn() -> ChunkData:
	var c := wild(331, false)
	c.piece = "Acorn"
	c.things = c.things.filter(func(t): return t.kind != "tree" and t.get("sp", "") != "birch")
	c.path_to_middle(Vector2i(1, 0))
	for p in [[6, 6], [16, 4], [24, 9], [8, 18], [20, 20]]:
		c.add("greattree", p[0], p[1], 4, 4, 16.0, 0, "a great oak (treehouses)", true)
	for p in [[2, 12], [13, 12], [28, 16], [4, 26], [14, 27], [27, 26], [30, 4], [11, 1]]:
		c.add_plant("oak", p[0], p[1], 9.0, "oak")
	c.clear_paths()
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.7, 0, "an Acorn forester")
	return c


## Ruby (section 14): inside a blown-out volcanic cone. The east side is blown out, so the road walks
## straight in to the crater floor; homes stand on ledges round the inner walls; lava tubes open in the
## walls; the mine mouth is at the bottom. Starmetal only here (owner), with iron, copper and coal; a
## smelter turns iron ore into bars.
static func ruby() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "Ruby"
	var m := Vector2(15.5, 15.5)
	for y in N:
		for x in N:
			var dist := Vector2(x, y).distance_to(m)
			var breach: bool = x > 15 and absi(y - PATH_Y) <= 2
			if dist < 7.0 or breach:
				c.setv(x, y, "cave" if not breach else "path")
			else:
				c.setv(x, y, "rock")
				c.levels[y][x] = clampi(int((dist - 7.0) / 1.4) + 1, 1, 9)  # a tall cone: it stands on the range
	for y in range(PATH_Y - 2, PATH_Y + 3):
		for x in range(16, N):
			c.levels[y][x] = 0
	c.add("crate", 14, 14, 2, 2, 0.3, 0, "Ruby's mine mouth (to come)")
	for p in [[11, 11], [19, 11], [11, 19], [13, 21]]:
		c.add_plant("iron_rock", p[0], p[1], 0.8, "rust-stained rock")
	for p in [[10, 15], [18, 20], [20, 12]]:
		c.add_plant("starmetal_rock", p[0], p[1], 0.8, "starmetal-flecked stone")
	c.add_plant("coal_rock", 12, 9, 0.8, "coal seam")
	c.add_plant("copper_rock", 17, 9, 0.8, "copper-stained rock")
	c.add("crate", 21, PATH_Y - 2, 1, 1, 1.6, 0, "smelter")
	var homes := [[5, 6], [22, 4], [4, 21], [10, 2], [19, 25], [26, 9], [1, 13]]
	for h in homes:  # on the ledges: each home stands at its ledge's height
		c.add("house", h[0], h[1], 3, 3, 3.0, c.levels[h[1] + 2][h[0] + 2], "a ledge home", true)
		c.things[-1]["style"] = "ledge"
	for p in [[7, 10], [25, 21], [9, 25], [12, 4]]:
		c.add("crate", p[0], p[1], 1, 1, 1.0, c.levels[p[1]][p[0]], "a lava tube")
	c.add("npc", 22, PATH_Y + 1, 1, 1, 1.7, 0, "a Ruby smelter")
	return c


## The Research Station (section 14: about ten domes joined by corridors on the ground; while Grime holds
## it, horror in the spirit of Dead Space). Across the summer passage, with no way there until the crossing
## is built. Its dog yard (owner): where the handler keeps your team on this side.
static func research_station(yard: bool) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the Research Station" if not yard else "the Research Station's dog yard"
	for y in N:
		for x in N:
			c.setv(x, y, "snow")
	if yard:
		dog_yard(c, 4, 6, 4, 2)
		c.add("house", 22, 6, 4, 4, 3.2, 0, "the handler's hut", true)
		c.things[-1]["style"] = "aframe"
		c.things[-1]["paint"] = Color("8a8a8a")
		return c
	# the living room: one large dome at the centre; six dwellings round it, each on its own corridor;
	# three rooms opening straight off the living room: the kitchen, the workshop, the supply room
	var mid := Vector2(15.5, 15.5)
	c.add("dome", 12, 12, 8, 8, 4.8, 0, "the living room", true)
	c.add("crate", 15, 20, 2, 1, 0.4, 0, "the station's door")
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var at := mid + Vector2(cos(a), sin(a)) * 11.0
		var p0 := Vector2i(int(at.x) - 2, int(at.y) - 2)
		c.add("dome", p0.x, p0.y, 4, 4, 2.4, 0, "a dwelling", true)
		var p := Vector2i(int(mid.x), int(mid.y))
		var goal := Vector2i(int(at.x), int(at.y))
		while p != goal:  # the corridor, out from the living room
			p += Vector2i(signi(goal.x - p.x), 0) if absi(goal.x - p.x) >= absi(goal.y - p.y) else Vector2i(0, signi(goal.y - p.y))
			c.setv(p.x, p.y, "flags")
	for room in [["the kitchen", Vector2i(20, 14)], ["the workshop", Vector2i(9, 14)], ["the supply room", Vector2i(14, 20)]]:
		c.add("dome", room[1].x, room[1].y, 3, 3, 1.8, 0, room[0], true)
	c.grime_patch(15.0, 16.0, 11.0)  # the Grime holds it
	return c


## The mountain range round Ruby (owner): rocky plateaus, terrace above terrace, with stairs between
## them, north and south of the city. rise: +1 when the land climbs going south, -1 going north.
static func plateau(seed: int, rise: int) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the mountains round Ruby"
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for y in N:
		var band := y / 8 if rise >= 0 else (N - 1 - y) / 8
		for x in N:
			var l := 2 + band + (1 if x < 6 or x > 25 else 0)
			c.setv(x, y, "rise" if r.randf() < 0.7 else "rock", l)
	for b in range(0, 3):  # stairs at each terrace's edge, two flights a terrace
		for sx in [8 + b * 3, 20 - b * 2]:
			var y_low: int = (b + 1) * 8 - 1 if rise >= 0 else N - (b + 1) * 8  # the low terrace's edge row
			var dir := Vector2i(0, 1) if rise >= 0 else Vector2i(0, -1)  # toward the terrace above
			c.setv(sx, y_low, "rise", c.levels[y_low][sx])
			c.stair(sx, y_low, dir)
	for k in 10:
		var bx := r.randi_range(1, N - 3)
		var by := r.randi_range(1, N - 3)
		if c.kind(bx, by) != "stairs":
			c.add("rock", bx, by, 1, 1, 0.9, c.levels[by][bx], "boulder")
	return c


## Inside the Research Station (owner, 11 Dec 2026). Before the Grime the researchers tested it on
## rabbits, weasels and a wolf (and raccoons, wolverines, monkeys: anything could be in a lab). Now the
## Grime holds it: flickering lights, knocked-over furniture, used bandages, journals. The living room in
## the middle with the big ones in it; the kitchen, workshop and supply room off it; six dwellings round
## about; air ducts (one tile wide) that the big ones can't follow you into, where the weasels live. Two
## doors to get working: the outer door and the inner one. Two researchers who escaped the Grime hide in
## the supply room. Contaminated researchers attack but can only be knocked out.
const STATION_ROOMS := {
	"the living room": Rect2i(10, 10, 12, 12), "the kitchen": Rect2i(24, 11, 6, 8), "the workshop": Rect2i(2, 11, 6, 8),
	"the supply room": Rect2i(12, 25, 8, 5), "dwelling 1": Rect2i(2, 2, 5, 5), "dwelling 2": Rect2i(13, 2, 6, 5),
	"dwelling 3": Rect2i(25, 2, 5, 5), "dwelling 4": Rect2i(1, 24, 5, 5), "dwelling 5": Rect2i(25, 24, 5, 5), "dwelling 6": Rect2i(7, 26, 4, 4),
}
const STATION_ENEMIES := [["wolf", 14, 15], ["wolverine", 18, 12], ["researcher", 26, 14], ["raccoon", 27, 16],
	["researcher", 4, 14], ["monkey", 5, 16], ["grimed rabbit", 3, 3], ["researcher", 27, 4], ["monkey", 27, 26],
	["weasel", 10, 8], ["weasel", 1, 15], ["weasel", 30, 18]]
const JOURNALS := [
	"Day 12. The new filtration rig works! We'll have the whole sample catalogued by midwinter. Celebrated with burnt pancakes.",
	"Day 40. Exposure trials: the rabbits first, then the weasels. The Grime binds to fat, not bone. Fascinating. Ty bet me a week of dishes the wolf would be immune. He lost.",
	"Day 71. Everyone's tired but we're close. Movie night in the living room; somebody made popcorn on the soldering plate.",
	"Day 96. The wolf got out of its pen. Nobody hurt. Nobody laughing, either.",
	"Day 103. Three of us are showing signs. We're mixing a stopgap: charcoal, berries, ice to keep it cold. It holds the Grime back a day at a time. It is not a cure.",
	"Day 110. We rushed the full cure. It failed. Petra and I have locked ourselves in the supply room. If you read this: the stopgap works if it's taken every day. The real cure needs proper work. Please. (Ty)",
]


static func station_inside() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "inside the Research Station"
	for y in N:
		for x in N:
			c.setv(x, y, "wall", 1)
	var cut := func(r: Rect2i, kind: String):
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if c.inside(x, y) and (kind != "duct" or c.kind(x, y) == "wall"):
					c.setv(x, y, kind, 0)
	for room in STATION_ROOMS:
		cut.call(STATION_ROOMS[room], "flags")
	for r in [Rect2i(8, 14, 2, 2), Rect2i(22, 14, 2, 2), Rect2i(15, 22, 2, 3), Rect2i(15, 7, 2, 3),  # corridors
			Rect2i(4, 7, 2, 4), Rect2i(27, 7, 2, 4), Rect2i(3, 19, 2, 5), Rect2i(27, 19, 2, 5), Rect2i(10, 27, 2, 2),
			Rect2i(21, 22, 2, 10)]:  # the airlock corridor out to the south
		cut.call(r, "flags")
	for r in [Rect2i(3, 8, 26, 1), Rect2i(1, 8, 1, 16), Rect2i(30, 8, 1, 16), Rect2i(1, 23, 9, 1), Rect2i(23, 23, 8, 1)]:  # the ducts
		cut.call(r, "duct")
	c.add("door", 21, 30, 2, 1, 2.6, 0, "the outer door (broken)")
	c.things[-1]["blocks"] = false  # a door you walk through; fixed, it seals behind you
	c.add("door", 21, 23, 2, 1, 2.6, 0, "the inner door (broken)")
	c.things[-1]["blocks"] = false
	for k in JOURNALS.size():
		var at: Array = [[4, 3], [15, 3], [26, 13], [12, 12], [5, 12], [16, 27]][k]
		c.add("journal", at[0], at[1], 1, 1, 0.3, 0, "journal %d" % (k + 1))
		c.things[-1]["blocks"] = false
	for at in [[12, 11], [20, 20], [27, 12], [4, 17], [15, 4], [26, 25]]:
		c.add("flicker", at[0], at[1], 1, 1, 0.1, 0, "a flickering light")
		c.things[-1]["blocks"] = false
	for f in [["an overturned table", 17, 17], ["a knocked-over chair", 13, 19], ["a knocked-over chair", 25, 16], ["an overturned table", 3, 16], ["a toppled shelf", 28, 4]]:
		c.add("crate", f[1], f[2], 1, 1, 0.5, 0, f[0])
	for at in [[11, 20], [19, 11], [26, 17], [6, 15], [14, 28]]:
		c.add("bandage", at[0], at[1], 1, 1, 0.05, 0, "used bandages")
		c.things[-1]["blocks"] = false
	c.add("crate", 6, 12, 1, 1, 1.0, 0, "the lab bench")
	c.add("npc", 14, 26, 1, 1, 1.7, 0, "Petra Dish")
	c.add("npc", 17, 27, 1, 1, 1.7, 0, "Ty Tration")
	for e in STATION_ENEMIES:
		c.animals.append([e[0], e[1], e[2]])
	return c


## Taiga round the Research Station (owner): after the crossing, if your HP is low you can look about a
## little for food: berries, rabbits, the odd deer, wolves too.
static func taiga(seed: int) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "the taiga by the Research Station"
	_snow(c, 0.35)
	for k in 5:
		var x := (seed >> (k * 3)) % 28 + 2
		var y := (seed >> (k * 4 + 1)) % 28 + 2
		if c.kind(x, y) == "grass" or c.kind(x, y) == "snow":
			c.add_plant("blueberry", x, y, 0.6, "wild blueberries")
	return c


## The summer passage gate (owner): the easternmost part of Crystal, a toll gate with what it takes to
## cross written up on a board.
static func passage_gate() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the summer passage gate"
	for y in N:
		for x in N:
			c.setv(x, y, "snow")
	for x in range(0, 26):
		c.setv(x, PATH_Y, "path")
	c.add("fence", 0, 4, N, 1, 3.0, 0, "the flood wall", true)
	c.add("house", 20, 10, 3, 3, 3.6, 0, "the toll house", true)
	c.things[-1]["style"] = "aframe"
	c.things[-1]["paint"] = Color("6a4a8a")
	c.add("fence", 24, 5, 1, PATH_Y - 5, 1.4, 0, "the toll gate (shut)", true)
	c.add("fence", 24, PATH_Y + 1, 1, N - PATH_Y - 1, 1.4, 0, "the toll gate (shut)", true)
	c.add("fence", 24, PATH_Y, 1, 1, 1.2, 0, "the toll bar", true)
	c.add("crate", 22, PATH_Y + 2, 1, 1, 2.2, 0, "the requirements board")
	c.add("npc", 19, PATH_Y + 1, 1, 1, 1.7, 0, "the toll keeper")
	for y in N:  # beyond the gate: the frozen way east
		for x in range(26, N):
			c.setv(x, y, "ice")
	return c


## Nothing solid left standing on a path (wild chunks scatter trees and stones before the road is laid).
func clear_paths() -> void:
	things = things.filter(func(t): return not (t.blocks and kind(t.x, t.y) == "path"))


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
	if k == "sea" or k == "river" or k == "wall":
		return false
	for t in things:
		if t.blocks and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.d:
			return false
	return true
