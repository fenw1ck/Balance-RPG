extends Node2D
## The wild plants of one chunk, as objects above the plain grass (owner, 10 Dec 2026: abundance and
## magic live in object-layer plants and animals, not the ground). Placed by ChunkData.place_wild with
## nature's rules (water first, clumps and drifts, scattered singles), drawn once, back to front, in
## one batch: about 60 clumps a chunk instead of a flower on every tile.

const SCALE := 1.8

var chunk: ChunkData
var cpos := Vector2i.ZERO


func setup(c: ChunkData, cpos_: Vector2i) -> void:
	chunk = c
	cpos = cpos_
	position = Iso.to_screen(cpos_.x * ChunkData.N, cpos_.y * ChunkData.N, 0)


func S(x: float, y: float, h: float) -> Vector2:
	return Iso.to_screen(x, y, h)


func _draw() -> void:
	var B := Batch.new()
	for w in chunk.wild_plants:  # [tx, ty, flower index, stems], already back to front
		var tx: int = w[0]
		var ty: int = w[1]
		var gx := cpos.x * ChunkData.N + tx
		var gy := cpos.y * ChunkData.N + ty
		var h := float(chunk.level(tx, ty))
		var f: Array = Nature.FLOWERS[w[2]]
		# a few blades of taller grass at the clump's foot, so it sits in the meadow
		for k in 3:
			var p := S(tx + 0.3 + Nature.rnd(gx, gy, 600 + k) * 0.4, ty + 0.3 + Nature.rnd(gx, gy, 620 + k) * 0.4, h)
			B.blade(p, p + Vector2((k - 1) * 5.0, -13.0 - k * 3.0), 3.0, Nature.GRASS[k % Nature.GRASS.size()].lightened(0.06))
		for k in int(w[3]) + 2:  # a clump: the flowers drawn at 1.8x (the ground ones were specks)
			var p := S(tx + 0.2 + Nature.rnd(gx, gy, 230 + k) * 0.6, ty + 0.2 + Nature.rnd(gx, gy, 250 + k) * 0.6, h)
			var i0 := B.pts.size()
			var l0 := B.lines.size()
			Nature._flower(B, p, f, Nature.rnd(gx, gy, 270 + k))
			for i in range(i0, B.pts.size()):
				B.pts[i] = p + (B.pts[i] - p) * SCALE
			for i in range(l0, B.lines.size()):
				B.lines[i] = p + (B.lines[i] - p) * SCALE
	B.flush(self)
