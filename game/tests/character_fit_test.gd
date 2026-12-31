extends SceneTree
## The character suite's checks (tools/run_character_tests.sh): body, clothes, rigging and placement on the
## Characters-tab people, measured as they stand and move (owner, 26 Dec 2026: the game tests "don't seem like
## they are catching the depth issue"). With the idle playing:
##   - goggles: each cup in front of its eye, centred on it, bigger than the eyeball;
##   - a garland: every flower on the hair, not floating off it or sunk into the head;
##   - layered skirts: a ruffle or ribbon lies on the skirt beneath it (touching, not hovering, not inside);
##   - long hair: none of it inside the body;
##   - everything worn is attached to a bone (it moves with the body);
##   - goggle cups close on the face (no eye showing from the side);
##   - the ear lobe is never under a beard;
##   - a ponytail is thickest partway down, not at the tie;
##   - a turtleneck's collar is taller at the nape than in front;
##   - long loose hair is rigged to the neck and back (skinned), so it moves with them.

var fails := 0
var figs := {}
var frame := 0
const NAMES := ["Laura DeWilde", "Hope Springs", "Sue Shi", "Tuck Enroll", "Molly Tauve", "Ash Phoenix", "Walter Log",
	"Buck Tradition", "Dustin Mai-i", "Flora Fauna", "Mark King", "Martha Merrier", "Rusty Razor",
	"Cliff Hanger", "Sharp Tern", "Angus Prime", "Dawn Knight",
	"Wren Fair", "Paris Stalsis", "Dusty Days", "Boyd Howdy", "Buster Mauve", "Malcolm Tent", "Dale Ease",
	"Lee Starbeard", "Bon Chance", "Ollie Oxen", "Tina Sardines", "Hank O’Hare", "Gil Netter",
	"Ida Knot", "Carla DeWilde", "Ember Frosts", "Alice Well", "Joyce Everywhere",
	"Kim Patient", "Woody Quarry", "Joy Walking", "Beau Stern", "Arya Peckish", "Doris Open", "Hugh Mane", "Bess Friend"]


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok  ", what)
	else:
		print("  FAIL ", what)
		fails += 1


func _initialize():
	var only := OS.get_environment("FIT_NAMES")             # (a few people at a time while building: "A|B")
	for n in NAMES:
		if only != "" and not n in only.split("|"):
			continue
		var f := TownDress.figure(n)
		root.add_child(f)
		figs[n] = f


func _process(_d) -> bool:
	frame += 1
	if frame < 12:                       # let the idle play a little: things must follow it
		return false
	for n in figs:
		print(n)
		check(n, figs[n])
		check_more(n, figs[n])
	print("character fit: %d failed" % fails)
	quit(1 if fails else 0)
	return true


## A mesh's vertices where they are now, in the figure's space.
func now(fig: Node3D, m: MeshInstance3D) -> PackedVector3Array:
	if m.skin != null:
		return BodyWrap.posed(fig, m, false)
	var out := PackedVector3Array()
	var t := fig.global_transform.affine_inverse() * m.global_transform
	for p in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		out.append(t * p)
	return out


func centre(pts: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	return c / maxf(pts.size(), 1)


func check(n: String, fig: Node3D) -> void:
	# everything worn hangs from a bone
	var loose := 0
	for kit in fig.get_children():
		if String(kit.name).ends_with("Kit"):
			loose += kit.get_child_count()
	ok(loose == 0, "everything worn is attached to a bone")
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var eyes_mi := fig.find_child("eyes", true, false) as MeshInstance3D
	# goggles
	var g := fig.find_child("goggles", true, false)
	if g and not bool(g.get_meta("up", false)):
		var ev := now(fig, eyes_mi)
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		for p in ev:
			(left if p.x < 0.0 else right).append(p)
		var front := 0.0
		for p in ev:
			front = minf(front, p.z)
		var cups := []
		for c in g.get_children():
			var mi := c as MeshInstance3D
			if mi and mi.mesh is CylinderMesh and (mi.mesh as CylinderMesh).top_radius > 0.022:
				cups.append(fig.global_transform.affine_inverse() * mi.global_transform.origin)
		# the cup's wall closes on the face: its back rim within 4 mm of the skin all round
		for c in g.get_children():
			if String(c.name) == "cup":
				var wv := now(fig, c as MeshInstance3D)
				var bodyv := now(fig, body)
				var worst := 0.0
				for i in range(1, wv.size(), 6):
					var p: Vector3 = wv[i]
					var near := INF
					for q in bodyv:
						if absf(q.y - p.y) < 0.01 and absf(q.x - p.x) < 0.01:
							near = minf(near, p.distance_to(q))
					if near < INF:
						worst = maxf(worst, near)
				ok(worst < 0.012, "%s goggle cup closes on the face (widest gap %.3f m)" % [n, worst])
		ok(cups.size() == 2, "two goggle cups")
		for e in [centre(left), centre(right)]:
			var best := INF
			var cup := Vector3.ZERO
			for c in cups:
				if (c as Vector3).distance_to(e) < best:
					best = (c as Vector3).distance_to(e)
					cup = c
			ok(absf(cup.x - e.x) < 0.012 and absf(cup.y - e.y) < 0.012, "%s cup centred on its eye (%.3f, %.3f)" % [n, cup.x - e.x, cup.y - e.y])
			ok(cup.z < front - 0.004, "%s cup in front of the eye (%.3f m)" % [n, front - cup.z])
	# garland: every flower on the hair
	var hair: MeshInstance3D = null
	for mi in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).visible:
			hair = mi
	if hair and fig.find_child("AcornKit", true, false) != null or (hair and fig.find_child("Wear_Head", true, false)):
		var hv := now(fig, hair)
		var wear := fig.find_child("Wear_Head", true, false)
		if wear:
			var worst := 0.0
			var balls := 0
			for c in wear.get_children():
				var mi := c as MeshInstance3D
				if mi and mi.mesh is SphereMesh:
					balls += 1
					var p := fig.global_transform.affine_inverse() * mi.global_transform.origin
					var near := INF
					for q in hv:
						near = minf(near, p.distance_to(q))
					worst = maxf(worst, near)
			if balls > 0:
				ok(worst < 0.03, "%s flowers on the hair (farthest %.3f m)" % [n, worst])
	# layered skirts: a ruffle lies on the skirt beneath it
	var pelvis := fig.find_child("Wear_pelvis", true, false)
	if pelvis:
		var base: MeshInstance3D = null
		var tops: Array = []
		for c in pelvis.get_children():
			var mi := c as MeshInstance3D
			if mi == null:
				continue
			if mi.has_meta("garment"):
				base = mi
			elif mi.has_meta("garment_shade"):
				tops.append(mi)
		if base and tops.size() > 0:
			var bv := now(fig, base)
			for t in tops:
				var gap_lo := INF
				var gap_hi := -INF
				for p in now(fig, t):
					var near := INF
					var nb := Vector3.ZERO
					for q in bv:
						if absf(q.y - p.y) < 0.004:
							var d := Vector2(p.x - q.x, p.z - q.z).length()
							if d < near:
								near = d
								nb = q
					if near < INF:
						var outward := Vector2(p.x, p.z).length() - Vector2(nb.x, nb.z).length()
						gap_lo = minf(gap_lo, outward)
						gap_hi = maxf(gap_hi, outward)
				ok(gap_lo > -0.002 and gap_hi < 0.015, "%s ruffle lies on the skirt (%.3f..%.3f m out)" % [n, gap_lo, gap_hi])
	# long hair: none of it inside the body (below the neck, against the torso's outline)
	if hair and String(fig.get_meta("hair_style", "")) in ["straight", "long", "braid", "ponytail"]:
		var hv := now(fig, hair)
		var bodyv := now(fig, body)
		var inside := 0
		var checked := 0
		var e := centre(now(fig, eyes_mi))
		for i in range(0, hv.size(), 7):
			var p := hv[i]
			if p.y > e.y - 0.2 or p.y < 0.9:
				continue
			checked += 1
			# inside if body points surround it on both sides along z at its x, y
			var zmin := INF
			var zmax := -INF
			for q in bodyv:
				if absf(q.y - p.y) < 0.01 and absf(q.x - p.x) < 0.01:
					zmin = minf(zmin, q.z)
					zmax = maxf(zmax, q.z)
			if zmin < p.z - 0.004 and p.z + 0.004 < zmax:
				inside += 1
		ok(inside <= checked / 25, "%s hair clear of the body (%d of %d points inside)" % [n, inside, checked])



func head_centre(fig: Node3D) -> Vector3:
	return centre(now(fig, fig.find_child("eyes", true, false) as MeshInstance3D))


func check_more(n: String, fig: Node3D) -> void:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var bodyv := now(fig, body)
	var e := head_centre(fig)
	# the ear lobe is never under a beard
	for mi in fig.find_children("beard_*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible:
			continue
		var bv := now(fig, mi)
		# the ear: as the kit finds it, the outermost part of the head (past 85% of its half-width) at ear height
		var hw := 0.0
		for q in bodyv:
			if q.y > e.y - 0.07 and q.y < e.y + 0.04 and q.z > e.z and q.z < e.z + 0.16:
				hw = maxf(hw, absf(q.x))
		var ear := PackedVector3Array()
		for q in bodyv:
			if q.y > e.y - 0.07 and q.y < e.y + 0.04 and q.z > e.z and q.z < e.z + 0.16 and absf(q.x) > hw * 0.85:
				ear.append(q)
		var close := 0
		for i in range(0, bv.size(), 3):
			for q in ear:
				if bv[i].distance_to(q) < 0.003:
					close += 1
					break
		ok(close == 0 or ear.is_empty(), "%s ear lobe clear of the beard (%d beard points on the ear)" % [n, close])
	# hair
	for mi in fig.find_children("hair_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.visible:
			continue
		var style := String(fig.get_meta("hair_style", ""))
		if style in ["straight", "straight_framed", "braid"]:
			var low := INF
			for q in now(fig, m):
				low = minf(low, q.y)
			if low < e.y - 0.16:
				ok(m.skin != null, "%s long hair (%s) is rigged to the neck and back" % [n, m.name])
		if style == "ponytail":
			var hv := now(fig, m)
			var widths := {}
			for q in hv:
				if q.z > e.z + 0.1:                          # behind the head: the tail
					var row := int((e.y - q.y) / 0.03)
					var w: Array = widths.get(row, [INF, -INF])
					widths[row] = [minf(w[0], q.x), maxf(w[1], q.x)]
			var rows := widths.keys()
			rows.sort()
			if rows.size() > 3:
				var first: Array = widths[rows[0]]
				var best := 0.0
				for r in rows:
					best = maxf(best, widths[r][1] - widths[r][0])
				ok(best > (first[1] - first[0]) + 0.01, "%s ponytail thickest partway down (%.3f vs %.3f at the tie)" % [n, best, first[1] - first[0]])
	# a turtleneck taller at the nape
	var col := fig.find_child("collar", true, false) as MeshInstance3D
	if col:
		var cv := now(fig, col)
		var front := -INF
		var back := -INF
		for q in cv:
			if absf(q.x) < 0.02:
				if q.z < e.z + 0.02:
					front = maxf(front, q.y)
				else:
					back = maxf(back, q.y)
		ok(back > front + 0.02, "%s turtleneck taller at the nape (%.3f m higher)" % [n, back - front])
	check_round_three(n, fig, bodyv, e)


## Owner, 26 Dec 2026 (third round): skirts fit at the waist, hats hold the head, long hair lies on the back,
## beads evenly spaced, boots apart from trousers.
func check_round_three(n: String, fig: Node3D, bodyv: PackedVector3Array, e: Vector3) -> void:
	var torso := PackedVector3Array()                    # the body without the arms
	for q in BodyWrap.body_points(fig):
		torso.append(q)
	# a skirt or coat starting at the waist sits on it: its top edge no more than 1.5 cm off the body
	for mi in fig.find_children("fitted*", "MeshInstance3D", true, false):
		var v := now(fig, mi)
		var top := -INF
		for q in v:
			top = maxf(top, q.y)
		if top < 0.95 or top > 1.15:
			continue
		var worst := 0.0
		for dir in [Vector2(0, -1), Vector2(0.7, -0.7), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
			var cb := -INF
			var bb := -INF
			for q in v:
				if absf(q.y - top) < 0.003:
					cb = maxf(cb, q.x * dir.x + q.z * dir.y)
			for q in torso:
				if absf(q.y - top) < 0.012:
					bb = maxf(bb, q.x * dir.x + q.z * dir.y)
			worst = maxf(worst, cb - bb)
		ok(worst < 0.015, "%s skirt fits at the waist (top edge %.3f m off the body at most)" % [n, worst])
	# a hat holds the head and hair: none of them through its crown
	for mi in fig.find_children("hat_crown", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var dims: Array = m.get_meta("hat_crown")
		var inv: Transform3D = (fig.global_transform.affine_inverse() * m.global_transform).affine_inverse()
		var out := 0
		var seen := 0
		for hm in fig.find_children("*", "MeshInstance3D", true, false):
			var hn := String(hm.name)
			if not (hn == "body" or hn.begins_with("hair_")) or not (hm as MeshInstance3D).visible:
				continue
			for q in now(fig, hm):
				var l: Vector3 = inv * q
				var u: float = (l.y + dims[2] * 0.5) / dims[2]
				if u < 0.02 or u > 1.0:
					continue
				var ex: float = Vector2(l.x, l.z).length() - lerpf(dims[0], dims[1], u)
				if ex > 0.06:
					continue                      # (far off: the body below, level with a tilted crown's side)
				seen += 1
				if ex > 0.002:
					out += 1
		ok(out <= seen / 200, "%s hat holds the head and hair (%d of %d points through the crown)" % [n, out, seen])
	# long loose hair lies on the back: the inside of the hair behind the shoulders close to it
	var style := String(fig.get_meta("hair_style", ""))
	if style in ["straight", "straight_framed"]:
		var hair: MeshInstance3D = null
		for mi in fig.find_children("hair_*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).visible:
				hair = mi
		if hair == null:                          # (a hairstyle as its own layer: check_kit_garments measures it)
			return
		var hv0 := now(fig, hair)
		# points over the hair's faces, not only its corners (its big faces left the inside unmeasured)
		var hv := PackedVector3Array(hv0)
		var idx = hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		if idx != null:
			for t in range(0, (idx as PackedInt32Array).size(), 3):
				var a: Vector3 = hv0[idx[t]]
				var b: Vector3 = hv0[idx[t + 1]]
				var c: Vector3 = hv0[idx[t + 2]]
				hv.append((a + b + c) / 3.0)
				hv.append((a + b) * 0.5)
				hv.append((b + c) * 0.5)
				hv.append((a + c) * 0.5)
		var gaps := []
		for x in range(-4, 5):
			for yy in range(0, 6):
				var px := x * 0.012
				var py := e.y - 0.25 - yy * 0.04
				var inner := INF
				for q in hv:
					if absf(q.x - px) < 0.006 and absf(q.y - py) < 0.01 and q.z > e.z:
						inner = minf(inner, q.z)
				var bz := -INF
				for q in torso:
					if absf(q.x - px) < 0.008 and absf(q.y - py) < 0.01:
						bz = maxf(bz, q.z)
				if inner < INF and bz > -INF:
					gaps.append(inner - bz)
		gaps.sort()
		var med: float = gaps[gaps.size() / 2] if gaps.size() > 0 else 0.0
		ok(gaps.size() > 5 and med < 0.018, "%s long hair lies on the back (middle gap %.3f m over %d places)" % [n, med, gaps.size()])
	# beads round the neck evenly spaced
	var beads := []
	if String(fig.get_meta("wear", "")).begins_with("festive"):
		for c in fig.find_children("*", "MeshInstance3D", true, false):
			if c.has_meta("bead"):
				beads.append(centre(now(fig, c)))
	if beads.size() > 4:
		var dmin := INF
		var dmax := 0.0
		for b in beads:
			var near := INF
			for c in beads:
				if c != b:
					near = minf(near, (b as Vector3).distance_to(c))
			dmin = minf(dmin, near)
			dmax = maxf(dmax, near)
		ok(dmax - dmin < 0.008, "%s collar beads evenly spaced (%.3f..%.3f m apart)" % [n, dmin, dmax])
		var sunk := 0.0
		for b in beads:
			var near := INF
			for q in bodyv:
				near = minf(near, (b as Vector3).distance_to(q))
			sunk = maxf(sunk, 0.018 - near)
		ok(sunk < 0.004, "%s collar beads on the neck, not in it (%.3f m in at most)" % [n, sunk])
	# boots apart from the trousers they meet
	var bmi := fig.find_child("body", true, false) as MeshInstance3D
	var sm := bmi.get_surface_override_material(0) as ShaderMaterial
	if sm:
		var tr := TownDress.seen_col(sm, "trouser_col")
		var bo := TownDress.seen_col(sm, "boot_col")
		var dd := Appearance.oklab(tr).distance_to(Appearance.oklab(bo))
		ok(dd >= 0.12 or not TownDress.approved().get(n, {}).is_empty() or fig.has_meta("legs_under"), "%s boots stand apart from the trousers (%.2f)" % [n, dd])
	check_coat(n, fig, e)
	check_layers(n, fig)
	check_kit_garments(n, fig)
	check_over(n, fig)
	check_solids(n, fig)
	check_eye_patch(n, fig)


## A grid of points (3 cm cells) for _nearest_i, with each point's triangles and the mesh's open-edge points.
func _mesh_grid(pts: PackedVector3Array, idx: PackedInt32Array) -> Dictionary:
	var g := {}
	for j in pts.size():
		var kk := Vector3i((pts[j] / 0.03).floor())
		if not g.has(kk):
			g[kk] = PackedInt32Array()
		g[kk].append(j)
	var vt := {}
	var edges := {}
	for tt in idx.size() / 3:
		for c in 3:
			var vi := idx[tt * 3 + c]
			if not vt.has(vi):
				vt[vi] = PackedInt32Array()
			vt[vi].append(tt)
			var a := idx[tt * 3 + c]
			var b := idx[tt * 3 + (c + 1) % 3]
			var e := Vector2i(mini(a, b), maxi(a, b))
			edges[e] = int(edges.get(e, 0)) + 1
	var rim := {}
	for e in edges:
		if int(edges[e]) == 1:
			rim[e.x] = true
			rim[e.y] = true
	g["_vt"] = vt
	g["_i"] = idx
	g["_rim"] = rim
	return g


## Each garment over the ones it's fitted on (owner, 30 Dec 2026: the skirts, aprons and ruffles went through each
## other and nothing caught it): through the idle, wherever it lies over one of them, every point at least 1 mm
## outside it, measured from that garment's own faces along their side away from the body. Points beyond the inner
## garment's edges aren't over it and aren't counted.
func check_over(n: String, fig: Node3D) -> void:
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var bidx: PackedInt32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	# (which way is out from a garment is told by the body beneath it, its trunk and legs only: beside a skirt the
	# hanging hand is nearer than the hip and turned the skirt's outside in)
	var barr := body.mesh.surface_get_arrays(0)
	var skel := body.get_node(body.skeleton) as Skeleton3D
	var arm_binds := {}
	for j in body.skin.get_bind_count():
		var nm := String(body.skin.get_bind_name(j))
		if nm == "" and body.skin.get_bind_bone(j) >= 0:
			nm = skel.get_bone_name(body.skin.get_bind_bone(j))
		if nm.begins_with("upperarm") or nm.begins_with("lowerarm") or nm.begins_with("hand") \
				or nm.begins_with("thumb") or nm.begins_with("index") or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky"):
			arm_binds[j] = true
	var bb: PackedInt32Array = barr[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = barr[Mesh.ARRAY_WEIGHTS]
	var nv: int = (barr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bb.size() / nv
	var trunk := PackedInt32Array()
	for i in nv:
		var aw := 0.0
		for k in per:
			if arm_binds.has(bb[i * per + k]):
				aw += bw[i * per + k]
		if aw < 0.3:
			trunk.append(i)
	for c in fig.find_children("garment_*", "MeshInstance3D", true, false):
		var g := c as MeshInstance3D
		var under: Array = g.get_meta("under", [])
		for un in under:
			var u := fig.find_child("garment_" + String(un), true, false) as MeshInstance3D
			if u == null:
				continue
			var uidx: PackedInt32Array = u.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var u0 := BodyWrap.posed(fig, u, false)
			var ug0 := _mesh_grid(u0, uidx)
			var rim_near := {}                       # (within 2 cm of its open edge: its roll and hem)
			var rgrid := {}
			for j in ug0["_rim"]:
				var kk := Vector3i((u0[j] / 0.03).floor())
				if not rgrid.has(kk):
					rgrid[kk] = PackedInt32Array()
				rgrid[kk].append(j)
			for j in u0.size():
				if _near(rgrid, u0[j], u0, 0.02):
					rim_near[j] = true
			var worst := INF
			var wq := Vector3.ZERO
			var count := 0
			for t in [0.0, 0.9, 1.8]:
				if ap and ap.current_animation != "":
					ap.seek(t, true)
				var bp_all := BodyWrap.posed(fig, body, false)
				var bp := PackedVector3Array()
				for i in trunk:
					bp.append(bp_all[i])
				# (the body's own arms, for the armpit's squeeze, as the body test allows it: within twice the
				# piece's gap and 8 mm of the arm, a piece's side is pressed between arm and body, not seen)
				var arm_pts := PackedVector3Array()
				var tset := {}
				for i in trunk:
					tset[i] = true
				for i in bp_all.size():
					if not tset.has(i):
						arm_pts.append(bp_all[i])
				var ag := _mesh_grid(arm_pts, PackedInt32Array())
				var squeeze := maxf(0.026, 2.0 * float(g.get_meta("garment_gap", 0.005)) + 0.008)
				var bg := _mesh_grid(bp, PackedInt32Array())
				var up := BodyWrap.posed(fig, u, false)
				var ug := _mesh_grid(up, uidx)
				var gp := BodyWrap.posed(fig, g, false)
				var g_arm: Array = g.get_meta("arm", [])
				var g_edge: Array = g.get_meta("edge", [])
				var u_arm: Array = u.get_meta("arm", [])
				# (each part over the same part: a sleeve over a sleeve, a body over a body; a skirt's side beside
				# a hanging cuff isn't over it. And not within the inner piece's rolled edge, which turns under)
				var og_arm := {}
				var oap := PackedVector3Array()
				for gj in gp.size():
					if gj < g_arm.size() and int(g_arm[gj]) == 1:
						oap.append(gp[gj])
				for j in oap.size():
					var kk := Vector3i((oap[j] / 0.03).floor())
					if not og_arm.has(kk):
						og_arm[kk] = PackedInt32Array()
					og_arm[kk].append(j)
				og_arm["_p"] = oap
				for gi in gp.size():
					var q := gp[gi]
					if gi < g_edge.size() and int(g_edge[gi]) == 1:
						continue                         # (its own rolled edge, turned under itself)
					var sj := _nearest_i(ug, q, up, 0.03)
					if sj < 0 or ug["_rim"].has(sj) or rim_near.has(sj):
						continue
					var ga := int(g_arm[gi]) if gi < g_arm.size() else 0
					var ua := int(u_arm[sj]) if sj < u_arm.size() else 0
					if ga != ua:
						continue
					# (in the armpit, where the sleeve beneath presses against the body of the piece over it, as
					# the body's own test allows: pressed between arm and side, not seen)
					var pressed := false
					# (or where its own sleeve hangs against its side: the coat pressed between arm and body)
					if ga == 0 and og_arm.size() > 0 and _near(og_arm, q, og_arm["_p"], 0.045):
						pressed = true
					if ga == 0 and u_arm.size() == up.size():
						var ckp := Vector3i((q / 0.03).floor())
						for ddx in [-1, 0, 1]:
							for ddy in [-1, 0, 1]:
								for ddz in [-1, 0, 1]:
									var cellp = ug.get(ckp + Vector3i(ddx, ddy, ddz))
									if cellp == null:
										continue
									for jv in cellp:
										if int(u_arm[jv]) == 1 and q.distance_to(up[jv]) < 0.035:
											pressed = true
					if not pressed and ga == 0 and _near(ag, q, arm_pts, squeeze):
						pressed = true
					if not pressed and ga == 1 and _near(bg, q, bp, squeeze):
						pressed = true                    # (a sleeve pressed against the side)
					if pressed:
						continue
					var sd := INF
					var sv := 0.0
					var cpb := Vector3.ZERO
					# (every triangle round the points near it, not only the nearest point's: on large faces the
					# closest place on the surface can lie on a face the nearest point isn't part of)
					var tris := {}
					var ck := Vector3i((q / 0.03).floor())
					for ddx in [-1, 0, 1]:
						for ddy in [-1, 0, 1]:
							for ddz in [-1, 0, 1]:
								var cell = ug.get(ck + Vector3i(ddx, ddy, ddz))
								if cell == null:
									continue
								for jv in cell:
									# (its own part's faces only: a sleeve against the sleeve, not the side beside it)
									if jv < u_arm.size() and int(u_arm[jv]) != ga:
										continue
									if q.distance_squared_to(up[jv]) < 0.0016:
										for tt0 in ug["_vt"].get(jv, PackedInt32Array()):
											tris[tt0] = true
					var on_rim := false
					var beyond := false
					for tt in tris:
						var a: Vector3 = up[uidx[tt * 3]]
						var b: Vector3 = up[uidx[tt * 3 + 1]]
						var cc: Vector3 = up[uidx[tt * 3 + 2]]
						var cp := _closest_on_tri(q, a, b, cc)
						var dd := q.distance_to(cp)
						if dd < sd:
							sd = dd
							cpb = cp
							on_rim = rim_near.has(uidx[tt * 3]) or rim_near.has(uidx[tt * 3 + 1]) or rim_near.has(uidx[tt * 3 + 2])
							# (its outside by its own faces' winding, as every sewn piece is built facing out)
							var nrm := (cc - a).cross(b - a).normalized()
							sv = (q - cp).dot(nrm)
							# (beyond the piece's edge, not over it: off its face to the side, as a bow's ends hanging
							# below the obi it's tied on; 30 Dec 2026, Ash Phoenix)
							beyond = dd > 0.004 and absf(sv) < 0.35 * dd
							# (outside it, how far out is the distance to the surface itself: where the nearest place
							# is a face's edge, as in a fold at the back of the armpit, the face's own normal stands
							# across the gap and read a coat 14 mm out as 0.7 mm; 30 Dec 2026, Wren Fair)
							if sv > 0.0:
								sv = dd
					if sd < INF and not on_rim and not beyond:
						if sv < worst:
							worst = sv
							wq = q
							if OS.get_environment("FITDBG") != "":
								print("  worst ", g.name, " vertex ", gi, " sv ", sv)
						if sv < 0.001:
							count += 1
			if worst < INF:
				ok(worst > 0.001, "%s %s lies outside the %s beneath it through the idle (%.4f m out at its least, at %s; %d points not)" % [n, g.name, un, worst, str(wq.snapped(Vector3(0.001, 0.001, 0.001))), count])


## Hats and things carried (owner, 30 Dec 2026: a head through the top hat, a sword in the body): a hat holds the
## whole head and hair inside its crown through the idle; a sword or other thing hung on the figure stays at least
## 3 mm outside the body and every garment.
## An eye patch hides its eye from the front and from either side of it (owner, 30 Dec 2026: "no white visible in
## test"): from every point of that eye, a line to the viewer passes through the patch.
func check_eye_patch(n: String, fig: Node3D) -> void:
	var patch := fig.find_child("eye_patch_cloth", true, false) as MeshInstance3D
	if patch == null:
		return
	var tri := BodyWrap.posed(fig, patch, false)
	var arr := patch.mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in tri.size():
			idx.append(i)
	var pc := Vector3.ZERO
	for q in tri:
		pc += q
	pc /= max(tri.size(), 1)
	var ecs := BodyWrap.eye_centres(fig)
	var mine: Vector3 = ecs[0] if Vector2(ecs[0].x - pc.x, ecs[0].y - pc.y).length() < Vector2(ecs[1].x - pc.x, ecs[1].y - pc.y).length() else ecs[1]
	# (every bit of the eyeball's surface, not its corners alone: sampled across each triangle, as the white at the
	# inner corner, where a tear duct would be, lay between its points; 30 Dec 2026, Kim Patient at 20:54)
	var eye_pts := PackedVector3Array()
	var ec := Vector3.ZERO
	var ne := 0
	for em in fig.find_children("eyes", "MeshInstance3D", true, false):
		var ep := BodyWrap.posed(fig, em)
		var ea := (em as MeshInstance3D).mesh.surface_get_arrays(0)
		var ei: PackedInt32Array = ea[Mesh.ARRAY_INDEX] if ea[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if ei.is_empty():
			for i in ep.size():
				ei.append(i)
		for t in range(0, ei.size(), 3):
			var A := ep[ei[t]]
			var B_ := ep[ei[t + 1]]
			var C := ep[ei[t + 2]]
			if Vector2((A.x + B_.x + C.x) / 3.0 - mine.x, (A.y + B_.y + C.y) / 3.0 - mine.y).length() > 0.017:
				continue
			for w in [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [0.34, 0.33, 0.33], [0.6, 0.2, 0.2], [0.2, 0.6, 0.2], [0.2, 0.2, 0.6], [0.5, 0.5, 0.0], [0.0, 0.5, 0.5], [0.5, 0.0, 0.5]]:
				var q: Vector3 = A * w[0] + B_ * w[1] + C * w[2]
				eye_pts.append(q)
				ec += q
				ne += 1
	ec /= max(ne, 1)
	if OS.get_environment("PATCHDBG") != "":
		var mn := Vector3(9, 9, 9)
		var mx := -mn
		for q in tri:
			mn = mn.min(q)
			mx = mx.max(q)
		print("eye centres ", ecs, " mine ", mine, " patch ", mn, " .. ", mx)
	var front := PackedVector3Array()
	for q in eye_pts:
		if q.z < ec.z - 0.001:
			front.append(q)
	eye_pts = front
	# (what's in the way: the patch, and the face round the eye, its lids and nose, which hide the eyeball's
	# back and sides as they do in life)
	var occ := PackedVector3Array()
	for t in range(0, idx.size(), 3):
		occ.append_array([tri[idx[t]], tri[idx[t + 1]], tri[idx[t + 2]]])
	for bm in fig.find_children("body", "MeshInstance3D", true, false):
		var bp := BodyWrap.posed(fig, bm)
		var ba := (bm as MeshInstance3D).mesh.surface_get_arrays(0)
		var bi: PackedInt32Array = ba[Mesh.ARRAY_INDEX] if ba[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		for t in range(0, bi.size(), 3):
			var cc := (bp[bi[t]] + bp[bi[t + 1]] + bp[bi[t + 2]]) / 3.0
			if cc.distance_to(ec) < 0.05:
				occ.append_array([bp[bi[t]], bp[bi[t + 1]], bp[bi[t + 2]]])
	var seen := 0
	var tries := 0
	# (from the front, both sides and a little above and below: the face card's camera among them)
	for pitch in [-0.25, 0.0, 0.25]:
		for yaw in [-0.6, -0.4, -0.2, 0.0, 0.2, 0.4, 0.6]:
			var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
			for q in eye_pts:
				tries += 1
				var o: Vector3 = q + dir * 0.0006
				var hit := false
				for t in range(0, occ.size(), 3):
					if _ray_tri(o, dir, occ[t], occ[t + 1], occ[t + 2]):
						hit = true
						break
				if not hit:
					seen += 1
					if OS.get_environment("PATCHDBG") != "" and seen < 12:
						print("  seen ", q.snapped(Vector3(0.0005, 0.0005, 0.0005)), " yaw ", yaw, " pitch ", pitch, " (eye centre ", ec.snapped(Vector3(0.0005, 0.0005, 0.0005)), ")")
	ok(eye_pts.size() > 0 and seen == 0, "%s's eye patch hides the eye from the front, both sides, above and below (%d of %d rays reach the eye)" % [n, seen, tries])


## Whether the ray from o along d passes through the triangle a b c (either face).
func _ray_tri(o: Vector3, d: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var e1 := b - a
	var e2 := c - a
	var p := d.cross(e2)
	var det := e1.dot(p)
	if absf(det) < 1e-12:
		return false
	var inv := 1.0 / det
	var tv := o - a
	var u := tv.dot(p) * inv
	if u < 0.0 or u > 1.0:
		return false
	var qv := tv.cross(e1)
	var v := d.dot(qv) * inv
	if v < 0.0 or u + v > 1.0:
		return false
	return e2.dot(qv) * inv > 0.0


func check_solids(n: String, fig: Node3D) -> void:
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var bidx: PackedInt32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var crowns := fig.find_children("hat_crown*", "MeshInstance3D", true, false)
	var carried := fig.find_children("carried_*", "MeshInstance3D", true, false)
	if crowns.is_empty() and carried.is_empty():
		return
	var hairs: Array = []
	for c in fig.find_children("garment_hair_*", "MeshInstance3D", true, false):
		hairs.append(c)
	for c in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null:
			hairs.append(c)
	for cr in crowns:
		var crown := cr as MeshInstance3D
		var dims: Array = crown.get_meta("hat_crown", [])
		if dims.size() < 3:
			continue
		var worst := INF
		for t in [0.0, 0.9, 1.8]:
			if ap and ap.current_animation != "":
				ap.seek(t, true)
			var inv := (BodyWrap.mesh_xform(fig, crown) * Transform3D(Basis(), Vector3(0, -float(dims[2]) * 0.5, 0))).affine_inverse()
			var pts := PackedVector3Array()
			pts.append_array(BodyWrap.posed(fig, body, false))
			for h in hairs:
				pts.append_array(BodyWrap.posed(fig, h as MeshInstance3D, false))
			for q in pts:
				var l := inv * q
				if l.y < 0.0:
					continue                              # (below the band: not in the hat)
				var rr := lerpf(float(dims[0]), float(dims[1]), clampf(l.y / float(dims[2]), 0.0, 1.0))
				var lr := Vector2(l.x, l.z).length()
				if lr > rr + 0.02:
					continue                              # (beside the hat, as the ears and shoulders: not under it)
				worst = minf(worst, minf(rr - lr, float(dims[2]) - l.y))
		if worst < INF:
			ok(worst > 0.001, "%s %s holds the head and hair inside it through the idle (%.4f m in at the least)" % [n, crown.name, worst])
	for cs in carried:
		var thing := cs as MeshInstance3D
		var worst2 := INF
		var w2_at := ""
		for t in [0.0, 0.9, 1.8]:
			if ap and ap.current_animation != "":
				ap.seek(t, true)
			var meshes: Array = [body]
			for c in fig.find_children("garment_*", "MeshInstance3D", true, false):
				meshes.append(c)
			var tp := BodyWrap.posed(fig, thing, false)
			for m in meshes:
				var mm := m as MeshInstance3D
				var mp := BodyWrap.posed(fig, mm, false)
				var mi_: PackedInt32Array = mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				var mg := _mesh_grid(mp, mi_)
				for q in tp:
					var sj := _nearest_i(mg, q, mp, 0.03)
					if sj < 0:
						continue
					var sd := INF
					for tt in mg["_vt"].get(sj, PackedInt32Array()):
						var cp := _closest_on_tri(q, mp[mi_[tt * 3]], mp[mi_[tt * 3 + 1]], mp[mi_[tt * 3 + 2]])
						sd = minf(sd, q.distance_to(cp))
					if sd < worst2:
						worst2 = sd
						w2_at = "%s by %s" % [str(q.snapped(Vector3(0.001, 0.001, 0.001))), mm.name]
		ok(worst2 > 0.003, "%s %s stays clear of the body and clothes through the idle (%.4f m at the least, at %s)" % [n, thing.name, worst2, w2_at])


## The long coat as one garment (owner, 27 Dec 2026): its skirts start as far off the body as the coat above them
## (no hitch at the waist); its collar stands off the neck in a V, its loose edge nearer the shoulders than its base.
func check_coat(n: String, fig: Node3D, e: Vector3) -> void:
	if not fig.has_meta("coat_shell"):
		return
	var torso := BodyWrap.body_points(fig)
	for mi in fig.find_children("fitted*", "MeshInstance3D", true, false):
		if not mi.has_meta("open_front"):
			continue
		var v := now(fig, mi)
		var top := -INF
		for q in v:
			top = maxf(top, q.y)
		var offs := []
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7)]:
			var cb := -INF
			var bb := -INF
			for q in v:
				if absf(q.y - top) < 0.003:
					cb = maxf(cb, q.x * dir.x + q.z * dir.y)
			for q in torso:
				if absf(q.y - top) < 0.012:
					bb = maxf(bb, q.x * dir.x + q.z * dir.y)
			offs.append(cb - bb)
		var lo := 1.0
		var hi := -1.0
		for o in offs:
			lo = minf(lo, o)
			hi = maxf(hi, o)
		ok(lo > 0.006 and hi < 0.022, "%s coat skirts start as far off the body as the coat above (%.3f..%.3f m, the coat at 0.013)" % [n, lo, hi])
	for mi in fig.find_children("collar*", "MeshInstance3D", true, false):
		if not mi.has_meta("coat_collar"):
			continue
		var v := now(fig, mi)
		var near_neck := INF
		for q in v:
			if q.y > e.y - 0.16:                     # the fold, up by the neck
				for b in torso:
					if absf(b.y - q.y) < 0.01:
						near_neck = minf(near_neck, q.distance_to(b))
		ok(near_neck > 0.008, "%s coat collar stands off the neck (%.3f m at its closest)" % [n, near_neck])


## Garments as layers (owner, 27 Dec 2026): through the idle, every point of a layer stays outside the body by most
## of its gap (it moves with the body, sharing its weights), and the body is hidden where the layer covers it.
func check_layers(n: String, fig: Node3D) -> void:
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var body := fig.find_child("body", true, false) as MeshInstance3D
	for c in fig.find_children("layer_*", "MeshInstance3D", true, false):
		var layer := c as MeshInstance3D
		var gap: float = layer.get_meta("garment_gap", 0.003)
		var worst := INF
		for t in [0.0, 0.6, 1.2, 1.8]:
			if ap and ap.current_animation != "":
				ap.seek(t, true)
			var bp := BodyWrap.posed(fig, body, false)
			var lp := BodyWrap.posed(fig, layer, false)
			var bn: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
			for i in mini(bp.size(), lp.size()):
				worst = minf(worst, (lp[i] - bp[i]).length())
		ok(worst > gap * 0.5, "%s %s stays outside the body through the idle (%.4f m at least, its gap %.3f)" % [n, layer.name, worst, gap])
		var bsm := body.get_surface_override_material(0) as ShaderMaterial
		ok(bsm != null and float(bsm.get_shader_parameter("hide_on")) > 0.5, "%s body hidden under %s" % [n, layer.name])
	# a garment over another in the same slot (the Henley over the trousers' waistband) stays outside it too
	var hen := fig.find_child("layer_henley", true, false) as MeshInstance3D
	var tro := fig.find_child("layer_trousers", true, false) as MeshInstance3D
	if hen and tro:
		var worst2 := INF
		var w2_at := ""
		for t in [0.0, 0.9, 1.8]:
			if ap and ap.current_animation != "":
				ap.seek(t, true)
			var hp := BodyWrap.posed(fig, hen, false)
			var tp := BodyWrap.posed(fig, tro, false)
			for i in mini(hp.size(), tp.size()):
				worst2 = minf(worst2, (hp[i] - tp[i]).length())
		ok(worst2 > 0.001, "%s Henley lies over the trousers through the idle (%.4f m at least)" % [n, worst2])


## Garments built as single sewn pieces (owner, 27 Dec 2026): through the idle, every point outside the body by most
## of the gap the layers beneath take, and the collar's two tips level with each other.
func check_kit_garments(n: String, fig: Node3D) -> void:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var barr := body.mesh.surface_get_arrays(0)
	var rest: PackedVector3Array = barr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = barr[Mesh.ARRAY_INDEX]
	# which body points are the arms', by their bone weights (as the coat's own points are marked)
	var skel := body.get_node(body.skeleton) as Skeleton3D
	var arm_binds := {}
	var head_binds := {}
	for j in body.skin.get_bind_count():
		var nm := String(body.skin.get_bind_name(j))
		if nm == "" and body.skin.get_bind_bone(j) >= 0:
			nm = skel.get_bone_name(body.skin.get_bind_bone(j))
		if nm.begins_with("upperarm") or nm.begins_with("lowerarm") or nm.begins_with("hand"):
			arm_binds[j] = true
		if nm.to_lower() == "head" or nm.begins_with("neck"):
			head_binds[j] = true
	var vt := {}                                       # each body point's triangles
	for t in idx.size() / 3:
		for c in 3:
			var vi := idx[t * 3 + c]
			if not vt.has(vi):
				vt[vi] = PackedInt32Array()
			vt[vi].append(t)
	var bb: PackedInt32Array = barr[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = barr[Mesh.ARRAY_WEIGHTS]
	var per := bb.size() / rest.size()
	var is_arm := PackedByteArray()
	is_arm.resize(rest.size())
	var on_head := PackedByteArray()                   # (the head's and neck's own points: a hairstyle's roots and nape)
	on_head.resize(rest.size())
	for i in rest.size():
		var aw := 0.0
		for k in per:
			if arm_binds.has(bb[i * per + k]):
				aw += bw[i * per + k]
		is_arm[i] = 1 if aw > 0.5 else 0
		var hw := 0.0
		for k in per:
			if head_binds.has(bb[i * per + k]):
				hw += bw[i * per + k]
		on_head[i] = 1 if hw > 0.5 else 0
	for c in fig.find_children("garment_*", "MeshInstance3D", true, false):
		var g := c as MeshInstance3D
		var gap: float = g.get_meta("garment_gap", 0.013)
		var worst := INF
		var worst_at := Vector3.ZERO
		var drift_at := Vector3.ZERO
		var tip_dy := 0.0
		var is_hair := String(g.get_meta("layer", "")) == "hair"
		var hair_first := {}                             # (a hairstyle: each point's distance from the head at first)
		var hair_best := {}
		var drift := 0.0
		for t in [0.0, 0.6, 1.2, 1.8]:
			if ap and ap.current_animation != "":
				ap.seek(t, true)
			var bp := BodyWrap.posed(fig, body, false)
			var gp := BodyWrap.posed(fig, g, false)
			# (for a hairstyle: where the sewn Henley is, as posed, so hair lying on the shirt is held outside it)
			var shirt := {}
			var hen := fig.find_child("garment_henley", true, false) as MeshInstance3D
			if hen == null:                             # (or the sweater, its turtleneck: hair lies outside it)
				hen = fig.find_child("garment_sweater", true, false) as MeshInstance3D
			if is_hair and hen:
				var hp := BodyWrap.posed(fig, hen, false)
				for j in hp.size():
					var kk := Vector3i((hp[j] / 0.03).floor())
					if not shirt.has(kk):
						shirt[kk] = PackedInt32Array()
					shirt[kk].append(j)
				shirt["_p"] = hp
				var si2: PackedInt32Array = hen.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				var svt := {}
				for tt in si2.size() / 3:
					for cc in 3:
						var vi := si2[tt * 3 + cc]
						if not svt.has(vi):
							svt[vi] = PackedInt32Array()
						svt[vi].append(tt)
				shirt["_i"] = si2
				shirt["_vt"] = svt
			var gn := PackedVector3Array()                 # (its own normals, as posed)
			gn.resize(gp.size())
			var gidx: PackedInt32Array = g.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			for t3 in gidx.size() / 3:
				var na := gidx[t3 * 3]
				var nb_ := gidx[t3 * 3 + 1]
				var nc := gidx[t3 * 3 + 2]
				var fn := (gp[nc] - gp[na]).cross(gp[nb_] - gp[na])
				gn[na] += fn
				gn[nb_] += fn
				gn[nc] += fn
			var bn := PackedVector3Array()
			bn.resize(bp.size())
			for k in range(0, idx.size(), 3):
				var fn := (bp[idx[k + 2]] - bp[idx[k]]).cross(bp[idx[k + 1]] - bp[idx[k]])   # (Godot's triangles run clockwise)
				for m in 3:
					bn[idx[k + m]] += fn
			# each point against the part of the body it lies over: a sleeve against the arm, the rest against the
			# torso and legs (in the armpits a sleeve lies against the side, as cloth does; the hands rest against
			# the coat's skirts)
			var cell := 0.03
			var grids := [{}, {}]
			for i in bp.size():
				if absf(rest[i].x) > 0.64:            # (not the hands)
					continue
				var part := int(is_arm[i])
				var k := Vector3i((bp[i] / cell).floor())
				if not grids[part].has(k):
					grids[part][k] = PackedInt32Array()
				grids[part][k].append(i)
			var arm: Array = g.get_meta("arm", [])
			for gi in gp.size():
				var q := gp[gi]
				var grid: Dictionary = grids[int(arm[gi]) if gi < arm.size() else 0]
				var k := Vector3i((q / cell).floor())
				var best := -1
				var bd := INF
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							var gg = grid.get(k + Vector3i(dx, dy, dz))
							if gg != null:
								for j in gg:
									var d := q.distance_squared_to(bp[j])
									if d < bd:
										bd = d
										best = j
				# (where the arm lies against the side, closer than the coat's two layers (2 x 13 mm) can fit between, the cloth
				# is pressed between the two: there it isn't counted; it's under the arm and not seen)
				if best >= 0 and _near(grids[1 - (int(arm[gi]) if gi < arm.size() else 0)], q, bp, maxf(0.026, 2.0 * gap + 0.008)):
					continue
				if best >= 0 and bd < 0.02 * 0.02:            # (further than 2 cm from any of it: clear)
					# how far out from the body's surface it is, along the surface's own normal (in the armpits the
					# arm lies against the side: there the nearest point can be either, both count)
					if is_hair:
						# (a hairstyle is a solid whose edge meets the scalp at its roots, so it isn't held off the
						# head everywhere; it's measured as built, from the faces round the nearest point (a vertex's
						# normal on the thin ear points every way), and must keep its place on the head through the
						# idle, within a millimetre: moving with the body, never drifting into or off it)
						# (from the same body point each frame: the nearest one can change hands as the neck turns)
						if not hair_first.has(gi):
							hair_first[gi] = _face_dist(q, best, bp, idx, vt)
							hair_best[gi] = best
						var fd := _face_dist(q, int(hair_best[gi]), bp, idx, vt)
						# (where it lies on the head, within a centimetre of it; hair hanging free from it, as a bob's
						# ends, swings a little as the neck turns, as hair does)
						if on_head[best] == 1 and absf(float(hair_first[gi])) < 0.01:
							# (beside the thin ear the faces round one point face both ways, so the same distance can
							# come back with either sign: 30 Dec 2026, Alice Well's braid 8.5 mm off the ear read as
							# 17 mm of drift. Both well clear of it, on opposite sides, is that, not a move through it)
							var f0 := float(hair_first[gi])
							var dd_ := absf(fd - f0)
							if fd * f0 < 0.0 and absf(fd) > 0.004 and absf(f0) > 0.004:
								dd_ = absf(absf(fd) - absf(f0))
							if dd_ > drift:
								drift = dd_
								drift_at = q
						if shirt.size() > 0 and _near(shirt, bp[best], shirt["_p"], 0.008):
							# (on the shirt: outside it, measured from the shirt's own nearest point, along its
							# outward side: 1 mm at least)
							# (the shirt's point over the body point beneath the hair, and the hair's height along
							# that line past it)
							# (from the shirt's own faces round its point nearest the hair: to the closest point on
							# them, along the side away from the body)
							var sj := _nearest_i(shirt, q, shirt["_p"], 0.03)
							if sj >= 0:
								var sd := INF
								var sv := 0.0
								for tt in shirt["_vt"].get(sj, PackedInt32Array()):
									var si: PackedInt32Array = shirt["_i"]
									var sa: Vector3 = shirt["_p"][si[tt * 3]]
									var sb: Vector3 = shirt["_p"][si[tt * 3 + 1]]
									var sc: Vector3 = shirt["_p"][si[tt * 3 + 2]]
									var cp := _closest_on_tri(q, sa, sb, sc)
									var dd := q.distance_to(cp)
									if dd < sd:
										sd = dd
										var nrm := (sc - sa).cross(sb - sa).normalized()
										if nrm.dot(cp - bp[best]) < 0:
											nrm = -nrm
										sv = (q - cp).dot(nrm)
								if sd < INF and sv + 0.006 < worst:
									worst = sv + 0.006
									worst_at = q
					else:
						var dv := (q - bp[best]).dot(bn[best].normalized())
						# (footwear: a sole below the foot is outside it, whichever way the foot's side faces there;
						# 31 Dec 2026, Joy's sandals, under her little toe)
						var need_fw := 0.002
						if g.has_meta("footwear") and q.y < bp[best].y - 0.001:
							dv = maxf(dv, bp[best].y - q.y)
						# (and under the foot's own underside, the sole is pressed into by the foot, as the toes
						# push down through the idle: hidden beneath it, as a sole is)
						if g.has_meta("footwear") and bn[best].normalized().y < -0.7:
							dv = maxf(dv, need_fw)
						if dv < worst:
							worst = dv
							worst_at = q
							if OS.get_environment("FITDBG") != "":
								print("  worst body ", g.name, " v ", gi, " q ", q, " body ", bp[best], " n ", bn[best].normalized(), " dv ", dv)
			var tips: Array = g.get_meta("tips", [])
			if tips.size() == 2:
				tip_dy = maxf(tip_dy, absf(gp[int(tips[0])].y - gp[int(tips[1])].y))
		# (outside the body by at least half its gap, and a coat outside the Henley's 5 mm)
		var need := 0.005 if gap > 0.01 else gap * 0.5
		if is_hair:
			if worst < INF:
				var shirt_gap := 0.007
				ok(worst > shirt_gap, "%s %s lies at least 1 mm outside the shirt below the head (%.4f m out from it at its least, at %s)" % [n, g.name, worst - 0.006, str(worst_at.snapped(Vector3(0.001, 0.001, 0.001)))])
			ok(drift < 0.001, "%s %s keeps its place on the head through the idle (%.4f m at most, at %s)" % [n, g.name, drift, str(drift_at.snapped(Vector3(0.001, 0.001, 0.001)))])
			continue
		ok(worst > need, "%s %s stays outside the body and the layers beneath through the idle (%.4f m out at its least, %.4f needed, at %s)" % [n, g.name, worst, need, str(worst_at.snapped(Vector3(0.001, 0.001, 0.001)))])
		if g.has_meta("tips"):
			ok(tip_dy < 0.01, "%s %s collar tips level with each other (%.3f m apart in height)" % [n, g.name, tip_dy])


func _near(grid: Dictionary, q: Vector3, bp: PackedVector3Array, d: float) -> bool:
	var k := Vector3i((q / 0.03).floor())
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var gg = grid.get(k + Vector3i(dx, dy, dz))
				if gg != null:
					for j in gg:
						if q.distance_to(bp[j]) < d:
							return true
	return false


## The signed distance of q from the body's surface, by the triangles round its nearest point: to the closest point
## on the nearest of them, along that triangle's normal (Godot's winding: clockwise from the front).
func _face_dist(q: Vector3, best: int, bp: PackedVector3Array, idx: PackedInt32Array, vt: Dictionary) -> float:
	var bd := INF
	var out := 0.0
	for t in vt.get(best, PackedInt32Array()):
		var a := bp[idx[t * 3]]
		var b := bp[idx[t * 3 + 1]]
		var c := bp[idx[t * 3 + 2]]
		var cp := _closest_on_tri(q, a, b, c)
		var d := q.distance_to(cp)
		if d < bd:
			bd = d
			var nrm := (c - a).cross(b - a).normalized()
			out = d * (1.0 if (q - cp).dot(nrm) >= 0.0 else -1.0)
	return out


func _closest_on_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bpp := p - b
	var d3 := ab.dot(bpp)
	var d4 := ac.dot(bpp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cpp := p - c
	var d5 := ab.dot(cpp)
	var d6 := ac.dot(cpp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var den := 1.0 / (va + vb + vc)
	return a + ab * (vb * den) + ac * (vc * den)


## The index of the point nearest q in a cell grid of points (cells 3 cm), within r; -1 if none.
func _nearest_i(grid: Dictionary, q: Vector3, pts: PackedVector3Array, r: float) -> int:
	var c := Vector3i((q / 0.03).floor())
	var best := -1
	var bd := r
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var k := c + Vector3i(dx, dy, dz)
				if grid.has(k):
					for j in grid[k]:
						var d := q.distance_to(pts[j])
						if d < bd:
							bd = d
							best = j
	return best
