class_name Acorn3D
extends RefCounted
## Acorn in 3D, from the owner's notes (22 Dec 2026; docs/world.md): the houses are up in the canopy, on
## platforms round the trunks and out on the branches, joined by rope bridges and zip lines; spiral stairs
## climb the trunks; the doors in the great tree's roots are root cellars (storage, shops, mushrooms grown in
## the dark); lanterns hang from the smaller branches above the platforms and bridges.
## The people of Acorn dress in tree colours and high-vis colours, with vine straps and flower garlands in
## their hair that hold acorns, leaves and ribbons as well as flowers.
## Built over the 2D town's layout (scripts/chunk_data.gd acorn()): the great tree, the old-growth firs round
## it, the zip line and its landing. It is a picture for now: you walk the ground; climbing comes later.

const GREAT_DECK := 7.0        # the great tree's main platform (m)
const GREAT_UPPER := 11.5      # its upper platform
const GREAT_TRUNK := 1.5       # trunk radius at the platform
const TREE_DECKS := 5          # how many firs carry a house
const REACH := 17.0            # the farthest a bridge goes

const BARK := Color("5a4030")
const BARK_DARK := Color("3e2c22")
const PLANK := Color("a7804f")
const PLANK_DARK := Color("7d5c38")
const ROPE := Color("c9b48a")
const LEAF := Color("4f7a3a")
const LEAF_LIGHT := Color("6f9a48")
const LAMP := Color("ff9a2e")
const MOSS := Color("6b7d3a")
const HIVIS := [Color("ff7a1a"), Color("e8f03a"), Color("ff4f6a")]   # orange, yellow-green, pink

static var _mats := {}


static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var key := c.to_html() + str(glow)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]


static func box(size: Vector3, c: Color, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	mi.position = at
	return mi


static func cyl(r0: float, r1: float, h: float, c: Color, sides := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r0
	cm.bottom_radius = r1
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c)
	return mi


## A rod from a to b (a rope, a rail, a cable).
static func rod(a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var mi := cyl(r, r, a.distance_to(b), c, 6)
	mi.position = (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	return mi


static func ball(r: float, c: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = mat(c, glow)
	mi.position = at
	return mi


# ---------- the town ----------

## The firs that carry a tree house: the nearest to the great tree, at most TREE_DECKS (chunk-local tiles).
static func deck_firs(cd: ChunkData) -> Array:
	var big := {}
	var firs := []
	for t in cd.things:
		if t.kind == "bigtree":
			big = t
		elif t.kind == "tree":
			firs.append(t)
	if big.is_empty():
		return []
	var cx: float = big.x + big.w * 0.5
	var cz: float = big.y + big.d * 0.5
	firs = firs.filter(func(t): return Vector2(t.x, t.y).distance_to(Vector2(cx, cz)) <= REACH * 1.6)
	firs.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(Vector2(cx, cz)) < Vector2(b.x, b.y).distance_to(Vector2(cx, cz)))
	var picked := []                  # spaced out, so each house has room for its deck and its bridges
	for t in firs:
		if picked.size() >= TREE_DECKS or Vector2(t.x, t.y).distance_to(Vector2(cx, cz)) < 7.0:
			continue
		var clear := true
		for p in picked:
			clear = clear and Vector2(t.x, t.y).distance_to(Vector2(p.x, p.y)) >= 6.0
		if clear:
			picked.append(t)
	return picked


static func is_deck_fir(cd: ChunkData, t: Dictionary) -> bool:
	for f in deck_firs(cd):
		if f.x == t.x and f.y == t.y:
			return true
	return false

## Everything Acorn adds over the 2D layout, into the chunk's node. v is the 3D world (heights, kit pieces).
static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var big := {}
	var zip := {}
	for t in cd.things:
		match String(t.kind):
			"bigtree":
				big = t
			"zipline":
				zip = t
	if big.is_empty():
		return
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	var centre := Vector3(big.x + big.w * 0.5, v.height(gx + big.x, gy + big.y), big.y + big.d * 0.5)
	var town := Node3D.new()
	town.name = "AcornCanopy"
	node.add_child(town)
	var decks: Array = [{"at": centre + Vector3(0, GREAT_DECK, 0), "r": GREAT_TRUNK + 3.0, "name": "the great tree"}]
	for t in deck_firs(cd):           # the firs nearest the great tree carry the houses
		var p := Vector3(t.x + 0.5, v.height(gx + t.x, gy + t.y), t.y + 0.5)
		var k := decks.size()
		var h := 4.6 + float((t.x * 7 + t.y * 3) % 4) * 0.6
		var deck := tree_house(v, k, h, float(t.h))
		deck.position = p
		deck.name = "TreeHouse_%d" % k
		town.add_child(deck)
		decks.append({"at": p + Vector3(0, h, 0), "r": 2.3, "name": "tree house %d" % k})
	# rope bridges: each deck to the nearest one already joined (so all of them join up), never too long
	var joined := [0]
	var bridges := 0
	while joined.size() < decks.size():
		var best := [-1, -1, INF]
		for i in joined:
			for j in decks.size():
				if j in joined:
					continue
				var d: float = (decks[i].at as Vector3).distance_to(decks[j].at)
				if d < best[2]:
					best = [i, j, d]
		joined.append(best[1])
		if best[2] > REACH * 1.6:
			continue
		var a: Dictionary = decks[best[0]]
		var b: Dictionary = decks[best[1]]
		var dir := Vector3(b.at.x - a.at.x, 0, b.at.z - a.at.z).normalized()
		var br := bridge(a.at + dir * (a.r - 0.2), b.at - dir * (b.r - 0.2))
		br.name = "RopeBridge_%d" % bridges
		town.add_child(br)
		bridges += 1
	# the zip line: from the great tree's upper platform out over the forest to its landing
	if not zip.is_empty():
		var land := Vector3(zip.x + zip.go[0] + 0.5, 0, zip.y + zip.go[1] + 0.5)
		land.y = v.height(gx + int(land.x), gy + int(land.z))
		var top := centre + Vector3(0, GREAT_UPPER + 1.6, 0) + (Vector3(land.x - centre.x, 0, land.z - centre.z).normalized() * 2.4)
		var line := Node3D.new()
		line.name = "ZipLine"
		line.add_child(rod(top, land + Vector3(0, 2.6, 0), 0.03, Color("5a5a5a")))
		var post := cyl(0.14, 0.18, 3.0, BARK, 8)
		post.position = land + Vector3(0, 1.5, 0)
		line.add_child(post)
		line.add_child(box(Vector3(1.6, 0.15, 1.6), PLANK, land + Vector3(0, 0.08, 0)))
		town.add_child(line)


## The great tree: buttress roots with root-cellar doors, a spiral stair up the trunk to the main platform
## (railed, the canopy houses on it, lanterns over it), a second stair to the upper platform, and the crown.
static func great_tree(v: Node3D, h: float) -> Node3D:
	var n := Node3D.new()
	var top := maxf(h, 20.0)
	var trunk := cyl(GREAT_TRUNK * 0.8, GREAT_TRUNK * 1.25, top, BARK, 16)
	trunk.position.y = top * 0.5
	trunk.name = "Trunk"
	n.add_child(trunk)
	# buttress roots, each with a door: root cellars (owner): storage, shops, mushrooms
	var cellars := ["mushroom cellar", "root store", "Walter Log's workshop", "seed and rope shop", "tool store"]
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var root := box(Vector3(1.0, 2.6, 2.6), BARK_DARK)
		root.position = out * (GREAT_TRUNK + 0.7) + Vector3(0, 1.1, 0)
		root.rotation.y = -a
		root.rotation.z = 0.0
		root.name = "Root_%d" % i
		n.add_child(root)
		var door := Node3D.new()
		door.name = "Cellar_%s" % String(cellars[i]).validate_node_name()
		door.add_child(box(Vector3(0.9, 1.5, 0.08), Color("2a1c14"), Vector3(0, 0.75, 0)))
		door.add_child(box(Vector3(1.1, 0.12, 0.12), PLANK_DARK, Vector3(0, 1.55, 0.02)))
		door.add_child(lantern(0.5))
		door.get_child(2).position = Vector3(0.7, 2.3, 0.2)
		door.position = out * (GREAT_TRUNK + 1.25)
		door.rotation.y = -a + PI * 0.5
		n.add_child(door)
		if i == 0:                      # mushrooms by the mushroom cellar's door
			for m in 4:
				door.add_child(ball(0.12 + 0.03 * m, Color("d8c8a8"), Vector3(-0.6 - m * 0.18, 0.08, 0.25 + (m % 2) * 0.2)))
	n.add_child(spiral(GREAT_TRUNK + 0.6, 2.4, GREAT_DECK, 1.0, "Stair"))
	var flight := Node3D.new()          # a straight flight up between two roots onto the spiral
	flight.name = "Flight"
	var r0 := GREAT_TRUNK + 0.6 + 0.45  # it ends where the spiral starts (angle 0), coming along its tangent
	for i in 9:
		var f := float(i) / 9.0
		var tread := box(Vector3(0.95, 0.07, 0.36), PLANK if i % 2 == 0 else PLANK_DARK)
		tread.position = Vector3(r0 + 0.25, 0.15 + f * 2.25, -(1.0 - f) * 2.7 - 0.2)
		flight.add_child(tread)
	n.add_child(flight)
	n.add_child(spiral(GREAT_TRUNK * 0.95 + 0.6, GREAT_DECK, GREAT_UPPER, 0.8, "UpperStair"))
	var deck := platform(GREAT_TRUNK + 3.0, GREAT_TRUNK * 0.95)
	deck.position.y = GREAT_DECK
	deck.name = "Deck"
	n.add_child(deck)
	var upper := platform(GREAT_TRUNK + 1.6, GREAT_TRUNK * 0.85)
	upper.position.y = GREAT_UPPER
	upper.name = "UpperDeck"
	n.add_child(upper)
	# the canopy houses on the main platform, each turned to face out
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.9
		var hut := cabin(v, 2.0, i)
		hut.position = Vector3(cos(a), 0, sin(a)) * (GREAT_TRUNK + 1.7) + Vector3(0, GREAT_DECK + 0.1, 0)
		hut.rotation.y = -a - PI * 0.5
		hut.name = "CanopyHouse_%d" % i
		n.add_child(hut)
	# branches out over the platforms, lanterns hanging from the small ones
	for i in 8:
		var a := TAU * float(i) / 8.0
		var y := GREAT_DECK + 3.4 + float(i % 3) * 1.4
		var from := Vector3(cos(a) * GREAT_TRUNK * 0.8, y, sin(a) * GREAT_TRUNK * 0.8)
		var to := Vector3(cos(a) * (GREAT_TRUNK + 4.2), y + 1.2, sin(a) * (GREAT_TRUNK + 4.2))
		n.add_child(rod(from, to, 0.22, BARK))
		var lamp := lantern(0.9)
		lamp.position = to.lerp(from, 0.3) + Vector3(0, -0.15, 0)
		n.add_child(lamp)
	# the crown: big soft masses of leaf over everything
	for i in 9:
		var a := TAU * float(i) / 9.0
		var r := 3.5 + float(i % 3) * 1.2
		n.add_child(ball(3.4 + float(i % 2), LEAF if i % 2 == 0 else LEAF_LIGHT, Vector3(cos(a) * r, top - 2.5 + float(i % 3), sin(a) * r)))
	n.add_child(ball(4.6, LEAF, Vector3(0, top + 1.0, 0)))
	var glow := OmniLight3D.new()            # one warm light on the main platform for the evenings
	glow.light_color = LAMP
	glow.light_energy = 0.8
	glow.omni_range = 9.0
	glow.position.y = GREAT_DECK + 3.0
	glow.name = "DeckLight"
	n.add_child(glow)
	return n


## A fir's tree house: a platform round the trunk, a small cabin on it, a spiral stair up, a lantern above.
static func tree_house(v: Node3D, k: int, h: float, tall := 14.0) -> Node3D:
	var n := Node3D.new()
	# an old-growth fir: a long bare trunk (the lower branches long gone) and its crown well above the house
	var top := maxf(tall, h + 7.0)
	var trunk := cyl(0.3, 0.5, top, BARK, 10)
	trunk.position.y = top * 0.5
	n.add_child(trunk)
	for i in 5:
		var y := h + 3.6 + float(i) * (top - h - 3.0) / 5.0
		var cone := cyl(0.0, 2.6 - float(i) * 0.38, 2.6, LEAF if i % 2 == 0 else LEAF_LIGHT, 9)
		cone.position.y = y
		n.add_child(cone)
	n.add_child(spiral(0.75, 0.0, h, 1.0 + 0.25 * float(k % 2), "Stair"))
	var deck := platform(2.3, 0.35)
	deck.position.y = h
	n.add_child(deck)
	var hut := cabin(v, 1.7, k)
	var a := float(k) * 1.7
	hut.position = Vector3(cos(a), 0, sin(a)) * 1.05 + Vector3(0, h + 0.1, 0)
	hut.rotation.y = -a - PI * 0.5
	hut.name = "Cabin"
	n.add_child(hut)
	var lamp := lantern(0.7)
	lamp.position = Vector3(cos(a + 2.4), h + 2.6, sin(a + 2.4)) * Vector3(1.7, 1, 1.7)
	n.add_child(lamp)
	n.add_child(rod(Vector3(0, h + 2.9, 0), Vector3(cos(a + 2.4) * 1.9, h + 3.0, sin(a + 2.4) * 1.9), 0.08, BARK))
	return n


## A round deck of planks with a hole for the trunk, posts and a rope rail round its edge.
static func platform(r: float, hole: float) -> Node3D:
	var n := Node3D.new()
	var floor := cyl(r, r, 0.22, PLANK, 20)
	n.add_child(floor)
	for i in 6:                               # struts down to the trunk
		var a := TAU * float(i) / 6.0
		n.add_child(rod(Vector3(cos(a) * hole, -1.4, sin(a) * hole), Vector3(cos(a) * r * 0.85, -0.1, sin(a) * r * 0.85), 0.07, PLANK_DARK))
	var posts := maxi(8, int(r * 4.0))
	var prev := Vector3.ZERO
	for i in posts + 1:
		var a := TAU * float(i) / float(posts)
		var p := Vector3(cos(a) * (r - 0.1), 0, sin(a) * (r - 0.1))
		if i < posts and i % 5 != 2:          # a gap in the rail every so often: the way onto a bridge
			var post := cyl(0.04, 0.05, 1.0, PLANK_DARK, 6)
			post.position = p + Vector3(0, 0.5, 0)
			n.add_child(post)
		if i > 0 and (i - 1) % 5 != 2 and i % 5 != 2:
			n.add_child(rod(prev + Vector3(0, 0.95, 0), p + Vector3(0, 0.95, 0), 0.025, ROPE))
		prev = p
	return n


## A spiral stair round a trunk (the owner likes them): treads from one height to another, turning as it climbs.
static func spiral(r: float, from: float, to: float, turns: float, label: String) -> Node3D:
	var n := Node3D.new()
	n.name = label
	var steps := maxi(6, int((to - from) / 0.28))
	for i in steps:
		var f := float(i) / float(steps)
		var a := f * TAU * turns
		var tread := box(Vector3(0.95, 0.07, 0.36), PLANK if i % 2 == 0 else PLANK_DARK)
		tread.position = Vector3(cos(a) * (r + 0.45), from + f * (to - from), sin(a) * (r + 0.45))
		tread.rotation.y = -a
		n.add_child(tread)
		if i % 3 == 0:                        # a rope rail on the outside
			var f2 := float(mini(i + 3, steps)) / float(steps)
			var a2 := f2 * TAU * turns
			n.add_child(rod(Vector3(cos(a) * (r + 0.9), from + f * (to - from) + 0.9, sin(a) * (r + 0.9)),
				Vector3(cos(a2) * (r + 0.9), from + f2 * (to - from) + 0.9, sin(a2) * (r + 0.9)), 0.02, ROPE))
	return n


## A rope bridge from a to b: planks on a sagging line, rope rails, ropes down to the planks.
static func bridge(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var len := a.distance_to(b)
	var sag := clampf(len * 0.06, 0.2, 1.0)
	var flat := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := flat.cross(Vector3.UP).normalized()
	var count := maxi(3, int(len / 0.45))
	var rail_l := []
	var rail_r := []
	for i in count + 1:
		var f := float(i) / float(count)
		var p := a.lerp(b, f) - Vector3(0, sag * 4.0 * f * (1.0 - f), 0)
		if i < count:
			var plank := box(Vector3(1.0, 0.06, 0.3), PLANK if i % 3 else PLANK_DARK)
			plank.position = p
			plank.basis = Basis(side, Vector3.UP, -flat).orthonormalized()
			n.add_child(plank)
		var hl := p + side * 0.55 + Vector3(0, 0.95 - sag * 0.3 * 4.0 * f * (1.0 - f), 0)
		var hr := p - side * 0.55 + Vector3(0, 0.95 - sag * 0.3 * 4.0 * f * (1.0 - f), 0)
		rail_l.append(hl)
		rail_r.append(hr)
		if i % 2 == 0:
			n.add_child(rod(p + side * 0.5, hl, 0.012, ROPE))
			n.add_child(rod(p - side * 0.5, hr, 0.012, ROPE))
	for i in count:
		n.add_child(rod(rail_l[i], rail_l[i + 1], 0.022, ROPE))
		n.add_child(rod(rail_r[i], rail_r[i + 1], 0.022, ROPE))
	var mid := a.lerp(b, 0.5) + Vector3(0, 2.2, 0)       # a lantern on a line over the middle
	var lamp := lantern(0.6)
	lamp.position = mid
	n.add_child(lamp)
	n.add_child(rod(mid + Vector3(0, 0.6, 0) + side * 0.6, mid + Vector3(0, 0.6, 0) - side * 0.6, 0.015, ROPE))
	return n


## A canopy house: plank walls, a steep moss-green roof, a door and a lit window (Acorn's own, in tree colours).
static func cabin(v: Node3D, w: float, k: int) -> Node3D:
	var n := Node3D.new()
	var d := w * 0.8
	var walls := box(Vector3(w, w * 0.62, d), PLANK, Vector3(0, w * 0.31, 0))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w * 1.25, w * 0.6, d * 1.15)
	roof.mesh = pm
	roof.material_override = mat([MOSS, Color("4f6a3a"), Color("7a6a3a")][k % 3])
	roof.position.y = w * 0.62 + w * 0.3
	roof.name = "Roof"
	n.add_child(roof)
	n.add_child(box(Vector3(w * 0.28, w * 0.46, 0.05), PLANK_DARK, Vector3(-w * 0.2, w * 0.23, d * 0.5 + 0.02)))
	var win := box(Vector3(w * 0.22, w * 0.18, 0.05), LAMP, Vector3(w * 0.22, w * 0.36, d * 0.5 + 0.02))
	win.material_override = mat(LAMP, 0.9)
	n.add_child(win)
	n.add_child(box(Vector3(0.06, w * 0.62, 0.06), BARK_DARK, Vector3(-w * 0.5, w * 0.31, d * 0.5)))
	n.add_child(box(Vector3(0.06, w * 0.62, 0.06), BARK_DARK, Vector3(w * 0.5, w * 0.31, d * 0.5)))
	if "houses" in v:
		v.houses.append(walls)
	return n


## A lantern on a short cord: a warm glowing body under a little cap.
static func lantern(cord: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Lantern"
	n.add_child(rod(Vector3(0, 0, 0), Vector3(0, cord, 0), 0.01, Color("3a3028")))
	n.add_child(ball(0.13, LAMP, Vector3(0, -0.1, 0), 1.3))
	n.add_child(cyl(0.02, 0.12, 0.08, Color("3a3028"), 8))
	n.get_child(2).position.y = 0.02
	return n


# ---------- the people of Acorn ----------

## Acorn's clothes on a figure (owner): tree colours and a high-vis colour, vine straps across the chest,
## a garland in the hair with flowers, leaves, acorns and a ribbon. k varies the colours person to person.
static func dress(fig: Node3D, k: int) -> void:
	var tree_col: Color = [MOSS, Color("5a4030"), Color("7d5c38"), Color("4f6a3a")][k % 4]
	var vis: Color = HIVIS[k % HIVIS.size()]
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("outfit_") and not "boot" in n:
			Appearance._tint(mi, vis if ("trousers" in n) == (k % 2 == 1) else tree_col)
	var kit := Node3D.new()
	kit.name = "AcornKit"
	fig.add_child(kit)
	fig.set_meta("wear", "knit turtleneck sweater with two vine loops; high-vis leggings; flower-and-acorn garland with a ribbon; boots")
	# sewn (owner, 29 Dec 2026): the approved turtleneck sweater, the leggings (the sewn trousers), the boots
	var top_c: Color = tree_col if k % 2 == 1 else vis
	var leg_c: Color = vis if k % 2 == 1 else tree_col
	TownDress.sewn(fig, [["sweater", top_c], ["trousers", leg_c], ["boots", "boot_col"]])
	TownDress.sewn_hair(fig, "sweater")
	Appearance.overlay(fig, "vines")      # vine straps from each hip over the opposite shoulder, painted on
	var flowers := [Color("f2c94c"), Color("e86a8a"), Color("f4f0e8"), Color("b77ad8")]
	var ring := BodyWrap.head_ring(fig, 12)  # the garland resting on the hair, not through the head (owner, 26 Dec 2026)
	for i in 12:
		var p := ring[i]
		match i % 4:
			0, 2:
				kit.add_child(ball(0.03, flowers[(i / 2 + k) % flowers.size()], p))
			1:
				kit.add_child(ball(0.022, LEAF_LIGHT, p))
			3:
				kit.add_child(ball(0.022, Color("8a5a2a"), p))      # an acorn
	var back := ring[6]                     # the ribbon from the back of the garland, down over the hair (figures face -z)
	# lying on the outside of the hair all the way down (owner, 27 Dec 2026: long hair hid it in patches)
	var hair_pts := PackedVector3Array()
	for hm in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if (hm as MeshInstance3D).visible:
			hair_pts.append_array(BodyWrap.posed(fig, hm))
	var path := PackedVector3Array([back])
	for i in range(1, 10):
		var q := back + Vector3(0.002 * i, -0.03 * i, 0.0)
		var zmax := q.z
		for h in hair_pts:
			if absf(h.x - q.x) < 0.015 and absf(h.y - q.y) < 0.015:
				zmax = maxf(zmax, h.z)
		q.z = maxf(path[i - 1].z - 0.01, zmax + 0.012)
		path.append(q)
	kit.add_child(BodyWrap.tube(path, 0.012, vis))
