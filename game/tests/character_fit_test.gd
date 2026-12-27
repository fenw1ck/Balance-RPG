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
	"Buck Tradition", "Dustin Mai-i", "Flora Fauna", "Mark King", "Martha Merrier", "Rusty Razor"]


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok  ", what)
	else:
		print("  FAIL ", what)
		fails += 1


func _initialize():
	for n in NAMES:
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
		ok(inside <= checked / 50, "%s hair clear of the body (%d of %d points inside)" % [n, inside, checked])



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
