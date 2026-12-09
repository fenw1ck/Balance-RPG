class_name World
## The world as chunks (agreed: chunks of 32 by 32 tiles; the loaded ring is the view plus one
## ring). Coordinates are global tiles: chunk (cx, cy) covers tiles cx*32 to cx*32+31.
## Chunks are made on demand from the layout below and forgotten when far away.
##
## The first route: the road out of Good Road inland, toward the Capital. At the agreed scale the
## whole walk is about 4,800 tiles (20 minutes); these first chunks show the pieces it is built from.

const N := ChunkData.N
const ROUTE := ["switchback", "ford", "overlook", "camp", "bridge", "ruin", "switchback", "ford"]
const WEST := -1   # the world's edges for this test
const EAST := 1

var chunks := {}   # Vector2i -> ChunkData


func layout(c: Vector2i) -> ChunkData:
	if c.x < WEST or c.x > EAST or c.y < 0 or c.y > ROUTE.size():
		return null
	if c == Vector2i(0, 0):
		return ChunkData.good_road_waterfront()
	if c.x == 0:
		return ChunkData.route(ROUTE[c.y - 1], c.y * 7919)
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
func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not standable(b.x, b.y):
		return false
	var la := level(a.x, a.y)
	var lb := level(b.x, b.y)
	if la == lb:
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
