class_name ChunkData
## One chunk of the world: 32 by 32 tiles, each with a ground kind and a height level,
## plus the things standing on it. The general case for every chunk; this one is the
## Good Road waterfront, the same layout as the Art-Assets wireframe (section 2).

const N := 32

var tiles: Array = []   # tiles[y][x] = "sea", "sand", "grass", "lane", "stairs", "path" or "pier"
var levels: Array = []  # levels[y][x] = height level (0 ground, 1 raised lane, up to 5)
var things: Array = []  # dictionaries: kind, x, y, w, d, h, level, name, blocks, hides, damaged


static func good_road_waterfront() -> ChunkData:
	var c := ChunkData.new()
	for ty in N:
		var row_t: Array = []
		var row_l: Array = []
		for tx in N:
			var shore := 7.0 + sin(tx * 0.35) * 1.2 + sin(tx * 0.9 + 1.0) * 0.6
			var t := "sea" if ty < shore else ("sand" if ty < shore + 3.5 else "grass")
			var l := 0
			if tx <= 10 and ty >= 14:
				l = 1
				t = "lane"
			if tx == 11 and (ty == 20 or ty == 21):
				t = "stairs"
			if t == "grass" and ((ty == 12 and tx > 10) or (tx == 22 and ty > 12)):
				t = "path"
			row_t.append(t)
			row_l.append(l)
		c.tiles.append(row_t)
		c.levels.append(row_l)
	for ty in 10:
		for tx in [18, 19]:
			if c.tiles[ty][tx] == "sea" or c.tiles[ty][tx] == "sand":
				c.tiles[ty][tx] = "pier"
	var T := func(kind, x, y, w, d, h, level, name, hides := false, damaged := false):
		c.things.append({"kind": kind, "x": x, "y": y, "w": w, "d": d, "h": h, "level": level,
			"name": name, "blocks": kind != "npc", "hides": hides, "damaged": damaged})
	T.call("house", 3, 16, 4, 4, 3.6, 1, "home (repaired)", true)
	T.call("house", 14, 14, 5, 4, 3.2, 0, "home (damaged)", true, true)
	T.call("house", 24, 16, 4, 4, 3.4, 0, "grocery (damaged)", true, true)
	T.call("tree", 27, 24, 1, 1, 7.0, 0, "spruce", true)
	T.call("tree", 29, 12, 1, 1, 6.0, 0, "spruce", true)
	T.call("tree", 6, 26, 1, 1, 6.5, 1, "spruce", true)
	T.call("tree", 20, 25, 1, 1, 5.5, 0, "spruce", true)
	T.call("fence", 12, 24, 6, 1, 1.0, 0, "fence")
	T.call("boat", 23, 3, 3, 1, 0.8, 0, "Lee's boat")
	T.call("npc", 13, 9, 1, 1, 1.7, 0, "townsfolk")
	T.call("npc", 15, 8, 1, 1, 1.6, 0, "townsfolk")
	T.call("npc", 16, 10, 1, 1, 1.7, 0, "Bud Early")
	T.call("crate", 21, 10, 1, 1, 0.8, 0, "crate")
	return c


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < N and y < N


func kind(x: int, y: int) -> String:
	return tiles[y][x] if inside(x, y) else "sea"


func level(x: int, y: int) -> int:
	return levels[y][x] if inside(x, y) else 0


## Can someone stand on this tile? (Sea and anything solid block it.)
func standable(x: int, y: int) -> bool:
	if not inside(x, y) or kind(x, y) == "sea":
		return false
	for t in things:
		if t.blocks and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.d:
			return false
	return true


## Can someone step from tile a to the neighbouring tile b? Levels only change on stairs:
## the stairs climb west, so their top step meets the lane tile just west of them.
func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not standable(b.x, b.y):
		return false
	var la := level(a.x, a.y)
	var lb := level(b.x, b.y)
	if la == lb:
		return true
	if kind(a.x, a.y) == "stairs" and b == a + Vector2i(-1, 0) and lb == la + 1:
		return true
	if kind(b.x, b.y) == "stairs" and a == b + Vector2i(-1, 0) and la == lb + 1:
		return true
	return false


## The height in metres under a point, with stairs rising smoothly.
func height_at(p: Vector2) -> float:
	var x := int(floor(p.x))
	var y := int(floor(p.y))
	if kind(x, y) == "stairs":
		return level(x, y) + clamp(1.0 - (p.x - x), 0.0, 1.0)
	return float(level(x, y)) + (0.3 if kind(x, y) == "pier" else 0.0)
