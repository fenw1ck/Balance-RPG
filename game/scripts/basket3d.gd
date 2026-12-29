class_name Basket3D
extends RefCounted
## Basket in 3D, from the owner's notes (docs/world.md; the mock-up in Art-Assets wireframes-rpg/towns3.js):
## houses far apart on the prairie with wraparound porches, rocking chairs, gabled windows and arches between the
## porch posts; and an old-west store street: false fronts on a boardwalk (general store, saloon, assay office,
## hotel), a hitching rail and a water tower. A long dusty track and a fence line between neighbours; a windmill
## pump by the house. (No prairie-dog holes.)
## Basket is not on the world map yet (the eastern continent is still to come): Practice shows it on its own.

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)
const PRAIRIE := Color("8f9a52")
const TRACK := Color("c8b088")
const TRIM := Color("f8f4ea")
const GLOW := Color("ffd98a")
const WALLS := [Color("e8dcb4"), Color("c8d8e0"), Color("e8c8b0"), Color("d8e4c8")]
const SHUTTERS := [Color("3f6a4a"), Color("2f4f7a"), Color("8a3a2a"), Color("4a4a4a")]
const BOARDS := [Color("a07850"), Color("8a6a48"), Color("b08a5a"), Color("7a5a3a")]
const STORES := ["GENERAL STORE", "SALOON", "ASSAY", "HOTEL"]


static func town() -> Node3D:
	var n := Node3D.new()
	n.name = "Basket"
	n.add_child(A.box(Vector3(2000, 0.2, 2000), PRAIRIE, Vector3(0, -0.1, 0)))
	n.add_child(A.box(Vector3(4.0, 0.06, 240), TRACK, Vector3(0, 0.01, 0)))                 # the long dusty track
	for z in range(-110, 111, 4):                     # a fence line along it, marking distance
		n.add_child(A.rod(Vector3(3.2, 0, z), Vector3(3.2, 1.2, z), 0.06, Color("7a6248")))
	n.add_child(A.rod(Vector3(3.2, 1.0, -110), Vector3(3.2, 1.0, 110), 0.03, Color("7a6248")))
	n.add_child(A.rod(Vector3(3.2, 0.6, -110), Vector3(3.2, 0.6, 110), 0.03, Color("7a6248")))
	# the porch houses, far apart
	var spots := [[-16.0, 18.0, PI * 0.5], [14.0, -40.0, -PI * 0.5], [-18.0, -85.0, PI * 0.5], [16.0, 70.0, -PI * 0.5]]
	for i in spots.size():
		var s: Array = spots[i]
		var h := porch_house(i)
		h.position = Vector3(float(s[0]), 0, float(s[1]))
		h.rotation.y = float(s[2])
		h.name = "Porch house %d" % (i + 1)
		n.add_child(h)
		var mill := windmill()
		mill.position = Vector3(float(s[0]) + (-6.0 if float(s[0]) < 0 else 6.0), 0, float(s[1]) + 6.0)
		n.add_child(mill)
	# the store street: false fronts on a boardwalk either side of the track, a hitching rail, the water tower
	var street := Node3D.new()
	street.name = "Store street"
	street.position = Vector3(0, 0, -5)
	n.add_child(street)
	for i in STORES.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var st := store(String(STORES[i]), i)
		st.position = Vector3(side * 9.0, 0, -12.0 + (i / 2) * 11.0)
		st.rotation.y = -PI * 0.5 * side            # facing the track
		street.add_child(st)
	for side in [-1.0, 1.0]:
		street.add_child(A.box(Vector3(2.4, 0.3, 26), Color("8a6a48"), Vector3(side * 4.4, 0.15, -6.5)))     # the boardwalks
		street.add_child(A.rod(Vector3(side * 2.6, 0.9, -14), Vector3(side * 2.6, 0.9, -6), 0.05, Color("6a5236")))  # hitching rail
		for z in [-14.0, -10.0, -6.0]:
			street.add_child(A.rod(Vector3(side * 2.6, 0, z), Vector3(side * 2.6, 0.95, z), 0.07, Color("6a5236")))
	var tower := water_tower()
	tower.position = Vector3(12.0, 0, 6.0)
	street.add_child(tower)
	var horse := horse()
	horse.position = Vector3(-2.0, 0, -10.0)
	street.add_child(horse)
	return n


## A farmhouse with a wraparound porch: clapboard, shutters, a main gable, a front cross-gable with an arched
## window and fish-scale shingles, two dormers, a chimney; the porch with turned posts and arches between them,
## a rail, steps, rocking chairs and a hanging plant. Front at +z.
static func porch_house(k: int) -> Node3D:
	var n := Node3D.new()
	var w := 10.0
	var d := 7.0
	var h := 3.4
	var wall: Color = WALLS[k % WALLS.size()]
	var sh: Color = SHUTTERS[k % SHUTTERS.size()]
	var walls := A.box(Vector3(w, h * 2.0, d), wall, Vector3(0, h, 0))
	walls.name = "Walls"
	n.add_child(walls)
	for i in 10:                                      # clapboard lines
		n.add_child(A.box(Vector3(w + 0.04, 0.04, d + 0.04), wall.darkened(0.12), Vector3(0, 0.6 * i + 0.3, 0)))
	var roof := Crystal3D._prism(d + 1.0, w + 0.8, 3.2, Color("5a4a44"))
	roof.rotation.y = PI * 0.5
	roof.position.y = h * 2.0
	n.add_child(roof)
	var cross := Crystal3D._prism(4.2, 3.0, 2.6, wall)                       # the front cross-gable
	cross.position = Vector3(-w * 0.25, h * 2.0, d * 0.5 - 1.0)
	n.add_child(cross)
	for i in 4:                                       # fish-scale shingles in it
		n.add_child(A.box(Vector3(3.0 - i * 0.6, 0.1, 0.05), wall.darkened(0.2), Vector3(-w * 0.25, h * 2.0 + 0.4 + i * 0.5, d * 0.5 + 0.52)))
	var arch := A.cyl(0.45, 0.45, 0.08, GLOW, 12)
	arch.rotation.x = PI * 0.5
	arch.position = Vector3(-w * 0.25, h * 2.0 + 0.9, d * 0.5 + 0.55)
	arch.material_override = A.mat(GLOW, 0.3)
	n.add_child(arch)
	for x in [w * 0.12, w * 0.35]:                    # two dormers
		var dm := Crystal3D._prism(1.4, 1.6, 1.1, Color("5a4a44"))
		dm.position = Vector3(x, h * 2.0 + 0.9, d * 0.25)
		n.add_child(dm)
		n.add_child(A.box(Vector3(1.1, 0.9, 1.2), wall, Vector3(x, h * 2.0 + 0.45, d * 0.25)))
		var dw := A.box(Vector3(0.6, 0.6, 0.06), GLOW, Vector3(x, h * 2.0 + 0.5, d * 0.25 + 0.62))
		dw.material_override = A.mat(GLOW, 0.3)
		n.add_child(dw)
	n.add_child(A.box(Vector3(0.8, 2.5, 0.8), Color("8a4a3a"), Vector3(w * 0.35, h * 2.0 + 2.0, -d * 0.2)))   # chimney
	# windows with shutters, both floors
	for fl in 2:
		for x in [-w * 0.38, w * 0.05, w * 0.3]:
			var y := 1.6 + fl * h
			var win := A.box(Vector3(0.9, 1.3, 0.06), GLOW, Vector3(x, y, d * 0.5 + 0.03))
			win.material_override = A.mat(GLOW, 0.25)
			n.add_child(win)
			for s in [-0.65, 0.65]:
				n.add_child(A.box(Vector3(0.35, 1.3, 0.06), sh, Vector3(x + s, y, d * 0.5 + 0.04)))
	n.add_child(A.box(Vector3(1.1, 2.2, 0.08), sh.darkened(0.2), Vector3(-w * 0.15, 1.6, d * 0.5 + 0.04)))   # the door
	# the wraparound porch: front and one side
	var ph := 0.6
	var pd := 2.6
	var roof_y := h + 0.2
	n.add_child(A.box(Vector3(w + pd, 0.2, pd), Color("9a8a70"), Vector3(pd * 0.5, ph, d * 0.5 + pd * 0.5)))
	n.add_child(A.box(Vector3(pd, 0.2, d), Color("9a8a70"), Vector3(w * 0.5 + pd * 0.5, ph, 0)))
	n.add_child(A.box(Vector3(w + pd + 0.3, 0.15, pd + 0.3), Color("6a5a50"), Vector3(pd * 0.5, roof_y, d * 0.5 + pd * 0.5)))
	n.add_child(A.box(Vector3(pd + 0.3, 0.15, d), Color("6a5a50"), Vector3(w * 0.5 + pd * 0.5, roof_y, 0)))
	var posts: Array = []
	for i in 6:
		posts.append(Vector3(-w * 0.5 + 0.2 + i * (w + pd - 0.4) / 5.0, ph, d * 0.5 + pd - 0.2))
	for i in 3:
		posts.append(Vector3(w * 0.5 + pd - 0.2, ph, d * 0.5 - 0.8 - i * (d - 1.0) / 2.0))
	for i in posts.size():
		var p: Vector3 = posts[i]
		n.add_child(A.rod(p, p + Vector3(0, roof_y - ph, 0), 0.1, TRIM))
		if i > 0 and i != 6:                          # an arch between neighbouring posts
			var q: Vector3 = posts[i - 1]
			for t in 5:
				var a := float(t) / 5.0
				var b := float(t + 1) / 5.0
				var ya := roof_y - 0.1 - 0.45 * (1.0 - pow(2.0 * a - 1.0, 2.0)) * 0.0 - 0.45 * pow(2.0 * a - 1.0, 2.0)
				var yb := roof_y - 0.1 - 0.45 * pow(2.0 * b - 1.0, 2.0)
				n.add_child(A.rod(q.lerp(p, a) * Vector3(1, 0, 1) + Vector3(0, ya, 0), q.lerp(p, b) * Vector3(1, 0, 1) + Vector3(0, yb, 0), 0.05, TRIM))
			n.add_child(A.rod(q + Vector3(0, 0.95, 0), p + Vector3(0, 0.95, 0), 0.04, TRIM))      # the rail
	for i in 4:                                       # steps down from the porch
		n.add_child(A.box(Vector3(1.6, 0.15, 0.35), Color("9a8a70"), Vector3(-w * 0.15, ph - 0.15 * (i + 1), d * 0.5 + pd + 0.17 + i * 0.35)))
	for p in [Vector3(-w * 0.35, ph + 0.1, d * 0.5 + 1.2), Vector3(w * 0.12, ph + 0.1, d * 0.5 + 1.2), Vector3(w * 0.5 + 1.3, ph + 0.1, -1.0)]:
		var r := rocker()
		r.position = p
		r.rotation.y = PI if p.z > 0 else -PI * 0.5
		n.add_child(r)
	n.add_child(A.rod(Vector3(w * 0.3, roof_y, d * 0.5 + 1.6), Vector3(w * 0.3, roof_y - 0.6, d * 0.5 + 1.6), 0.02, Color("6a5236")))
	n.add_child(A.ball(0.35, Color("4f8a3a"), Vector3(w * 0.3, roof_y - 0.8, d * 0.5 + 1.6)))   # a hanging plant
	return n


## A rocking chair: curved rockers, a seat, a tall back.
static func rocker() -> Node3D:
	var n := Node3D.new()
	for s in [-0.25, 0.25]:
		for t in 4:
			var a := -0.4 + t * 0.2
			n.add_child(A.rod(Vector3(s, 0.06 * pow(a * 2.5, 2.0), a), Vector3(s, 0.06 * pow((a + 0.2) * 2.5, 2.0), a + 0.2), 0.03, Color("6a3a1e")))
		n.add_child(A.rod(Vector3(s, 0.05, 0.1), Vector3(s, 0.45, 0.1), 0.03, Color("6a3a1e")))
		n.add_child(A.rod(Vector3(s, 0.05, -0.25), Vector3(s, 1.1, -0.35), 0.03, Color("6a3a1e")))
	n.add_child(A.box(Vector3(0.55, 0.05, 0.45), Color("6a3a1e"), Vector3(0, 0.45, -0.05)))
	n.add_child(A.box(Vector3(0.5, 0.5, 0.04), Color("6a3a1e"), Vector3(0, 0.85, -0.32)))
	return n


## A false-front store: a tall square front over a gabled building, its name painted on, a porch roof over the
## boardwalk. Front at +z.
static func store(name: String, k: int) -> Node3D:
	var n := Node3D.new()
	var c: Color = BOARDS[k % BOARDS.size()]
	var walls := A.box(Vector3(7, 4.2, 9), c, Vector3(0, 2.1, -4.5))
	walls.name = "Walls"
	n.add_child(walls)
	var roof := Crystal3D._prism(7.4, 9.2, 1.8, c.darkened(0.25))
	roof.position = Vector3(0, 4.2, -4.5)
	n.add_child(roof)
	n.add_child(A.box(Vector3(7.4, 6.8, 0.25), c.lightened(0.08), Vector3(0, 3.4, 0.05)))       # the false front
	n.add_child(A.box(Vector3(7.8, 0.3, 0.4), TRIM, Vector3(0, 6.85, 0.1)))
	var sign := Label3D.new()
	sign.text = name
	sign.font_size = 72
	sign.outline_size = 8
	sign.modulate = Color("2a1e14")
	sign.outline_modulate = Color("f4e8c8")
	sign.pixel_size = 0.012
	sign.position = Vector3(0, 5.6, 0.2)
	n.add_child(sign)
	n.add_child(A.box(Vector3(1.6, 2.6, 0.08), Color("3a2a1e"), Vector3(0, 1.3, 0.2)))           # doors
	for x in [-2.4, 2.4]:
		var w := A.box(Vector3(1.6, 1.6, 0.06), GLOW, Vector3(x, 1.7, 0.2))
		w.material_override = A.mat(GLOW, 0.25)
		n.add_child(w)
	n.add_child(A.box(Vector3(7.6, 0.12, 2.6), c.darkened(0.3), Vector3(0, 3.1, 1.3)))           # the porch roof
	for x in [-3.6, 3.6]:
		n.add_child(A.rod(Vector3(x, 0, 2.5), Vector3(x, 3.1, 2.5), 0.08, c.darkened(0.3)))
	return n


static func water_tower() -> Node3D:
	var n := Node3D.new()
	for p in [Vector3(-1.5, 0, -1.5), Vector3(1.5, 0, -1.5), Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5)]:
		n.add_child(A.rod(p, p * 0.7 + Vector3(0, 7.0, 0), 0.15, Color("6a5236")))
	var tank := A.cyl(2.2, 2.2, 3.4, Color("8a6a48"), 16)
	tank.position.y = 8.7
	n.add_child(tank)
	var cap := A.cyl(0.0, 2.4, 1.2, Color("5a4a40"), 16)
	cap.position.y = 11.0
	n.add_child(cap)
	return n


## A windmill pump by a house: a lattice tower and a vaned wheel with a tail.
static func windmill() -> Node3D:
	var n := Node3D.new()
	for p in [Vector3(-0.8, 0, -0.8), Vector3(0.8, 0, -0.8), Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)]:
		n.add_child(A.rod(p, Vector3(0, 8.0, 0), 0.06, Color("8a8a8a")))
	for i in 12:
		var a := TAU * i / 12.0
		n.add_child(A.rod(Vector3(0, 8.2, 0.3), Vector3(cos(a) * 1.4, 8.2 + sin(a) * 1.4, 0.3), 0.08, Color("b8b8b0")))
	n.add_child(A.box(Vector3(0.05, 0.9, 1.4), Color("c8463a"), Vector3(0, 8.2, -1.2)))
	return n


static func horse() -> Node3D:
	var n := Node3D.new()
	var body := A.ball(0.5, Color("6a4028"), Vector3(0, 1.4, 0))
	body.scale = Vector3(0.8, 0.9, 2.0)
	n.add_child(body)
	n.add_child(A.rod(Vector3(0, 1.6, 0.8), Vector3(0, 2.2, 1.2), 0.18, Color("6a4028")))
	var head := A.ball(0.2, Color("6a4028"), Vector3(0, 2.25, 1.45))
	head.scale = Vector3(0.8, 0.8, 1.8)
	n.add_child(head)
	for p in [Vector3(-0.25, 0, 0.6), Vector3(0.25, 0, 0.6), Vector3(-0.25, 0, -0.6), Vector3(0.25, 0, -0.6)]:
		n.add_child(A.rod(p, p + Vector3(0, 1.2, 0), 0.07, Color("4a2c1c")))
	n.add_child(A.rod(Vector3(0, 1.5, -1.0), Vector3(0, 0.8, -1.3), 0.08, Color("2a1c14")))
	return n


## Basket's clothes (owner, 23 Dec 2026): a wide-brimmed hat and a long coat; or, as the alternate, chaps over
## the trousers and a button-down long-sleeved shirt.
static func dress(fig: Node3D, k: int) -> void:
	var kit := Node3D.new()
	kit.name = "BasketKit"
	fig.add_child(kit)
	# close to the body (owner, 26 Dec 2026): painted on, the coat's skirt a fitted shape
	if k % 2 == 0:                                   # the hat and the long coat
		var hat := BodyWrap.hat(fig, Color("6a4a2a"), 0.17, 0.15, 1.0, 0.004)      # on the head, the hair pressed under it
		for m in hat.get_children():               # felt colours, the first that stands apart from skin and hair
			m.set_meta("choices", ["6a4a2a", "3a4a6a", "7a2a2a", "4a4a4a", "c8b890"])
		kit.add_child(hat)
		# a long coat open down the front over a button-down shirt, its top buttons undone (owner, 27 Dec 2026, after
		# the browncoat from Firefly): one garment from the shoulders to below the knee, all one colour of its own
		# (apart from the shirt, trousers, skin and hair): its body and long sleeves as a shell over the body with
		# darker leather cuffs a layer above, its skirts open in front to match, and a folded collar; it all moves
		# with the body
		var choices := ["6a4228", "8a6a48", "5a3a2a", "7a2a2a", "2e4a6a", "6a7a8a", "3a4a3a"]
		# garments as layers (owner, 27 Dec 2026): the approved Henley and trousers beneath, the coat over them
		fig.set_meta("layers", ["trousers", "henley"])
		BodyWrap.narrow_stance(fig)                    # a long coat: feet a little closer together
		# the long coat: one garment, sewn in Blender (body, sleeves, cuffs, skirts and collar in one piece); here a
		# stand-in for the colour rule to colour, put on as the garment when the figure is bound
		var coat := MeshInstance3D.new()
		coat.name = "coat"
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color(choices[0])
		coat.material_override = cm
		coat.set_meta("choices", choices)
		coat.set_meta("coat", true)
		coat.set_meta("kit_garment", "coat")
		kit.add_child(coat)
		# (a Henley has no collar of its own: the coat's folded collar is the only one)
		var eyes := BodyWrap.eye_centres(fig)
		var ey: float = (eyes[0].y + eyes[1].y) * 0.5
		# (its buttons are on the Henley itself, on its placket: placed across the figure they sat off it)
		fig.set_meta("wear", "long coat open over a Henley (top buttons open); wide-brimmed hat; trousers; boots")
	else:                                            # chaps and a button-down long-sleeved shirt
		var shirt: Color = [Color("c8d8e8"), Color("e8d8b0"), Color("b84a3a")][k % 3]
		Appearance.paint(fig, "top_col", shirt)
		Appearance.paint(fig, "trouser_col", Color("6a3a1e"))       # the chaps
		# the Henley as one sewn piece (owner, 28 Dec 2026), over the trousers (still a layer; sewn too, under a
		# braid: Mark King's round, after the Henley's)
		# (the sewn trousers on everyone now they're approved, owner 28 Dec 2026)
		var hst := String(fig.get_meta("hair_style", ""))
		fig.set_meta("layers", [])
		if true:
			var tro := MeshInstance3D.new()
			tro.name = "trousers"
			tro.material_override = StandardMaterial3D.new()
			tro.set_meta("kit_garment", "trousers")
			tro.set_meta("kit_colour", "trouser_col")
			kit.add_child(tro)
		var hen := MeshInstance3D.new()
		hen.name = "henley"
		hen.material_override = StandardMaterial3D.new()
		hen.set_meta("kit_garment", "henley")
		hen.set_meta("kit_colour", "top_col")
		kit.add_child(hen)
		# the hairstyle as its own layer (owner, 28 Dec 2026)
		if hst in Appearance.LAYER_HAIR:
			var hl := MeshInstance3D.new()
			hl.name = "hair"
			hl.material_override = StandardMaterial3D.new()
			hl.set_meta("kit_garment", "hair_" + hst)
			hl.set_meta("kit_colour", "hair")
			kit.add_child(hl)
		fig.set_meta("wear", "Henley (long sleeves, top buttons open); trousers; boots")
		var eyes := BodyWrap.eye_centres(fig)
		var ey: float = (eyes[0].y + eyes[1].y) * 0.5
		# (its buttons are on the Henley itself, on its placket: placed across the figure they sat off it)
