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
##
## Wild planting rules (10 Dec 2026; Art-Assets research/rendering/planting-rules.md):
## - Water decides first. Wetness comes from the distance to real water (sea, river, ford) plus a little
##   noise for damp hollows. Wetland plants (cattail, sedge, marsh marigold, cottongrass) grow only where
##   it is wet, so they show where water is; dry-ground flowers (yarrow, harebell, daisy) stay away from it;
##   the rest overlap in the transition between.
## - Plants grow in clumps, not evenly: clonal spreaders (fireweed, lupine, clover, sedge, cattail,
##   cottongrass) form dense stands with edges, each species in its own drifting patches; the others are
##   scattered singly through the grass where the ground suits them. Where two patches meet, both show.

const GRASS := [Color("5f7d43"), Color("6f8f4a"), Color("88a35a"), Color("7d9150"), Color("a7a85e"), Color("56733f")]
const SEED_HEAD := Color("c9bb84")
## name, colour, form, how wet it likes the ground (0 dry, 1 standing water), clonal (spreads in stands)
const FLOWERS := [
	["fireweed", Color("c2479a"), "spike", 0.4, true],
	["lupine", Color("6a6ad0"), "spike", 0.5, true],
	["yarrow", Color("efe9d6"), "cluster", 0.15, false],
	["harebell", Color("8fa6e8"), "bell", 0.25, false],
	["buttercup", Color("f2d03a"), "dot", 0.6, false],
	["clover", Color("e9a1c0"), "dot", 0.5, true],
	["arctic daisy", Color("f6f3ea"), "daisy", 0.2, false],
	["cottongrass", Color("fbfbf6"), "fluff", 0.85, true],
	["marsh marigold", Color("f5c518"), "marigold", 0.9, true],
	["sedge", Color("6f8f6a"), "sedge", 0.9, true],
	["cattail", Color("6a4a2a"), "cattail", 1.0, true],
]
const WETLAND := 0.8  # plants that like it wetter than this need real water nearby (they mark it)
const GRIME_BLOOM_A := Color("43d6c8")
const GRIME_BLOOM_B := Color("a35bff")

static var _comm := FastNoiseLite.new()
static var _wet := FastNoiseLite.new()
static var _patch := FastNoiseLite.new()
static var _ready := false


const DETAIL := false  # tufts and wildflowers drawn in the ground (off: too slow on phones)


static func _init_noise() -> void:
	if _ready:
		return
	_comm.seed = 11
	_comm.frequency = 0.045
	_wet.seed = 23
	_wet.frequency = 0.03
	_patch.seed = 37
	_patch.frequency = 0.11
	_ready = true


static func rnd(gx: int, gy: int, k: int) -> float:
	var h := hash(Vector3i(gx, gy, k))
	return float(h & 0xFFFF) / 65535.0


## How many of each flower grow on this tile. moist: 0 far from water to 1 beside it (from the chunk).
static func community(gx: int, gy: int, moist := 0.0) -> Array:
	_init_noise()
	var damp := (_wet.get_noise_2d(gx, gy) + 1.0) / 2.0  # 0..1: hollows and rises
	var w := clampf(moist * 0.85 + damp * 0.3, 0.0, 1.0)
	var counts: Array = []
	for i in FLOWERS.size():
		var f = FLOWERS[i]
		var fit := maxf(0.0, 1.0 - absf(w - f[3]) * 2.2)
		if f[3] >= WETLAND:
			fit *= smoothstep(0.45, 0.8, moist)  # only near real water
		var n := 0
		var pv := (_patch.get_noise_2d(gx + i * 537.0, gy + i * 911.0) + 1.0) / 2.0
		if f[3] >= WETLAND:  # wetland plants line the water in long, broken bands
			n = int(round(smoothstep(0.5, 0.95, moist) * smoothstep(0.35, 0.55, pv) * (3.0 + 4.0 * rnd(gx, gy, 400 + i))))
		elif f[4]:  # clonal: a dense stand inside its own patch, none outside
			var stand := smoothstep(0.6, 0.7, pv) * fit
			n = int(round(stand * (4.0 + 4.0 * rnd(gx, gy, 400 + i))))
		else:  # scattered singly where the ground suits
			n = 1 if rnd(gx, gy, 420 + i) < fit * 0.08 else 0
		counts.append(n)
	return counts


## Draw the living cover of one tile. worked: 0 wild to 1 fully worked. grime: 0 to 1.
static func draw_tile(g: Batch, S: Callable, tx: int, ty: int, gx: int, gy: int, h: float, worked: float, grime: float, moist := 0.0) -> void:
	_init_noise()
	# the ground colour: variegated where wild, even where worked, dark and even under Grime
	# patches drift slowly across the land (a noise), with a little per-tile flicker, so no grid shows
	var f := (_comm.get_noise_2d(gx * 4.0 + 100.0, gy * 4.0) + 1.0) / 2.0 * (GRASS.size() - 1)
	var i0 := clampi(int(f), 0, GRASS.size() - 2)
	var base: Color = GRASS[i0].lerp(GRASS[i0 + 1], f - i0)
	base = base.lightened((rnd(gx, gy, 1) - 0.5) * 0.06)
	base = base.lerp(Color("4f6e40"), moist * 0.35)  # lusher and darker near water
	base = base.lerp(Color("6c8a4c"), worked * 0.85)
	base = base.lerp(Color("2a2638"), grime * 0.8)
	var a: Vector2 = S.call(tx, ty, h)
	var b: Vector2 = S.call(tx + 1, ty, h)
	var c: Vector2 = S.call(tx + 1, ty + 1, h)
	var d: Vector2 = S.call(tx, ty + 1, h)
	g.poly([a, b, c, d], base)
	# (10 Dec 2026, the owner: the base layer is plain grass, at 50+ fps. Abundance and magic come from
	# object-layer plants and animals instead. Tufts and wildflowers here cost 4-5 fps on the harbour
	# stairs. community() still decides which wild plants belong where, for placing object plants.)
	if not DETAIL:
		if grime > 0.05:
			_grime_blooms(g, S, tx, ty, gx, gy, h, grime)
		return
	# grass tufts: many kinds and heights where wild; few, short and alike where worked; none under deep Grime
	# (10 Dec 2026, for speed: a meadow chunk drew 20,000 triangles and 32,000 lines; now each tuft is
	# one thin triangle and there are fewer of them, about a quarter of the work for the same look)
	var tufts := int(lerpf(5.0, 2.0, worked) * (1.0 - grime * 0.9))
	for i in tufts:
		var u := rnd(gx, gy, 10 + i)
		var v := rnd(gx, gy, 40 + i)
		var p: Vector2 = S.call(tx + 0.08 + u * 0.84, ty + 0.08 + v * 0.84, h)
		var kind := mini(int(rnd(gx, gy, 70 + i) * GRASS.size()), GRASS.size() - 1) if worked < 0.5 else 2
		var col: Color = GRASS[kind].lightened(0.08)
		var tall := lerpf(lerpf(5.0, 11.0, rnd(gx, gy, 100 + i)), 3.0, worked)
		var lean := (rnd(gx, gy, 130 + i) - 0.5) * 4.0
		g.blade(p, p + Vector2(lean, -tall), 2.6, col)
		if worked < 0.3 and rnd(gx, gy, 160 + i) > 0.88:
			g.dot(p + Vector2(lean, -tall - 1), 1.4, SEED_HEAD)
	# wildflowers: only where wild, fewer as work rises, replaced by Grime
	if worked < 0.6:
		var counts := community(gx, gy, moist)
		var keep := (1.0 - worked / 0.6) * (1.0 - grime)
		var k := 0
		for fi in counts.size():
			for j in counts[fi]:
				k += 1
				if rnd(gx, gy, 500 + k) > keep:
					continue
				var p: Vector2 = S.call(tx + 0.1 + rnd(gx, gy, 230 + k) * 0.8, ty + 0.1 + rnd(gx, gy, 250 + k) * 0.8, h)
				_flower(g, p, FLOWERS[fi], rnd(gx, gy, 270 + k))
	if grime > 0.05:
		_grime_blooms(g, S, tx, ty, gx, gy, h, grime)


## Grime blooms: the same flower, the same size, in a lattice, shining (kept on plain grass: a warning)
static func _grime_blooms(g: Batch, S: Callable, tx: int, ty: int, gx: int, gy: int, h: float, grime: float) -> void:
	if true:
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
			for k in 3:
				g.dot(p + Vector2(0, -tall + k * 2.6), 2.0 - k * 0.3, col.darkened(k * 0.05))
		"cluster":  # yarrow: a flat-topped cluster
			var tall := 8.0 + r * 4.0
			g.line(p, p + Vector2(0, -tall), stem)
			for k in 3:
				g.dot(p + Vector2(-1.8 + k * 1.8, -tall + absf(k - 1) * 0.4), 1.4, col)
		"bell":  # harebell: a nodding blue bell
			var tall := 7.0 + r * 4.0
			g.line(p, p + Vector2(1.5, -tall), stem)
			g.dot(p + Vector2(2.2, -tall + 1.5), 1.8, col)
		"daisy":
			var tall := 6.0 + r * 3.0
			g.line(p, p + Vector2(0, -tall), stem)
			g.dot(p + Vector2(0, -tall), 2.2, col)
			g.dot(p + Vector2(0, -tall), 0.9, Color("e8c13a"))
		"marigold":  # marsh marigold: glossy round leaves, big yellow cups, low
			g.dot(p + Vector2(-1.5, -1.5), 1.8, Color("3f6a32"))
			g.dot(p + Vector2(1.5, -1.2), 1.8, Color("3f6a32"))
			g.dot(p + Vector2(0, -4.0 - r * 2), 2.2, col)
		"sedge":  # sedge: a stiff, blue-green fountain of blades (three-sided stems)
			var tall := 8.0 + r * 5.0
			g.blade(p, p + Vector2(-2.0, -tall * 0.85), 1.6, col)
			g.blade(p, p + Vector2(1.5, -tall), 1.6, col.darkened(0.1))
		"cattail":  # cattail: a tall straight stem, a brown sausage of a head, a spike above
			var tall := 16.0 + r * 8.0
			g.line(p + Vector2(-2, 0), p + Vector2(-3, -tall * 0.7), Color("6f8f4a"))
			g.line(p, p + Vector2(0, -tall), Color("5d7a3e"))
			for k in 3:  # the head: three strokes side by side make it thick
				g.line(p + Vector2(k - 1, -tall * 0.62), p + Vector2(k - 1, -tall * 0.84), col)
		"fluff":  # cottongrass on wet ground
			var tall := 7.0 + r * 4.0
			g.line(p, p + Vector2(0, -tall), Color("8a9a6a"))
			g.dot(p + Vector2(0, -tall - 1), 2.0, col)
		_:  # buttercup, clover: low dots in the grass
			g.dot(p + Vector2(0, -2 - r * 2), 1.5, col)
