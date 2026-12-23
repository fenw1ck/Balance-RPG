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
## The roads beyond the Capital (owner, 16 Dec 2026: getting there by land; Crystal's supplies send you to
## Acorn and Ruby): each as the world map draws it (assets/worldmap/routes.json), placed with the same
## scale as the first road, so the game's land matches the map.
const ONWARD := [["Capital", "Cotyledon"], ["Cotyledon", "Acorn"], ["Capital", "Ruby"], ["Ruby", "Crystal"],
	# the eastern continent (owner, 23 Dec 2026: put it on the map): beyond the summer passage, from the
	# Research Station south to Basket, then on to Bird and to Tidal, and from Tidal to Coldspot
	["Research Station", "Basket"], ["Basket", "Bird"], ["Basket", "Tidal"], ["Tidal", "Coldspot"]]
## Towns with no road to them: the Research Station (reached by the summer passage) and Pirate's Cove (an
## island, reached by sea). Placed by the world map, as the rest.
const PLACED := ["Research Station", "Pirate's Cove"]
## East of this map x the land and sea come from the world map's picture (the eastern continent, the strait
## and the islands); west of it the western continent stays as it was laid.
const MAP_EAST := 238.0
var towns := {}        # town name -> its chunk
var routes := {}       # "A to B" -> its chunks in walking order
var south := ROWS + 2  # the furthest chunk row in use
var _map0 := Vector2.ZERO   # the first road's start on the map, and chunks per map unit
var _per := 0.0


func _init() -> void:
	_build_road()
	_build_onward()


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
		_map0 = Vector2(x0, y0)
		_per = per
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


## A map point's chunk, on the first road's scale (Good Road's start at row 2).
func map_chunk(mx: float, my: float) -> Vector2i:
	return Vector2i(int(round((mx - _map0.x) * _per)), int(round(2.0 + (_map0.y - my) * _per)))


func _build_onward() -> void:
	if _per <= 0.0:
		return
	var gate: Vector2i = road_list[road_list.size() - 1]
	road[gate].out = S                       # the gate now opens onto the city
	towns["Capital"] = gate + S              # the Capital's square (the city itself is roadmap step 3)
	var f := FileAccess.get_file_as_string("res://assets/worldmap/routes.json")
	var data = JSON.parse_string(f) if f != "" else null
	if data == null:
		return
	var cities = JSON.parse_string(FileAccess.get_file_as_string("res://assets/worldmap/towns.json"))
	for t in PLACED:
		if cities and cities.cities.has(t):
			towns[t] = map_chunk(float(cities.cities[t][0]), float(cities.cities[t][1]))
	for pair in ONWARD:
		var pts: Array = []
		for r in data.get("roads", []):
			if r.a == pair[0] and r.b == pair[1]:
				pts = r.pts.duplicate()
			elif r.a == pair[1] and r.b == pair[0]:
				pts = r.pts.duplicate()
				pts.reverse()
		if pts.is_empty():
			continue
		_onward(pair[0], pair[1], pts)
	for t in towns.values():               # wild land round each town, past what the view can see
		south = maxi(south, t.y + 3)
		west = mini(west, t.x - 3)
		east = maxi(east, t.x + 3)


## Lay one road from town a along the map's line to town b, chunk by chunk (each step to a side
## neighbour, never onto a chunk already used), with b's square at its end.
func _onward(a: String, b: String, pts: Array) -> void:
	var cells: Array = [towns[a]]
	var cur: Vector2i = towns[a]
	var used := func(c: Vector2i) -> bool: return road.has(c) or towns.values().has(c) or cells.has(c)
	var last := map_chunk(pts[pts.size() - 1][0], pts[pts.size() - 1][1])
	while used.call(last) and last != cur:
		last += Vector2i(0, 1)
	for k in pts.size():
		var want := map_chunk(pts[k][0], pts[k][1]) if k < pts.size() - 1 else last
		if want != last and used.call(want):
			continue                         # a waypoint on a chunk in use: aim for the next one
		var guard := 0
		var most := absi(want.x - cur.x) + absi(want.y - cur.y) + 6
		while cur != want and guard < most:
			guard += 1
			var dx := signi(want.x - cur.x)
			var dy := signi(want.y - cur.y)
			var tries: Array = []
			if absi(want.x - cur.x) >= absi(want.y - cur.y):
				tries = [Vector2i(dx, 0), Vector2i(0, dy)]
			else:
				tries = [Vector2i(0, dy), Vector2i(dx, 0)]
			tries += [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
			var moved := false
			for d in tries:
				if d == Vector2i.ZERO:
					continue
				var n: Vector2i = cur + d
				if n == last or not used.call(n):
					cells.append(n)
					cur = n
					moved = true
					break
			if not moved:
				break
	if cur != last:
		return
	towns[b] = last
	var name := "%s to %s" % [a, b]
	routes[name] = cells
	var straight := 0
	for i in range(1, cells.size() - 1):
		var c: Vector2i = cells[i]
		var entry: Vector2i = cells[i - 1] - c
		var exit: Vector2i = cells[i + 1] - c
		var piece := "bend"
		if entry == NORTH and exit == S:
			piece = MORE[straight % MORE.size()]
			straight += 1
		road[c] = {"in": entry, "out": exit, "piece": piece, "i": -1, "route": name}
		west = mini(west, c.x - 1)
		east = maxi(east, c.x + 1)
		south = maxi(south, c.y + 1)


## The roads leaving a town's square (the directions out of its chunk).
func town_exits(c: Vector2i) -> Array:
	var out: Array = []
	for d in [NORTH, S, E, W]:
		var n: Vector2i = c + d
		if road.has(n) and (road[n].in == -d or road[n].out == -d):
			out.append(d)
	return out


func town_at(c: Vector2i) -> String:
	for t in towns:
		if towns[t] == c:
			return t
	return ""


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


func layout(c: Vector2i) -> ChunkData:
	var ml := mine_level_at(c)
	if ml > 0:
		return ChunkData.mine_level(ml)
	if ml < 0:
		return ChunkData.solid_rock()
	if c.x < west or c.x > east or c.y < 0 or c.y > south + 1:
		return null
	if c == Vector2i(0, 0):
		return ChunkData.good_road_waterfront()
	if c == Vector2i(0, 1):
		return ChunkData.good_road_inland()
	if c == Vector2i(1, 1):
		return ChunkData.buds_farm()
	var tn := town_at(c)
	if tn != "":
		return ChunkData.town(tn, c.x * 104729 + c.y * 7919, town_exits(c))
	if road.has(c):
		var r: Dictionary = road[c]
		if r.piece == "capital gate":
			return ChunkData.capital_gate(r.in)
		return ChunkData.route(r.piece, c.x * 104729 + c.y * 7919, r.in, r.out)
	if towns.has("Basket") and (c - towns["Basket"]).length() < 3.0 and (c.x * 3 + c.y) % 3 == 0:
		return ChunkData.basket_farm(c.x * 104729 + c.y * 7919)   # Basket's houses, far apart on the prairie
	var mxc := map_x(c.x)
	if map_y(c.y) < 128.0 and mxc > 232.0 and mxc < 270.0:
		return ChunkData.glacier()               # the summer passage's ice: crossed by dogsled, not on foot
	var w := ChunkData.wild(c.x * 104729 + c.y * 7919)
	for snowy in ["Crystal", "Research Station", "Coldspot"]:      # snow lies round the cold towns
		if towns.has(snowy) and (c - towns[snowy]).length() < 2.5:
			for ty in N:
				for tx in N:
					if w.tiles[ty][tx] == "grass":
						w.setv(tx, ty, "snow")
	if mxc > MAP_EAST:                 # the east: sea, coast and land as the world map draws them
		return _from_map(c, w)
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


## A chunk's centre on the world map.
func map_x(cx: int) -> float:
	return _map0.x + (float(cx) + 0.5) / maxf(_per, 0.001)


func map_y(cy: int) -> float:
	return _map0.y - (float(cy) + 0.5 - 2.0) / maxf(_per, 0.001)


static var _land: Image


## Whether the world map shows water at a map point (its blues: the sea, the shallows and the lakes).
static func map_water(mx: float, my: float) -> bool:
	if _land == null:
		var tex := load("res://assets/worldmap/world-physical.jpg") as Texture2D
		_land = tex.get_image() if tex else null
		if _land and _land.is_compressed():
			_land.decompress()
	if _land == null:
		return false
	var px := clampi(int((mx - 20.0) * 1200.0 / 640.0), 0, _land.get_width() - 1)
	var py := clampi(int((my - 30.0) * 1200.0 / 640.0), 0, _land.get_height() - 1)
	var c := _land.get_pixel(px, py)
	return c.b > c.r + 0.1 and c.b > c.g - 0.02


## A wild chunk of the east, cut by the map's coast: water tiles where the map is blue, sand along the edge.
func _from_map(c: Vector2i, w: ChunkData) -> ChunkData:
	var wet := []
	var any_land := false
	for ty in N:
		var row := []
		for tx in N:
			var mx := _map0.x + (float(c.x) + (tx + 0.5) / N) / _per
			var my := _map0.y - (float(c.y) + (ty + 0.5) / N - 2.0) / _per
			var water := map_water(mx, my)
			row.append(water)
			any_land = any_land or not water
		wet.append(row)
	if not any_land:
		return ChunkData.open_sea()
	for ty in N:
		for tx in N:
			if wet[ty][tx]:
				w.setv(tx, ty, "sea")
			else:
				var near := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(tx, ty) + d * 2
					if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N and wet[q.y][q.x]:
						near = true
				if near:
					w.setv(tx, ty, "sand")
	w.things = w.things.filter(func(t): return not (String(w.tiles[t.y][t.x]) in ["sea", "sand"]))
	return w


## How far each town's zone reaches against its neighbours' (owner, 23 Dec 2026): Good Road's S Arctic is a
## narrow coastal strip; the marsh fills the land between Good Road and the Capital and beside it, and the
## prairie the land between Good Road and Cotyledon.
const ZONE_REACH := {"Good Road": 0.35}


## The ecosystem zone a chunk belongs to: its nearest town's (Ecology.TOWN_ZONE), Good Road's reach short.
func zone_of(c: Vector2i) -> String:
	var best := "Good Road"
	var at := towns.duplicate()
	at["Good Road"] = road_list[0] if not road_list.is_empty() else Vector2i.ZERO   # the road starts at Good Road
	var bd := INF
	for t in at:
		var d := Vector2(at[t] - c).length() / float(ZONE_REACH.get(t, 1.0))
		if d < bd:
			bd = d
			best = t
	return Ecology.zone_of_town(best)


func chunk_of(x: int, y: int) -> Vector2i:
	return Vector2i(floori(float(x) / N), floori(float(y) / N))


func get_chunk(c: Vector2i) -> ChunkData:
	if not chunks.has(c):
		chunks[c] = layout(c)
		if chunks[c]:
			chunks[c].zone = zone_of(c)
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
