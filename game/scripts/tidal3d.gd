class_name Tidal3D
extends RefCounted
## Tidal in 3D, from the owner's notes (docs/world.md; the mock-ups in Art-Assets wireframes-rpg/towns3.js):
## real ocean-going ships (keel, rudder, masts, rigging) lived in and raised on stilts over the estuary; floods
## pass underneath. The homes: a deck house between the masts, laundry between them, plants, sea-glass portholes,
## a skiff on davits, smoke from the galley; gangplanks and rope bridges between the ships, a landing with a
## fish-drying rack, reeds and a heron at the stilts' feet; a beach town of relaxing tasks: fishing, tides and
## estuary life. Clothes: bathing suits with wraps, and flowing loose linens.
## Tidal is not on the world map yet (the eastern continent is still to come): Practice shows it on its own.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const WATER := Color("3f7a86")
const MUD := Color("8a7a5a")
const SAND := Color("dcc99a")
const REED := Color("8a9a4a")
const PILE := Color("5a4632")
const WEED := Color("3f5a3a")
const ROPE := Color("b89a6a")
const COPPER := Color("3f8a7a")
const SAIL := Color("efe6d2")
const GLOW := Color("ffd98a")
const SEAGLASS := Color("7fd0c0")
const HULLS := [Color("2f4f6f"), Color("8a2f2a"), Color("2f5a3f"), Color("3a3a3a"), Color("c89a3a")]
const STILTS := 4.5                                  # the hulls' keels stand this high over the mud (m)
## The ships: [x, z, length, heading, masts].
const SHIPS := [[0.0, 0.0, 26.0, 0.0, 3], [-30.0, 14.0, 20.0, 0.35, 2], [28.0, 12.0, 22.0, -0.3, 2],
	[-18.0, -22.0, 18.0, 0.9, 2], [20.0, -20.0, 24.0, -0.7, 3]]


static func town() -> Node3D:
	var n := Node3D.new()
	n.name = "Tidal"
	n.add_child(A.box(Vector3(2000, 0.2, 2000), WATER, Vector3(0, 0.6, 0)))                 # the tide, half in
	n.add_child(A.box(Vector3(160, 0.4, 120), MUD, Vector3(0, 0.2, 0)))                     # the mudflats under it
	n.add_child(A.box(Vector3(160, 1.6, 30), SAND, Vector3(0, 0.8, -70)))                   # the beach behind
	for i in 40:                                     # reed beds round the edges
		var r := reeds()
		r.position = Vector3(-60.0 + fmod(i * 17.3, 120.0), 0.6, -45.0 + fmod(i * 11.7, 90.0) * (1.0 if i % 2 == 0 else -0.3))
		n.add_child(r)
	for k in SHIPS.size():
		var s: Array = SHIPS[k]
		var home := ship_home(float(s[2]), k, int(s[4]))
		home.position = Vector3(float(s[0]), 0, float(s[1]))
		home.rotation.y = float(s[3])
		home.name = "Ship home %d" % (k + 1)
		n.add_child(home)
	# the boardwalk on piles from the beach out to the landing among the ships
	n.add_child(boardwalk(Vector3(0, 0, -55), Vector3(0, 0, -12)))
	n.add_child(boardwalk(Vector3(-24, 0, -12), Vector3(24, 0, -12)))
	var land := landing()
	land.position = Vector3(0, 0, -12)
	n.add_child(land)
	var heron := heron()
	heron.position = Vector3(8, 0.6, 6)
	n.add_child(heron)
	return n


## A ship lived in, on stilts: the hull, its keel, rudder and copper bottom, the masts with furled sails and
## rigging, a deck house with lit windows, laundry between the masts, plants, a skiff on davits, smoke.
## Bow toward +x.
static func ship_home(length: float, k: int, masts: int) -> Node3D:
	var n := Node3D.new()
	var beam := length * 0.24
	var depth := length * 0.22
	var y0 := STILTS
	var hull := hull_mesh(length, beam, depth, HULLS[k % HULLS.size()])
	hull.name = "Walls"
	hull.position.y = y0
	n.add_child(hull)
	n.add_child(A.box(Vector3(length * 0.86, 0.15, beam * 0.8), Color("b08a5a"), Vector3(0, y0 + depth * 0.95, 0)))   # the deck
	n.add_child(A.box(Vector3(length * 0.9, 0.12, 0.25), Color("e8dcc0"), Vector3(0, y0 + depth * 0.62, beam * 0.5 - 0.05)))   # the wale
	n.add_child(A.box(Vector3(length * 0.9, 0.12, 0.25), Color("e8dcc0"), Vector3(0, y0 + depth * 0.62, -beam * 0.5 + 0.05)))
	for i in 7:                                       # sea-glass portholes along the wale
		for s in [-1.0, 1.0]:
			var p := A.cyl(0.18, 0.18, 0.1, SEAGLASS, 10)
			p.rotation.x = PI * 0.5
			p.position = Vector3(-length * 0.3 + i * length * 0.1, y0 + depth * 0.5, s * (beam * 0.47))
			p.material_override = A.mat(SEAGLASS, 0.3)
			n.add_child(p)
	# keel, stem and sternpost, the rudder on its hinges
	n.add_child(A.box(Vector3(length * 0.92, 0.4, 0.3), PILE, Vector3(0, y0 - 0.15, 0)))
	n.add_child(A.box(Vector3(0.3, depth * 0.9, beam * 0.06 + 0.2), PILE, Vector3(-length * 0.47, y0 + depth * 0.4, 0)))
	n.add_child(A.box(Vector3(1.2, depth * 0.75, 0.2), PILE.darkened(0.2), Vector3(-length * 0.5 - 0.5, y0 + depth * 0.32, 0)))   # the rudder
	# the stilts: piles under the hull with cross-bracing and a cradle, the weed line where the tide reaches
	for i in 4:
		var x := -length * 0.35 + i * length * 0.233
		for s in [-1.0, 1.0]:
			n.add_child(A.rod(Vector3(x, 0, s * beam * 0.35), Vector3(x, y0 + 0.3, s * beam * 0.25), 0.25, PILE))
			n.add_child(A.cyl(0.29, 0.29, 0.5, WEED, 8))
			n.get_child(-1).position = Vector3(x, 1.6, s * beam * 0.34)
		n.add_child(A.rod(Vector3(x, 0.6, -beam * 0.35), Vector3(x, y0 - 0.2, beam * 0.3), 0.1, PILE))          # bracing
		n.add_child(A.box(Vector3(0.4, 0.4, beam * 0.8), PILE, Vector3(x, y0 + 0.05, 0)))                       # cradle
	# masts, yards with furled sails, shrouds; the bowsprit
	var mast_x := [length * 0.28, 0.0, -length * 0.25] if masts == 3 else [length * 0.18, -length * 0.18]
	var deck := y0 + depth * 0.95
	var tall := length * 0.85
	for i in mast_x.size():
		var mx: float = mast_x[i]
		var mh := tall * (0.85 if i != 1 or masts == 2 else 1.0)
		n.add_child(A.rod(Vector3(mx, deck, 0), Vector3(mx, deck + mh, 0), 0.22, Color("6a4a2a")))
		for yd in [0.45, 0.72]:
			var yy: float = deck + mh * yd
			var span: float = beam * (1.6 - yd)
			n.add_child(A.rod(Vector3(mx, yy, -span * 0.5), Vector3(mx, yy, span * 0.5), 0.1, Color("6a4a2a")))
			var furl := A.cyl(0.25, 0.25, span * 0.9, SAIL, 8)                   # the sail, furled on its yard
			furl.rotation.x = PI * 0.5
			furl.position = Vector3(mx, yy - 0.2, 0)
			n.add_child(furl)
		for s in [-1.0, 1.0]:                         # shrouds down to the rails
			n.add_child(A.rod(Vector3(mx, deck + mh * 0.75, 0), Vector3(mx - 1.0, deck, s * beam * 0.48), 0.03, Color("2a2a2a")))
			n.add_child(A.rod(Vector3(mx, deck + mh * 0.75, 0), Vector3(mx + 1.0, deck, s * beam * 0.48), 0.03, Color("2a2a2a")))
	n.add_child(A.rod(Vector3(length * 0.45, deck, 0), Vector3(length * 0.72, deck + 2.5, 0), 0.14, Color("6a4a2a")))     # bowsprit
	n.add_child(A.rod(Vector3(length * 0.72, deck + 2.5, 0), Vector3(float(mast_x[0]), deck + tall * 0.7, 0), 0.03, Color("2a2a2a")))
	# the home: a deck house with lit windows, laundry between the masts, plants, a skiff on davits, smoke
	var dh := A.box(Vector3(length * 0.22, 2.2, beam * 0.6), Color("e8dcc0"), Vector3(length * 0.09 if masts == 3 else 0.0, deck + 1.1, 0))
	n.add_child(dh)
	n.add_child(A.box(Vector3(length * 0.24, 0.15, beam * 0.66), HULLS[(k + 2) % HULLS.size()], dh.position + Vector3(0, 1.15, 0)))
	for s in [-1.0, 1.0]:
		for i in 3:
			var win := A.box(Vector3(0.6, 0.6, 0.06), GLOW, dh.position + Vector3(-length * 0.07 + i * length * 0.07, 0.2, s * beam * 0.3 + s * 0.02))
			win.material_override = A.mat(GLOW, 0.4)
			n.add_child(win)
	var l0 := Vector3(float(mast_x[0]), deck + 2.4, 0.4)
	var l1 := Vector3(float(mast_x[-1]), deck + 2.4, 0.4)
	n.add_child(A.rod(l0, l1, 0.02, ROPE))
	for i in 6:
		var t := (i + 0.5) / 6.0
		n.add_child(A.box(Vector3(0.6, 0.8, 0.04), [Color("e85a6a"), Color("f2f0e8"), Color("6ab0d8"), Color("f2c94c")][(i + k) % 4], l0.lerp(l1, t) + Vector3(0, -0.4, 0)))
	for i in 3:                                       # potted plants on the deck
		var pot := Vector3(-length * 0.32 + i * 0.9, deck + 0.3, beam * 0.3)
		n.add_child(A.cyl(0.25, 0.2, 0.4, Color("b8643e"), 8))
		n.get_child(-1).position = pot
		n.add_child(A.ball(0.35, Color("4f8a3a"), pot + Vector3(0, 0.45, 0)))
	n.add_child(A.box(Vector3(2.6, 0.5, 1.0), Color("d8c8a0"), Vector3(-length * 0.5 - 1.6, deck - 0.4, beam * 0.3)))   # skiff on davits
	for d in [-0.9, 0.9]:
		n.add_child(A.rod(Vector3(-length * 0.46, deck, beam * 0.3 + 0.0), Vector3(-length * 0.5 - 1.6 + d, deck + 0.6, beam * 0.3), 0.06, Color("3a3a3a")))
	n.add_child(A.rod(Vector3(-length * 0.1, deck, -beam * 0.2), Vector3(-length * 0.1, deck + 2.8, -beam * 0.2), 0.15, Color("3a3a3a")))   # galley stovepipe
	n.add_child(A.ball(0.5, Color(0.92, 0.92, 0.94), Vector3(-length * 0.1 + 0.2, deck + 3.4, -beam * 0.2)))
	# a ladder down from the bow to the mud (and the water at high tide)
	for s in [-0.3, 0.3]:
		n.add_child(A.rod(Vector3(length * 0.35, 0, beam * 0.55 + s), Vector3(length * 0.35, deck, beam * 0.5 + s), 0.05, PILE))
	for i in int(deck / 0.45):
		n.add_child(A.rod(Vector3(length * 0.35, i * 0.45 + 0.3, beam * 0.53 - 0.3), Vector3(length * 0.35, i * 0.45 + 0.3, beam * 0.53 + 0.3), 0.035, PILE))
	return n


## A planked hull lofted from stations: sharp bow (+x), fuller stern, the keel at y = 0, a little sheer at the ends.
## Copper below the waterline, the hull's paint above.
static func hull_mesh(length: float, beam: float, depth: float, paint: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := 14
	var ring := [[0.0, 0.0], [0.45, 0.22], [0.85, 0.5], [1.0, 0.8], [0.97, 1.0]]     # [half-width share, height share]
	var rows: Array = []
	for i in stations + 1:
		var t := float(i) / stations                      # 0 stern .. 1 bow
		var x := (t - 0.5) * length
		var full := pow(maxf(0.0, 1.0 - pow(absf(t - 0.42) / 0.58, 2.2)), 0.5)
		full = maxf(full, 0.12 if t < 0.5 else 0.02)
		var sheer := depth * 0.12 * pow(absf(t - 0.5) * 2.0, 2.0)
		var row: Array = []
		for p in ring:
			row.append(Vector3(x, float(p[1]) * (depth + sheer) + (1.0 - float(p[1])) * depth * 0.18 * pow(absf(t - 0.5) * 2.0, 3.0), float(p[0]) * beam * 0.5 * full))
		rows.append(row)
	for i in stations:
		for j in ring.size() - 1:
			for s in [1.0, -1.0]:
				var a: Vector3 = rows[i][j]
				var b: Vector3 = rows[i + 1][j]
				var c: Vector3 = rows[i + 1][j + 1]
				var d: Vector3 = rows[i][j + 1]
				var col := COPPER if j < 2 else paint
				for v in [a, b, c, a, c, d]:
					st.set_color(col)
					st.add_vertex(Vector3(v.x, v.y, v.z * s))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := A.mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


## A boardwalk on piles from a to b (on the mud, above the high tide).
static func boardwalk(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var run := a.distance_to(b)
	var mid := (a + b) * 0.5
	var deck := A.box(Vector3(2.2, 0.2, run), Color("a08060"), Vector3(mid.x, 3.0, mid.z))
	deck.rotation.y = atan2(b.x - a.x, b.z - a.z)
	n.add_child(deck)
	for i in int(run / 4.0) + 1:
		var p := a.lerp(b, float(i) / maxf(1.0, int(run / 4.0)))
		for s in [-1.0, 1.0]:
			var side: Vector3 = Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized() * s
			n.add_child(A.rod(p + side, p + side + Vector3(0, 3.0, 0), 0.15, PILE))
	return n


## The landing among the ships: a deck with a fish-drying rack and a bench.
static func landing() -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(8, 0.25, 5), Color("a08060"), Vector3(0, 3.0, 0)))
	n.add_child(GoodRoad3D.drying_rack())
	n.get_child(-1).position = Vector3(-1.5, 3.1, -1.0)
	n.add_child(A.box(Vector3(2.0, 0.12, 0.5), Color("7a5a3a"), Vector3(2.0, 3.55, 1.6)))
	return n


static func reeds() -> Node3D:
	var n := Node3D.new()
	for i in 6:
		n.add_child(A.rod(Vector3(i * 0.15 - 0.4, 0, 0.1 * (i % 3)), Vector3(i * 0.2 - 0.5, 1.6 + 0.3 * (i % 2), 0.1 * (i % 3)), 0.03, REED))
	return n


static func heron() -> Node3D:
	var n := Node3D.new()
	for s in [-0.08, 0.08]:
		n.add_child(A.rod(Vector3(s, 0, 0), Vector3(s, 0.7, 0), 0.015, Color("c8a040")))
	var body := A.ball(0.25, Color("9aa4ac"), Vector3(0, 0.9, 0))
	body.scale = Vector3(1.6, 0.9, 0.8)
	n.add_child(body)
	n.add_child(A.rod(Vector3(0.3, 1.0, 0), Vector3(0.4, 1.5, 0), 0.05, Color("dfe4e8")))
	n.add_child(A.rod(Vector3(0.4, 1.5, 0), Vector3(0.75, 1.48, 0), 0.025, Color("e0a030")))
	return n


## Tidal's clothes: bathing suits with a wrap, or flowing loose linens.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "TidalKit"
	fig.add_child(kit)
	# close to the body (owner, 26 Dec 2026): painted on, with fitted wraps
	if k % 2 == 0:                                   # a bathing suit with a bright wrap at the hips
		var suit: Color = [Color("e85a6a"), Color("2aa0a8"), Color("f2c94c")][k % 3]
		Appearance.paint(fig, "top_col", suit)
		Appearance.paint(fig, "trouser_col", suit.darkened(0.2))
		# sewn (owner, 29 Dec 2026): the bathing suit and the wrap at the hips
		# (bare legs and sandals: owner, 31 Dec 2026)
		TownDress.sewn(fig, [["swimsuit", suit], ["wrap", suit.lightened(0.15)], ["wrapknot", suit.lightened(0.15).darkened(0.12)],
			["sandals", Color("2a2622")]])
		fig.set_meta("wear", "bathing suit; a wrap at the hips, open up one leg, tied in a bow at one side; sandals; woven sun hat with a ribbon")
		fig.set_meta("outfit_col", suit)
	else:                                            # flowing loose linen: a long light shirt and wide trousers
		Appearance.paint(fig, "top_col", Color("efe6d2"))
		Appearance.paint(fig, "trouser_col", Color("d8ccb0"))
		# sewn (owner, 29 Dec 2026): the long loose linen shirt and the trousers
		TownDress.sewn(fig, [["linenshirt", Color("efe6d2")], ["trousers", Color("d8ccb0")]])
		fig.set_meta("wear", "long loose linen shirt; wide linen trousers; woven sun hat with a ribbon")
		fig.set_meta("outfit_col", Color("b8a67e"))
	# a sun hat, on the head: woven straw, its ribbon in the outfit's colour (owner, 31 Dec 2026)
	var rib_col: Color = fig.get_meta("outfit_col", Color("c9b48a"))
	kit.add_child(BodyWrap.sunhat(fig, Color("e8d08a"), rib_col))
