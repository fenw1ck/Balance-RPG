class_name Nature
## The living ground (agreed 9 Dec 2026): nature is complex, work simplifies, Grime is a monoculture.
##
## - Wild ground is a robust, variegated mix: several grasses and the wildflowers of the taiga
##   meadow (fireweed, lupine, yarrow, harebell, buttercup, clover, arctic daisy, cottongrass), in
##   communities that drift across the land, so no two patches are alike.
## - Worked ground (around homes, along roads, the town lane) is homogenised: one short lawn grass,
##   one colour, no flowers. Work makes it tidy and less beautiful.
## - Grime is disturbingly beautiful and all the same: one iridescent species in a regular lattice,
##   on a dark, even ground. The more Grime, the more of the meadow it replaces.
## Everything is decided by the tile's global position, so a chunk looks the same each time it loads.

const GRASS := [Color("5f7d43"), Color("6f8f4a"), Color("88a35a"), Color("7d9150"), Color("a7a85e"), Color("56733f")]
const SEED_HEAD := Color("c9bb84")
## name, colour, form (spike, cluster, dot, bell, daisy, fluff), how wet it likes the ground (0 dry, 1 wet)
const FLOWERS := [
	["fireweed", Color("c2479a"), "spike", 0.4],
	["lupine", Color("6a6ad0"), "spike", 0.5],
	["yarrow", Color("efe9d6"), "cluster", 0.2],
	["harebell", Color("8fa6e8"), "bell", 0.3],
	["buttercup", Color("f2d03a"), "dot", 0.6],
	["clover", Color("e9a1c0"), "dot", 0.5],
	["arctic daisy", Color("f6f3ea"), "daisy", 0.3],
	["cottongrass", Color("fbfbf6"), "fluff", 0.95],
]
const GRIME_BLOOM_A := Color("43d6c8")
const GRIME_BLOOM_B := Color("a35bff")

static var _comm := FastNoiseLite.new()
static var _wet := FastNoiseLite.new()
static var _ready := false


static func _init_noise() -> void:
	if _ready:
		return
	_comm.seed = 11
	_comm.frequency = 0.045
	_wet.seed = 23
	_wet.frequency = 0.03
	_ready = true


static func rnd(gx: int, gy: int, k: int) -> float:
	var h := hash(Vector3i(gx, gy, k))
	return float(h & 0xFFFF) / 65535.0


## Which flowers grow here, and how many: a community chosen by two slow noises (character and wetness).
static func community(gx: int, gy: int) -> Array:
	_init_noise()
	var c := _comm.get_noise_2d(gx, gy)      # -1..1: which mix
	var w := (_wet.get_noise_2d(gx, gy) + 1.0) / 2.0  # 0 dry .. 1 wet
	var weights: Array = []
	for i in FLOWERS.size():
		var f = FLOWERS[i]
		var fit := 1.0 - absf(w - f[3]) * 1.6
		var drift := 0.5 + 0.5 * sin(c * 5.0 + i * 1.7)
		weights.append(maxf(0.0, fit) * drift)
	return weights


## Draw the living cover of one tile. worked: 0 wild to 1 fully worked. grime: 0 to 1.
static func draw_tile(g: Batch, S: Callable, tx: int, ty: int, gx: int, gy: int, h: float, worked: float, grime: float) -> void:
	_init_noise()
	# the ground colour: variegated where wild, even where worked, dark and even under Grime
	# patches drift slowly across the land (a noise), with a little per-tile flicker, so no grid shows
	var f := (_comm.get_noise_2d(gx * 4.0 + 100.0, gy * 4.0) + 1.0) / 2.0 * (GRASS.size() - 1)
	var i0 := clampi(int(f), 0, GRASS.size() - 2)
	var base: Color = GRASS[i0].lerp(GRASS[i0 + 1], f - i0)
	base = base.lightened((rnd(gx, gy, 1) - 0.5) * 0.06)
	base = base.lerp(Color("6c8a4c"), worked * 0.85)
	base = base.lerp(Color("2a2638"), grime * 0.8)
	var a: Vector2 = S.call(tx, ty, h)
	var b: Vector2 = S.call(tx + 1, ty, h)
	var c: Vector2 = S.call(tx + 1, ty + 1, h)
	var d: Vector2 = S.call(tx, ty + 1, h)
	g.poly([a, b, c, d], base)
	# grass tufts: many kinds and heights where wild; few, short and alike where worked; none under deep Grime
	var tufts := int(lerpf(9.0, 3.0, worked) * (1.0 - grime * 0.9))
	for i in tufts:
		var u := rnd(gx, gy, 10 + i)
		var v := rnd(gx, gy, 40 + i)
		var p: Vector2 = S.call(tx + 0.08 + u * 0.84, ty + 0.08 + v * 0.84, h)
		var kind := mini(int(rnd(gx, gy, 70 + i) * GRASS.size()), GRASS.size() - 1) if worked < 0.5 else 2
		var col: Color = GRASS[kind].lightened(0.08)
		var tall := lerpf(lerpf(5.0, 11.0, rnd(gx, gy, 100 + i)), 3.0, worked)
		for blade in 3:
			var lean := (blade - 1) * 2.2 + (rnd(gx, gy, 130 + i) - 0.5) * 3.0
			g.line(p, p + Vector2(lean, -tall * (0.8 + blade * 0.1)), col)
		if worked < 0.3 and rnd(gx, gy, 160 + i) > 0.82:
			g.dot(p + Vector2(0, -tall - 1), 1.4, SEED_HEAD)
	# wildflowers: only where wild, fewer as work rises, replaced by Grime
	if worked < 0.6:
		var weights := community(gx, gy)
		var total := 0.0
		for wv in weights:
			total += wv
		var count := int(round((1.0 - worked / 0.6) * (1.0 - grime) * lerpf(1.0, 5.0, rnd(gx, gy, 200))))
		for i in count:
			var pick := rnd(gx, gy, 210 + i) * total
			var fi := 0
			while fi < weights.size() - 1 and pick > weights[fi]:
				pick -= weights[fi]
				fi += 1
			var p: Vector2 = S.call(tx + 0.1 + rnd(gx, gy, 230 + i) * 0.8, ty + 0.1 + rnd(gx, gy, 250 + i) * 0.8, h)
			_flower(g, p, FLOWERS[fi], rnd(gx, gy, 270 + i))
	# Grime blooms: the same flower, the same size, in a lattice, shining
	if grime > 0.05:
		var n := 4 if grime > 0.5 else 2
		for i in n:
			if rnd(gx, gy, 300 + i) > grime:
				continue
			var u := 0.25 + 0.5 * (i % 2)
			var v := 0.25 + 0.5 * (i / 2)
			var p: Vector2 = S.call(tx + u, ty + v, h)
			var shimmer := 0.5 + 0.5 * sin((gx + gy) * 0.7)
			var col := GRIME_BLOOM_A.lerp(GRIME_BLOOM_B, shimmer)
			g.dot(p + Vector2(0, -7), 6.0, Color(col, 0.18))
			g.line(p, p + Vector2(0, -7), Color("1d1a2a"))
			for k in 5:  # five glassy petals, exactly alike
				var ang := TAU * k / 5.0 - PI / 2
				g.dot(p + Vector2(0, -7) + Vector2(cos(ang), sin(ang) * 0.6) * 2.6, 1.7, col)
			g.dot(p + Vector2(0, -7), 1.1, Color(1, 1, 1, 0.9))


static func _flower(g: Batch, p: Vector2, f: Array, r: float) -> void:
	var col: Color = f[1]
	var stem := Color("4d6b3a")
	match f[2]:
		"spike":  # fireweed and lupine: a tall stem with a tapering spike of blossoms
			var tall := 12.0 + r * 8.0
			g.line(p, p + Vector2(0, -tall), stem)
			for k in 5:
				g.dot(p + Vector2(0, -tall + k * 1.8), 1.9 - k * 0.2, col.darkened(k * 0.05))
		"cluster":  # yarrow: a flat-topped cluster
			var tall := 8.0 + r * 4.0
			g.line(p, p + Vector2(0, -tall), stem)
			for k in 5:
				g.dot(p + Vector2(-2.4 + k * 1.2, -tall + absf(k - 2) * 0.4), 1.2, col)
		"bell":  # harebell: a nodding blue bell
			var tall := 7.0 + r * 4.0
			g.line(p, p + Vector2(1.5, -tall), stem)
			g.dot(p + Vector2(2.2, -tall + 1.5), 1.8, col)
		"daisy":
			var tall := 6.0 + r * 3.0
			g.line(p, p + Vector2(0, -tall), stem)
			g.dot(p + Vector2(0, -tall), 2.2, col)
			g.dot(p + Vector2(0, -tall), 0.9, Color("e8c13a"))
		"fluff":  # cottongrass on wet ground
			var tall := 7.0 + r * 4.0
			g.line(p, p + Vector2(0, -tall), Color("8a9a6a"))
			g.dot(p + Vector2(0, -tall - 1), 2.0, col)
		_:  # buttercup, clover: low dots in the grass
			g.dot(p + Vector2(0, -2 - r * 2), 1.5, col)
