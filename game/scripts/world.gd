class_name World
## The world as chunks (agreed: chunks of 32 by 32 tiles; the loaded ring is the view plus one
## ring). Coordinates are global tiles: chunk (cx, cy) covers tiles cx*32 to cx*32+31.
## Chunks are made on demand from the layout below and forgotten when far away.
##
## The first route: the road out of Good Road inland, toward the Capital. At the agreed scale the
## whole walk is about 4,800 tiles (20 minutes); these first chunks show the pieces it is built from.

const N := ChunkData.N
## The first eight pieces out of town, placed by hand for the story (the ruin shows the Grime early).
const ROUTE := ["switchback", "ford", "overlook", "camp", "bridge", "ruin", "switchback", "ford"]
## After them the road is built from the same pieces plus woods and meadows, in a fixed order.
const MORE := ["woods", "meadow", "switchback", "ford", "woods", "overlook", "meadow", "bridge", "woods", "camp", "switchback", "meadow", "ford", "woods"]
## The road's chunk rows from the inland town to the Capital's gate. At 32 tiles a chunk the straight-line
## distance is about 2,700 tiles; with the sideways stretches and climbs the walk is about 4,800.
const ROWS := 84
const S := Vector2i(0, 1)
const NORTH := Vector2i(0, -1)
const E := Vector2i(1, 0)
const W := Vector2i(-1, 0)

var chunks := {}   # Vector2i -> ChunkData
var road := {}     # Vector2i -> {"in": Vector2i, "out": Vector2i, "piece": String, "i": int}
var road_list: Array = []  # the road's chunks in walking order
var west := -1
## Fix the Road (owner): in a story game the road out of town is broken in five places until mended.
var road_damage_on := false
var damage_fixed := {}  # damage index -> true
var east := 1


var branch := {}   # the roads beyond the Capital: Vector2i -> {"in", "out", "piece"}
var south := 0     # the furthest chunk row with a road
var station := Vector2i.ZERO  # the Research Station's first chunk (across the summer passage)
const PASSAGE_W := 8          # chunks of summer passage between Crystal's gate and the Research Station


func _init() -> void:
	_build_road()
	_build_branches()


## Beyond the Capital (owner, 10 Dec 2026): the north road runs to the foot of the mountains and on to
## Crystal. It splits twice: first a road west to Acorn, then, further north, a road to Ruby (the world
## map, routes.py: Acorn's junction 12% along, Ruby's nearest Ruby). Crystal comes first in the story;
## Acorn's hardwood and Ruby's metals are fetched after, for the summer passage. Length from the map:
## 13 minutes' walk against the Good Road road's 20 for ROWS rows. Past the road's end: Crystal's street,
## and east of it the summer passage gate. Acorn's and Ruby's roads stop at a barrier for now.
const CRYSTAL_ROWS := 55
const ACORN_AT := 6
const RUBY_AT := 26
const MOUNTAINS_AT := 28
## Branch lengths from the world map's walking times (chunks = ROWS * minutes / 20): Acorn's road 15
## minutes (owner, shortened from the ground's 38), Ruby's 4.
const ACORN_LEN := 63
const RUBY_LEN := 17


func ruby_chunk() -> Vector2i:
	return capital_square() + Vector2i(-RUBY_LEN - 1, 1 + RUBY_AT)


func capital_square() -> Vector2i:
	return road_list[-1] + Vector2i(0, 1)


func crystal_street() -> Vector2i:
	return capital_square() + Vector2i(0, CRYSTAL_ROWS + 1)


func _build_branches() -> void:
	var cur := capital_square() + S
	for k in CRYSTAL_ROWS:
		var piece: String
		if k == CRYSTAL_ROWS - 1:
			piece = "the edge of Crystal"
		elif k == ACORN_AT:
			piece = "the Acorn road junction"
		elif k == RUBY_AT:
			piece = "the Ruby road junction"
		elif k == MOUNTAINS_AT:
			piece = "the foot of the mountains"
		elif k > MOUNTAINS_AT:
			piece = "mountain road"
		else:
			piece = MORE[k % MORE.size()]
		branch[cur] = {"in": NORTH, "out": S, "piece": piece}
		if k == ACORN_AT or k == RUBY_AT:
			var town := "Acorn" if k == ACORN_AT else "Ruby"
			var at := cur + W
			var n := ACORN_LEN if town == "Acorn" else RUBY_LEN
			for m in n:
				branch[at] = {"in": E, "out": W, "piece": "bend" if m % 7 != 3 else MORE[m % MORE.size()]}
				at += W
			branch[at] = {"in": E, "out": Vector2i.ZERO, "piece": town}
			west = mini(west, at.x - 1)
		cur += S
	branch[cur] = {"in": NORTH, "out": E, "piece": "Crystal"}
	branch[cur + E] = {"in": W, "out": Vector2i.ZERO, "piece": "the summer passage gate"}
	east = maxi(east, cur.x + 1)  # nothing past the gate yet: the crossing is to come
	south = cur.y - 1
	# the Research Station, across the summer passage: there is no way over until the crossing is built
	station = cur + Vector2i(PASSAGE_W, 0)
	for dx in range(0, 2):
		branch[station + Vector2i(dx, 0)] = {"in": NORTH, "out": Vector2i.ZERO, "piece": "the Research Station" if dx == 0 else "the Research Station's dog yard"}


## Lay the road chunk by chunk: it follows the shape of the Good Road to Capital road on the world map
## (Art-Assets tools/worldmap, assets/worldmap/routes.json), shrunk to ROWS rows. Where the map road
## drifts east or west the road turns and runs sideways a chunk or two, then carries on inland.
func _build_road() -> void:
	var pts: Array = []
	var f := FileAccess.get_file_as_string("res://assets/worldmap/routes.json")
	var data = JSON.parse_string(f) if f != "" else null
	if data:
		for r in data.get("roads", []):
			if (r.a == "Good Road" and r.b == "Capital") or (r.a == "Capital" and r.b == "Good Road"):
				pts = r.pts
				if r.a == "Capital":
					pts.reverse()
				break
	var cols := {}
	if pts.size() > 1:
		var y0: float = pts[0][1]
		var y1: float = pts[pts.size() - 1][1]
		var x0: float = pts[0][0]
		var per: float = float(ROWS) / absf(y0 - y1)  # chunks per map unit, the same both ways
		for row in range(2, ROWS + 2):
			var my := y0 + (y1 - y0) * float(row - 2) / float(ROWS - 1)
			var mx: float = pts[0][0]
			for k in pts.size() - 1:
				var a: Array = pts[k]
				var b: Array = pts[k + 1]
				if (my <= a[1] and my >= b[1]) or (my >= a[1] and my <= b[1]):
					var t: float = 0.0 if absf(b[1] - a[1]) < 0.001 else (my - a[1]) / (b[1] - a[1])
					mx = a[0] + (b[0] - a[0]) * t
					break
			cols[row] = 0 if row < 11 else int(round((mx - x0) * per))
	var cur := Vector2i(0, 2)
	var entry := NORTH
	var straight := 0
	var i := 0
	for row in range(2, ROWS + 2):
		var target: int = cols.get(row, 0)
		while cur.x != target:
			var d := E if target > cur.x else W
			_lay(cur, entry, d, "bend", i)
			i += 1
			cur += d
			entry = -d
		var last := row == ROWS + 1
		var piece: String = "capital gate" if last else ("bend" if entry != NORTH else
			(ROUTE[straight] if straight < ROUTE.size() else MORE[(straight - ROUTE.size()) % MORE.size()]))
		if entry == NORTH and not last:
			straight += 1
		_lay(cur, entry, Vector2i.ZERO if last else S, piece, i)
		i += 1
		cur += S
		entry = NORTH


func _lay(c: Vector2i, entry: Vector2i, exit: Vector2i, piece: String, i: int) -> void:
	road[c] = {"in": entry, "out": exit, "piece": piece, "i": i}
	road_list.append(c)
	west = mini(west, c.x - 1)
	east = maxi(east, c.x + 1)


## How far along the road to the Capital a tile is, 0 at Good Road to 1 at the gate (for the map).
func progress(x: int, y: int) -> float:
	var c := chunk_of(x, y)
	if road.has(c):
		return float(road[c].i) / float(road_list.size() - 1)
	if c.y <= 1:
		return 0.0
	var best := 0.0
	var bd := 1e9
	for rc in road_list:
		var dd: float = (rc - c).length_squared()
		if dd < bd:
			bd = dd
			best = float(road[rc].i) / float(road_list.size() - 1)
	return best


## The old mine below Good Road (10 Dec 2026): each level is its own chunk far from the surface, three
## chunks apart in x, with solid rock all round, so the loaded ring never shows another level.
const MINE_ROW := 1000
const MINE_X := 1000


static func mine_chunk(level: int) -> Vector2i:
	return Vector2i(MINE_X + level * 3, MINE_ROW)


static func mine_level_at(c: Vector2i) -> int:  # 0 when not in the mine
	if c.y < MINE_ROW - 2 or c.x < MINE_X - 2:
		return 0
	if c.y == MINE_ROW and (c.x - MINE_X) % 3 == 0:
		return (c.x - MINE_X) / 3
	return -1  # solid rock between levels


## Inside the Research Station (owner, 11 Dec 2026): its own chunk, far off, sealed in rock like the mine.
const STATION_IN := Vector2i(3000, 3000)


func layout(c: Vector2i) -> ChunkData:
	if c == STATION_IN:
		return ChunkData.station_inside()
	var ml := mine_level_at(c)
	if ml > 0:
		return ChunkData.mine_level(ml)
	if ml < 0:
		return ChunkData.solid_rock()
	if branch.has(c) and String(branch[c].piece).begins_with("the Research Station"):
		return ChunkData.research_station(branch[c].piece == "the Research Station's dog yard")
	if station != Vector2i.ZERO and not branch.has(c) and maxi(absi(c.x - station.x), absi(c.y - station.y)) <= 2:
		return ChunkData.taiga(c.x * 104729 + c.y * 7919)  # round the station: somewhere to forage and hunt
	if c.x < west or c.x > east or c.y < 0 or c.y > maxi(ROWS + 5, south + 1):
		return null
	if c == Vector2i(0, 0):
		return ChunkData.good_road_waterfront()
	if c == Vector2i(0, 1):
		return ChunkData.good_road_inland()
	if c == Vector2i(1, 1):
		return ChunkData.buds_farm()
	if not road_list.is_empty() and c == road_list[-1] + Vector2i(0, 1):  # through the outer gate
		return ChunkData.capital_square()
	if not road_list.is_empty() and c.x > crystal_street().x + 1 and c.y >= crystal_street().y - 2:
		return null  # nothing east of the summer passage gate until the crossing is built
	if branch.has(c):
		var b: Dictionary = branch[c]
		var sd: int = c.x * 104729 + c.y * 7919
		match String(b.piece):
			"the Acorn road junction", "the Ruby road junction":
				return ChunkData.junction(b.piece)
			"Crystal":
				return ChunkData.crystal_street()
			"the summer passage gate":
				return ChunkData.passage_gate()
			"the foot of the mountains", "mountain road":
				return ChunkData.mountain_road(sd, b.piece == "the foot of the mountains")
			"the edge of Crystal":
				return ChunkData.crystal_edge()
			"Acorn":
				return ChunkData.acorn()
			"Ruby":
				return ChunkData.ruby()
		return ChunkData.route(b.piece, sd, b.in, b.out)
	if road.has(c):
		var r: Dictionary = road[c]
		if r.piece == "capital gate":
			return ChunkData.capital_gate(r.in)
		return ChunkData.route(r.piece, c.x * 104729 + c.y * 7919, r.in, r.out)
	var rc := ruby_chunk()
	if not road_list.is_empty() and maxi(absi(c.x - rc.x), absi(c.y - rc.y)) <= 1:  # Ruby's mountains
		return ChunkData.plateau(c.x * 104729 + c.y * 7919, signi(c.y - rc.y))
	var w := ChunkData.wild(c.x * 104729 + c.y * 7919)
	if c.y == 0:  # beside the waterfront: the same shore
		for ty in N:
			for tx in N:
				var gx := c.x * N + tx
				var shore := 7.0 + sin(gx * 0.35) * 1.2 + sin(gx * 0.9 + 1.0) * 0.6
				if ty < shore:
					w.setv(tx, ty, "sea")
				elif ty < shore + 3.5:
					w.setv(tx, ty, "sand")
		w.things = w.things.filter(func(t): return w.tiles[t.y][t.x] == "grass")
	return w


func chunk_of(x: int, y: int) -> Vector2i:
	return Vector2i(floori(float(x) / N), floori(float(y) / N))


func get_chunk(c: Vector2i) -> ChunkData:
	if not chunks.has(c):
		chunks[c] = layout(c)
		if chunks[c]:
			chunks[c].place_wild(c)
			if road_damage_on and road.has(c) and int(road[c].i) < ChunkData.DAMAGE.size() and not damage_fixed.has(int(road[c].i)):
				chunks[c].add_damage(int(road[c].i))
	return chunks[c]


func forget_far(keep: Array) -> void:
	for c in chunks.keys():
		if not keep.has(c):
			chunks.erase(c)


func _local(x: int, y: int) -> Array:
	var c := chunk_of(x, y)
	return [get_chunk(c), x - c.x * N, y - c.y * N]


func kind(x: int, y: int) -> String:
	var l := _local(x, y)
	return l[0].kind(l[1], l[2]) if l[0] else "sea"


func level(x: int, y: int) -> int:
	var l := _local(x, y)
	return l[0].level(l[1], l[2]) if l[0] else 0


func stair_dir(x: int, y: int) -> Vector2i:
	var l := _local(x, y)
	return l[0].stairs.get(Vector2i(l[1], l[2]), Vector2i.ZERO) if l[0] else Vector2i.ZERO


func standable(x: int, y: int) -> bool:
	var l := _local(x, y)
	return l[0] != null and l[0].standable(l[1], l[2])


## Can someone step from tile a to the neighbouring tile b? Levels change only on stairs:
## the top step meets the tile one step along the stairs' direction.
var climb := false  # Knots and rope › Climbing rope: up and down one level anywhere, straight on (not diagonally)


func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not standable(b.x, b.y):
		return false
	var la := level(a.x, a.y)
	var lb := level(b.x, b.y)
	if la == lb:
		return true
	if climb and absi(la - lb) == 1 and (a.x == b.x or a.y == b.y):
		return true
	var da := stair_dir(a.x, a.y)
	if da != Vector2i.ZERO and b == a + da and lb == la + 1:
		return true
	var db := stair_dir(b.x, b.y)
	if db != Vector2i.ZERO and a == b + db and la == lb + 1:
		return true
	return false


## The height in metres under a point, with stairs rising smoothly toward their top.
func height_at(p: Vector2) -> float:
	var x := floori(p.x)
	var y := floori(p.y)
	var d := stair_dir(x, y)
	var base := float(level(x, y))
	if d != Vector2i.ZERO:
		var fx := p.x - x
		var fy := p.y - y
		var u := (1.0 - fx) if d.x < 0 else (fx if d.x > 0 else ((1.0 - fy) if d.y < 0 else fy))
		return base + clampf(u, 0.0, 1.0)
	var k := kind(x, y)
	return base + (0.3 if k == "pier" else (0.4 if k == "bridge" else 0.0))
