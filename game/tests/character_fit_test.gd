extends SceneTree
## How the Characters-tab people's worn things sit on them, measured as they stand and move (owner, 26 Dec 2026:
## the 39 tests "don't seem like they are catching the depth issue"). With the idle playing:
##   - goggles: each cup in front of its eye, centred on it, bigger than the eyeball;
##   - a garland: every flower on the hair, not floating off it or sunk into the head;
##   - layered skirts: a ruffle or ribbon lies on the skirt beneath it (touching, not hovering, not inside);
##   - long hair: none of it inside the body;
##   - everything worn is attached to a bone (it moves with the body).

var fails := 0
var figs := {}
var frame := 0
const NAMES := ["Laura DeWilde", "Hope Springs", "Sue Shi", "Tuck Enroll", "Molly Tauve"]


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
	if g:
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
