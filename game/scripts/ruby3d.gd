class_name Ruby3D
extends RefCounted
## Ruby in 3D, from the owner's notes (22 Dec 2026; docs/world.md): a blown-out volcanic cone, gravel outside and
## stone inside, the wall low on the near (south) side so the view stays open. The inside is not a perfect
## cylinder: stalactites and stalagmites shape the village into little sections. A few houses on the floor; most up
## steep lanes on three heights of the inner wall, their doors cut into the rock face behind each ledge. Lava tubes
## glow (three open, three boarded up). The old mine's head on the floor, bioluminescence leaking out of the rock.
## Ruby's people: dirty, thick work clothes, or bioluminescent flourishes and more festive clothing.
## Built over the 2D layout (scripts/chunk_data.gd ruby()); the 3D view makes Ruby's levels taller (SCALE).

const SCALE := 2.6             # Ruby's height levels in 3D: 2.6 x the usual 0.7 m, so the lanes are steep
const STONE := Color("54493f")
const STONE_DARK := Color("3a312b")
const GRAVEL := Color("8a7f72")
const ASH := Color("3e3732")
const LAVA := Color("ff6a1e")
const GLOW := [Color("4ef0d0"), Color("6cff9a"), Color("5ab8ff")]     # bioluminescence: teal, green, blue
const TIMBER := Color("6a5038")
const LAMP := Color("ffb050")

const A := preload("res://scripts/acorn3d.gd")      # the shared toon pieces (box, cyl, rod, ball, mat)


static func centre() -> Vector3:
	return Vector3(ChunkData.RUBY_C.x, 0, ChunkData.RUBY_C.y)


## The radius at angle a where the wobbly distance (ChunkData.ruby_r) reaches r.
static func radius_at(a: float, r: float) -> float:
	return r + 0.35 * sin(3.0 * a) + 0.2 * sin(5.0 * a + 1.0)


static func build(v: Node3D, node: Node3D, c: Vector2i, cd: ChunkData) -> void:
	var town := Node3D.new()
	town.name = "RubyCone"
	node.add_child(town)
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	var lvl := func(l: float) -> float: return l * 0.7 * SCALE
	var C := centre()
	# the rim: stone wall round the top ledge, tall at the far side, low at the near side; gaps where roads cut
	var segs := 72
	var rim := Node3D.new()
	rim.name = "Rim"
	town.add_child(rim)
	var skirt := SurfaceTool.new()
	skirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var am := (a0 + a1) * 0.5
		var rm := radius_at(am, 13.7)
		var p := C + Vector3(cos(am), 0, sin(am)) * rm
		var tx := int(floor(p.x))
		var ty := int(floor(p.z))
		if tx >= 0 and ty >= 0 and tx < ChunkData.N and ty < ChunkData.N and cd.tiles[ty][tx] == "path":
			continue
		var north := -sin(am)
		var top: float = lvl.call(3) + 0.6 + 3.2 * (north + 1.0) + 0.6 * sin(i * 1.7)   # low on the near side, tall far
		var arc := rm * (a1 - a0) + 0.25
		var seg := A.box(Vector3(arc, top, 1.9), STONE if i % 3 else STONE_DARK)
		seg.position = Vector3(p.x, top * 0.5, p.z)
		seg.rotation.y = -am + PI * 0.5
		rim.add_child(seg)
		if i % 4 == 0:                                   # stalactites hanging from the rim's lip, inward
			var lip := C + Vector3(cos(am), 0, sin(am)) * (rm - 1.0)
			var st := A.cyl(0.22, 0.0, 1.4 + float(i % 3) * 0.6, STONE_DARK, 6)
			st.position = Vector3(lip.x, top - 0.9 - float(i % 3) * 0.3, lip.z)
			rim.add_child(st)
		# the gravel flank outside: from the rim's top down to the ground, inside this chunk
		var r_in := rm + 0.9
		var r_out := 19.0
		for e in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var dd := Vector2(cos(am), sin(am)).dot(e)
			if dd > 0.01:
				var lim: float = ((ChunkData.N if e.x + e.y > 0 else 0) - (C.x if e.x != 0 else C.z)) / (e.x + e.y) / dd
				r_out = minf(r_out, absf(lim))
		if r_out > r_in + 0.5:
			var q0 := C + Vector3(cos(a0), 0, sin(a0))
			var q1 := C + Vector3(cos(a1), 0, sin(a1))
			var gt := top * 0.92
			var v0 := Vector3(C.x + cos(a0) * r_in, gt, C.z + sin(a0) * r_in)
			var v1 := Vector3(C.x + cos(a1) * r_in, gt, C.z + sin(a1) * r_in)
			var v2 := Vector3(C.x + cos(a1) * r_out, 0.02, C.z + sin(a1) * r_out)
			var v3 := Vector3(C.x + cos(a0) * r_out, 0.02, C.z + sin(a0) * r_out)
			var col := GRAVEL.darkened(0.06 * float(i % 3))
			for vtx in [v0, v1, v2, v0, v2, v3]:
				skirt.set_color(col)
				skirt.add_vertex(vtx)
	skirt.generate_normals()
	var sk := MeshInstance3D.new()
	sk.name = "GravelFlank"
	sk.mesh = skirt.commit()
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sk.material_override = sm
	town.add_child(sk)
	# stalactites hanging under each ledge's lip, and bioluminescence leaking from the rock faces
	var faces := Node3D.new()
	faces.name = "Faces"
	town.add_child(faces)
	for band in [1, 2, 3]:
		var r_face: float = ChunkData.RUBY_BANDS[band - 1]
		var n: int = 18 + band * 6
		for i in n:
			var a: float = TAU * (float(i) + 0.5 * band) / n
			var rr := radius_at(a, r_face) - 0.08
			var p := C + Vector3(cos(a), 0, sin(a)) * rr
			var tx := int(floor(p.x))
			var ty := int(floor(p.z))
			if tx < 0 or ty < 0 or tx >= ChunkData.N or ty >= ChunkData.N or cd.tiles[ty][tx] == "path":
				continue
			var top: float = lvl.call(band)
			if i % 3 == 0:
				var st := A.cyl(0.14, 0.0, 0.7 + float(i % 4) * 0.25, STONE_DARK, 5)
				st.position = Vector3(p.x, top - 0.4 - float(i % 4) * 0.1, p.z)
				faces.add_child(st)
			if (i * 7 + band) % 3 == 0:
				var g: Color = GLOW[(i + band) % GLOW.size()]
				for k in 3:
					var b := A.ball(0.12 + 0.05 * k, g, p + Vector3(0.25 * k - 0.25, top * 0.35 + 0.2 * k, 0), 2.6)
					b.name = "Glow"
					faces.add_child(b, true)
	# a warm glow over the floor from the lava tubes and the forge, for the evenings
	var heat := OmniLight3D.new()
	heat.light_color = LAVA
	heat.light_energy = 0.7
	heat.omni_range = 16.0
	heat.position = C + Vector3(0, 6.0, 0)
	heat.name = "LavaGlow"
	town.add_child(heat)


## A stalagmite: a tall stone cone with smaller ones round its foot (h metres, from the 2D thing).
static func stalagmite(h: float) -> Node3D:
	var n := Node3D.new()
	var main := A.cyl(0.0, 0.4, h, STONE_DARK, 7)
	main.position.y = h * 0.5
	n.add_child(main)
	for k in 3:
		var a := float(k) * 2.1
		var sub := A.cyl(0.0, 0.2, h * (0.35 + 0.12 * k), STONE, 6)
		sub.position = Vector3(cos(a) * 0.4, h * (0.17 + 0.06 * k), sin(a) * 0.4)
		n.add_child(sub)
	if int(h * 10.0) % 3 == 0:
		n.add_child(A.ball(0.08, GLOW[0], Vector3(0.3, h * 0.5, 0.2), 2.4))
	return n


## A ledge home: a door cut into the rock face behind the ledge, a lintel, a lit window, a plank awning, a lamp.
## `face` points from the home toward the cone's middle; the door faces that way.
static func ledge_home(k: int) -> Node3D:
	var n := Node3D.new()
	n.name = "LedgeHome"
	n.add_child(A.box(Vector3(1.3, 1.75, 0.5), STONE, Vector3(0, 0.88, -0.55)))     # the carved surround
	n.add_child(A.box(Vector3(0.7, 1.4, 0.06), Color("2a1e16"), Vector3(-0.2, 0.7, -0.28)))   # the door
	n.add_child(A.box(Vector3(0.95, 0.14, 0.2), TIMBER, Vector3(-0.2, 1.47, -0.25)))        # the lintel
	var win := A.box(Vector3(0.3, 0.3, 0.05), LAMP, Vector3(0.38, 1.05, -0.28))
	win.material_override = A.mat(LAMP, 1.0)
	n.add_child(win)
	var awning := A.box(Vector3(1.2, 0.05, 0.5), TIMBER, Vector3(0, 1.75, -0.08))
	awning.rotation.x = 0.25
	n.add_child(awning)
	if k % 2 == 0:                                   # festive bioluminescent garland on every other door
		for i in 5:
			n.add_child(A.ball(0.04, GLOW[(i + k) % GLOW.size()], Vector3(-0.6 + i * 0.3, 1.62 - 0.08 * sin(i * 1.2), -0.2), 2.6))
	return n


## A floor house: thick stone walls, a flat roof, a chimney; the forge's chimney glows.
static func floor_house(w: float, d: float, forge: bool) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(w, 2.4, d), STONE, Vector3(0, 1.2, 0)))
	n.add_child(A.box(Vector3(w + 0.3, 0.25, d + 0.3), STONE_DARK, Vector3(0, 2.5, 0)))
	var ch := A.box(Vector3(0.5, 1.1, 0.5), STONE_DARK, Vector3(w * 0.3, 3.1, -d * 0.25))
	n.add_child(ch)
	n.add_child(A.box(Vector3(0.7, 1.5, 0.06), Color("2a1e16"), Vector3(-w * 0.2, 0.75, d * 0.5 + 0.02)))
	var win := A.box(Vector3(0.45, 0.4, 0.05), LAMP, Vector3(w * 0.25, 1.4, d * 0.5 + 0.02))
	win.material_override = A.mat(LAMP, 0.9)
	n.add_child(win)
	if forge:
		var fire := A.box(Vector3(0.8, 0.6, 0.06), LAVA, Vector3(w * 0.25, 0.6, d * 0.5 + 0.03))
		fire.material_override = A.mat(LAVA, 2.0)
		n.add_child(fire)
		n.add_child(A.ball(0.25, LAVA, Vector3(w * 0.3, 3.75, -d * 0.25), 1.5))
	return n


## A lava tube's mouth in the rock: open ones glow inside; boarded ones are planked over.
static func tube(open: bool) -> Node3D:
	var n := Node3D.new()
	n.add_child(A.box(Vector3(1.6, 1.9, 0.6), STONE_DARK, Vector3(0, 0.95, -0.4)))
	var mouth := A.box(Vector3(1.0, 1.3, 0.08), LAVA if open else Color("1a1410"), Vector3(0, 0.75, -0.08))
	if open:
		mouth.material_override = A.mat(LAVA, 1.6)
		var l := OmniLight3D.new()
		l.light_color = LAVA
		l.light_energy = 0.9
		l.omni_range = 4.0
		l.position = Vector3(0, 1.0, 0.6)
		n.add_child(l)
	n.add_child(mouth)
	if not open:
		for k in 3:
			var pl := A.box(Vector3(1.2, 0.16, 0.06), TIMBER, Vector3(0, 0.35 + k * 0.4, 0.0))
			pl.rotation.z = 0.12 * (k - 1)
			n.add_child(pl)
	return n


## The old mine's head: a timber frame over the shaft, a winch wheel, rails out and a cart, lanterns, and the
## bioluminescence of the deep rooms (owner: high-ceilinged rooms of it, down in the mines) glowing up the shaft.
static func mine_head() -> Node3D:
	var n := Node3D.new()
	n.name = "MineHead"
	for s in [-1.0, 1.0]:
		n.add_child(A.rod(Vector3(s * 1.2, 0, -0.6), Vector3(s * 0.4, 3.2, 0), 0.1, TIMBER))
		n.add_child(A.rod(Vector3(s * 1.2, 0, 0.6), Vector3(s * 0.4, 3.2, 0), 0.1, TIMBER))
	n.add_child(A.rod(Vector3(-0.6, 3.1, 0), Vector3(0.6, 3.1, 0), 0.1, TIMBER))
	var wheel := A.cyl(0.6, 0.6, 0.12, STONE_DARK, 14)
	wheel.rotation.x = PI * 0.5
	wheel.position.y = 3.2
	n.add_child(wheel)
	var shaft := A.box(Vector3(1.6, 0.05, 1.0), Color("0e1414"), Vector3(0, 0.03, 0))
	n.add_child(shaft)
	for k in 4:
		n.add_child(A.ball(0.1, GLOW[k % GLOW.size()], Vector3(-0.5 + k * 0.33, 0.08, 0.1 * (k % 2)), 3.0))
	for s in [-0.35, 0.35]:
		n.add_child(A.rod(Vector3(s, 0.04, 0.6), Vector3(s, 0.04, 3.2), 0.03, Color("5a5a5a")))
	n.add_child(A.box(Vector3(0.8, 0.5, 1.0), Color("5a4a3a"), Vector3(0, 0.35, 2.4)))
	var lamp := A.lantern(0.5)
	lamp.position = Vector3(0, 2.6, 0.2)
	n.add_child(lamp)
	return n


## Ruby's clothes on a figure (owner): dirty, thick work clothes (even k), or festive ones with bioluminescent
## flourishes (odd k). Work clothes still carry one glowing thread: a miner's pride.
static func dress(fig: Node3D, k: int) -> void:
	var festive := k % 2 == 1
	if fig.has_meta("state_festive"):              # chosen for this person (data/character_focus.json)
		festive = bool(fig.get_meta("state_festive"))
	var top: Color = Color("6a3a5a") if festive else Color("5a4a3a")
	var bottom: Color = Color("2a2a3a") if festive else Color("4a4440")
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("outfit_") and not "boot" in n:
			Appearance._tint(mi, bottom if "trousers" in n else top)
	var kit := Node3D.new()
	kit.name = "RubyKit"
	fig.add_child(kit)
	var g: Color = GLOW[k % GLOW.size()]
	# sewn (owner, 29 Dec 2026): the work shirt and trousers; at work, the leather apron over them
	TownDress.sewn(fig, [["workshirt", top], ["trousers", bottom]] + ([] if festive else [["leatherbib", Color("3a2a1e")], ["leatherapron", Color("3a2a1e")],
			["leathertie", Color("3a2a1e")], ["leatherbow", Color("3a2a1e")]]))
	# (owner, 30 Dec 2026: the forge's apron, leather, fireproof, 4 mm thicker; the same bib, halter and pockets)
	TownDress.sewn_hair(fig)
	fig.set_meta("wear", "festive: glowing collar and sash" if festive else "work shirt; leather forge apron (fireproof) with a bib, halter neck, pockets and a waist tie in a bow, soot on it; headlamp")
	if festive:                           # glowing trim: collar, cuffs and a sash
		# round the neck, on it, one string of beads evenly spaced and touching all the way round (owner, 26 Dec
		# 2026: they bunched, and from each side they looked different)
		var eyes := BodyWrap.eye_centres(fig)
		var ey: float = (eyes[0].y + eyes[1].y) * 0.5
		# resting low on the neck and onto the sweater in front, higher behind: a smile's curve, not tilted up
		# (owner, 27 Dec 2026: they choked her); under the hair wherever the hair lies over them
		var y_of := func(a: float) -> float: return ey - 0.165 - 0.05 * (0.5 + 0.5 * cos(a))
		var body_pts := BodyWrap.posed(fig, fig.find_child("body", true, false) as MeshInstance3D)
		var hair_pts := PackedVector3Array()
		for hm in fig.find_children("hair_*", "MeshInstance3D", true, false):
			if (hm as MeshInstance3D).visible:
				hair_pts.append_array(BodyWrap.posed(fig, hm))
		var dense := PackedVector3Array()
		for i in 128:
			var a := TAU * i / 128.0
			var p0 := BodyWrap.surface_point(fig, y_of.call(a), a, 0.022)
			var out0 := (Vector3(p0.x, 0, p0.z).normalized() + Vector3(0, 0.6, 0)).normalized()   # (out and up the slope)
			for _i in 40:                       # out until it clears the body all round, before spacing them
				var dmin := INF
				for q in body_pts:
					if absf(q.y - p0.y) < 0.03:
						dmin = minf(dmin, p0.distance_to(q))
				if dmin >= 0.019:
					break
				p0 += out0 * 0.002
			dense.append(p0)
		var cum := PackedFloat32Array([0.0])
		for i in 128:
			cum.append(cum[i] + dense[i].distance_to(dense[(i + 1) % 128]))
		var nb := maxi(10, int(round(cum[128] / 0.034)))
		var j := 0
		for kb in nb:
			var want := cum[128] * kb / nb
			while j < 127 and cum[j + 1] < want:
				j += 1
			var p := dense[j].lerp(dense[(j + 1) % 128], (want - cum[j]) / maxf(cum[j + 1] - cum[j], 1e-6))
			var under_hair := false
			for q in hair_pts:
				if q.distance_to(p) < 0.03:
					under_hair = true
					break
			if not under_hair:
				var bead := A.ball(0.018, g, p, 2.6)
				bead.set_meta("bead", true)
				bead.set_meta("skin_to_body", true)     # moving with the skin of the neck under it
				kit.add_child(bead)
		kit.add_child(BodyWrap.strap(fig, 1.0, 0.02, g, 0.98, 0.15, true))
		kit.get_child(-1).material_override = A.mat(g, 2.2)
	else:                                 # soot smudges, a leather apron, one glowing thread at the collar
		# the apron: a fitted panel from the chest to the knee, on the front; soot on it; a glowing thread at the
		# collar following the neck
		# (the soot drawn on the leather now, flat: 30 Dec 2026, its balls stood through the apron's bib)
		var eyes := BodyWrap.eye_centres(fig)
		var ny: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.19
		var arc := PackedVector3Array()
		for i in 9:
			arc.append(BodyWrap.surface_point(fig, ny, lerpf(-1.0, 1.0, i / 8.0), 0.012))
		# (put away for now: 30 Dec 2026, worn as a loose tube round the neck it read as a necklace and, where it
		# showed in the shirt's opening, a blue rectangle; to come back sewn into the collar if the owner wants it)
		if false:
			var thread := BodyWrap.tube(arc, 0.006, g)
			thread.material_override = A.mat(g, 2.4)
			kit.add_child(thread)
		# (a headlamp instead: owner, 30 Dec 2026)
		TownDress.after_kit(fig, func(): kit.add_child(BodyWrap.headlamp(fig)))
