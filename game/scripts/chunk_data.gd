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
	for p in [["Bud Early", 16, 10, 1.8], ["Lee Starbeard", 18, 8, 1.8], ["Bon Chance", 13, 9, 1.7], ["Quinn Tuple", 15, 8, 1.6],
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
var wild3d: Array = []        # [species, tx, ty]: modelled animals of the zone (Ecology), shown in 3D
var zone := "S Arctic"        # the ecosystem zone (World.zone_of)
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
	var shallows: Array = []
	for ty in N:
		for tx in N:
			var k := kind(tx, ty)
			if k == "sand":
				sandy.append(Vector2i(tx, ty))
			if k == "sea" and (tx + ty) % 3 == 0:
				shallows.append(Vector2i(tx, ty))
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
	# (Ecology: each one's chance follows how many of the species it stands for are left in the zone)
	var want: Array = []
	var ab := func(k: String) -> float: return Ecology.stand_in(k, zone)
	if dry.size() > 40:
		for i in r.randi_range(0, 2):
			if r.randf() < ab.call("rabbit"):
				want.append(["rabbit", dry])
	if trees >= 8 and dry.size() > 40 and r.randf() < 0.5 * ab.call("deer"):
		want.append(["deer", dry])
	if wet > 0.8 and damp.size() > 4:
		if r.randf() < 0.6 * ab.call("heron"):
			want.append(["heron", damp])
		for i in r.randi_range(1, 2):
			if r.randf() < ab.call("frog"):
				want.append(["frog", damp])
	if sandy.size() > 10:
		for i in r.randi_range(1, 2):
			if r.randf() < ab.call("gull"):
				want.append(["gull", sandy])
	if r.randf() < 0.35 * ab.call("raven") and dry.size() > 0:
		want.append(["raven", dry])
	# the zone's modelled animals (3D): up to two, picked by rarity and how many are left
	var kinds := Ecology.modelled(zone)
	var by_road := dry.filter(func(p): return _by_road(p, 4))    # where you can see them from the road (3D: woods elsewhere)
	if not by_road.is_empty():
		dry = by_road
	if not kinds.is_empty() and dry.size() + sandy.size() > 10:
		for i in r.randi_range(0, 2 if sandy.size() < 10 else 4):
			var sp := Ecology.pick(zone, kinds, r)
			if sp == "" or r.randf() >= 0.6:
				continue
			var pl := Ecology.place(sp)
			var where: Array = sandy if pl != "land" else dry      # shore birds on the sand
			if where.size() < 6:
				continue
			var air := Ecology.FLYING.has(sp) and r.randf() < float(Ecology.FLYING[sp][1])
			if air and wild3d.any(func(w): return w.size() > 3 and w[3] == "air"):
				air = false                                        # one bird circling over a chunk is plenty
			var spot3: Vector2i = where[r.randi_range(0, where.size() - 1)]
			wild3d.append([sp, spot3.x, spot3.y, "air" if air else "ground"])
	var small := Ecology.critters(zone)        # and perhaps one insect by the road, at life size
	if not small.is_empty() and dry.size() > 6 and r.randf() < 0.5:
		var sp2 := Ecology.pick(zone, small, r)
		if sp2 != "":
			var spot4: Vector2i = dry[r.randi_range(0, dry.size() - 1)]
			wild3d.append([sp2, spot4.x, spot4.y, "critter"])
	var perch := Ecology.perchers(zone)        # a woodpecker on a snag by the road, now and then
	if not perch.is_empty() and dry.size() > 6 and r.randf() < 0.15:
		var spot6: Vector2i = dry[r.randi_range(0, dry.size() - 1)]
		wild3d.append([perch[r.randi_range(0, perch.size() - 1)], spot6.x, spot6.y, "perch"])
	var swims := Ecology.swimmers(zone)        # krill and plankton in the water near a shore
	if not swims.is_empty() and not sandy.is_empty() and not shallows.is_empty() and r.randf() < 0.6:
		var near := shallows.filter(func(p): return sandy.any(func(q): return absi(p.x - q.x) + absi(p.y - q.y) < 5))
		if not near.is_empty():
			var sp3: String = swims[r.randi_range(0, swims.size() - 1)]
			var spot5: Vector2i = near[r.randi_range(0, near.size() - 1)]
			wild3d.append([sp3, spot5.x, spot5.y, "swarm"])
	for a in want.slice(0, 4):
		var spot: Vector2i = a[1][r.randi_range(0, a[1].size() - 1)]
		animals.append([a[0], spot.x, spot.y])


func _by_road(p: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var k := kind(p.x + dx, p.y + dy)
			if k == "path" or k == "lane":
				return true
	return false


## Ore (10 Dec 2026): a few stained rocks on open ground in wild chunks (copper, iron, coal), a hidden
## iron vein now and then (the dip needle shows it), and starmetal-flecked stone on top of crags.
func _ore(cpos: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(cpos) + 777
	var kinds := ["copper_rock", "iron_rock", "coal_rock", "iron_vein"]
	for k in r.randi_range(0, 3):
		for attempt in 10:
			var x := r.randi_range(2, N - 3)
			var y := r.randi_range(2, N - 3)
			if kind(x, y) != "grass" or level(x, y) != 0:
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
				add_plant(kinds[r.randi_range(0, kinds.size() - 1)], x, y, 0.8, "ore")
				things[-1]["blocks"] = true
				break
	for t in things.duplicate():  # a crag's cache shares its ledge with starmetal, sometimes
		if String(t.name).begins_with("an old cache") and r.randf() < 0.6:
			add_plant("starmetal_rock", t.x + 1, t.y, 0.8, "ore")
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
## from level 5, coal all through, starmetal rare below 15); every 5th level a lift stop.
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
		if level >= 15 and r.randf() < 0.12:
			sp = "starmetal_rock"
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


## A town's square where roads meet (owner, 16 Dec 2026: getting there by land). Each town's own look is
## still to build (docs/world.md has them); for now a square of paving, houses round it, a signpost
## naming the roads, a townsperson, and in Crystal the way into Ken's yard and the town.
const TOWN_ROADS := {
	"Capital": "Good Road (south), Cotyledon (west), Ruby and Crystal (north)",
	"Cotyledon": "the Capital (east), Acorn (north)",
	"Acorn": "Cotyledon (south)",
	"Ruby": "the Capital (south), Crystal (north)",
	"Crystal": "Ruby (south); the summer passage beyond the town",
	"Research Station": "Basket (south); the summer passage back to Crystal",
	"Basket": "the Research Station (north), Bird (east), Tidal (south)",
	"Bird": "Basket (west); the cliff swallows fly to Good Road, the Capital, Crystal and Tidal",
	"Tidal": "Basket (north), Coldspot (south); by sea to Pirate's Cove",
	"Coldspot": "Tidal (north); by sea to Good Road",
	"Pirate's Cove": "by sea only: the Capital, Tidal",
}


static func town(name: String, seed: int, exits: Array) -> ChunkData:
	match name:          # the towns built from their notes (owner, 17 Dec 2026; docs/world.md, Buildings)
		"Cotyledon":
			return cotyledon(seed, exits)
		"Acorn":
			return acorn(seed, exits)
		"Ruby":
			return ruby(seed, exits)
		"Capital":
			return capital(seed, exits)
		"Crystal":
			return crystal(seed, exits)
		"Basket":
			return basket(seed, exits)
		"Bird":
			return bird(seed, exits)
		"Tidal":
			return tidal(seed, exits)
		"Coldspot":
			return coldspot(seed, exits)
		"Research Station":
			return research_station(seed, exits)
		"Pirate's Cove":
			return pirates_cove(seed, exits)
	var c := wild(seed, false)
	c.piece = "town: " + name
	c.things.clear()
	for d in exits:
		c.path_to_middle(d)
	for y in range(PATH_Y - 4, PATH_Y + 5):
		for x in range(PATH_X - 6, PATH_X + 7):
			c.setv(x, y, "path")
	var spots := [[PATH_X - 12, PATH_Y - 9], [PATH_X + 8, PATH_Y - 9], [PATH_X - 12, PATH_Y + 6], [PATH_X + 8, PATH_Y + 6],
		[PATH_X - 4, PATH_Y - 10], [PATH_X - 4, PATH_Y + 7]]
	var k := 0
	for sp in spots:
		var x: int = clampi(sp[0], 1, N - 5)
		var y: int = clampi(sp[1], 1, N - 4)
		var clear := true
		for yy in range(y, y + 3):
			for xx in range(x, x + 4):
				if c.tiles[yy][xx] == "path":
					clear = false
		if clear:
			c.add("house", x, y, 4, 3, 5.0, 0, "%s home %d" % [name, k + 1], true)
			k += 1
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: %s. Roads: %s" % [name, TOWN_ROADS.get(name, "")])
	c.add("npc", PATH_X - 2, PATH_Y + 1, 1, 1, 1.8, 0, "a townsperson of %s" % name)
	if name == "Crystal":
		c.add("way", PATH_X + 4, PATH_Y + 2, 1, 1, 2.0, 0, "the way into Crystal")
	if name == "Capital":        # Carrie Drop at her grocery stall in the square (owner: she sends you north)
		c.add("npc", PATH_X + 3, PATH_Y + 3, 1, 1, 1.7, 0, "Carrie Drop")
		c.add("crate", PATH_X + 4, PATH_Y + 3, 1, 1, 0.8, 0, "Carrie's grocery stall")
	return c


## Crystal (docs/world.md; owner, 10 Dec 2026): A-frame houses in bright Norwegian colours in a row along the
## flood wall. The sea to the north, the wall's top (the quay) and a promenade, the row of A-frames on it, the
## square in the middle and the arch into Ken's yard. Shown in 3D by Crystal3D.
const CRYSTAL_QUAY := 6
static func crystal(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Crystal"
	c.things.clear()
	for y in N:                                       # snow lying over the town (owner, 23 Dec 2026: Crystal has snow)
		for x in N:
			if c.tiles[y][x] == "grass":
				c.setv(x, y, "snow")
	for y in CRYSTAL_QUAY:
		for x in N:
			c.setv(x, y, "sea")
	for y in range(CRYSTAL_QUAY, CRYSTAL_QUAY + 2):
		for x in N:
			c.setv(x, y, "stones")
	for x in range(1, N - 1):
		c.setv(x, CRYSTAL_QUAY + 2, "path")
	for d in exits:
		if d != Vector2i(0, -1):
			c.path_to_middle(d)
	for y in range(CRYSTAL_QUAY + 2, PATH_Y + 4):
		for x in range(PATH_X - 1, PATH_X + 2):
			c.setv(x, y, "path")
	for y in range(PATH_Y - 3, PATH_Y + 4):
		for x in range(PATH_X - 5, PATH_X + 6):
			c.setv(x, y, "path")
	var k := 0
	for x in [1, 5, 9, 13, 26]:
		c.add("house", x, CRYSTAL_QUAY + 3, 3, 4, 6.5, 0, "Crystal home %d" % (k + 1), true)
		c.things[c.things.size() - 1]["style"] = "aframe"
		k += 1
	c.add("boat", 16, 2, 3, 1, 0.8, 0, "a boat moored by the flood wall")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Crystal. Roads: %s" % TOWN_ROADS.get("Crystal", ""))
	c.add("npc", PATH_X - 2, PATH_Y + 1, 1, 1, 1.8, 0, "a townsperson of Crystal")
	c.add("way", PATH_X + 4, PATH_Y + 2, 1, 1, 2.0, 0, "the way into Crystal")
	return c



# ---------- the eastern continent and the islands (owner, 23 Dec 2026: put it on the map) ----------

## A road in from an edge to the middle that stays walkable over levels: at each step up or down it lays a
## stair on the lower tile, pointing to the higher one (the 2D world's rule for changing level).
func path_over_levels(d: Vector2i, keep_levels := true) -> void:
	var a := edge_point(d)
	var m := Vector2i(PATH_X, PATH_Y)
	var p := a
	var prev := Vector2i(-1, -1)
	while true:
		if tiles[p.y][p.x] != "stairs":
			tiles[p.y][p.x] = "path"
		if prev.x >= 0:
			var lp: int = levels[prev.y][prev.x]
			var lq: int = levels[p.y][p.x]
			if lq == lp + 1:
				stair(prev.x, prev.y, p - prev)
			elif lp == lq + 1:
				stair(p.x, p.y, prev - p)
		if p == m:
			break
		prev = p
		if p.x != m.x and (p.y == m.y or d.x != 0):
			p.x += signi(m.x - p.x)
		else:
			p.y += signi(m.y - p.y)


## Level bands, top row to bottom: [first row, level, tile]. Keeps the edges where roads come in at level 0
## by ramping (path_over_levels lays the stairs).
func bands(rows: Array) -> void:
	for b in rows:
		for y in range(int(b[0]), N):
			for x in N:
				levels[y][x] = int(b[1])
				tiles[y][x] = String(b[2])


## Basket (docs/world.md; mock-up 9 Dec 2026): houses far apart on the prairie with wraparound porches, and
## an old-west store street of false fronts on a boardwalk. The track runs through north to south.
static func basket(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Basket"
	c.things.clear()
	for y in N:
		for x in N:
			c.setv(x, y, "prairie")
	for d in exits:
		c.path_to_middle(d)
	for y in N:                                       # the track
		for x in range(PATH_X - 1, PATH_X + 2):
			c.setv(x, y, "path")
	for y in range(3, 27):                            # the boardwalks either side
		c.setv(PATH_X - 2, y, "boardwalk")
		c.setv(PATH_X + 2, y, "boardwalk")
	var stores := [["the general store", PATH_X - 8, 4], ["the saloon", PATH_X + 3, 4], ["the assay office", PATH_X - 8, 20], ["the hotel", PATH_X + 3, 20]]
	for st in stores:
		c.add("store", int(st[1]), int(st[2]), 5, 6, 6.8, 0, String(st[0]))
	c.add("tower", PATH_X + 5, 12, 2, 2, 11.0, 0, "the water tower")
	c.add("prop", PATH_X - 2, 12, 1, 1, 1.0, 0, "hitching rail", false, false, "hitching rail")
	c.add("porch", 2, 23, 8, 6, 6.8, 0, "a porch house at the edge of town")
	c.add("windmill", 10, 27, 1, 1, 8.0, 0, "the windmill pump")
	_ring(c, "Basket")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Basket. Roads: %s" % TOWN_ROADS.get("Basket", ""))
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.8, 0, "a townsperson of Basket")
	c.add("npc", PATH_X + 3, 10, 1, 1, 1.75, 0, "a shopkeeper of Basket")
	return c


## A farm on the prairie near Basket: one porch house, far from the next (owner: houses far apart).
static func basket_farm(seed: int) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "a Basket farm"
	c.things.clear()
	for y in N:
		for x in N:
			c.setv(x, y, "prairie")
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var x := r.randi_range(4, 16)
	var y := r.randi_range(4, 18)
	c.add("porch", x, y, 8, 6, 6.8, 0, "a porch house")
	c.add("windmill", x + 10, y + 3, 1, 1, 8.0, 0, "a windmill pump")
	return c


## Bird (owner's notes, 22 Dec 2026): a sea cliff. The moor on top with four houses and the alleys to the
## cliff ways; three ledges down the face, each with two homes carved into the rock above it; the dock just
## above the sea with the home and fish shop and four small boats. The sea is to the south. In 3D the levels
## stand tall (Bird3D.SCALE) so the face is a real cliff; stairs (the tourists' way) link every ledge.
static func bird(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Bird"
	c.things.clear()
	c.bands([[0, 0, "grass"], [3, 4, "grass"], [9, 3, "turf"], [13, 2, "turf"], [17, 1, "turf"], [21, 0, "dock"], [25, 0, "sea"]])
	for x in N:                                       # the approach from inland rises to the moor
		c.levels[1][x] = 1
		c.levels[2][x] = 2
		c.tiles[1][x] = "grass"
		c.tiles[2][x] = "grass"
	for x in N:
		c.levels[3][x] = 3
	for x in N:
		c.levels[4][x] = 4
	for d in exits:
		if d.x != 0:                                 # a road from the side ramps up from the land's level
			var ex := 0 if d.x < 0 else N - 1
			var st := 1 if d.x < 0 else -1
			for i in 3:
				for y in range(PATH_Y - 3, PATH_Y + 2):
					c.levels[y][ex + st * i] = mini(i, int(c.levels[y][ex + st * 3]))
		c.path_over_levels(d)
	for y in range(5, 25):                           # the tourist stairs, a way down every ledge
		if c.tiles[y][26] != "stairs":
			c.setv(26, y, "path")
	for y in [9, 13, 17, 21]:
		c.stair(26, y, Vector2i(0, -1))
	for y in [1, 2, 3, 4]:
		c.stair(26, y - 1, Vector2i(0, 1))
	var k := 0
	for row in [9, 13, 17]:                           # two carved homes above each ledge
		for x in ([3, 13] if row != 13 else [5, 15]):
			c.add("flat", x, row, 7, 1, 3.4, int(c.levels[row][x]), "Bird home %d" % (k + 1))
			k += 1
	for i in 4:                                       # the moor's four houses, alleys between
		c.add("house", 2 + i * 7, 5, 4, 3, 4.0, 4, "Bird moor house %d" % (i + 1), true)
		c.things[-1]["style"] = "moor"
		for y in range(5, 9):
			if c.tiles[y][6 + i * 7] == "grass":
				c.setv(6 + i * 7, y, "alley")
	c.add("shop", 4, 21, 8, 3, 6.0, 0, "the home and fish shop")
	for i in 4:
		c.add("boat", 3 + i * 5, 26, 3, 1, 0.8, 0, "a small fishing boat")
	c.add("ladder", 2, 24, 1, 1, 1.0, 0, "the one ladder to the waterline")
	_ring(c, "Bird")
	for t in c.things:                               # the ring on the ledge it sits on
		if t.kind == "ring":
			t.level = int(c.levels[t.y][t.x])
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 2, "signpost: Bird. Roads: %s" % TOWN_ROADS.get("Bird", ""))
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.75, 2, "a climber of Bird")
	c.add("npc", 8, 23, 1, 1, 1.7, 0, "the fishmonger of Bird")
	return c


## Tidal (owner's notes): ships on stilts over the estuary, joined by boardwalks; a beach town of fishing and
## tides. The estuary to the west, the beach, then the town's square inland.
static func tidal(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Tidal"
	c.things.clear()
	for y in N:
		for x in N:
			c.setv(x, y, "mud" if x < 12 else ("sand" if x < 16 else "grass"))
	for d in exits:
		c.path_to_middle(d)
	for x in range(1, 16):                            # the boardwalk out over the mud, and its spur
		c.setv(x, PATH_Y, "pier")
	for y in range(2, 30):
		c.setv(7, y, "pier")
	var ships := [[1, 2], [9, 2], [1, 18], [9, 18], [1, 9]]
	for i in ships.size():
		var sp: Array = ships[i]
		if i == 4:
			continue
		c.add("ship", int(sp[0]), int(sp[1]), 5, 11, 9.0, 0, "Tidal ship home %d" % (i + 1))
	c.add("ship", 9, 8, 5, 6, 8.0, 0, "Tidal ship home 5")
	c.add("rack", 13, PATH_Y + 2, 2, 1, 1.8, 0, "the fish-drying rack")
	_ring(c, "Tidal")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Tidal. Roads: %s" % TOWN_ROADS.get("Tidal", ""))
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.75, 0, "a townsperson of Tidal")
	c.add("npc", 7, 24, 1, 1, 1.7, 0, "a clammer of Tidal")
	return c


## Coldspot (owner's notes): one great temple front carved shallowly into the glacier's ice, in the spirit of
## Al-Khazneh; massive doors at ground level into the great hall. Inside the blast radius it is broken; homes
## outside it are carved into the ice with dogleg entrances, light reflected deep into them. The glacier stands
## to the north.
static func coldspot(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Coldspot"
	c.things.clear()
	for y in N:
		for x in N:
			c.setv(x, y, "snow")
	for y in 7:
		for x in N:
			if x < PATH_X - 2 or x > PATH_X + 2:
				c.setv(x, y, "wall")                 # the glacier's face: ice, not walkable (a pass for the road)
	for d in exits:
		c.path_to_middle(d)
	for y in range(7, PATH_Y + 3):                   # the way up to the great doors
		for x in range(8, 13):
			c.setv(x, y, "ice")
	c.add("temple", 2, 0, 16, 7, 18.0, 0, "the great front")
	for i in 2:                                       # homes carved into the ice beyond the pass (dogleg entrances)
		c.add("icehome", [25, 28][i], 3, 3, 4, 5.0, 0, "a Coldspot ice home")
	c.add("crater", 24, 20, 7, 7, 1.0, 0, "the blast's broken ground")
	_ring(c, "Coldspot")
	c.add("rock", PATH_X + 3, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Coldspot. Roads: %s" % TOWN_ROADS.get("Coldspot", ""))
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.75, 0, "a townsperson of Coldspot")
	return c


## The Research Station from outside (owner's notes): about ten domes on the ice, joined by corridors on the
## ground; the way in leads to the station itself (scenes/station.tscn).
static func research_station(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Research Station"
	c.things.clear()
	for y in N:
		for x in N:
			c.setv(x, y, "snow")
	for d in exits:
		c.path_to_middle(d)
	var domes := [[3, 3, 5], [11, 2, 6], [25, 2, 5], [26, 9, 4], [3, 11, 4], [25, 19, 5], [4, 22, 5], [10, 24, 4], [15, 26, 4], [11, 9, 5]]
	for i in domes.size():
		var dm: Array = domes[i]
		c.add("dome", int(dm[0]), int(dm[1]), int(dm[2]), int(dm[2]), float(dm[2]) * 0.5, 0, "station dome %d" % (i + 1))
	c.add("way", 16, 20, 1, 1, 2.0, 0, "the way into the Research Station")
	_ring(c, "Research Station")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: the Research Station. Roads: %s" % TOWN_ROADS.get("Research Station", ""))
	return c


## Pirate's Cove (owner's notes): the crescent island; a harbour with a cave: huts, stilt boats and cave
## dwellings, sea-glass windows and fences, a crow's nest far above a tropical treeline.
static func pirates_cove(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Pirate's Cove"
	c.things.clear()
	var mid := Vector2(16, 16)
	for y in N:
		for x in N:
			var r := Vector2(x, y).distance_to(mid)
			var bay := Vector2(x, y).distance_to(Vector2(16, 26))
			if r > 15.5 or bay < 8.0:
				c.setv(x, y, "sea")
			elif r > 13.0 or bay < 10.0:
				c.setv(x, y, "sand")
	for y in range(9, 22):
		c.setv(16, y, "path")
	for x in range(8, 25):
		c.setv(x, 16, "path")
	c.add("cave", 12, 3, 8, 4, 7.0, 0, "the harbour cave")
	for i in 4:
		c.add("hut", [6, 22, 6, 22][i], [9, 9, 12, 12][i], 3, 3, 3.6, 0, "a Pirate's Cove hut")
	for i in 3:
		c.add("ship", 9 + i * 5, 25, 3, 5, 6.0, 0, "a stilt boat")
	c.add("nest", 25, 5, 2, 2, 16.0, 0, "the crow's nest")
	for i in 10:
		c.add("palm", [3, 5, 27, 28, 4, 26, 9, 23, 8, 24][i], [7, 20, 7, 20, 14, 14, 5, 5, 21, 21][i], 1, 1, 7.0, 0, "a palm")
	_ring(c, "Pirate's Cove")
	c.add("npc", PATH_X - 3, PATH_Y + 1, 1, 1, 1.75, 0, "a pirate of the Cove")
	return c


## The summer passage's ice between Crystal and the Research Station: broken ice walls; the way across is by
## dogsled from Ken's yard (the passage itself), not on foot.
static func glacier() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "the passage ice"
	for y in N:
		for x in N:
			c.tiles[y][x] = "wall" if (x * 7 + y * 3) % 11 < 9 else "ice"
	return c


## Open sea: every tile water, nothing on it (the strait between the continents, the far ocean).
static func open_sea() -> ChunkData:
	var c := ChunkData.new()
	c.piece = "sea"
	for y in N:
		for x in N:
			c.tiles[y][x] = "sea"
	return c


## Cotyledon (docs/world.md): the classic farm town; hanging gardens: planted roofs, window boxes at every
## window, vines down every wall, so no house looks like a basic home. Fields round the square.
static func cotyledon(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Cotyledon"
	c.things.clear()
	for d in exits:
		c.path_to_middle(d)
	for y in range(PATH_Y - 3, PATH_Y + 4):
		for x in range(PATH_X - 5, PATH_X + 6):
			c.setv(x, y, "path")
	for f in [[2, 2, 9, 6], [2, 24, 10, 6], [N - 9, 24, 7, 6]]:     # the fields
		for y in range(f[1], f[1] + f[3]):
			for x in range(f[0], f[0] + f[2]):
				if c.tiles[y][x] != "path":
					c.setv(x, y, "field")
					if (x + y) % 2 == 0:
						c.add("bedplant", x, y, 1, 1, 0.7, 0, "wheat")
						c.things[-1]["colour"] = Color("d8b44a")
	var homes := [[PATH_X - 12, PATH_Y - 9, "Cotyledon home"], [PATH_X + 8, PATH_Y - 9, "Cotyledon home"], [PATH_X - 12, PATH_Y + 5, "the seed store"],
		[PATH_X + 8, PATH_Y + 5, "Cotyledon home"], [PATH_X - 3, PATH_Y - 11, "the dairy"]]
	for h in homes:
		var x: int = clampi(h[0], 1, N - 6)
		var y: int = clampi(h[1], 1, N - 5)
		if _clear_of(c, x, y, 5, 4, "path"):
			c.add("house", x, y, 5, 4, 4.0, 0, h[2], true)
			c.things[-1]["style"] = "cotyledon"
	c.add("fence", 2, 8, 9, 1, 1.0, 0, "fence")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Cotyledon. Roads: %s" % TOWN_ROADS["Cotyledon"])
	c.add("npc", PATH_X - 2, PATH_Y + 1, 1, 1, 1.8, 0, "a farmer of Cotyledon")
	_ring(c, "Cotyledon")
	return c


## Acorn (docs/world.md): treehouses and ziplines in the old-growth forest on its peninsula. The great tree:
## spiral stairs round the trunk rise through a hatch to a railed platform round it, the canopy houses on
## the platform; the ground-floor homes have their doors in the great roots. Walter Log, the carpenter,
## bends ash runners by the roots (Crystal's supplies).
static func acorn(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Acorn"
	c.things.clear()
	for d in exits:
		c.path_to_middle(d)
	for y in range(PATH_Y - 2, PATH_Y + 3):
		for x in range(PATH_X - 4, PATH_X + 5):
			c.setv(x, y, "path")
	c.add("bigtree", PATH_X - 12, PATH_Y - 6, 5, 5, 15.0, 0, "Acorn's great tree", true)
	for k in 26:                          # the old-growth forest round the town
		var tx := (k * 11 + seed) % (N - 2) + 1
		var ty := (k * 7 + seed / 3) % (N - 2) + 1
		if Vector2i(tx, ty).distance_to(Vector2i(PATH_X + 6, PATH_Y + 8)) < 2.5:
			continue                      # the zip line's landing stays clear
		if absi(tx - PATH_X) < 3 or absi(ty - PATH_Y) < 3 or (tx < PATH_X - 5 and tx > PATH_X - 15 and ty > PATH_Y - 9 and ty < PATH_Y + 2):
			continue
		c.add("tree", tx, ty, 1, 1, 12.0 + (k % 4) * 2.0, 0, "old-growth fir", true)
	c.add("crate", PATH_X - 6, PATH_Y + 2, 1, 1, 0.9, 0, "steam box and bending form")
	c.add("npc", PATH_X - 5, PATH_Y + 3, 1, 1, 1.8, 0, "Walter Log")
	c.add("rock", PATH_X + 2, PATH_Y - 2, 1, 1, 1.0, 0, "signpost: Acorn. Roads: %s" % TOWN_ROADS["Acorn"])
	# a zip line from the great tree's platform out over the forest (a ride: the owner's "treehouses and
	# ziplines"); "go" is where it lands, from its start
	c.add("zipline", PATH_X - 8, PATH_Y - 2, 1, 1, 9.0, 0, "the zip line from the great tree")
	c.things[-1]["go"] = [14, 10]              # lands at PATH_X + 6, PATH_Y + 8
	c.things[-1]["blocks"] = false
	_ring(c, "Acorn")
	return c


## Ruby (docs/world.md; owner, 22 Dec 2026, for 3D): inside a blown-out volcanic cone, gravel outside and stone
## inside. The inside is not a perfect cylinder: the bands wobble, and stalagmites break the ledges and the floor
## into little sections. A few houses stand on the floor; most are up the steep lanes, on three heights of the
## inner wall (ledges at levels 1, 2 and 3; the 3D view makes Ruby's levels taller, so the lanes are steep). Three lava tubes open to everyone slide from the top ledge to the
## floor; three more are boarded up (each opens once, for a small cost: to come). The mine's mouth is on the floor.
const RUBY_C := Vector2(16, 16)
const RUBY_BANDS := [5.0, 7.8, 10.6, 13.0, 14.4]      # floor | ledge 1 | ledge 2 | ledge 3 | the wall | outside


static func ruby_r(x: float, y: float) -> float:          # distance from the cone's middle, with the wobble
	var v := Vector2(x, y) - RUBY_C
	var a := v.angle()
	return v.length() - 0.35 * sin(3.0 * a) - 0.2 * sin(5.0 * a + 1.0)


static func ruby(seed: int, exits: Array) -> ChunkData:
	var c := wild(seed, false)
	c.piece = "town: Ruby"
	c.things.clear()
	var B: Array = RUBY_BANDS
	for y in N:
		for x in N:
			var r := ruby_r(x + 0.5, y + 0.5)
			if r < B[0]:
				c.setv(x, y, "cave", 0)          # the cone's floor: dark ash
			elif r < B[3]:
				c.setv(x, y, "ledge", 1 if r < B[1] else (2 if r < B[2] else 3))
			elif r < B[4]:
				c.setv(x, y, "ledge", 3)         # behind the top ledge: the wall's foot
			else:                                # outside: gravel stepping down the cone's flank
				c.setv(x, y, "gravel", 2 if r < B[4] + 1.0 else (1 if r < B[4] + 2.0 else 0))
	var C := Vector2i(RUBY_C)
	for d in exits:                              # the roads come straight in to the middle, over the rim through a
		var p := edge_point(d)                   # gap in the wall: up the gravel flank and down the ledges, a step
		var road: Array[Vector2i] = []           # at each change of height
		while p != C:
			c.setv(p.x, p.y, "path")
			road.append(p)
			if d.y != 0 and p.x != C.x:
				p.x += signi(C.x - p.x)
			elif d.x != 0 and p.y != C.y:
				p.y += signi(C.y - p.y)
			else:
				p += Vector2i(signi(C.x - p.x), signi(C.y - p.y))
		c.setv(C.x, C.y, "path")
		road.append(C)
		for i in road.size() - 1:
			var a: Vector2i = road[i]
			var b: Vector2i = road[i + 1]
			var la: int = c.levels[a.y][a.x]
			var lb: int = c.levels[b.y][b.x]
			if lb == la + 1:
				c.stair(a.x, a.y, b - a)
			elif la == lb + 1:
				c.stair(b.x, b.y, a - b)
	for y in range(14, 18):                      # the ring stands on the floor
		for x in range(10, 14):
			if ruby_r(x + 0.5, y + 0.5) < B[1] and c.tiles[y][x] != "path":
				c.setv(x, y, "cave", 0)
	# the steep lanes: stairs from the floor right up to the top ledge, one straight run each, in the arcs
	# between the roads' cuts
	for lane in [[Vector2i(-1, 0), Vector2i(16, 15)], [Vector2i(0, -1), Vector2i(15, 16)], [Vector2i(1, 0), Vector2i(16, 17)], [Vector2i(0, 1), Vector2i(20, 16)]]:
		_ruby_lane(c, lane[0], lane[1])
	# the cone's wall: an unbroken ring at the top, low on the near (south) side so the view stays open
	for y in N:
		for x in N:
			var r := ruby_r(x + 0.5, y + 0.5)
			if r < B[3] or r >= B[4] or c.tiles[y][x] == "path":
				continue
			var v := Vector2(x, y) - RUBY_C
			var north := -v.y / maxf(v.length(), 0.01)       # 1 at the far rim, -1 at the near side
			var h := 1.5 + 2.2 * (north + 1.0) + 0.4 * sin(x * 1.3 + y * 0.7)
			c.add("cliff", x, y, 1, 1, h, 3, "the cone's wall")
	# homes: two on the floor (the bunkhouse, the forge), the rest up the lanes on the three heights, at each
	# ledge's back edge (doors cut into the rock face behind)
	c.add("house", 11, 18, 3, 2, 3.0, 0, "the bunkhouse", true)
	c.things[-1]["style"] = "ruby"
	c.add("house", 17, 19, 2, 2, 3.0, 0, "the forge", true)
	c.things[-1]["style"] = "ruby"
	c.add("ladder", 15, 12, 2, 1, 2.2, 0, "the old mine")
	c.add("crate", 19, 13, 1, 1, 0.8, 0, "anvil")
	c.add("npc", 18, 14, 1, 1, 1.75, 0, "Philip Tank")
	c.add("rock", 18, 11, 1, 1, 1.0, 0, "signpost: Ruby. Roads: %s" % TOWN_ROADS["Ruby"])
	var homes := [[1, 2.4], [1, 4.0], [2, 0.6], [2, 2.0], [2, 3.4], [3, 1.2], [3, 2.7], [3, 5.2]]
	for hm in homes:
		var band: int = hm[0]
		var at := _ruby_spot(c, band, hm[1])
		if at.x >= 0:
			c.add("house", at.x, at.y, 1, 1, 2.0, band, "ledge home", true)
			c.things[-1]["style"] = "ruby"
			c.things[-1]["face"] = [int(round(RUBY_C.x - at.x)), int(round(RUBY_C.y - at.y))]
	# stalagmites break the ledges into sections (each leaves the inner tile free to pass) and dot the floor
	for band in [1, 2, 3]:
		for a in [0.3, 1.9, 3.5, 5.0]:
			var at := _ruby_spot(c, band, a + band * 0.25)
			if at.x >= 0:
				c.add("rock", at.x, at.y, 1, 1, 2.4 + band * 0.4, band, "stalagmite")
	for k in 7:
		var a := k * 0.9 + 0.3
		var p: Vector2 = RUBY_C + Vector2(cos(a), sin(a)) * (2.5 + (k % 3) * 0.9)
		var x := int(p.x)
		var y := int(p.y)
		var clear := true
		for t in c.things:
			if x >= t.x - 1 and x < t.x + t.w + 1 and y >= t.y - 1 and y < t.y + t.d + 1:
				clear = false
		if c.tiles[y][x] == "cave" and clear and not (x >= 10 and x < 14 and y >= 14 and y < 20):
			c.add("rock", x, y, 1, 1, 1.4 + (k % 3) * 0.7, 0, "stalagmite")
	# the lava tubes: three open to everyone, from the top ledge down to the floor; three more boarded
	for k in 3:
		var at := _ruby_spot(c, 3, 0.95 + k * 2.1)
		if at.x >= 0:
			c.add("tube", at.x, at.y, 1, 1, 2.0, 3, "a lava tube slide (open to everyone)")
			c.things[-1]["blocks"] = false
			c.things[-1]["go"] = [int(RUBY_C.x) + 1 - at.x, int(RUBY_C.y) - 2 - at.y]     # down to the floor
	for k in 3:
		var at := _ruby_spot(c, 2, 1.3 + k * 2.1)
		if at.x >= 0:
			c.add("tube", at.x, at.y, 1, 1, 1.8, 2, "a boarded lava tube (opens once, for a small cost: to come)")
			c.things[-1]["closed"] = true
	_ring(c, "Ruby")
	return c


## The Capital (owner, 19 Dec 2026, docs/world.md): a city of narrow Spanish streets up and down a steep
## hill, inside concentric walls rising to the castle at the top. Four tiers (levels 0 to 3; the 3D view makes
## them steep): the lower town by the walls, the middle town with the main square and its arcade market (Carrie
## Drop's stall, Ella Gant's mask shop), the upper town with the museum and university square, and the castle.
## The main streets climb straight from each gate to the castle, a flight of steps at each wall; narrow lanes
## ring each tier; tall houses packed between them, each with a bright door, iron-barred windows and an iron
## balcony upstairs (the 3D builder, Capital3D).
const CAPITAL_C := Vector2(16, 17)
const CAPITAL_RINGS := [3.8, 7.6, 11.4]          # castle | upper town | middle town | lower town


static func capital_r(x: float, y: float) -> float:
	var v := Vector2(x, y) - CAPITAL_C
	return v.length() - 0.3 * sin(4.0 * v.angle() + 0.6)


static func capital(seed: int, exits: Array) -> ChunkData:
	var c := ChunkData.new()
	c.piece = "town: Capital"
	var B: Array = CAPITAL_RINGS
	for y in N:
		for x in N:
			var r := capital_r(x + 0.5, y + 0.5)
			var lv := 3 if r < B[0] else (2 if r < B[1] else (1 if r < B[2] else 0))
			c.setv(x, y, "pave", lv)
	var C := Vector2i(CAPITAL_C)
	# the main streets: from each gate straight up to the castle gate, steps at each tier
	var streets := exits.duplicate()
	if not streets.has(Vector2i(0, -1)):
		streets.append(Vector2i(0, -1))
	for d in streets:
		var p := edge_point(d)
		var road: Array[Vector2i] = []
		while (Vector2(p) - CAPITAL_C).length() > 3.2:
			c.setv(p.x, p.y, "path")
			road.append(p)
			if d.y != 0 and p.x != C.x and absi(p.y - C.y) < 9:
				p.x += signi(C.x - p.x)
			elif d.x != 0 and p.y != C.y and absi(p.x - C.x) < 9:
				p.y += signi(C.y - p.y)
			elif d.y != 0:
				p.y += signi(C.y - p.y)
			else:
				p.x += signi(C.x - p.x)
		road.append(p)
		for i in road.size() - 1:
			var a: Vector2i = road[i]
			var b: Vector2i = road[i + 1]
			var la: int = c.levels[a.y][a.x]
			var lb: int = c.levels[b.y][b.x]
			if lb == la + 1:
				c.stair(a.x, a.y, b - a)
			elif la == lb + 1:
				c.stair(b.x, b.y, a - b)
	# narrow lanes ring each tier, just inside its outer wall
	for ring in [[B[0] + 1.2, 2], [B[1] + 1.3, 1], [B[2] + 1.4, 0]]:
		for k in 96:
			var a := TAU * k / 96.0
			var q: Vector2 = CAPITAL_C + Vector2(cos(a), sin(a)) * float(ring[0])
			var x := int(q.x)
			var y := int(q.y)
			if x < 1 or y < 1 or x >= N - 1 or y >= N - 1 or c.levels[y][x] != int(ring[1]):
				continue
			if c.tiles[y][x] == "pave":
				c.setv(x, y, "lane")
	# the squares: the main square in the middle town toward the north gate; the museum and university
	# square in the upper town to the west
	var main_sq := Rect2i(14, 4, 6, 3)
	var high_sq := Rect2i(9, 15, 3, 4)
	for sq in [main_sq, high_sq]:
		var lv: int = c.levels[sq.position.y + 1][sq.position.x + 2]
		for y in range(sq.position.y, sq.end.y):
			for x in range(sq.position.x, sq.end.x):
				if c.tiles[y][x] != "stairs":
					c.setv(x, y, "plaza", lv)
	c.add("fountain", 16, 5, 1, 1, 1.2, c.levels[5][16], "the fountain in the main square")
	c.add("arcade", 14, 3, 6, 1, 4.0, c.levels[3][16], "the arcade market")
	c.things[-1]["style"] = "capital"
	c.add("npc", 18, 5, 1, 1, 1.7, c.levels[5][18], "Carrie Drop")
	c.add("crate", 19, 5, 1, 1, 0.8, c.levels[5][19], "Carrie's grocery stall")
	c.add("house", 12, 4, 2, 2, 6.0, c.levels[4][12], "Ella Gant's mask shop", true)
	c.things[-1]["style"] = "capital"
	c.things[-1]["shop"] = "masks"
	c.add("npc", 13, 6, 1, 1, 1.7, c.levels[6][13], "Ella Gant")
	c.add("house", 6, 15, 3, 4, 10.0, c.levels[16][7], "the museum and university", true)
	c.things[-1]["style"] = "grand"
	c.add("npc", 10, 17, 1, 1, 1.7, c.levels[17][10], "Paige Turner")
	c.add("npc", 19, 8, 1, 1, 1.7, c.levels[8][19], "Alf Risco")
	c.add("npc", 15, 7, 1, 1, 1.7, c.levels[7][15], "Anita Dance")
	c.add("rock", 20, 3, 1, 1, 1.0, c.levels[3][20], "signpost: the Capital. Roads: %s" % TOWN_ROADS["Capital"])
	# the castle on the hilltop
	c.add("house", C.x - 2, C.y - 2, 4, 4, 9.0, 3, "the castle", true)
	c.things[-1]["style"] = "castle"
	# the walls: one round each tier's top edge, broken where a street or lane passes (the gates)
	for ring in [[B[0], 3, 2.2, "the castle wall"], [B[1], 2, 1.6, "the upper town wall"], [B[2], 1, 1.4, "the middle town wall"]]:
		for y in range(1, N - 1):
			for x in range(1, N - 1):
				var r := capital_r(x + 0.5, y + 0.5)
				if c.levels[y][x] != int(ring[1]) or r < float(ring[0]) - 0.75 or c.tiles[y][x] != "pave":
					continue
				var taken := false
				for t in c.things:
					if x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.d:
						taken = true
				if not taken:
					c.add("wall", x, y, 1, 1, float(ring[2]), int(ring[1]), String(ring[3]))
					c.things[-1]["style"] = "capital"
	# the houses: tall and narrow, packed between the streets, each beside a street, lane or square
	var k := 0
	for y in range(1, N - 2):
		for x in range(1, N - 2):
			if _capital_free(c, x, y, 2, 2) and _capital_fronts(c, x, y, 2, 2):
				var lv: int = c.levels[y][x]
				c.add("house", x, y, 2, 2, 5.0 + float((x * 7 + y * 3) % 3), lv, "Capital home %d" % (k + 1), true)
				c.things[-1]["style"] = "capital"
				k += 1
	return c


static func _capital_free(c: ChunkData, x: int, y: int, w: int, d: int) -> bool:
	var lv: int = c.levels[y][x]
	for yy in range(y, y + d):
		for xx in range(x, x + w):
			if c.tiles[yy][xx] != "pave" or c.levels[yy][xx] != lv:
				return false
	for t in c.things:
		if x < t.x + t.w and x + w > t.x and y < t.y + t.d and y + d > t.y:
			return false
	return true


static func _capital_fronts(c: ChunkData, x: int, y: int, w: int, d: int) -> bool:
	for yy in range(y - 1, y + d + 1):
		for xx in range(x - 1, x + w + 1):
			if c.inside(xx, yy) and c.tiles[yy][xx] in ["path", "lane", "plaza", "stairs"]:
				return true
	return false


## A free tile at the back of a ledge band (1 to 3) at about angle a; (-1, -1) if there is none.
static func _ruby_spot(c: ChunkData, band: int, a: float) -> Vector2i:
	var outer: float = RUBY_BANDS[band] - 0.7
	for k in 9:
		var aa := a + (k / 2) * 0.12 * (1 if k % 2 == 0 else -1)
		var p: Vector2 = RUBY_C + Vector2(cos(aa), sin(aa)) * outer
		var x := int(p.x)
		var y := int(p.y)
		if x < 1 or y < 1 or x >= N - 1 or y >= N - 1:
			continue
		if c.levels[y][x] != band or c.tiles[y][x] != "ledge" or c.stairs.has(Vector2i(x, y)):
			continue
		var free := true
		for t in c.things:
			var m := 0 if t.kind == "cliff" else 1      # keep a tile clear round everything but the wall
			if x >= t.x - m and x < t.x + t.w + m and y >= t.y - m and y < t.y + t.d + m:
				free = false
		if free:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## A steep lane: straight out from `start` along dir, a stair at each step up (floor to the top ledge); it
## takes one tile of each ledge's width, so the ledge still passes it.
static func _ruby_lane(c: ChunkData, dir: Vector2i, start: Vector2i) -> void:
	var p := start
	for i in N:
		var q := p + dir
		if q.x < 1 or q.y < 1 or q.x >= N - 1 or q.y >= N - 1 or ruby_r(q.x + 0.5, q.y + 0.5) >= RUBY_BANDS[3]:
			return
		if c.levels[q.y][q.x] == c.levels[p.y][p.x] + 1 and c.tiles[p.y][p.x] != "path":
			c.stair(p.x, p.y, dir)
		p = q


## A town's ring (owner, 16 Dec 2026: every town has one; fast travel arrives there).
const RING_AT := Vector2i(PATH_X - 5, PATH_Y - 1)


static func _ring(c: ChunkData, name: String) -> void:
	c.add("ring", RING_AT.x, RING_AT.y, 2, 2, 0.2, 0, "%s's ring" % name)
	c.things[-1]["blocks"] = false


static func _clear_of(c: ChunkData, x: int, y: int, w: int, d: int, tile: String) -> bool:
	for yy in range(y, y + d):
		for xx in range(x, x + w):
			if yy < 0 or yy >= N or xx < 0 or xx >= N or c.tiles[yy][xx] == tile:
				return false
	return true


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
