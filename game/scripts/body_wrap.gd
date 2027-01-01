class_name BodyWrap
extends RefCounted
## Straps that lie on the body (owner, 26 Dec 2026: "the vines crossing … should curve over the shoulders"):
## a strap from one hip up the front, over the top of the shoulder beside the neck and down the back to the
## same hip, following the figure's own clothes so it fits every build. The path is read from the outfit top's
## vertices (the torso barely moves in the idle), so it sits on a thin or a large body alike.

static var _cache: Dictionary = {}


## The torso's surface points: the visible outfit tops (and the body where no top shows), figure space.
static func torso_points(fig: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for src in ["_top", "body"]:
		for mi in fig.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var n := String(m.name)
			if not m.visible or m.mesh == null or not (n.ends_with(src) or (src == "_top" and n.begins_with("outfit_") and "_top" in n)):
				continue
			for q in posed(fig, m):
				if absf(q.x) < 0.26 and q.y > 0.85 and q.y < (1.66 if src == "_top" else 1.55):   # (not the head)
					out.append(q)
		if out.size() > 0:
			return out
	return out


## A mesh's vertices as the figure stands (skinned by its skeleton's pose: the bind pose is a T-pose, the
## figure stands with its arms down), in the figure's space.
static func posed(fig: Node3D, m: MeshInstance3D, idle := true) -> PackedVector3Array:
	var t := Transform3D()
	var node: Node = m
	while node != null and node != fig:
		if node is Node3D:
			t = (node as Node3D).transform * t
		node = node.get_parent()
	if m.mesh == null:                                  # (a worn layer whose mesh is built later)
		return PackedVector3Array()
	var arr := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var skel := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skeleton != NodePath() else null
	var out := PackedVector3Array()
	if skel == null or m.skin == null or arr[Mesh.ARRAY_BONES] == null:
		# a mesh hung on a bone (hair on the head): out of the scene its attachment hasn't moved with the
		# pose yet, so place it by the bone's own pose (the garland went round the hair where it wasn't)
		var tb := Transform3D()
		node = m
		while node != null and node != fig:
			if node is BoneAttachment3D and node.get_parent() is Skeleton3D:
				var sk := node.get_parent() as Skeleton3D
				if idle:
					_idle_pose(fig, sk)
				var bi := sk.find_bone((node as BoneAttachment3D).bone_name)
				var tsk := Transform3D()
				var n2: Node = sk
				while n2 != null and n2 != fig:
					if n2 is Node3D:
						tsk = (n2 as Node3D).transform * tsk
					n2 = n2.get_parent()
				tb = tsk * (_gp(sk, bi) if bi >= 0 else Transform3D()) * tb
				break
			if node is Node3D:
				tb = (node as Node3D).transform * tb
			node = node.get_parent()
			if node == fig:
				tb = tb
		for p in v:
			out.append(tb * p)
		return out
	# the skeleton's transform, not the mesh's own: skinned vertices are placed by the bones
	var ts := Transform3D()
	node = skel
	while node != null and node != fig:
		if node is Node3D:
			ts = (node as Node3D).transform * ts
		node = node.get_parent()
	if idle:
		_idle_pose(fig, skel)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var mats := []
	for b in m.skin.get_bind_count():
		var bi := m.skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(m.skin.get_bind_name(b))
		mats.append(_gp(skel, bi) * m.skin.get_bind_pose(b) if bi >= 0 else Transform3D())
	for i in v.size():
		var acc := Vector3.ZERO
		var tw := 0.0
		for j in per:
			var wt := w[i * per + j]
			if wt > 0.0:
				acc += (mats[bones[i * per + j]] as Transform3D) * v[i] * wt
				tw += wt
		out.append(ts * (acc / tw if tw > 0.0 else v[i]))
	return out


## Put the skeleton in the idle's first frame (out of the tree the animation hasn't run yet).
## A bone's pose in the skeleton, worked out from the bones' own poses up its chain (Skeleton3D keeps the
## first pose it worked out until the next frame, so poses set since, such as a narrowed idle, didn't show).
static func _gp(skel: Skeleton3D, b: int) -> Transform3D:
	var t := Transform3D()
	while b >= 0:
		t = skel.get_bone_pose(b) * t
		b = skel.get_bone_parent(b)
	return t


static func _idle_pose(fig: Node3D, skel: Skeleton3D) -> void:
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null or not ap.has_animation("idle"):
		return
	var a := ap.get_animation("idle")
	for tr in a.get_track_count():
		var path := a.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var bi := skel.find_bone(path.get_concatenated_subnames())
		if bi < 0:
			continue
		match a.track_get_type(tr):
			Animation.TYPE_ROTATION_3D:
				skel.set_bone_pose_rotation(bi, a.rotation_track_interpolate(tr, 0.0))
			Animation.TYPE_POSITION_3D:
				skel.set_bone_pose_position(bi, a.position_track_interpolate(tr, 0.0))
			Animation.TYPE_SCALE_3D:
				skel.set_bone_pose_scale(bi, a.scale_track_interpolate(tr, 0.0))


## A strap from the hip on the other side, over the shoulder on `side` (+1 or -1), and back down: a tube of
## radius r in colour col, lying on the clothes.
static func strap(fig: Node3D, side: float, r: float, col: Color, hip_y := 0.98, hip_x := 0.15, closed := false) -> MeshInstance3D:
	var key := "%s|%s|%s|%s|%s" % [_key(fig), side, r, hip_y, closed]
	var path: PackedVector3Array = _cache.get(key, PackedVector3Array())
	if path.is_empty():
		path = _path(torso_points(fig), side, r, hip_y, hip_x)
		if closed:
			# a sash joined at the hip (owner, 27 Dec 2026): from its end at the back round the side of the body
			# to its start in front, on the body
			var p_end := path[path.size() - 1]
			var p_start := path[0]
			var a0 := atan2(p_end.x, -p_end.z)
			var a1 := atan2(p_start.x, -p_start.z)
			var mid := -side * PI * 0.5
			# go the way round that passes the side
			var d := wrapf(a1 - a0, -PI, PI)
			if absf(wrapf(a0 + d * 0.5 - mid, -PI, PI)) > PI * 0.5:
				d = d - TAU if d > 0.0 else d + TAU
			for i in range(1, 12):
				var a := a0 + d * i / 12.0
				var p := surface_point(fig, hip_y, a, r + 0.006)
				path.append(p)
			path.append(p_start)
		_cache[key] = path
	return tube(path, r, col)


static func _key(fig: Node3D) -> String:
	var s := ""
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).visible and String(mi.name).begins_with("outfit_"):
			s += String(mi.name)
	var m := fig.get_child(0)
	return s + String(m.scene_file_path if m else "") + ("|narrow%s" % fig.get_meta("narrow_stance") if fig.has_meta("narrow_stance") else "")


static func _path(pts: PackedVector3Array, side: float, r: float, hip_y: float, hip_x: float) -> PackedVector3Array:
	if pts.is_empty():
		return PackedVector3Array([Vector3(-hip_x * side, hip_y, -0.13), Vector3(0.12 * side, 1.47, -0.08),
			Vector3(0.12 * side, 1.5, 0.0), Vector3(0.12 * side, 1.47, 0.1), Vector3(-hip_x * side, hip_y, 0.14)])
	var off := r + 0.006
	# the shoulder: where the strap crosses, just outside the turtleneck
	var sx := 0.0
	for q in pts:                              # the neck's half width at the base of the neck
		if q.y > 1.5 and absf(q.z) < 0.04:
			sx = maxf(sx, absf(q.x))
	sx = clampf(sx + 0.035, 0.1, 0.15) * side
	var top := 0.0
	var zmin := 9.0
	var zmax := -9.0
	for q in pts:
		if absf(q.x - sx) < 0.02:
			top = maxf(top, q.y)
	var yc := top - 0.075
	for q in pts:
		if absf(q.x - sx) < 0.02 and absf(q.y - yc) < 0.03:
			zmin = minf(zmin, q.z)
			zmax = maxf(zmax, q.z)
	var zc := (zmin + zmax) * 0.5 if zmin < zmax else 0.0
	var path := PackedVector3Array()
	var n := 24                                # (10 cut chords through the chest: the sash crossing went into it)
	for i in n:                                # up the front (-z) from the far hip
		var t := float(i) / n
		var x := lerpf(-hip_x * side, sx, t)
		var y := lerpf(hip_y, yc, t)
		path.append(Vector3(x, y, _surface_z(pts, x, y, -1.0, zc - 0.12) - off))
	for i in range(0, 13):                     # over the shoulder: front, top, back
		var a := PI * float(i) / 12.0
		var d := Vector2(sin(a), -cos(a))      # (y, z) direction from the shoulder's centre
		var best := 0.0
		for q in pts:
			if absf(q.x - sx) > 0.02:
				continue
			var v := Vector2(q.y - yc, q.z - zc)
			if v.length() > 0.001 and v.normalized().dot(d) > 0.985:
				best = maxf(best, v.length())
		if best <= 0.0:
			best = 0.08
		path.append(Vector3(sx, yc + d.x * (best + off), zc + d.y * (best + off)))
	for i in range(1, n + 1):                  # down the back (+z) to the same hip as the front
		var t := float(i) / n
		var x := lerpf(sx, -hip_x * side, t)
		var y := lerpf(yc, hip_y, t)
		path.append(Vector3(x, y, _surface_z(pts, x, y, 1.0, zc + 0.12) + off))
	for _k in 2:                               # smooth out the corners
		var sm := path.duplicate()
		for i in range(1, path.size() - 1):
			sm[i] = path[i - 1] * 0.25 + path[i] * 0.5 + path[i + 1] * 0.25
		path = sm
	# smoothing pulls a path in under a rounded body: put the front and back runs back on it (owner, 26 Dec 2026:
	# "the sash crossing is cut off by the body")
	for i in path.size():
		var p := path[i]
		if i < n:
			p.z = minf(p.z, _surface_z(pts, p.x, p.y, -1.0, p.z + off) - off)
		elif i >= n + 13:
			p.z = maxf(p.z, _surface_z(pts, p.x, p.y, 1.0, p.z - off) + off)
		path[i] = p
	return path


## The clothes' front (dir -1: the least z) or back (+1: the most z) at (x, y).
static func _surface_z(pts: PackedVector3Array, x: float, y: float, dir: float, fallback: float) -> float:
	var best := -INF
	for w in [0.015, 0.03, 0.05]:
		for q in pts:
			if absf(q.x - x) < w and absf(q.y - y) < w:
				best = maxf(best, q.z * dir)
		if best > -INF:
			return best * dir
	return fallback


## A round tube along a path.
static func tube(path: PackedVector3Array, r: float, col: Color, sides := 6) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var prev_side := Vector3.RIGHT
	for i in path.size():
		var fwd := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := (prev_side - fwd * prev_side.dot(fwd)).normalized()
		if side.length() < 0.5:
			side = fwd.cross(Vector3.UP).normalized()
		prev_side = side
		var up := fwd.cross(side)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i in path.size() - 1:
		for k in sides:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % sides]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][(k + 1) % sides]
			for v in [a, c, b, b, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


# ---------- clothes that fit: shapes that follow the body (owner, 26 Dec 2026: "we want the clothes to be
# close to the body"; a kimono's cylinder made a column in front of Ash) ----------

const ROUND := 32
const ring_skip_hair := true                              # points round each ring
static var _outline_cache: Dictionary = {}


## The body as it stands, without its arms (a coat goes round the body, not the hands at the hips).
static func body_points(fig: Node3D) -> PackedVector3Array:
	var key := "pts|" + String(fig.get_meta("body", "")) + "|" + _key(fig)
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array()
	for mi in fig.find_children("body", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var pts := posed(fig, m)
		var arr := m.mesh.surface_get_arrays(0)
		var skel := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skeleton != NodePath() else null
		var bones = arr[Mesh.ARRAY_BONES]
		var w = arr[Mesh.ARRAY_WEIGHTS]
		var per: int = bones.size() / pts.size() if bones != null and pts.size() > 0 else 0
		for i in pts.size():
			if skel and per > 0 and m.skin:
				var arm := 0.0
				for j in per:
					var b: int = m.skin.get_bind_bone(bones[i * per + j])
					var bn := skel.get_bone_name(b).to_lower() if b >= 0 else String(m.skin.get_bind_name(bones[i * per + j])).to_lower()
					if "arm" in bn or "hand" in bn or "shoulder" in bn or "clavicle" in bn or "thumb" in bn or "index" in bn or "middle" in bn or "ring" in bn or "pinky" in bn:
						arm += w[i * per + j]
				if arm > 0.4:
					continue
			out.append(pts[i])
	_cache[key] = out
	return out


## The body's outline at a height: its distance from the middle in each direction round (from the front,
## -z, turning toward +x), the support of the points within a band. Both legs together below the hips.
static func outline(fig: Node3D, y: float) -> PackedFloat32Array:
	var key := "%s|%s|%.3f" % [fig.get_meta("body", ""), _key(fig), y]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var pts := body_points(fig)
	var band := PackedVector3Array()
	for w in [0.015, 0.03, 0.06]:
		for q in pts:
			if absf(q.y - y) < w:
				band.append(q)
		if band.size() >= 12:
			break
		band.clear()
	var r := PackedFloat32Array()
	r.resize(ROUND)
	r.fill(0.12)
	if band.size() > 0:
		# the slice's convex outline, measured along each direction from the middle (owner, 26 Dec 2026: skirts
		# jutted out in front). The body's furthest reach in each direction used as a radius made a shape bigger
		# than the body wherever the middle is off-centre in the slice: 3 cm in front of the belly at the waist.
		var flat := PackedVector2Array()
		for q in band:
			flat.append(Vector2(q.x, q.z))
		var hull := Geometry2D.convex_hull(flat)
		for k in ROUND:
			var a := TAU * k / ROUND
			var d := Vector2(sin(a), -cos(a))
			var best := -1.0
			for i in hull.size():
				var p0: Vector2 = hull[i]
				var e: Vector2 = hull[(i + 1) % hull.size()] - p0
				var den := d.x * e.y - d.y * e.x
				if absf(den) < 1e-9:
					continue
				var t := (p0.x * e.y - p0.y * e.x) / den
				var u := (p0.x * d.y - p0.y * d.x) / den
				if u >= -1e-6 and u <= 1.0 + 1e-6 and t > best:
					best = t
			if best <= 0.0:                     # the middle outside the slice: its furthest reach instead
				for q in band:
					best = maxf(best, q.x * d.x + q.z * d.y)
			r[k] = best
	_outline_cache[key] = r
	return r


## A point on the body at height y, angle a round from the front, eased out by e.
static func surface_point(fig: Node3D, y: float, a: float, e := 0.0) -> Vector3:
	var r := outline(fig, y)
	var f := fposmod(a / TAU * ROUND, ROUND)
	var k := int(f)
	var rad := lerpf(r[k], r[(k + 1) % ROUND], f - k) + e
	return Vector3(sin(a) * rad, y, -cos(a) * rad)


## n points round the body at height y, eased out by e, evenly spaced along the way round (equal angles were
## bunched where the outline is off-centre: Flora's collar beads, owner 26 Dec 2026), starting in front.
static func ring_even(fig: Node3D, y: float, n: int, e := 0.0) -> PackedVector3Array:
	var dense := PackedVector3Array()
	var m := 128
	for i in m:
		dense.append(surface_point(fig, y, TAU * i / m, e))
	var cum := PackedFloat32Array([0.0])
	for i in m:
		cum.append(cum[i] + dense[i].distance_to(dense[(i + 1) % m]))
	var total := cum[m]
	var out := PackedVector3Array()
	var j := 0
	for k in n:
		var want := total * k / n
		while j < m - 1 and cum[j + 1] < want:
			j += 1
		var f := (want - cum[j]) / maxf(cum[j + 1] - cum[j], 1e-6)
		out.append(dense[j].lerp(dense[(j + 1) % m], f))
	return out


## The length of the way round the body at height y, eased out by e.
static func girth(fig: Node3D, y: float, e := 0.0) -> float:
	var total := 0.0
	var prev := surface_point(fig, y, 0.0, e)
	for i in range(1, 129):
		var p := surface_point(fig, y, TAU * i / 128.0, e)
		total += prev.distance_to(p)
		prev = p
	return total


## A garment that hangs from y_top to y_hem round the body, as close as `ease`, widening by `flare` at the hem
## (more toward the bottom). y_from..y_to draws only part of it (a ribbon on a skirt, an apron's band) on the
## same shape; arc < TAU makes a panel centred at `facing` (0 the front, PI the back).
## Layers (owner, 26 Dec 2026: "a circle defined for the waist that corresponds to the vertex map, and then the
## depth of each item"): every piece of one garment shares its outline (the body's, hung from y_top) and its
## flare; `layer` puts a piece one LAYER deeper out than the one under it, so a ribbon or ruffle lies on the skirt
## beneath it instead of hovering off it or sinking into it. `flare_from`: how far down (0 the top, 1 the hem)
## the flare begins, so a skirt can be fitted to the knee and flare below.
const LAYER := 0.006

static func skirt(fig: Node3D, y_top: float, y_hem: float, col: Color, flare := 0.0, ease := 0.008,
		y_from := INF, y_to := INF, arc := TAU, facing := 0.0, layer := 0, flare_from := 0.0, room := true, top_e := -1.0) -> MeshInstance3D:
	var y0 := y_top if y_from == INF else y_from
	var y1 := y_hem if y_to == INF else y_to
	# rows on one grid from y_top, so every layer of a garment has its rows at the same heights
	var ys: Array[float] = [y0]
	var kk := 1
	while true:
		var yy := y_top - kk * 0.03
		kk += 1
		if yy >= y0 - 0.001:
			continue
		if yy <= y1 + 0.001:
			break
		ys.append(yy)
	ys.append(y1)
	var rows := ys.size()
	var cols := ROUND if arc >= TAU - 0.001 else maxi(3, int(ROUND * arc / TAU) + 1)
	var grid := []
	for i in rows:
		var y: float = ys[i]
		var t := clampf((y_top - y) / maxf(y_top - y_hem, 0.01), 0.0, 1.0)
		var r := hang(fig, y_top, y_hem, y)
		var row := []
		for j in cols:
			var a := facing + (TAU * j / ROUND if arc >= TAU - 0.001 else lerpf(-arc * 0.5, arc * 0.5, float(j) / (cols - 1)))
			var f := fposmod(a / TAU * ROUND, ROUND)
			var k := int(f)
			var tf := clampf((t - flare_from) / maxf(1.0 - flare_from, 0.01), 0.0, 1.0)
			# close at the waist, easing out over the hips (owner, 26 Dec 2026: "fit just on top of the waist")
			var e0 := ease * 0.35 if top_e < 0.0 else top_e
			var e := lerpf(e0, ease, clampf(t / 0.25, 0.0, 1.0)) if room else ease
			# room for the legs below the hips: the true outline is closer than the old furthest-reach one, and the
			# legs showed through skirts and robes as the figure shifts its weight (not for a band: an obi sits
			# close on the waist, as a skirt's top does, owner 27 Dec 2026)
			if room:
				e += 0.02 * clampf((t - 0.06) / 0.2, 0.0, 1.0)
			var rad := lerpf(r[k], r[(k + 1) % ROUND], f - k) + e + layer * LAYER + flare * tf * tf
			row.append(Vector3(sin(a) * rad, y, -cos(a) * rad))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var closed := arc >= TAU - 0.001
	for i in rows - 1:
		for j in (cols if closed else cols - 1):
			var j2 := (j + 1) % cols
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i][j2]
			var c: Vector3 = grid[i + 1][j]
			var d: Vector3 = grid[i + 1][j2]
			for v in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "fitted"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


## The outline a garment hanging from y_top has at y: close on the body down over the hips, then a straight line
## out from there that just holds the legs (owner, 27 Dec 2026: following the legs, skirts flared out at the knee
## like bell-bottoms), so every piece on the same garment (its ribbon, an apron) shares one shape.
static var _hang_cache := {}
static func hang(fig: Node3D, y_top: float, y_hem: float, y: float) -> PackedFloat32Array:
	var span := maxf(y_top - y_hem, 0.01)
	if (y_top - y) / span <= 0.25:
		return outline(fig, y)
	var key := "%s|%s|%.3f|%.3f" % [fig.get_meta("body", ""), _key(fig), y_top, y_hem]
	if not _hang_cache.has(key):
		var y_h := y_top
		while (y_top - (y_h - 0.03)) / span <= 0.25:
			y_h -= 0.03
		var r_h := outline(fig, y_h).duplicate()
		var slope := PackedFloat32Array()
		slope.resize(ROUND)
		slope.fill(0.0)
		# (measured from well below the hips: a row just under them made a steep slope from a small difference)
		var yy := y_h - 0.12
		# (holding the legs down to the knees: below them a skirt hangs on down that line, not out to the feet as
		# they stand apart, which made a tent)
		while yy >= maxf(y_hem, 0.5) - 0.001:
			var o := outline(fig, yy)
			for k in ROUND:
				slope[k] = maxf(slope[k], (o[k] - r_h[k]) / (y_h - yy))
			yy -= 0.03
		_hang_cache[key] = [y_h, r_h, slope]
	var hc: Array = _hang_cache[key]
	var out := PackedFloat32Array()
	out.resize(ROUND)
	for k in ROUND:
		out[k] = hc[1][k] + hc[2][k] * maxf(hc[0] - y, 0.0)
	return out


## A band round the body (a sash, an obi), close to it.
static func band(fig: Node3D, y0: float, y1: float, col: Color, ease := 0.008, layer := 1) -> MeshInstance3D:
	return skirt(fig, y1, y0, col, 0.0, ease, INF, INF, TAU, 0.0, layer, 0.0, false)


## A ring resting on the head, over the hair (a garland, a crown): `n` points round it, higher at the front
## than the back, as a wreath sits (owner, 26 Dec 2026: the garland went into the head). drop: how far below
## the top of the hair it sits at the front and at the back.
## The ring sits on the hair's own surface, so the garland is attached to the hairstyle (owner, 26 Dec 2026),
## its flowers nestled into it rather than standing off it.
static func head_ring(fig: Node3D, n := 12, drop_front := 0.045, drop_back := 0.085, ease := -0.004) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm := String(m.name)
		if m.visible and m.mesh and (nm.begins_with("hair_") or nm == "body"):
			for q in posed(fig, m):
				if q.y > 1.45 and absf(q.x) < 0.3:
					pts.append(q)
	var out := PackedVector3Array()
	if pts.is_empty():
		for i in n:
			var a := TAU * i / n
			out.append(Vector3(sin(a) * 0.12, 1.72, -cos(a) * 0.12))
		return out
	# the skull's top, not a bun's or spikes': the ring sits round the head, over the hair
	var top := -INF
	var cx := 0.0
	var cz := 0.0
	for q in pts:
		if q.y > top and not ring_skip_hair:
			top = q.y
	for mi in fig.find_children("body", "MeshInstance3D", true, false):
		var skull := -INF
		for q in posed(fig, mi):
			if absf(q.x) < 0.2:
				skull = maxf(skull, q.y)
		if skull > -INF:
			top = skull + 0.012
	var near := 0
	for q in pts:
		if q.y > top - 0.12:
			cx += q.x
			cz += q.z
			near += 1
	cx /= maxf(near, 1)
	cz /= maxf(near, 1)
	# on the hair all the way round: its front a little above the hairline, never on the bare forehead
	var hl := hairline(fig)
	var front_h := minf(top - drop_front, maxf(hl + 0.02, top - 0.09))
	var back_h := front_h - (drop_back - drop_front)
	for i in n:
		var a := TAU * i / n                       # 0 the front (-z)
		var h := lerpf(front_h, back_h, (1.0 - cos(a)) * 0.5)
		var d := Vector2(sin(a), -cos(a))
		var best := 0.06
		for q in pts:
			if absf(q.y - h) < 0.015:
				best = maxf(best, (q.x - cx) * d.x + (q.z - cz) * d.y)
		out.append(Vector3(cx + d.x * (best + ease), h, cz + d.y * (best + ease)))
	return out


# ---------- things worn on the head, in two states (owner, 26 Dec 2026: "items like goggles and hoods need
# two states: up and down") ----------

## The middle of each eye as the figure stands: [left (-x), right (+x)].
static func eye_centres(fig: Node3D) -> Array:
	var l := Vector3.ZERO
	var r := Vector3.ZERO
	var nl := 0
	var nr := 0
	for mi in fig.find_children("eyes", "MeshInstance3D", true, false):
		for q in posed(fig, mi):
			if q.x < 0.0:
				l += q
				nl += 1
			else:
				r += q
				nr += 1
	return [l / maxf(nl, 1), r / maxf(nr, 1)] if nl > 0 and nr > 0 else [Vector3(-0.035, 1.68, -0.08), Vector3(0.035, 1.68, -0.08)]


## The head and hair as they stand: points above the neck.
static func head_points(fig: Node3D) -> PackedVector3Array:
	var key := "head|" + String(fig.get_meta("body", "")) + "|" + String(fig.get_meta("hair_style", "")) + "|" + _key(fig)
	if _cache.has(key):
		return _cache[key]
	var eyes := eye_centres(fig)
	var neck: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.17
	var pts := PackedVector3Array()
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm := String(m.name)
		if m.visible and m.mesh and (nm.begins_with("hair_") or nm == "body"):
			for q in posed(fig, m):
				if q.y > neck and absf(q.x) < 0.3:
					pts.append(q)
	_cache[key] = pts
	return pts


## The hairline at the front: where the hair ends above the middle of the forehead.
static func hairline(fig: Node3D) -> float:
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var best := ey + 0.09
	for mi in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible or (mi as MeshInstance3D).mesh == null:
			continue
		for q in posed(fig, mi):
			if absf(q.x) < 0.025 and q.z < eyes[0].z + 0.03 and q.y > ey + 0.015:
				best = minf(best, q.y)
	return best


## A level ring round the head and hair at height y (front) to y_back, eased out by e.
static func ring_at(fig: Node3D, y: float, y_back: float, n := 24, e := 0.006) -> PackedVector3Array:
	var pts := head_points(fig)
	var cx := 0.0
	var cz := 0.0
	var c := 0
	for q in pts:
		if absf(q.y - (y + y_back) * 0.5) < 0.04:
			cx += q.x
			cz += q.z
			c += 1
	cx /= maxf(c, 1)
	cz /= maxf(c, 1)
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var h := lerpf(y, y_back, (1.0 - cos(a)) * 0.5)
		var d := Vector2(sin(a), -cos(a))
		var best := 0.05
		for q in pts:
			if absf(q.y - h) < 0.012:
				var pr := (q.x - cx) * d.x + (q.z - cz) * d.y
				if pr < 0.13:                         # the head and the hair on it, not a ponytail or locks hanging off it
					best = maxf(best, pr)
		out.append(Vector3(cx + d.x * (best + e), h, cz + d.y * (best + e)))
	return out


## A miner's headlamp (owner, 30 Dec 2026, for Woody, in place of the glowing thread): a strap round the head above
## the brows, on the hair, and the lamp on the forehead, its lens lit warm.
static func headlamp(fig: Node3D, strap := Color("2a2622"), body_col := Color("b08d3a"), lens := Color("ffd890")) -> Node3D:
	var n := Node3D.new()
	n.name = "headlamp"
	var eyes := eye_centres(fig)
	var hc := Vector3((eyes[0].x + eyes[1].x) * 0.5, (eyes[0].y + eyes[1].y) * 0.5 + 0.045, (eyes[0].z + eyes[1].z) * 0.5 + 0.085)
	var heads := PackedVector3Array(skull_points(fig))
	for hm in fig.find_children("garment_hair_*", "MeshInstance3D", true, false):
		if (hm as MeshInstance3D).visible:
			heads.append_array(posed(fig, hm))
	var on_head := func(a: float, y: float) -> Vector3:
		var r := 0.06
		for q in heads:
			if absf(q.y - y) < 0.008:
				var dq := Vector2(q.x - hc.x, q.z - hc.z)
				if absf(wrapf(atan2(dq.x, -dq.y) - a, -PI, PI)) < 0.07 and dq.length() < 0.13:
					r = maxf(r, dq.length())
		return Vector3(hc.x + sin(a) * (r + 0.004), y, hc.z - cos(a) * (r + 0.004))
	var path := PackedVector3Array()
	var NP := 36
	for j in NP + 1:
		var a := TAU * j / NP
		var y := hc.y + 0.006 * cos(a)                       # (a touch higher at the front, as it sits)
		path.append(on_head.call(a, y))
	# (eased round, so no bump of hair puts a kink in it)
	for _p in 3:
		var sm := PackedVector3Array()
		for j in NP + 1:
			var a0 := path[(j + NP - 1) % NP]
			var a1 := path[j % NP]
			var a2 := path[(j + 1) % NP]
			var avg := (a0 + 2.0 * a1 + a2) / 4.0
			var ra := Vector2(a1.x - hc.x, a1.z - hc.z).length()
			var d2 := Vector2(avg.x - hc.x, avg.z - hc.z)
			var rr := maxf(ra, d2.length())
			sm.append(Vector3(hc.x + d2.normalized().x * rr, avg.y, hc.z + d2.normalized().y * rr))
		path = sm
	var band := tube(path, 0.005, strap, 6)
	band.name = "headlamp_band"
	n.add_child(band)
	var front: Vector3 = path[0]
	var lamp := MeshInstance3D.new()
	lamp.name = "headlamp_lamp"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.017
	cm.bottom_radius = 0.019
	cm.height = 0.024
	cm.radial_segments = 20
	lamp.mesh = cm
	lamp.rotation = Vector3(PI / 2, 0, 0)               # (facing forward, -z)
	lamp.position = front + Vector3(0, 0, -0.016)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = body_col
	lm.roughness = 0.6
	lamp.material_override = lm
	n.add_child(lamp)
	var lz := MeshInstance3D.new()
	lz.name = "headlamp_lens"
	var lc := CylinderMesh.new()
	lc.top_radius = 0.013
	lc.bottom_radius = 0.013
	lc.height = 0.002
	lz.mesh = lc
	lz.rotation = Vector3(PI / 2, 0, 0)
	lz.position = front + Vector3(0, 0, -0.0285)
	var em := StandardMaterial3D.new()
	em.albedo_color = lens
	em.emission_enabled = true
	em.emission = lens
	em.emission_energy_multiplier = 1.6
	lz.material_override = em
	n.add_child(lz)
	return n


## An eye patch (owner, 30 Dec 2026): along its top the line of the eyebrow, down its inner side along the bridge of
## the nose, along its bottom the cheekbone, rounder at the outer side; lying on the face over the eye. Its string
## leaves it at both sides, crosses over each temple and runs above the ears to the back of the head, on the hair.
static func eye_patch(fig: Node3D, right: bool, col := Color("111111"), cord := Color("1a1a1a")) -> Node3D:
	var n := Node3D.new()
	n.name = "eye_patch"
	var eyes := eye_centres(fig)
	var eye: Vector3 = eyes[1] if right else eyes[0]
	var other: Vector3 = eyes[0] if right else eyes[1]
	var sx := 1.0 if eye.x > other.x else -1.0             # (outward, toward this side's temple)
	var skull := skull_points(fig)
	var eye_pts := PackedVector3Array()                    # (the eyeball stands out of the face: over it too)
	for em in fig.find_children("eyes", "MeshInstance3D", true, false):
		eye_pts.append_array(posed(fig, em))
	var face_z := func(x: float, y: float) -> float:      # (the face's front at x, y: figures face -z)
		var zf := INF
		for q in skull:
			if absf(q.x - x) < 0.008 and absf(q.y - y) < 0.008:
				zf = minf(zf, q.z)
		for q in eye_pts:
			if absf(q.x - x) < 0.006 and absf(q.y - y) < 0.006:
				zf = minf(zf, q.z)
		return zf
	# its outline round the eye, in metres across (outward +) and up
	var outline := []
	var NO := 32
	for i in NO:
		var t := TAU * i / NO                             # 0 outward, PI/2 up, PI toward the nose
		var c := cos(t)
		var sn := sin(t)
		# (rounder and wider out; by the nose, in to its side: the patch touches the nose from the bridge down,
		# owner 30 Dec 2026 at 20:56)
		var ru := 0.034 if c > 0.0 else maxf(0.022, absf(eye.x - other.x) * 0.5 - 0.005)
		# (lower by the nose, down its side before crossing the cheek, so none of the eye shows: owner, 30 Dec 2026)
		var rv := 0.021 if sn > 0.0 else 0.024 + 0.012 * maxf(0.0, -c)
		var u := c * ru
		var v := sn * rv
		if sn > 0.0:                                      # (the top: the brow's arch, highest a little outside the middle)
			v = sn * rv * (0.85 + 0.25 * exp(-pow((c - 0.25) / 0.6, 2.0)))
		if c < -0.6:                                      # (the inner side: straight down the nose's side, about
			u = -ru * (0.95 + 0.05 * absf(sn))            # 13 mm below the bridge, then across the cheek)
		if sn < 0.0:                                      # (the bottom: down the nose's side about 13 mm below the
			# eye's inner corner, then across to just above the cheekbone's lowest point, lower outward; owner 20:56)
			var e := clampf((c + 1.0) / 1.3, 0.0, 1.0)
			v = -(0.019 + 0.009 * e * e * (3.0 - 2.0 * e)) * pow(-sn, 0.35)
		outline.append(Vector2(u, v))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var RINGS := 8
	var pts := []
	for k in RINGS + 1:
		var f := float(k) / RINGS
		var ring := []
		for i in NO:
			var o: Vector2 = outline[i] * f
			var x := eye.x + sx * o.x
			var y := eye.y + o.y
			var zf: float = face_z.call(x, y)
			if zf == INF:
				zf = eye.z - 0.012
			# (its rim down on the skin all round, so no eye shows under its edge from any side: 30 Dec 2026, the
			# inner corner had shown at an angle; its middle standing off over the eyeball)
			ring.append(Vector3(x, y, zf - lerpf(0.0065, 0.0012, pow(f, 3.0))))
		pts.append(ring)
	# (eased round each ring, never in toward the face: the face sampled point by point had left its edge jagged)
	# (and across the rings, from the middle out, as smooth cloth stretched over the eye, not every bump of the
	# face under it; 30 Dec 2026)
	for _pass in 4:
		for k in range(1, RINGS):
			for i in NO:
				var p: Vector3 = pts[k][i]
				p.z = minf(p.z, (pts[k - 1][i].z + 2.0 * p.z + pts[k + 1][i].z) / 4.0)
				pts[k][i] = p
	for k in range(1, RINGS + 1):
		for _pass in 4:
			var zs := []
			for i in NO:
				zs.append(minf((pts[k][(i + NO - 1) % NO].z + 2.0 * pts[k][i].z + pts[k][(i + 1) % NO].z) / 4.0, pts[k][i].z))
			for i in NO:
				var p: Vector3 = pts[k][i]
				p.z = zs[i]
				pts[k][i] = p
	for k in RINGS:
		for i in NO:
			var a: Vector3 = pts[k][i]
			var b: Vector3 = pts[k][(i + 1) % NO]
			var c2: Vector3 = pts[k + 1][(i + 1) % NO]
			var d: Vector3 = pts[k + 1][i]
			for p in [a, b, c2, a, c2, d]:
				st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "eye_patch_cloth"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	n.add_child(mi)
	# the string: from the patch's outer side over this temple, and from its inner side up across the brow over the
	# other temple; both above the ears to the back of the head, lying on the hair
	var heads := PackedVector3Array(skull)
	for hm in fig.find_children("garment_hair_*", "MeshInstance3D", true, false):
		heads.append_array(posed(fig, hm))
	# (over the beard and every lock on the head too: under them, the strings had shown only in fragments)
	for hm in fig.find_children("*", "MeshInstance3D", true, false):
		var nm := String(hm.name).to_lower()
		if ("beard" in nm or "brow" in nm or "lock" in nm) and (hm as MeshInstance3D).is_visible_in_tree():
			heads.append_array(posed(fig, hm))
	var hc := Vector3((eyes[0].x + eyes[1].x) * 0.5, (eyes[0].y + eyes[1].y) * 0.5, (eyes[0].z + eyes[1].z) * 0.5 + 0.085)
	var on_head := func(a: float, y: float) -> Vector3:   # (a: 0 the front, + toward +x)
		var r := 0.06
		for q in heads:
			if absf(q.y - y) < 0.011:
				var dq := Vector2(q.x - hc.x, q.z - hc.z)
				var aq := atan2(dq.x, -dq.y)
				if absf(wrapf(aq - a, -PI, PI)) < 0.09:
					r = maxf(r, dq.length())
		return Vector3(hc.x + sin(a) * (r + 0.0045), y, hc.z - cos(a) * (r + 0.0045))
	var a_eye := atan2(eye.x - hc.x, -(eye.z - hc.z))
	var y0 := eye.y + 0.012
	# (two strings, one over each ear, resting on it as a string would, meeting at the back of the head on its centre,
	# tied there in a small bow with its ends hanging; owner, 31 Dec 2026 at 11:12)
	var a_back := PI if sx > 0 else -PI                  # (the back, reached round this side or the other)
	var y_ear := eye.y + 0.013                            # (the top of the ear, where it meets the head)
	var y_tie := eye.y + 0.024                            # (above a ponytail's root, below the hat's brim: seen)
	var tie := Vector3.ZERO
	for side in [1.0, -1.0]:
		var path := PackedVector3Array()
		var start: Vector3 = pts[RINGS][0] if side > 0 else pts[RINGS][int(NO * 0.4)]
		path.append(start)
		# (outer: back along the temple to this ear; inner: up across the forehead above the other brow to that ear)
		var a_from := a_eye + sx * (0.32 if side > 0 else -0.25)
		var a_ear := sx * PI * 0.5 if side > 0 else -sx * PI * 0.5
		var a_end := sx * PI if side > 0 else -sx * PI
		var NP := 24
		for j in range(1, NP + 1):
			var t := float(j) / NP
			var a: float
			var y: float
			if t < 0.5:                                  # (to the ear)
				var u := t / 0.5
				a = lerpf(a_from, a_ear, u)
				if side > 0:
					y = lerpf(start.y, y_ear, _ease_in_out(u))
				else:
					y = lerpf(start.y, y_ear, _ease_in_out(u)) + 0.026 * sin(PI * u)
			else:                                        # (over the ear and round the back to the tie)
				var u := (t - 0.5) / 0.5
				a = lerpf(a_ear, a_end, u)
				y = lerpf(y_ear, y_tie, _ease_in_out(u)) + 0.004 * sin(PI * u)
			path.append(on_head.call(a, y))
		tie = path[path.size() - 1]
		var tb := tube(path, 0.0022, cord, 5)
		tb.name = "eye_patch_cord"
		n.add_child(tb)
	# the bow at the back: a small knot, two loops and two ends hanging down; out over a ponytail's root, which had
	# hidden it, the strings' last stretch reaching it there
	var outv := Vector3(tie.x - hc.x, 0.0, tie.z - hc.z).normalized()
	var r_pt := Vector2(tie.x - hc.x, tie.z - hc.z).length()
	for q in heads:
		if q.y > y_tie - 0.05 and q.y < y_tie + 0.004:
			var dq := Vector2(q.x - hc.x, q.z - hc.z)
			if dq.normalized().dot(Vector2(outv.x, outv.z)) > 0.985:
				r_pt = maxf(r_pt, dq.length() + 0.004)
	var tie_out := Vector3(hc.x + outv.x * r_pt, y_tie, hc.z + outv.z * r_pt)
	if tie_out.distance_to(tie) > 0.002:
		for c_ in n.get_children():
			if c_.name.begins_with("eye_patch_cord"):
				pass
		var bridge := tube(PackedVector3Array([tie + sidev_of(outv) * 0.012, tie_out]), 0.0022, cord, 5)
		bridge.name = "eye_patch_cord"
		n.add_child(bridge)
		var bridge2 := tube(PackedVector3Array([tie - sidev_of(outv) * 0.012, tie_out]), 0.0022, cord, 5)
		bridge2.name = "eye_patch_cord"
		n.add_child(bridge2)
		tie = tie_out
	var sidev := Vector3.UP.cross(outv).normalized()
	var knot := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.0042
	km.height = 0.0075
	knot.mesh = km
	var kmat := StandardMaterial3D.new()
	kmat.albedo_color = cord
	kmat.roughness = 0.8
	knot.material_override = kmat
	knot.position = tie + outv * 0.002
	knot.name = "eye_patch_tie"
	n.add_child(knot)
	for sd in [1.0, -1.0]:
		var lp := PackedVector3Array()
		for k in 13:                                    # (a loop out to the side, drooping)
			var th := TAU * k / 12.0
			var q: Vector3 = tie + outv * (0.003 + 0.003 * sin(th)) + sidev * (sd * 0.012 * (1.0 - cos(th)) * 0.5 * 2.0) \
				+ Vector3.UP * (-0.005 * (1.0 - cos(th)) * 0.5 + 0.0045 * sin(th))
			lp.append(q)
		var lt := tube(lp, 0.0018, cord, 5)
		lt.name = "eye_patch_tie"
		n.add_child(lt)
		var ep := PackedVector3Array()                  # (an end hanging down)
		for k in 7:
			var t := k / 6.0
			ep.append(tie + outv * (0.004 + 0.003 * t) + sidev * (sd * (0.002 + 0.006 * t)) + Vector3.DOWN * (0.04 * t))
		var et := tube(ep, 0.0018, cord, 5)
		et.name = "eye_patch_tie"
		n.add_child(et)
	return n


static func sidev_of(outv: Vector3) -> Vector3:
	return Vector3.UP.cross(outv).normalized()


static func _ease_in_out(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## The skull as it stands: the body's head points only (no hair), for things worn on the head itself.
static func skull_points(fig: Node3D) -> PackedVector3Array:
	var key := "skull|" + String(fig.get_meta("body", "")) + "|" + _key(fig)
	if _cache.has(key):
		return _cache[key]
	var eyes := eye_centres(fig)
	var neck: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.12
	var pts := PackedVector3Array()
	for mi in fig.find_children("body", "MeshInstance3D", true, false):
		for q in posed(fig, mi):
			if q.y > neck and absf(q.x) < 0.14:
				pts.append(q)
	_cache[key] = pts
	return pts


## Goggles (owner, 26 Dec 2026): in front of the eyes, the cups covering from just below the brows to the
## cheekbones; or up on the hair just above the hairline. The band runs from each cup just above the ear and
## round the back of the head on the head itself: over the base layer of hair, under a ponytail or bun, never
## round the hairstyle.
static func goggles(fig: Node3D, up: bool, frame := Color("2a2a2a"), glass := Color("6ab0c8")) -> Node3D:
	var n := Node3D.new()
	n.name = "goggles"
	n.set_meta("up", up)
	# all of it worked out in the head's own frame (owner, 30 Dec 2026: they sat cocked to one side): across from
	# eye to eye as the head is turned and tipped in the idle, up the head, and back; placed in it at the end
	var eyes_f := eye_centres(fig)
	var em: Vector3 = (eyes_f[0] + eyes_f[1]) * 0.5
	var rx: Vector3 = (eyes_f[1] - eyes_f[0]).normalized()
	var uy := (Vector3.UP - rx * Vector3.UP.dot(rx)).normalized()
	var bz_ := rx.cross(uy).normalized()
	var HT := Transform3D(Basis(rx, uy, bz_), Vector3(0, em.y, 0) + rx * em.dot(rx) * 0.0 + Vector3(em.x, 0, em.z))
	HT = Transform3D(Basis(rx, uy, bz_), em - Basis(rx, uy, bz_) * Vector3(0, em.y, 0))
	var HI := HT.affine_inverse()
	var eyes: Array = [HI * eyes_f[0], HI * eyes_f[1]]
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var front_z := 0.0                                   # the eyes' front
	for mi in fig.find_children("eyes", "MeshInstance3D", true, false):
		for q in posed(fig, mi):
			front_z = minf(front_z, (HI * q).z)
	# the cups: bigger than the eyeballs, covering from just below the brows to the cheekbones, their lenses in
	# the plane through the brows and cheekbones (the face's own tilt), in front of the eyes, the nose and the
	# bridge of the nose (owner, 26 Dec 2026)
	var skull := PackedVector3Array()
	for q in skull_points(fig):
		skull.append(HI * q)
	var front_of := func(x0: float, y0: float, w: float) -> float:
		var z := INF
		for q in skull:
			if absf(q.x - x0) < w and absf(q.y - y0) < 0.006:
				z = minf(z, q.z)
		return z if z < INF else front_z
	var cy := ey - 0.003
	var brow_z: float = front_of.call(eyes[1].x, ey + 0.022, 0.012)
	var cheek_z: float = front_of.call(eyes[1].x, ey - 0.028, 0.012)
	var tilt := atan2(cheek_z - brow_z, 0.05)            # >0: the brows stand further forward than the cheeks
	var nose_z: float = front_of.call(0.0, ey - 0.002, 0.01)
	var cz: float = minf(minf(brow_z, cheek_z), front_z) - 0.012
	var up_n := Vector3(0, 0, -1)
	var hp := PackedVector3Array()
	if up:
		for q in head_points(fig):
			hp.append(HI * q)
	var head_front := func(x0: float, y0: float) -> float:
		var z := INF
		for q in hp:
			if absf(q.x - x0) < 0.012 and absf(q.y - y0) < 0.006:
				z = minf(z, q.z)
		return z if z < INF else front_z
	if up:
		# resting on the head (owner, 27 Dec 2026): the cups' back edges on it, the lenses facing out along the
		# head's own slope where they sit, not pitched up off it
		cy = (HI * Vector3(em.x, hairline(fig), em.z)).y + 0.024
		var x0: float = eyes[1].x * 1.08
		var z1: float = head_front.call(x0, cy - 0.015)
		var z2: float = head_front.call(x0, cy + 0.015)
		up_n = Vector3(0, z2 - z1, -0.03).normalized()
		cz = head_front.call(x0, cy)
	var cups: Array[Vector3] = []
	for e in eyes:
		var c := Vector3(e.x * 1.08, cy, cz)
		if up:
			var zs: float = head_front.call(e.x * 1.08, cy)
			c = Vector3(e.x * 1.08, cy, zs) + up_n * 0.011
		cups.append(c)
		if up:
			var cup := A_cyl(0.026, 0.018, frame)
			cup.rotation = Vector3(atan2(up_n.z, up_n.y), 0, 0)
			cup.position = c
			n.add_child(cup)
			var g := A_cyl(0.021, 0.004, glass)
			g.rotation = cup.rotation
			g.position = c + up_n * 0.009
			n.add_child(g)
			continue
		# down: the cup's wall runs from the lens back to the face all round, closing on the eye socket, so no
		# eye shows from the side (owner, 26 Dec 2026: "that is glasses")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring_f: Array[Vector3] = []
		var ring_b: Array[Vector3] = []
		var R := 0.026
		for i in 20:
			var a := TAU * i / 20
			var ox := cos(a) * R
			var oy := sin(a) * R
			var zf := cz - oy * tan(tilt)                 # the lens plane follows the face's tilt
			ring_f.append(Vector3(c.x + ox, c.y + oy, zf))
			ring_b.append(Vector3(c.x + ox, c.y + oy, front_of.call(c.x + ox, c.y + oy, 0.006) + 0.002))
		for i in 20:
			var j := (i + 1) % 20
			for v in [ring_f[i], ring_b[i], ring_f[j], ring_f[j], ring_b[i], ring_b[j]]:
				st.add_vertex(v)
		st.generate_normals()
		var wall := MeshInstance3D.new()
		wall.name = "cup"
		wall.mesh = st.commit()
		var wm := StandardMaterial3D.new()
		wm.albedo_color = frame
		wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		wall.material_override = wm
		wall.set_meta("cup_centre", c)
		n.add_child(wall)
		var rim := PackedVector3Array(ring_f)
		rim.append(ring_f[0])
		n.add_child(tube(rim, 0.004, frame))
		var g2 := A_cyl(0.024, 0.003, glass)
		g2.rotation = Vector3(PI * 0.5 - tilt, 0, 0)
		g2.position = c
		n.add_child(g2)
	# the bridge rests on the bridge of the nose
	var bz := nose_z - 0.003 if not up else cz
	var bridge := PackedVector3Array([cups[0] + Vector3(0.024, 0.004, 0), Vector3(0, cy + 0.008, bz), cups[1] - Vector3(0.024, -0.004, 0)])
	n.add_child(tube(bridge, 0.0045, frame))
	# the band: from the outer edge of each cup, just above the ears, round the back on the head: a smooth oval
	# fitted to the skull above the ears (not the ears, not the hairstyle), over the base layer of hair
	var hb := ey + 0.045 if not up else cy
	# in the head's own frame (the idle turns the head a little): across from eye to eye, and back
	var right: Vector3 = (eyes[1] - eyes[0])
	right.y = 0.0
	right = right.normalized()
	var back := right.cross(Vector3.UP).normalized()                 # +z when the head faces -z
	var c := Vector3.ZERO
	var nc := 0
	for q in skull:
		if absf(q.y - hb) < 0.015:
			c += q
			nc += 1
	c = c / maxf(nc, 1)
	# the head's own radius in each direction round (the points nearest that direction, not the farthest
	# reach, which held the band off the back of the head), smoothed, without the ears
	var bins := 48
	var rad := PackedFloat32Array()
	rad.resize(bins)
	rad.fill(0.0)
	for q in skull:
		if absf(q.y - hb) < 0.012:
			var lx := (q - c).dot(right)
			var lz := (q - c).dot(back)
			if absf(lx) > 0.085:
				continue
			var k := int(fposmod(atan2(lx, -lz) / TAU * bins, bins))
			rad[k] = maxf(rad[k], Vector2(lx, lz).length())
	for _pass in 2:
		var sm := rad.duplicate()
		for k in bins:
			var vals := [rad[(k + bins - 1) % bins], rad[k], rad[(k + 1) % bins]]
			var tot := 0.0
			var cnt := 0
			for v in vals:
				if v > 0.0:
					tot += v
					cnt += 1
			sm[k] = tot / cnt if cnt > 0 else 0.0
		rad = sm
	var zc := 0.0
	var ra := 0.0
	var rb := 0.0
	var oval := func(a: float, h: float) -> Vector3:
		var r: float = rad[int(fposmod(a / TAU * bins, bins))]
		if r <= 0.0:
			r = 0.08
		var p := c + right * (sin(a) * (r + 0.012)) + back * (-cos(a) * (r + 0.012))
		p.y = h
		return p
	var band := PackedVector3Array()
	band.append(cups[1] + right * 0.025 + back * 0.006)
	var a0 := atan2((cups[1] - c).dot(right) + 0.026, -(cups[1] - c).dot(back))
	var steps := 30
	for i in steps + 1:
		var a := lerpf(a0, PI, float(i) / steps)
		band.append(oval.call(a, lerpf(cy, hb, minf(float(i) / (steps * 0.3), 1.0))))
	var a1 := atan2(-(cups[0] - c).dot(right) + 0.026, -(cups[0] - c).dot(back))
	for i in range(steps - 1, -1, -1):
		var a := lerpf(a1, PI, float(i) / steps)
		band.append(oval.call(-a, lerpf(cy, hb, minf(float(i) / (steps * 0.3), 1.0))))
	band.append(cups[0] - right * 0.025 + back * 0.006)
	n.add_child(tube(band, 0.0045, frame))
	n.transform = HT
	return n


static func rod_between(a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	return tube(PackedVector3Array([a, b]), r, c)


static func A_cyl(r: float, h: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = m
	return mi


## A hood up: over the head and hair close to them, its edge above the forehead with a little hair showing,
## open round the face, down to the neck.
static func hood_up(fig: Node3D, col: Color, ease := 0.012) -> MeshInstance3D:
	# (owner, 27 Dec 2026) round over the top and back of the head; in front a teardrop opening, round over the
	# forehead, down the sides of the face, its two edges joining where the sternum starts: the sweater's only V.
	# Below the head it comes down over the neck and out onto the shoulders, lying on them, so hood and sweater
	# are one item, one layer
	var pts := head_points(fig)
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var top := -INF
	for q in pts:
		top = maxf(top, q.y)
	var low_pts := PackedVector3Array()
	for q in body_points(fig):                            # (not the arms: they made the hood hang in sheets)
		if q.y < ey - 0.06 and q.y > ey - 0.34 and absf(q.x) < 0.2:
			low_pts.append(q)
	var edge := hairline(fig) + 0.018                     # a band of hair shows under the hood's front edge
	var y_s := ey - 0.245                                 # where the opening's edges join, at the top of the sternum
	var bottom := ey - 0.275                              # out on the shoulders
	var rows := 40
	var cols := 64
	var cx := 0.0
	var cz := 0.0
	var c := 0
	for q in pts:
		if q.y > ey:
			cx += q.x
			cz += q.z
			c += 1
	cx /= maxf(c, 1)
	cz /= maxf(c, 1)
	var grid := []
	for i in rows + 1:
		var y := lerpf(top + ease, bottom, float(i) / rows)
		var src := pts if y > ey - 0.1 else low_pts
		var flat := PackedVector2Array()
		for q in src:
			if absf(q.y - y) < 0.012:
				flat.append(Vector2(q.x - cx, q.z - cz))
		var rr := hull_radii(flat, cols)
		var e := lerpf(ease, 0.004, clampf((ey - 0.1 - y) / 0.15, 0.0, 1.0))
		var row := []
		for k in cols:
			var a := TAU * k / cols
			var d := Vector2(sin(a), -cos(a))
			var best: float = 0.0 if i == 0 else rr[k]
			row.append(Vector3(cx + d.x * (best + e), y, cz + d.y * (best + e)))
		grid.append(row)
	# smooth each ring a little, so the hull's corners don't show as steps
	for i in range(1, rows + 1):
		var row: Array = grid[i]
		var sm := []
		for k in cols:
			sm.append((row[(k - 1 + cols) % cols] + row[k] * 2.0 + row[(k + 1) % cols]) * 0.25)
		grid[i] = sm
	var hw_at := func(y: float) -> float:
		if y >= edge or y <= y_s:
			return -1.0
		var u := (edge - y) / (edge - y_s)
		return 1.3 * sqrt(maxf(0.0, 1.0 - pow((0.3 - u) / 0.3, 2.0))) if u < 0.3 else 1.3 * (1.0 - (u - 0.3) / 0.7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows:
		for k in cols:
			var a := absf(wrapf(TAU * (k + 0.5) / cols, -PI, PI))
			var y: float = ((grid[i][k] as Vector3).y + (grid[i + 1][k] as Vector3).y) * 0.5
			if a < hw_at.call(y):
				continue
			var k2 := (k + 1) % cols
			for v in [grid[i][k], grid[i][k2], grid[i + 1][k], grid[i][k2], grid[i + 1][k2], grid[i + 1][k]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "hood"
	mi.mesh = st.commit()
	mi.set_meta("skin_to_body", true)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


## The distance from (0, 0) to the convex outline of these points in each of the ROUND directions (0 in front, -z).
static func hull_radii(flat: PackedVector2Array, n := ROUND) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(n)
	r.fill(0.08)
	if flat.size() < 3:
		return r
	var hull := Geometry2D.convex_hull(flat)
	for k in n:
		var a := TAU * k / n
		var d := Vector2(sin(a), -cos(a))
		var best := -1.0
		for i in hull.size():
			var p0: Vector2 = hull[i]
			var e: Vector2 = hull[(i + 1) % hull.size()] - p0
			var den := d.x * e.y - d.y * e.x
			if absf(den) < 1e-9:
				continue
			var t := (p0.x * e.y - p0.y * e.x) / den
			var u := (p0.x * d.y - p0.y * d.x) / den
			if u >= -1e-6 and u <= 1.0 + 1e-6 and t > best:
				best = t
		if best <= 0.0:
			for q in flat:
				best = maxf(best, q.x * d.x + q.y * d.y)
		r[k] = best
	return r


## A hood down: draped on the upper back below the neck, folded.
static func hood_down(fig: Node3D, col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "hood"
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var y0 := ey - 0.2
	# within the body's outline (it showed past the shoulder in the three-quarter view)
	n.add_child(skirt(fig, y0, y0 - 0.2, col, 0.004, 0.008, INF, INF, 1.2, PI))
	var rim := skirt(fig, y0, y0 - 0.2, col.darkened(0.12), 0.004, 0.013, y0 - 0.005, y0 - 0.03, 1.25, PI)
	n.add_child(rim)
	return n


# ---------- worn things follow the body (owner, 26 Dec 2026: the goggles "can't find where they need to be"):
# each piece is built against the idle's first frame, then attached to the bone it sits on, so the head's and
# the hips' movement carries it instead of leaving it behind ----------

## Attach every piece of the figure's town kit to its bone: things on the head to the head, things on the chest
## to the upper spine, things at the waist and below to the pelvis.
static func bind_kit(fig: Node3D) -> void:
	var skel := fig.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	_idle_pose(fig, skel)
	var ts := Transform3D()
	var node: Node = skel
	while node != null and node != fig:
		if node is Node3D:
			ts = (node as Node3D).transform * ts
		node = node.get_parent()
	var eyes := eye_centres(fig)
	var neck_y: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.12
	# garments as layers, in the colours the colour rule has settled on (the top's paint colour, now its own)
	for g in fig.get_meta("layers", []):
		var bmi := fig.find_child("body", true, false) as MeshInstance3D
		var bsm := bmi.get_surface_override_material(0) as ShaderMaterial if bmi else null
		if bsm:
			layer_shell(fig, String(g), bsm.get_shader_parameter(LAYER_COL.get(String(g), "top_col")), "base")
	# garments built in Blender as single sewn pieces, in the colour the colour rule gave their stand-in (after the
	# base layers: they go on over them)
	for kit in fig.get_children():
		if not String(kit.name).ends_with("Kit"):
			continue
		for c in kit.get_children():
			if c is MeshInstance3D and c.has_meta("kit_garment") and (c as MeshInstance3D).material_override is BaseMaterial3D:
				var gcol: Color = ((c as MeshInstance3D).material_override as BaseMaterial3D).albedo_color
				if c.has_meta("kit_colour") and String(c.get_meta("kit_colour")) == "hair":
					# a hairstyle as its own layer (owner, 28 Dec 2026): in the hair's colour, in place of the
					# kit's own mesh of that style
					var st := String(fig.get_meta("hair_style", ""))
					for hm in fig.find_children("hair_%s_*" % st, "MeshInstance3D", true, false):
						var hmi := hm as MeshInstance3D
						if not hmi.visible:                     # (only the style worn: "straight" also finds
							continue                            # "straight_framed")
						var om := hmi.get_surface_override_material(0) as BaseMaterial3D
						if om:
							gcol = om.albedo_color
						hmi.visible = false
						hmi.set_meta("as_layer", true)
				elif c.has_meta("kit_colour") and String(c.get_meta("kit_colour")).begins_with("#"):
					gcol = Color(String(c.get_meta("kit_colour")))   # (a colour of its own: a sash, an apron)
				elif c.has_meta("kit_colour"):                # (in the colour the colour rule gave that part)
					var bmi2 := fig.find_child("body", true, false) as MeshInstance3D
					var bsm2 := bmi2.get_surface_override_material(0) as ShaderMaterial if bmi2 else null
					var kc := String(c.get_meta("kit_colour")).split(":")
					if bsm2:
						gcol = bsm2.get_shader_parameter(kc[0])
						if kc.size() > 1:                     # (a shade of it: a kuspuk's trim)
							gcol = gcol.darkened(0.35) if kc[1] == "dark" else gcol.lightened(0.25)
				kit_garment(fig, String(c.get_meta("kit_garment")), gcol)
				(c as Node3D).visible = false
	hat_press_layers(fig)
	# (things fitted over the hair and clothes once they're on: an eye patch's strings, a headlamp; made at dressing,
	# before the hair was built, they had lain on the bare skull, under it; 31 Dec 2026)
	if fig.has_meta("after_kit"):
		for cb in fig.get_meta("after_kit"):
			(cb as Callable).call()
		fig.remove_meta("after_kit")
	# a long coat: its skirts open in front, and its body and sleeves as shells over the body, in the colour its
	# skirts were given (after the colour rule has run)
	for kit in fig.get_children():
		if not String(kit.name).ends_with("Kit"):
			continue
		for c in kit.get_children():
			if c is MeshInstance3D and c.has_meta("open_front") and (c as MeshInstance3D).material_override is BaseMaterial3D:
				var col := ((c as MeshInstance3D).material_override as BaseMaterial3D).albedo_color
				open_front(c as MeshInstance3D, col, fig)
				if fig.has_meta("coat_shell"):
					# its body and sleeves the outer layer, over the Henley and trousers; the cuffs above that
					# its collar in the colour its skirts were given
					for cc in fig.find_children("collar*", "MeshInstance3D", true, false):
						if cc.has_meta("coat_collar") and cc.material_override is ShaderMaterial:
							(cc.material_override as ShaderMaterial).set_shader_parameter("albedo", col)
					var cl := layer_shell(fig, "coat", col, "outer")
					if cl:
						cl.set_meta("coat", true)
					coat_shell(fig, col)
	for kit in fig.get_children():
		if not String(kit.name).ends_with("Kit"):
			continue
		for c in kit.get_children():
			if not (c is Node3D):
				continue
			# held outside the layer beneath (a backstop): no point of it closer to the body than that layer's
			# gap plus its own (the coat collar's loose edge sank into the shoulder, owner 27 Dec 2026)
			if c is MeshInstance3D and c.has_meta("backstop"):
				backstop(fig, c as MeshInstance3D, (kit as Node3D).transform * (c as Node3D).transform, float(c.get_meta("backstop")))
			# garments on the body move with the skin under them, sharing its bone weights (owner, 27 Dec 2026:
			# "the hair and shirt tied to the same locations"), not carried rigidly by one bone
			if c is MeshInstance3D and (String(c.name) == "fitted" or c.has_meta("skin_to_body")):
				var sk_mi := skin_to_body(fig, c as MeshInstance3D, (kit as Node3D).transform * (c as Node3D).transform, String(c.name) == "fitted")
				if sk_mi:
					kit.remove_child(c)
					c.queue_free()
					continue
			var cy := _centre_y(c as Node3D)
			var bone := "Head" if cy > neck_y else ("spine_03" if cy > 1.2 else "pelvis")
			# things round the neck itself (collar beads) move with the neck, not the chest below it
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is SphereMesh and cy < neck_y and cy > neck_y - 0.1:
				bone = "neck_01"
			var bi := _find_bone(skel, bone)
			if bi < 0:
				continue
			var ba := skel.get_node_or_null("Wear_" + bone) as BoneAttachment3D
			if ba == null:
				ba = BoneAttachment3D.new()
				ba.name = "Wear_" + bone
				ba.bone_name = skel.get_bone_name(bi)
				skel.add_child(ba)
			var in_fig := (kit as Node3D).transform * (c as Node3D).transform
			kit.remove_child(c)
			ba.add_child(c)
			(c as Node3D).transform = _gp(skel, bi).affine_inverse() * ts.affine_inverse() * in_fig


## GARMENTS AS LAYERS (owner, 27 Dec 2026). Slots from the skin out: base (shirt, trousers), mid (sweater,
## waistcoat), outer (coat), then accessories. A garment fitting the body is a shell over the layer beneath, made
## from the body's own surface pushed out by `gap` (about 3 mm a layer), with the body's own bone weights, so it
## moves exactly with it; its edges come from its map. Where it fully covers the body the body isn't drawn, so
## nothing beneath can show through. Added beside the body; returns it.
const LAYER_GAP := {"base": 0.003, "mid": 0.006, "outer": 0.013}
## within the base slot, garments that lie over another (an untucked shirt over the trousers' waistband) sit a
## little further out
const OVER := {"henley": 0.002}
## the colour each garment takes from the body's colour rule
const LAYER_COL := {"henley": "top_col", "trousers": "trouser_col"}
## Points within 2.5 mm of each other moved together, with one normal (the body is stitched from parts whose
## points along the seams aren't quite on top of each other, each with its own normal: pushed out apart, they
## opened a dotted crack where the sleeves meet the body). Changes v; returns the normals.
static func welded_normals(v: PackedVector3Array, nrm: PackedVector3Array, rep := PackedInt32Array()) -> PackedVector3Array:
	var cell := 0.0001          # (only true copies: moving near points together pulled the shell in at the seams)
	var grid := {}
	for i in v.size():
		var key := Vector3i((v[i] / cell).floor())
		if not grid.has(key):
			grid[key] = PackedInt32Array()
		grid[key].append(i)
	var out := PackedVector3Array()
	out.resize(v.size())
	var moved := PackedVector3Array()
	moved.resize(v.size())
	for i in v.size():
		var k := Vector3i((v[i] / cell).floor())
		var sp := Vector3.ZERO
		var sn := Vector3.ZERO
		var cnt := 0
		var first := i
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var g = grid.get(k + Vector3i(dx, dy, dz))
					if g == null:
						continue
					for j in g:
						if v[j].distance_to(v[i]) < cell:
							first = mini(first, j)
							sp += v[j]
							sn += nrm[j]
							cnt += 1
		moved[i] = sp / cnt
		out[i] = sn.normalized()
		if rep.size() == v.size():
			rep[i] = first
	for i in v.size():
		v[i] = moved[i]
	return out


static func layer_shell(fig: Node3D, garment: String, col: Color, slot := "base") -> MeshInstance3D:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/garment_%s_%s.png" % [garment, String(fig.get_meta("body", "f_medium"))]
	if body == null or body.skin == null or not ResourceLoader.exists(path):
		return null
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var gap: float = LAYER_GAP.get(slot, 0.003) + OVER.get(garment, 0.0)
	# one normal for every copy of a point (the body's points are doubled along its UV seams, with their own
	# normals: pushed out apart, they opened a dotted crack where the sleeves meet the body)
	var rep := PackedInt32Array()
	rep.resize(v.size())
	var nrm2 := welded_normals(v, nrm, rep)
	for i in v.size():
		v[i] += nrm2[i] * gap
	# and one set of bone weights, so the copies don't part when the body moves
	var bones = arr[Mesh.ARRAY_BONES]
	var wts = arr[Mesh.ARRAY_WEIGHTS]
	if bones != null and wts != null:
		var per: int = bones.size() / v.size()
		for i in v.size():
			if rep[i] != i:
				for b in per:
					bones[i * per + b] = bones[rep[i] * per + b]
					wts[i * per + b] = wts[rep[i] * per + b]
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = wts
	arr[Mesh.ARRAY_VERTEX] = v
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, body.mesh.surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var mi := MeshInstance3D.new()
	mi.name = "layer_" + garment
	mi.mesh = am
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/garment_layer.gdshader")
	var tex: Texture2D = load(path)
	sm.set_shader_parameter("garment_tex", tex)
	sm.set_shader_parameter("col", col)
	mi.material_override = sm
	mi.skin = body.skin
	body.get_parent().add_child(mi)
	mi.skeleton = mi.get_path_to(body.get_node(body.skeleton))
	mi.set_meta("layer", slot)
	mi.set_meta("garment_gap", gap)
	# what's beneath not drawn where it's covered: the layers already on, or the body itself
	var bsm := body.get_surface_override_material(0) as ShaderMaterial
	if slot != "base":
		var hid := false
		for o in body.get_parent().get_children():
			if o != mi and String(o.name).begins_with("layer_") and o.material_override is ShaderMaterial:
				(o.material_override as ShaderMaterial).set_shader_parameter("hide_tex", tex)
				(o.material_override as ShaderMaterial).set_shader_parameter("hide_on", 1.0)
				hid = true
		if hid or bsm == null or float(bsm.get_shader_parameter("hide_on")) > 0.5:
			return mi
	if bsm:
		var second := garment == "trousers"
		bsm.set_shader_parameter("hide_tex2" if second else "hide_tex", tex)
		bsm.set_shader_parameter("hide_on2" if second else "hide_on", 1.0)
		bsm.set_shader_parameter("trousers_off" if second else "top_off", 1.0)
	return mi


## A garment built in Blender as one sewn piece (owner, 27 Dec 2026: RULES "How garments are built"), put on the
## body: its points carry the body's bone names and weights, bound here to the body's own skin, so it moves with it.
## The game doesn't build or place any of its parts. Added beside the body; returns it.
static func kit_garment(fig: Node3D, garment: String, col: Color) -> MeshInstance3D:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/garment_%s_%s.json" % [garment, String(fig.get_meta("body", "f_medium"))]
	if body == null or body.skin == null or not FileAccess.file_exists(path):
		return null
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var skel := body.get_node(body.skeleton) as Skeleton3D
	var bind := {}
	for j in body.skin.get_bind_count():
		var nm := String(body.skin.get_bind_name(j))
		if nm == "" and body.skin.get_bind_bone(j) >= 0:
			nm = skel.get_bone_name(body.skin.get_bind_bone(j))
		bind[nm] = j
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uvs := PackedVector2Array()
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	var uv2s := PackedVector2Array()
	for i in d.vertex.size():
		var p: Array = d.vertex[i]
		v.append(Vector3(p[0], p[1], p[2]))
		var q: Array = d.normal[i]
		nr.append(Vector3(q[0], q[1], q[2]))
		# (alpha: whether it takes the collar's shadow map: the sweater does, its fold and curls don't)
		cl.append(Color(float(d.shade[i]), float(d.crease[i]), float(d.inside[i]) if d.has("inside") else 0.72,
				float(d.shadowed[i]) if d.has("shadowed") else 1.0))
		uvs.append(Vector2(d.uv[i][0], d.uv[i][1]) if d.has("uv") else Vector2.ZERO)
		if d.has("rib"):                                  # (where it's ribbed: its place round, and a flag)
			uv2s.append(Vector2(d.rib[i][0], d.rib[i][1]))
		for k in 4:
			bo.append(int(bind.get(String(d.bones[i][k]), 0)))
			we.append(float(d.weights[i][k]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if uv2s.size() == v.size():
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(d.index)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "garment_" + garment
	mi.mesh = am
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/garment_mesh.gdshader")
	sm.set_shader_parameter("col", col)
	mi.material_override = sm
	mi.skin = body.skin
	body.get_parent().add_child(mi)
	mi.transform = body.transform
	mi.skeleton = mi.get_path_to(skel)
	mi.set_meta("layer", "outer")
	mi.set_meta("garment_gap", 0.013)
	mi.set_meta("tips", d.get("tips", []))
	# its approved map: its drawn detail, and where it covers the body (which then isn't drawn, and no longer has
	# that garment painted on)
	if d.has("map"):
		var mp := "res://assets/people/kit/%s_%s.png" % [String(d.map), String(fig.get_meta("body", "f_medium"))]
		if ResourceLoader.exists(mp):
			var mtex: Texture2D = load(mp)
			sm.set_shader_parameter("detail_tex", mtex)
			sm.set_shader_parameter("detail_on", 1.0)
			sm.set_shader_parameter("detail_plain", float(d.get("plain", 0.64)))
			var bsm := body.get_surface_override_material(0) as ShaderMaterial
			if String(d.get("hides", "")) == "none":       # (a piece standing off the clothes: hides nothing)
				bsm = null
			if bsm:
				# (trousers and boots: the body's second hidden part; the shirt's the first)
				var hd := String(d.get("hides", ""))
				# (each part's own slot: the top's, the trousers', the boots'; a boot over painted trousers shares
				# the trousers' slot as before)
				var slot := "" if hd == "top" or hd == "" else ("2" if hd == "trousers" else "3")
				if hd == "boots" and (0.0 if bsm.get_shader_parameter("hide_on2") == null else float(bsm.get_shader_parameter("hide_on2"))) < 0.5 and not fig.has_meta("sewn_trousers"):
					slot = "2"
				# (several garments in one slot, as a shirt, waistcoat and coat: the body hidden under all of them
				# together; owner, 30 Dec 2026: the last one's map alone had bared the shirt's sleeves)
				var prev = bsm.get_shader_parameter("hide_tex" + slot)
				var on_before := bsm.get_shader_parameter("hide_on" + slot) != null and float(bsm.get_shader_parameter("hide_on" + slot)) > 0.5
				if on_before and prev is Texture2D and prev != mtex:
					bsm.set_shader_parameter("hide_tex" + slot, _union_map(prev as Texture2D, mtex))
				else:
					bsm.set_shader_parameter("hide_tex" + slot, mtex)
				bsm.set_shader_parameter("hide_on" + slot, 1.0)
				bsm.set_shader_parameter("hide_erode", maxf(float(bsm.get_shader_parameter("hide_erode")) if bsm.get_shader_parameter("hide_erode") != null else 0.0, float(d.get("hide_erode", 6.0))))
				if hd != "boots":
					bsm.set_shader_parameter("trousers_off" if hd == "trousers" else "top_off", 1.0)
	# (what it leaves bare that had been painted on the body: sandals, the legs and feet; owner, 31 Dec 2026)
	if d.has("bare"):
		if "boots" in d.bare:
			mi.set_meta("footwear", true)
		var bb := fig.find_child("body", true, false) as MeshInstance3D
		var bsm_b := bb.get_surface_override_material(0) as ShaderMaterial if bb else null
		if bsm_b:
			for part in d.bare:
				bsm_b.set_shader_parameter(String(part) + "_off", 1.0)
	# embroidery in its own colours, by the piece's texture places (owner, 30 Dec 2026: flowers along a skirt's sides)
	if d.has("embroidery"):
		var ep := "res://assets/people/kit/%s_%s.png" % [String(d.embroidery), String(fig.get_meta("body", "f_medium"))]
		if ResourceLoader.exists(ep):
			sm.set_shader_parameter("emb_tex", load(ep))
			sm.set_shader_parameter("emb_on", 1.0)
	if String(d.get("slot", "")) != "hair":            # (clothes: their inside a little darker than their cloth)
		sm.set_shader_parameter("lining", 1.0)
	if not d.has("map") and d.has("plain"):            # (a skirt the same colour as its top: owner, 30 Dec 2026)
		sm.set_shader_parameter("flat_plain", float(d.plain))
	mi.set_meta("under", d.get("under", []))
	mi.set_meta("edge", d.get("edge", []))             # (its rolled edges, tucked under itself)          # (the garments it's fitted over: the layer check's)
	if d.has("gap"):
		mi.set_meta("garment_gap", float(d.gap))
		mi.set_meta("layer", String(d.get("slot", "outer")))
	# the collar's shadow on the coat's own body, a map in the body's texture (garments.py)
	var sp := "res://assets/people/kit/garment_%s_shadow_%s.png" % [garment, String(fig.get_meta("body", "f_medium"))]
	if ResourceLoader.exists(sp):
		sm.set_shader_parameter("shadow_tex", load(sp))
		sm.set_shader_parameter("shadow_on", 1.0)
	mi.set_meta("arm", d.get("arm", []))
	return mi


## Two garments' maps as one: where either covers the body (red and blue), the first's own cloth (green).
static func _union_map(a: Texture2D, b: Texture2D) -> Texture2D:
	var ia := a.get_image()
	var ib := b.get_image()
	if ia == null or ib == null:
		return b
	ia = ia.duplicate()
	if ia.is_compressed():
		ia.decompress()
	if ib.is_compressed():
		ib = ib.duplicate()
		ib.decompress()
	if ib.get_size() != ia.get_size():
		ib = ib.duplicate()
		ib.resize(ia.get_width(), ia.get_height())
	ia.convert(Image.FORMAT_RGBA8)
	ib.convert(Image.FORMAT_RGBA8)
	var da := ia.get_data()
	var db := ib.get_data()
	for i in range(0, da.size(), 4):
		da[i] = maxi(da[i], db[i])
		da[i + 2] = maxi(da[i + 2], db[i + 2])
	return ImageTexture.create_from_image(Image.create_from_data(ia.get_width(), ia.get_height(), false, Image.FORMAT_RGBA8, da))


## A backstop (owner, 27 Dec 2026): every point of a mesh at least `off` out from the body's surface as it
## stands (along the surface's own normal), so a garment never sinks into the layers beneath it. xf: the mesh's
## transform into the figure's space.
static func backstop(fig: Node3D, mi: MeshInstance3D, xf: Transform3D, off: float) -> void:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	if body == null:
		return
	var bp := posed(fig, body)
	var barr := body.mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = barr[Mesh.ARRAY_INDEX]
	var bn := PackedVector3Array()
	bn.resize(bp.size())
	for t in range(0, idx.size(), 3):
		var fn := (bp[idx[t + 1]] - bp[idx[t]]).cross(bp[idx[t + 2]] - bp[idx[t]])
		for k in 3:
			bn[idx[t + k]] += fn
	# only against the shoulders and chest: round the neck the collar stands off on its own (pushed off the
	# neck it crumpled)
	var eyes := eye_centres(fig)
	var y_neck: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.17
	var cell := 0.04
	var grid := {}
	# the neck's axis there; the tops of the shoulders (the trapezius rises high behind) still count, the neck not
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in bp:
		if q.y > y_neck + 0.02 and q.y < y_neck + 0.05 and absf(q.x) < 0.07:
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.z))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.z))
	var axis := (lo + hi) * 0.5 if lo.x < INF else Vector2.ZERO
	var r_neck := maxf(hi.x - lo.x, hi.y - lo.y) * 0.5 + 0.012 if lo.x < INF else 0.07
	for i in bp.size():
		if bp[i].y > y_neck and Vector2(bp[i].x, bp[i].z).distance_to(axis) < r_neck:
			continue
		var key := Vector3i((bp[i] / cell).floor())
		if not grid.has(key):
			grid[key] = PackedInt32Array()
		grid[key].append(i)
	var inv := xf.affine_inverse()
	var am := ArrayMesh.new()
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for vi in v.size():
			var q := xf * v[vi]
			var kq := Vector3i((q / cell).floor())
			# a smooth surface under it: the body's points within 4 cm, weighted by nearness (the coarse body's
			# own faces gave a push that jumped from point to point and tore the collar)
			var sp := Vector3.ZERO
			var sn := Vector3.ZERO
			var sw := 0.0
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var g = grid.get(kq + Vector3i(dx, dy, dz))
						if g == null:
							continue
						for j in g:
							var d := q.distance_to(bp[j])
							if d < 0.04:
								var w := 1.0 / (d + 0.005)
								sp += bp[j] * w
								sn += bn[j].normalized() * w
								sw += w
			if sw <= 0.0:
				continue
			var p := sp / sw
			var n := sn.normalized()
			var h := (q - p).dot(n)
			if h < off:
				v[vi] = inv * (q + n * (off - h))
		arr[Mesh.ARRAY_VERTEX] = v
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, mi.mesh.surface_get_material(si))
	mi.mesh = am


## A long coat's body and sleeves (and its cuffs a layer above) as shells just over the body, from its own
## vertices and bone weights, so the coat moves exactly with it (owner, 27 Dec 2026). Added beside the body.
static func coat_shell(fig: Node3D, col: Color) -> Array:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/extra_%s.png" % String(fig.get_meta("body", "f_medium"))
	if body == null or body.skin == null or not ResourceLoader.exists(path):
		return []
	var out := []
	for layer in [1]:                                    # (its body and sleeves are now layer_shell "coat")
		var arr := body.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var wn := welded_normals(arr[Mesh.ARRAY_VERTEX], nrm)
		var off := 0.013 if layer == 0 else 0.019        # (the topmost layer: clear of the shirt under it)
		for i in v.size():
			v[i] += wn[i] * off
		arr[Mesh.ARRAY_VERTEX] = v
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, body.mesh.surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var mi := MeshInstance3D.new()
		mi.name = "coat_shell" if layer == 0 else "coat_cuffs"
		mi.mesh = am
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/coat_shell.gdshader")
		sm.set_shader_parameter("extra_tex", load(path))
		sm.set_shader_parameter("coat_col", col)
		sm.set_shader_parameter("cuff_layer", float(layer))
		mi.material_override = sm
		mi.skin = body.skin
		body.get_parent().add_child(mi)
		mi.skeleton = mi.get_path_to(body.get_node(body.skeleton))
		mi.set_meta("coat", true)
		out.append(mi)
	return out


## A garment hanging below a coat's waist, open in front like the coat above it (open_front.gdshader).
static func open_front(mi: MeshInstance3D, col: Color, fig: Node3D = null) -> void:
	var am := ArrayMesh.new()
	var z_mid := waist_mid(fig) if fig else 0.0
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv2 := PackedVector2Array()
		var cols := PackedColorArray()
		for p in v:
			var q := mi.transform * p
			uv2.append(Vector2(q.x, q.y))
			cols.append(Color(1, 0, 0) if q.z < z_mid else Color(0, 0, 0))
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_COLOR] = cols
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = am
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/open_front.gdshader")
	sm.set_shader_parameter("albedo", col)
	if fig:
		var ed := coat_edges(fig)
		sm.set_shader_parameter("edge_l", ed["left"])
		sm.set_shader_parameter("edge_r", ed["right"])
	mi.material_override = sm


## The middle of the body front to back at the waist, as it stands.
static func waist_mid(fig: Node3D) -> float:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	if body == null:
		return 0.0
	var lo := INF
	var hi := -INF
	for q in posed(fig, body):
		if absf(q.y - 1.03) < 0.02 and absf(q.x) < 0.1:
			lo = minf(lo, q.z)
			hi = maxf(hi, q.z)
	return (lo + hi) * 0.5 if lo < INF else 0.0


## A folded collar (owner, 27 Dec 2026): it rises from the base of the neck to a fold, folds over on itself and
## lies down outward onto the shoulders, its two ends coming to pointed tips that touch the garment at the
## collarbone. back_top: how high it reaches at the nape (below the eyes); base: the base of the neck; open_a: the
## angle round from the front where its ends are.
## Where the long coat's body really ends, measured from the body's surface and the coat's own map (so the collar
## and skirts meet it exactly; guessed heights left a strip of shirt showing at the back, owner 27 Dec 2026):
## "top", the coat's top edge round the neck as [angle round from the front, point] in 64 directions (only where
## the coat is); "left" and "right", its front edges across the figure at the waist.
static func coat_edges(fig: Node3D) -> Dictionary:
	var key := "coatedges|" + String(fig.get_meta("body", "")) + "|" + _key(fig)
	if _cache.has(key):
		return _cache[key]
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var path := "res://assets/people/kit/garment_coat_%s.png" % String(fig.get_meta("body", "f_medium"))
	var out := {"top": [], "left": -0.08, "right": 0.08}
	if body == null or not ResourceLoader.exists(path):
		return out
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	# the top edge from the coat's body alone (A 1; its sleeves, 0.9, reached up onto the shoulders and pulled the
	# collar's ends out there)
	var sz := Vector2(img.get_width() - 1, img.get_height() - 1)
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var p := posed(fig, body)
	var arr := body.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var top := []
	top.resize(64)
	var lefts := PackedFloat32Array()
	var rights := PackedFloat32Array()
	# in front of the body's middle there (the figure's middle isn't at z = 0: the right front edge was never found)
	var z_mid := waist_mid(fig)
	for t in range(0, idx.size(), 3):
		var ia: int = idx[t]
		var ib: int = idx[t + 1]
		var ic: int = idx[t + 2]
		var ya := minf(p[ia].y, minf(p[ib].y, p[ic].y))
		var yb := maxf(p[ia].y, maxf(p[ib].y, p[ic].y))
		var near_neck := yb > ey - 0.34 and ya < ey - 0.08
		var near_waist := yb > 1.0 and ya < 1.08
		if not (near_neck or near_waist):
			continue
		var n := 8
		for i in n + 1:
			for j in n + 1 - i:
				var u := float(i) / n
				var w := float(j) / n
				var q := p[ia] + (p[ib] - p[ia]) * u + (p[ic] - p[ia]) * w
				var tuv := uv[ia] + (uv[ib] - uv[ia]) * u + (uv[ic] - uv[ia]) * w
				var c := img.get_pixelv(Vector2i(clampi(int(tuv.x * sz.x), 0, int(sz.x)), clampi(int(tuv.y * sz.y), 0, int(sz.y))))
				var px := Vector2i(clampi(int(tuv.x * sz.x), 0, int(sz.x)), clampi(int(tuv.y * sz.y), 0, int(sz.y)))
				if near_neck and c.r > 0.5 and c.a > 0.95 and q.y > ey - 0.34 and Vector2(q.x, q.z).length() < 0.16:
					var a := fposmod(atan2(q.x, -q.z), TAU)
					var k := int(a / TAU * 64.0) % 64
					if top[k] == null or q.y > (top[k] as Vector3).y:
						top[k] = q
				if c.r > 0.5 and near_waist and absf(q.y - 1.03) < 0.015 and q.z < z_mid and absf(q.x) < 0.2:
					if q.x > 0.0:
						rights.append(q.x)
					else:
						lefts.append(-q.x)
	var tops := []
	for k in 64:
		if top[k] != null:
			tops.append([TAU * (k + 0.5) / 64.0, top[k]])
	out["top"] = tops
	# the edge as most of the coat's points there have it (the nearest single point was a stray, and left a
	# 2 cm step at the waist, owner 27 Dec 2026); one side missing takes the other's, mirrored
	lefts.sort()
	rights.sort()
	var lv := lefts[int(lefts.size() * 0.03)] if lefts.size() > 10 else -1.0
	var rv := rights[int(rights.size() * 0.03)] if rights.size() > 10 else -1.0
	if lv < 0.0:
		lv = rv
	if rv < 0.0:
		rv = lv
	if lv > 0.0:
		out["left"] = -lv
		out["right"] = rv
	_cache[key] = out
	return out


## A coat's folded collar (owner, 27 Dec 2026): the fold's base is joined to the coat's top edge all the way
## round, from one front edge to the other; it rises a little away from the neck to the fold, and its outer half
## falls back down and outward, its loose edge resting on the coat nearer the shoulders than the neck, so all the
## way round it is a V standing off the neck. Its square tips come down onto the collarbone.
static func coat_collar(fig: Node3D, col: Color, coat_off := 0.013) -> MeshInstance3D:
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var y_fold_back := ey - 0.105                  # the fold's highest point, at the hairline of the nape
	# its base on the coat's own top edge, all the way round from one front edge to the other (measured)
	var edge: Array = coat_edges(fig)["top"]
	# the edge's points in order from the right front edge round the back to the left one: the gap in front
	# (the opening) is where the angle jumps
	var pts := []
	if edge.size() > 4:
		var gap_i := 0
		var gap := 0.0
		for i in edge.size():
			var a0: float = edge[i][0]
			var a1: float = edge[(i + 1) % edge.size()][0] + (TAU if i == edge.size() - 1 else 0.0)
			if a1 - a0 > gap:
				gap = a1 - a0
				gap_i = i
		for j in edge.size():
			pts.append(edge[(gap_i + 1 + j) % edge.size()])
	var cols_ := []
	var n := pts.size()
	for i in n:
		var a: float = pts[i][0]
		var t := float(i) / maxf(n - 1, 1)                  # 0 at one front edge, 1 at the other
		var b := (1.0 - cos(a)) * 0.5                       # 0 in front, 1 at the back
		var E: Vector3 = pts[i][1]
		var out := Vector3(E.x, 0, E.z).normalized()
		var B := E + out * (coat_off + 0.002) - Vector3(0, 0.004, 0)   # (a little under the edge: no shirt between)
		var fy := lerpf(B.y + 0.03, maxf(y_fold_back, B.y + 0.03), b)
		var F := B + Vector3(0, fy - B.y, 0) + out * 0.026   # leaning away from the neck
		var drop := (fy - B.y) + lerpf(0.035, 0.04, b)
		var L := surface_point(fig, fy - drop, a, coat_off + 0.005)
		# the loose edge further out than the base, toward the shoulders
		var gap2 := Vector2(L.x, L.z).length() - (Vector2(B.x, B.z).length() + 0.045)
		if gap2 < 0.0:
			L -= out * gap2
		var ends := minf(t, 1.0 - t) * n                    # how many points from an end
		if ends < 1.5:                                       # the square tips, down onto the collarbone
			var tip := surface_point(fig, ey - 0.225, a, coat_off + 0.005)
			L = L.lerp(tip, 1.0 - ends / 1.5)
		cols_.append([B, F, L])
	n = cols_.size() - 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for j in 2:
			var a0: Vector3 = cols_[i][j]
			var a1: Vector3 = cols_[i][j + 1]
			var b0: Vector3 = cols_[i + 1][j]
			var b1: Vector3 = cols_[i + 1][j + 1]
			var u0 := float(j) * 0.5
			var u1 := float(j + 1) * 0.5
			for vu in [[a0, u0], [b0, u0], [a1, u1], [a1, u1], [b0, u0], [b1, u1]]:
				st.set_uv(Vector2(float(i) / n, vu[1]))
				st.add_vertex(vu[0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "collar"
	mi.mesh = st.commit()
	mi.set_meta("skin_to_body", true)
	mi.set_meta("coat_collar", true)
	# its own shading (owner, 27 Dec 2026): the side facing the neck darker, for depth; a crease along the fold and
	# a line along the loose edge, for definition; matte, so it never reads white
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/collar.gdshader")
	mat.set_shader_parameter("albedo", col)
	mi.material_override = mat
	return mi


static func fold_collar(fig: Node3D, col: Color, back_top := 0.105, back_base := 0.19, open_a := 0.55, fall := 0.035, e0 := 0.006, span := 1.0) -> MeshInstance3D:
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var n := 24
	var cols_ := []
	for i in n + 1:
		var t := -1.0 + 2.0 * i / n
		var s_ := 1.0 if t >= 0.0 else -1.0
		var a := s_ * (open_a + (PI - open_a) * (1.0 - absf(t)))
		var b := 0.5 + 0.5 * cos(PI * absf(t))              # 1 at the back, 0 at the ends
		var base := ey - lerpf(back_base + 0.01, back_base, b)
		var top := ey - lerpf(0.15, back_top, b)
		var sb := surface_point(fig, base, a, e0)
		var st_ := surface_point(fig, top, a, e0 + 0.004)
		var fo := surface_point(fig, top + 0.004, a, e0 + 0.011)
		var ou := surface_point(fig, base - 0.012, a, e0 + 0.008 + fall * 0.5)
		if absf(t) > 0.8:                                   # the ends come to a point at the collarbone
			var tip := surface_point(fig, ey - 0.215, s_ * (open_a - 0.1), e0 + 0.006)
			ou = ou.lerp(tip, (absf(t) - 0.8) / 0.2)
		cols_.append([sb, st_, fo, ou])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		# (span < 1: only the parts by the front ends, as for a shirt's collar inside a coat's)
		var tm := absf(-1.0 + 2.0 * (i + 0.5) / n)
		if tm < 1.0 - span:
			continue
		for j in 3:
			var a0: Vector3 = cols_[i][j]
			var a1: Vector3 = cols_[i][j + 1]
			var b0: Vector3 = cols_[i + 1][j]
			var b1: Vector3 = cols_[i + 1][j + 1]
			for v in [a0, b0, a1, a1, b0, b1]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "collar"
	mi.mesh = st.commit()
	mi.set_meta("skin_to_body", true)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


## Long skirts and coats: the figure stands with its feet closer together, in the pose garments are fitted to
## and as it moves. Call before making the garments.
static func narrow_stance(fig: Node3D, keep := 0.5) -> void:
	if fig.has_meta("narrow_stance"):
		return
	fig.set_meta("narrow_stance", keep)
	var skel := fig.find_child("Skeleton3D", true, false) as Skeleton3D
	var ap := fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skel == null or ap == null or not ap.has_animation("idle"):
		return
	# the idle itself changed, for this figure only (a copy): each leg turned in at the hip so its foot comes in
	# toward the middle, the foot turned back so it stays level, at every key
	_idle_pose(fig, skel)
	var lib_name := ap.find_animation_library(ap.get_animation("idle"))
	var lib := ap.get_animation_library(lib_name).duplicate() as AnimationLibrary
	var anim := ap.get_animation("idle").duplicate(true) as Animation
	var across := (_basis_to_fig(skel).inverse() * Vector3(1, 0, 0)).normalized()
	var mid := _gp(skel, skel.find_bone("pelvis")).origin
	for side in ["l", "r"]:
		var th := skel.find_bone("thigh_" + side)
		var ft := skel.find_bone("foot_" + side)
		if th < 0 or ft < 0:
			continue
		var tg := _gp(skel, th)
		var fg := _gp(skel, ft)
		var v := fg.origin - tg.origin
		var off := (fg.origin - mid).dot(across)
		var want := (fg.origin - across * off * (1.0 - keep)) - tg.origin
		var q := Quaternion(v.normalized(), want.normalized())
		var pr := _gp(skel, skel.get_bone_parent(th)).basis.get_rotation_quaternion()
		var cr := _gp(skel, skel.get_bone_parent(ft)).basis.get_rotation_quaternion()
		var q_th := pr.inverse() * q * pr
		var q_ft := cr.inverse() * q.inverse() * cr
		for tr in anim.get_track_count():
			if anim.track_get_type(tr) != Animation.TYPE_ROTATION_3D:
				continue
			var bn := String(anim.track_get_path(tr).get_concatenated_subnames())
			var turn: Quaternion
			if bn == "thigh_" + side:
				turn = q_th
			elif bn == "foot_" + side:
				turn = q_ft
			else:
				continue
			for k in anim.track_get_key_count(tr):
				anim.track_set_key_value(tr, k, turn * (anim.track_get_key_value(tr, k) as Quaternion))
	lib.remove_animation("idle")
	lib.add_animation("idle", anim)
	ap.remove_animation_library(lib_name)
	ap.add_animation_library(lib_name, lib)
	ap.play(("%s/idle" % lib_name) if lib_name != "" else "idle")
	_outline_cache.clear()
	_cache.clear()
	_hang_cache.clear()


static func _basis_to_fig(skel: Skeleton3D) -> Basis:
	var b := Basis()
	var n: Node = skel
	while n != null and n is Node3D and not (n.get_parent() is Window):
		b = (n as Node3D).transform.basis * b
		n = n.get_parent()
		if n != null and n.has_meta("body"):
			break
	return b


## A mesh made in the figure's idle pose (a skirt, a collar, a hood) turned into one skinned to the body: each
## point takes the blended bone weights of the body's nearest points, and its rest position is found by undoing
## that blend's idle pose, so in any pose it moves with the skin under it. Added beside the body; returns it.
static func skin_to_body(fig: Node3D, src: MeshInstance3D, in_fig: Transform3D, no_legs := false) -> MeshInstance3D:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	if body == null or body.skin == null or src.mesh == null:
		return null
	var skel := body.get_node_or_null(body.skeleton) as Skeleton3D
	if skel == null:
		return null
	var barr := body.mesh.surface_get_arrays(0)
	var bbones: PackedInt32Array = barr[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = barr[Mesh.ARRAY_WEIGHTS]
	var bp := posed(fig, body)                              # (the idle pose, which the mesh was made in)
	var per := bbones.size() / bp.size()
	var ts := Transform3D()
	var node: Node = skel
	while node != null and node != fig:
		if node is Node3D:
			ts = (node as Node3D).transform * ts
		node = node.get_parent()
	var mats := []
	var leg := {}                                           # bind indices of the legs' bones
	var pelvis_b := 0
	for b in body.skin.get_bind_count():
		var bi := body.skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(body.skin.get_bind_name(b))
		mats.append(_gp(skel, bi) * body.skin.get_bind_pose(b) if bi >= 0 else Transform3D())
		var bn := skel.get_bone_name(bi).to_lower() if bi >= 0 else ""
		if bn.begins_with("thigh") or bn.begins_with("calf") or bn.begins_with("foot") or bn.begins_with("ball"):
			leg[b] = true
		if bn == "pelvis":
			pelvis_b = b
	# a coarse grid over the body's points, to find the nearest quickly
	var cell := 0.04
	var grid := {}
	for i in bp.size():
		var key := Vector3i(floori(bp[i].x / cell), floori(bp[i].y / cell), floori(bp[i].z / cell))
		if not grid.has(key):
			grid[key] = PackedInt32Array()
		grid[key].append(i)
	var am := ArrayMesh.new()
	var its := ts.affine_inverse()
	for si in src.mesh.get_surface_count():
		var arr := src.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm = arr[Mesh.ARRAY_NORMAL]
		var bones := PackedInt32Array()
		var wts := PackedFloat32Array()
		var out_v := PackedVector3Array()
		var out_n := PackedVector3Array()
		for vi in v.size():
			var g := in_fig * v[vi]
			var kc := Vector3i(floori(g.x / cell), floori(g.y / cell), floori(g.z / cell))
			# the 8 nearest body points within reach, weighted by nearness
			var near := []
			for r in [1, 2, 3, 5, 8, 12]:          # (a skirt's hem can be far from the legs)
				near.clear()
				for dx in range(-r, r + 1):
					for dy in range(-r, r + 1):
						for dz in range(-r, r + 1):
							var cl = grid.get(kc + Vector3i(dx, dy, dz))
							if cl == null:
								continue
							for i in cl:
								near.append([g.distance_squared_to(bp[i]), i])
				if near.size() >= 8:
					break
			near.sort_custom(func(a, b): return a[0] < b[0])
			var acc := {}
			for j in mini(8, near.size()):
				var i: int = near[j][1]
				var wn := 1.0 / maxf(sqrt(near[j][0]), 0.005)
				for q in per:
					var wq := bw[i * per + q]
					if wq > 0.0:
						var b := bbones[i * per + q]
						# a skirt is carried by the hips and spine, not split between the legs (it tore into shards)
						if no_legs and leg.has(b):
							b = pelvis_b
						acc[b] = acc.get(b, 0.0) + wq * wn
			if acc.is_empty():
				acc[pelvis_b] = 1.0
			var keys := acc.keys()
			keys.sort_custom(func(a, b): return acc[a] > acc[b])
			var tot := 0.0
			for j in mini(4, keys.size()):
				tot += acc[keys[j]]
			var bx := Vector3.ZERO
			var by := Vector3.ZERO
			var bz := Vector3.ZERO
			var bo := Vector3.ZERO
			for j in 4:
				if j < keys.size():
					var wj: float = acc[keys[j]] / maxf(tot, 1e-6)
					bones.append(keys[j])
					wts.append(wj)
					var mt: Transform3D = mats[keys[j]]
					bx += mt.basis.x * wj
					by += mt.basis.y * wj
					bz += mt.basis.z * wj
					bo += mt.origin * wj
				else:
					bones.append(0)
					wts.append(0.0)
			var m := Transform3D(Basis(bx, by, bz), bo)
			var mi_ := m.affine_inverse()
			out_v.append(mi_ * (its * g))
			if nrm != null:
				out_n.append((mi_.basis * (its.basis * (in_fig.basis * (nrm as PackedVector3Array)[vi]))).normalized())
		arr[Mesh.ARRAY_VERTEX] = out_v
		if nrm != null:
			arr[Mesh.ARRAY_NORMAL] = out_n
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = wts
		arr[Mesh.ARRAY_TANGENT] = null
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, src.mesh.surface_get_material(si))
	var out := MeshInstance3D.new()
	out.name = src.name
	for mk in src.get_meta_list():
		out.set_meta(mk, src.get_meta(mk))
	out.set_meta("skinned_to_body", true)
	out.mesh = am
	out.material_override = src.material_override
	out.skin = body.skin
	body.get_parent().add_child(out)
	out.skeleton = out.get_path_to(skel)
	return out


static func _find_bone(skel: Skeleton3D, name: String) -> int:
	var bi := skel.find_bone(name)
	if bi >= 0:
		return bi
	for b in skel.get_bone_count():
		if skel.get_bone_name(b).to_lower() == name.to_lower():
			return b
	return -1


## The middle height of a piece (its meshes' bounds), in the figure's space.
static func _centre_y(n: Node3D) -> float:
	var lo := INF
	var hi := -INF
	var stack: Array = [[n, n.transform]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var nd: Node3D = item[0]
		var t: Transform3D = item[1]
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
			var ab := t * (nd as MeshInstance3D).mesh.get_aabb()
			lo = minf(lo, ab.position.y)
			hi = maxf(hi, ab.end.y)
		for ch in nd.get_children():
			if ch is Node3D:
				stack.append([ch, t * (ch as Node3D).transform])
	return (lo + hi) * 0.5 if lo < INF else n.transform.origin.y


## A turtleneck's collar (owner, 26 Dec 2026: "thicker than most clothing types and taller at the nape of the
## neck than in the front"): a thick fitted roll round the neck, rising from the base of the neck, higher at
## the back, with a rolled top edge.
static func turtleneck(fig: Node3D, col: Color, thick := 0.011) -> Node3D:
	var n := Node3D.new()
	n.name = "turtleneck"
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var base := ey - 0.2
	var top_f := ey - 0.135
	var top_b := ey - 0.1
	var rows := 6
	var grid := []
	for i in rows + 1:
		var row := []
		for k in ROUND:
			var a := TAU * k / ROUND
			var top := lerpf(top_f, top_b, (1.0 - cos(a)) * 0.5)
			var y := lerpf(base, top, float(i) / rows)
			var r := outline(fig, y)
			var rad: float = r[k] + thick * (0.6 if i == 0 else 1.0)
			row.append(Vector3(sin(a) * rad, y, -cos(a) * rad))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows:
		for k in ROUND:
			var k2 := (k + 1) % ROUND
			for v in [grid[i][k], grid[i][k2], grid[i + 1][k], grid[i][k2], grid[i + 1][k2], grid[i + 1][k]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "collar"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.set_meta("garment_shade", -0.06)
	n.add_child(mi)
	var rim := PackedVector3Array(grid[rows])
	rim.append(grid[rows][0])
	var roll := tube(rim, 0.006, col)
	roll.set_meta("garment_shade", -0.1)
	n.add_child(roll)
	return n


## Where a hat sits (owner, 27 Dec 2026): its band goes round the head from an inch (2.5 cm) below the hairline at
## the forehead, above the ears, to the back of the head at the hairline's height, so it tilts down a little in
## front. The crown is the head's own size round that band, top as wide as the band; the hair under it is
## pressed into it (hat_press), not the hat grown for the hair. Returns [the band's centre, its radius, the hat's
## basis (up along the band's axis)].
static func hat_seat(fig: Node3D) -> Array:
	var head := head_surface(fig)
	var eyes := eye_centres(fig)
	# worked out in the head's own frame (the idle turns the head: Martha's hat stood on end in the figure's)
	var em: Vector3 = (eyes[0] + eyes[1]) * 0.5
	var right: Vector3 = eyes[1] - eyes[0]
	right.y = 0.0
	right = right.normalized()
	var R := Basis(Vector3.UP, atan2(-right.z, right.x))
	var local := PackedVector3Array()
	for q in head:
		local.append(R.inverse() * (q - em))
	# the hairline as the head's own, measured down from the top of the skull (a hairstyle's measured hairline
	# came out at the eyes for spiked hair, and the eyes sit at different heights in the head)
	var top := -INF
	for q in local:
		if absf(q.x) < 0.03:
			top = maxf(top, q.y)
	var hl := top - 0.07
	# its size: the head round a band from an inch below the hairline in front to the back of the head
	var size_ring := _hat_ring(local, 0.0, hl - 0.025, hl - 0.004)
	# where it sits (owner, 27 Dec 2026): tilted up in front to show the face, at the hairline there and lower
	# at the back; big enough for the head on that band too
	var seat := _hat_ring(local, 0.0, hl + 0.012, hl - 0.035)
	# and wide enough for all the head above the band (the sides bulge above it: Martha's head cut the crown)
	var tr := Transform3D(seat[2], seat[0]).affine_inverse()
	var need := 0.0
	for q in local:
		var l := tr * q
		var lr := Vector2(l.x, l.z).length()
		if l.y > 0.0 and l.y < 0.15 and lr < 0.14:
			need = maxf(need, lr)
	return [R * (seat[0] as Vector3) + em, maxf(maxf(size_ring[1], maxf(seat[1], need)), 0.07), R * (seat[2] as Basis)]


## The band round the head through a point at the front (at height y_front) and one at the back (y_back), level
## across: [its centre, the head's radius round it, a basis with up along its axis].
## Points over the head's surface, its faces filled in (the body mesh is coarse: the forehead had no corner at
## some heights, and a hat's band stood on end).
static func head_surface(fig: Node3D) -> PackedVector3Array:
	var key := "headsurf|" + String(fig.get_meta("body", "")) + "|" + _key(fig)
	if _cache.has(key):
		return _cache[key]
	var eyes := eye_centres(fig)
	var neck: float = (eyes[0].y + eyes[1].y) * 0.5 - 0.12
	var out := PackedVector3Array()
	for mi in fig.find_children("body", "MeshInstance3D", true, false):
		var p := posed(fig, mi)
		var idx = (mi as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		if idx == null:
			continue
		for t in range(0, (idx as PackedInt32Array).size(), 3):
			var a: Vector3 = p[idx[t]]
			var b: Vector3 = p[idx[t + 1]]
			var c: Vector3 = p[idx[t + 2]]
			if a.y < neck or b.y < neck or c.y < neck:
				continue
			var n := clampi(int(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / 0.006), 1, 12)
			for i in n + 1:
				for j in n + 1 - i:
					out.append(a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n))
	_cache[key] = out
	return out


static func _hat_ring(head: PackedVector3Array, cx: float, y_front: float, y_back: float) -> Array:
	var front := Vector3(cx, y_front, INF)
	var back := Vector3(cx, y_back, -INF)
	for q in head:
		if absf(q.x - cx) < 0.03:                         # (the mesh is coarse: wide enough to find a point)
			if absf(q.y - front.y) < 0.012:
				front.z = minf(front.z, q.z)
			if absf(q.y - back.y) < 0.012:
				back.z = maxf(back.z, q.z)
	if front.z == INF or back.z == -INF:
		front.z = -0.08
		back.z = 0.08
	var along := (back - front).normalized()
	var up := Vector3(0, along.z, -along.y).normalized()
	if up.y < 0.0:
		up = -up
	var side := up.cross(along).normalized()
	var o := (front + back) * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var ring := []
	for q in head:
		var dq := q - o
		if absf(dq.dot(up)) < 0.01:
			var uv := Vector2(dq.dot(side), dq.dot(along))
			ring.append(uv)
			lo = Vector2(minf(lo.x, uv.x), minf(lo.y, uv.y))
			hi = Vector2(maxf(hi.x, uv.x), maxf(hi.y, uv.y))
	var cuv := (lo + hi) * 0.5
	var r := 0.0
	for uv in ring:
		r = maxf(r, (uv - cuv).length())
	return [o + side * cuv.x + along * cuv.y, r, Basis(side, up, along)]


## A hat that fits (hat_seat): a crown min_h tall, as wide at the top as at the band, a brim brim_out wide and
## brim_th thick (owner, 27 Dec 2026: a hat's brim, not a coin's thickness), tilted with the band. The hair under
## the crown is pressed inside it.
static func hat(fig: Node3D, col: Color, brim_out: float, min_h: float, taper := 1.0, brim_th := 0.004, sides := 24) -> Node3D:
	var seat := hat_seat(fig)
	var c: Vector3 = seat[0]
	var rb: float = seat[1] + 0.008
	var rt := rb * taper
	var h := min_h
	# (tall enough for the head and the hair under it, a bun too: owner, 30 Dec 2026, they came through the top)
	var hinv := Transform3D(seat[2], c).affine_inverse()
	var tops := PackedVector3Array()
	tops.append_array(head_points(fig))
	for hm in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if (hm as MeshInstance3D).visible and (hm as MeshInstance3D).mesh != null:
			tops.append_array(posed(fig, hm as MeshInstance3D))
	for q in tops:
		var l := hinv * q
		if Vector2(l.x, l.z).length() < rb:
			h = maxf(h, l.y + 0.014)
	var n := Node3D.new()
	n.name = "hat"
	n.transform = Transform3D(seat[2], c)
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	var crown := MeshInstance3D.new()
	crown.name = "hat_crown"
	crown.mesh = cm
	crown.position = Vector3(0, h * 0.5, 0)
	crown.set_meta("hat_crown", [rb, rt, h])
	var bm := CylinderMesh.new()
	bm.top_radius = rb + brim_out
	bm.bottom_radius = rb + brim_out
	bm.height = brim_th
	bm.radial_segments = sides
	bm.rings = 1
	var brim := MeshInstance3D.new()
	brim.name = "hat_brim"
	brim.mesh = bm
	brim.position = Vector3(0, brim_th * 0.5, 0)
	for m in [crown, brim]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.85
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		(m as MeshInstance3D).material_override = mat
		n.add_child(m)
	hat_press(fig, n.transform, rb - 0.003, rt - 0.003, h - 0.004)
	return n


## A sun hat (owner, 31 Dec 2026 at 17:52, with a picture): a rounded crown with a downward ridge along its top where
## a hair's parting would be, a wide brim sloping down a little, all of it woven straw, and a ribbon in the outfit's
## colour where the crown and brim are sewn together, tied at the side with two ends hanging.
static func sunhat(fig: Node3D, col: Color, ribbon: Color, brim_out := 0.13) -> Node3D:
	var seat := hat_seat(fig)
	var c: Vector3 = seat[0]
	var rb: float = seat[1] + 0.008
	var hinv := Transform3D(seat[2], c).affine_inverse()
	var tops := PackedVector3Array()
	tops.append_array(head_points(fig))
	for hm in fig.find_children("hair_*", "MeshInstance3D", true, false):
		if (hm as MeshInstance3D).visible and (hm as MeshInstance3D).mesh != null:
			tops.append_array(posed(fig, hm as MeshInstance3D))
	var loc := PackedVector3Array()
	for q in tops:
		var l := hinv * q
		if Vector2(l.x, l.z).length() < rb + 0.01 and l.y > -0.02:
			loc.append(l)
	# (round as the head is, not a circle: a circle as wide as the head is long had stood off its sides and the hat
	# had seemed to hover round her head from the front; its foot close on the head and hair all round at the
	# hatline; owner, 1 Jan 2027, Joy's)
	var ex := 0.03
	var ez := 0.03
	for l in loc:
		if l.y > -0.005 and l.y < 0.12:
			ex = maxf(ex, absf(l.x))
			ez = maxf(ez, absf(l.z))
	var qx := ex / ez
	var sc := 0.03
	for l in loc:
		if l.y > -0.005 and l.y < 0.12:
			sc = maxf(sc, Vector2(l.x / qx, l.z).length())
	var ax := qx * sc + 0.006
	var az := sc + 0.006
	var crease := 0.018
	# the crown's shape: a short side, then a round dome; its ridge down the middle, front to back
	var side_h := 0.025
	var dome_h := 0.06
	var yfun := func(x: float, z: float, sh: float, dh: float) -> float:
		var r := Vector2(x / ax, z / az).length()
		var y := sh + dh * sqrt(maxf(0.0, 1.0 - minf(r, 1.0) * minf(r, 1.0)))
		y -= crease * exp(-pow(x / 0.028, 2.0)) * smoothstep(0.8, 0.1, r)
		return y
	for it in 40:                                        # (tall enough: every bit of head and hair clear under it)
		var ok := true
		for l in loc:
			if Vector2(l.x / ax, l.z / az).length() < 0.98 and yfun.call(l.x, l.z, side_h, dome_h) < l.y + 0.012:
				ok = false
				break
		if ok:
			break
		side_h += 0.0015                                 # (rising in its dome, round, not in a tall straight side)
		dome_h += 0.005
	var n := Node3D.new()
	n.name = "hat"
	n.transform = Transform3D(seat[2], c)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/straw.gdshader")
	mat.set_shader_parameter("col", col)
	# the crown
	var NS := 64
	var NR := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for k in NR + 1:
		var t := float(k) / NR
		var row := []
		for i in NS + 1:
			var a := TAU * i / NS
			var x := 0.0
			var z := 0.0
			var y := 0.0
			var u := a * rb
			var v := 0.0
			if t <= 0.2:                                 # (its side, narrowing a touch)
				var rr := 1.0 - 0.03 * t / 0.2
				x = sin(a) * ax * rr
				z = cos(a) * az * rr
				y = side_h * t / 0.2
				v = y
			else:                                        # (its dome, round over, the ridge in its top)
				var p := (t - 0.2) / 0.8
				var rr := 0.97 * cos(p * PI * 0.5)
				x = sin(a) * ax * rr
				z = cos(a) * az * rr
				y = yfun.call(x, z, side_h, dome_h)
				v = side_h + p * dome_h * 1.6
				u = a * maxf(rr * rb, 0.01)
			# (centred on its own middle, as every hat's crown is, so it sits at half its height: the checks
			# read it that way)
			row.append([Vector3(x, y - (side_h + dome_h) * 0.5, z), Vector2(u, v)])
		rows.append(row)
	for k in NR:
		for i in NS:
			var q := [rows[k][i], rows[k][i + 1], rows[k + 1][i + 1], rows[k + 1][i]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_uv(q[idx][1])
				st.add_vertex(q[idx][0])
	st.generate_normals()
	var crown := MeshInstance3D.new()
	crown.name = "hat_crown"
	crown.mesh = st.commit()
	crown.material_override = mat
	crown.position = Vector3(0, (side_h + dome_h) * 0.5, 0)
	crown.set_meta("hat_crown", [maxf(ax, az), maxf(ax, az) * 0.97, side_h + dome_h])
	n.add_child(crown)
	# the brim: wide, sloping down a little toward its edge, woven round and round
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NB := 6
	var brows := []
	for k in NB + 1:
		var t := float(k) / NB
		var rr := rb + brim_out * t
		var rx := ax + brim_out * t
		var rz := az + brim_out * t
		var y := -0.028 * t * t
		var row := []
		for i in NS + 1:
			var a := TAU * i / NS
			row.append([Vector3(sin(a) * rx, y, cos(a) * rz), Vector2(a * rr, rr)])
		brows.append(row)
	for k in NB:
		for i in NS:
			var q := [brows[k][i], brows[k][i + 1], brows[k + 1][i + 1], brows[k + 1][i]]
			for idx in [0, 1, 2, 0, 2, 3]:
				sb.set_uv(q[idx][1])
				sb.add_vertex(q[idx][0])
	sb.generate_normals()
	var brim := MeshInstance3D.new()
	brim.name = "hat_brim"
	brim.mesh = sb.commit()
	brim.material_override = mat
	n.add_child(brim)
	# the ribbon: a band round the crown's foot, on the brim's top side, tied at the side, its two ends hanging
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = ribbon
	rmat.roughness = 0.6
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bh := 0.026
	var sr := SurfaceTool.new()
	sr.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in NS:
		var a0 := TAU * i / NS
		var a1 := TAU * (i + 1) / NS
		var f1 := 1.0 - 0.03 * (bh / side_h)
		var p00 := Vector3(sin(a0) * (ax + 0.0035), 0.002, cos(a0) * (az + 0.0035))
		var p10 := Vector3(sin(a1) * (ax + 0.0035), 0.002, cos(a1) * (az + 0.0035))
		var p01 := Vector3(sin(a0) * (ax * f1 + 0.0035), bh, cos(a0) * (az * f1 + 0.0035))
		var p11 := Vector3(sin(a1) * (ax * f1 + 0.0035), bh, cos(a1) * (az * f1 + 0.0035))
		for p in [p00, p10, p11, p00, p11, p01]:
			sr.add_vertex(p)
	# its knot at the side and two ends, lying out over the brim and hanging down a little
	var ak := PI * 0.62
	var kc := Vector3(sin(ak) * (ax + 0.008), bh * 0.5, cos(ak) * (az + 0.008))
	var outv := Vector3(sin(ak) / ax, 0, cos(ak) / az).normalized()
	var tgv := Vector3(outv.z, 0, -outv.x)
	var kw := 0.022
	var kq := [kc - tgv * kw * 0.5 + Vector3(0, -bh * 0.5, 0), kc + tgv * kw * 0.5 + Vector3(0, -bh * 0.5, 0),
		kc + tgv * kw * 0.5 + Vector3(0, bh * 0.5, 0), kc - tgv * kw * 0.5 + Vector3(0, bh * 0.5, 0)]
	for idx in [0, 1, 2, 0, 2, 3]:
		sr.add_vertex(kq[idx] + outv * 0.002)
	for sd in [-1.0, 1.0]:                             # (the two ends: out over the brim, drooping, cut on a slant)
		var prev_a: Vector3 = kc + tgv * (sd * 0.006) - Vector3(0, bh * 0.45, 0)
		var prev_b: Vector3 = kc + tgv * (sd * 0.006) + Vector3(0, bh * 0.45, 0)
		for k in range(1, 7):
			var t := k / 6.0
			var along: Vector3 = outv * (0.004 + 0.085 * t) + tgv * (sd * (0.006 + 0.03 * t))
			var dn := Vector3(0, -0.028 * t * t - 0.004 * t, 0)
			var w := bh * (0.9 - 0.15 * t)
			var cpt: Vector3 = kc + along + dn
			var a2: Vector3 = cpt - Vector3(0, w * 0.5, 0) + Vector3(0, (0.012 * sd if k == 6 else 0.0), 0)
			var b2: Vector3 = cpt + Vector3(0, w * 0.5, 0)
			for p in [prev_a, prev_b, b2, prev_a, b2, a2]:
				sr.add_vertex(p + outv * 0.003)
			prev_a = a2
			prev_b = b2
	sr.generate_normals()
	var rib := MeshInstance3D.new()
	rib.name = "hat_ribbon"
	rib.mesh = sr.commit()
	rib.material_override = rmat
	n.add_child(rib)
	hat_press(fig, n.transform, maxf(ax, az) - 0.003, maxf(ax, az) * 0.97 - 0.003, side_h + dome_h - 0.004)
	return n


## A tricorn (owner, 30 Dec 2026): a round crown with its top, holding the head and hair, and a brim 1 mm thin
## turned up into three sides, its three corners (one in front, two behind) standing out level.
static func tricorn(fig: Node3D, col: Color) -> Node3D:
	# (owner, 30 Dec 2026, from a felt tricorn: a rounded crown, the brim turned up steeply into three flaps that
	# meet in three corners, each flap pinned to the crown with a button at its top)
	var seat := hat_seat(fig)
	var rb: float = seat[1] + 0.008
	var h := 0.105                                       # (the crown's straight band; its dome above)
	var dh := 0.045                                      # (the dome's rise)
	var n := Node3D.new()
	n.name = "hat"
	n.transform = Transform3D(seat[2], seat[0])
	var cm := CylinderMesh.new()
	cm.top_radius = rb * 0.98
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 28
	cm.rings = 1
	var crown := MeshInstance3D.new()
	crown.name = "hat_crown"
	crown.mesh = cm
	crown.position = Vector3(0, h * 0.5, 0)
	crown.set_meta("hat_crown", [rb, rb * 0.98, h])
	var dome := MeshInstance3D.new()                    # the crown's top, well rounded
	var sm := SphereMesh.new()
	sm.radius = rb * 0.98
	sm.height = rb * 0.98
	sm.is_hemisphere = true
	sm.radial_segments = 28
	sm.rings = 10
	dome.mesh = sm
	dome.position = Vector3(0, h - 0.0005, 0)
	dome.scale = Vector3(1, dh / (rb * 0.98), 1)
	# the brim: out from the crown's foot, then turned up steeply between the corners and leaning in at the top
	# to the crown, where it's pinned; flat and pointed at the three corners (the front and both back corners)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NA := 120
	var NRr := 12
	var grid := []
	for i in NA + 1:
		var a := TAU * i / NA                             # 0: the front (-z), a corner
		var corner := pow(maxf(0.0, cos(3.0 * a)), 10.0)
		var reach := (0.068 + 0.03 * corner) if corner > 0.5 else (0.068 + 0.06 * (1.0 - corner))   # (the flaps to the crown's crest)
		var lift := 1.0 - corner
		var ring := []
		var r := rb
		var y := 0.004
		var ang := deg_to_rad(18.0) * corner                 # (the corners tip up a little)
		for k in NRr + 1:
			var t := float(k) / NRr
			if k > 0:
				ang = maxf(ang, lift * deg_to_rad(100.0) * clampf((t - 0.06) / 0.3, 0.0, 1.0))
				r += cos(ang) * reach / NRr
				y += sin(ang) * reach / NRr
			ring.append(Vector3(sin(a) * r, y, -cos(a) * r))
		grid.append(ring)
	for i in NA:
		for k in NRr:
			var p00: Vector3 = grid[i][k]
			var p10: Vector3 = grid[i + 1][k]
			var p01: Vector3 = grid[i][k + 1]
			var p11: Vector3 = grid[i + 1][k + 1]
			for p in [p00, p10, p11, p00, p11, p01]:
				st.add_vertex(p)
	st.generate_normals()
	var brim := MeshInstance3D.new()
	brim.name = "hat_brim"
	brim.mesh = st.commit()
	for m in [crown, dome, brim]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.85
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		(m as MeshInstance3D).material_override = mat
		n.add_child(m)
	# a brass button pinning each flap to the crown, at the flap's top
	for j in 3:
		var a := PI / 3.0 + TAU * j / 3.0
		var i := int(round(a / TAU * NA))
		var top: Vector3 = grid[i][NRr]
		var outv := Vector3(sin(a), 0, -cos(a))
		var b := MeshInstance3D.new()
		b.name = "hat_button"
		var bs := SphereMesh.new()
		bs.radius = 0.006
		bs.height = 0.012
		b.mesh = bs
		b.position = top - Vector3(0, 0.012, 0) + outv * 0.004
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("b08d3a")
		bm.metallic = 0.6
		bm.roughness = 0.4
		b.material_override = bm
		n.add_child(b)
	hat_press(fig, n.transform, rb - 0.003, rb * 0.98 - 0.003, h - 0.004)
	return n


## A cutlass hung at the left hip (owner, 30 Dec 2026: off to one side and clear of the body): a thin curved
## blade, guard and grip, hanging down and back along the outside of the thigh, held off the body and clothes.
static func cutlass(fig: Node3D, steel: Color, grip: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "cutlass"
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var bp := posed(fig, body)
	# the hip's outer side at the belt's height, on the left
	var belt_y := 0.0
	var hy := 0.0
	var top := -INF
	for q in bp:
		top = maxf(top, q.y)
	belt_y = top * 0.54
	var side := 0.0
	var zc := 0.0
	var cnt := 0
	for q in bp:
		if absf(q.y - belt_y) < 0.03 and q.x > 0.0:
			side = maxf(side, q.x)
			zc += q.z
			cnt += 1
	zc /= maxf(cnt, 1)
	hy = belt_y
	# (against the hip, inside the hanging hand: owner, 30 Dec 2026, it had hung out beyond the hand; in life the
	# hand is outermost and the sword hangs against the hip)
	# (the hip itself, not the hand hanging beside it: the body without its arms)
	# (its grip at the sash, the blade down the outside of the thigh: clear of the widest of hip and thigh it
	# passes, and of the clothes on them)
	hy = belt_y - 0.05
	var hip := surface_point(fig, hy, PI / 2)
	side = 0.0
	var off := float(fig.get_meta("cutlass_off", 0.016))
	var legs0 := body_points(fig)
	for q in legs0:                                         # (the widest of the hip and the top of the thigh)
		if q.y < hy + 0.14 and q.y > hy - 0.2 and q.x > 0.0 and absf(q.z - hip.z) < 0.12:
			side = maxf(side, q.x)
	# (along the middle of the thigh, front to back, as it slopes: owner, 30 Dec 2026, in profile it had stood
	# forward of the thigh; roughly parallel to it, behind the hand)
	var zc_at := func(yy: float) -> float:
		var sz := 0.0
		var nz := 0
		for q in legs0:
			if absf(q.y - yy) < 0.02 and q.x > side * 0.4:
				sz += q.z
				nz += 1
		return sz / nz if nz > 0 else hip.z
	var z_top: float = zc_at.call(hy - 0.08)
	var z_low: float = zc_at.call(hy - 0.45)
	var root := Vector3(side + off, hy, z_top + float(fig.get_meta("cutlass_back", 0.03)))
	# (and down along the outside of the leg as it stands: its tip as far out as the leg below it, and more)
	var lean := 0.0
	var legs := body_points(fig)                            # (the body without its arms and hands)
	for i in 12:
		var dy := 0.2 + 0.4 * i / 11.0
		var lx := 0.0
		for q in legs:
			if absf(q.y - (hy - dy)) < 0.015 and q.x > 0.0 and absf(q.z - hip.z) < 0.12:
				lx = maxf(lx, q.x)
		lean = maxf(lean, atan2(lx + off - root.x, dy))
	n.position = root
	var slope := -atan2(z_low - z_top, 0.37)                # (down the thigh's slope)
	n.rotation = Vector3(slope, 0.0, clampf(lean, 0.0, 0.18))  # hanging down along the leg, inside the hand
	var mk := func(nm: String, size: Vector3, pos: Vector3, c: Color) -> void:
		var mi := MeshInstance3D.new()
		mi.name = nm
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.position = pos
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.metallic = 0.6 if c == steel else 0.0
		mat.roughness = 0.35 if c == steel else 0.8
		mi.material_override = mat
		n.add_child(mi)
	mk.call("carried_grip", Vector3(0.022, 0.11, 0.022), Vector3(0, 0.07, 0), grip)
	mk.call("carried_guard", Vector3(0.012, 0.012, 0.075), Vector3(0, 0.012, 0.01), grip.lightened(0.3))
	# the blade: one thin piece along a gentle curve back, narrowing to its point (no steps along it)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 16
	var spine := []
	var edge := []
	for i in segs + 1:
		var t := float(i) / segs
		var y := -0.62 * t
		var zb := 0.06 * t * t                       # (curving back)
		var w := 0.034 * (1.0 - 0.6 * t) if i < segs else 0.0
		spine.append(Vector3(0, y, zb - 0.004))
		edge.append(Vector3(0, y - (0.02 * t * t if i == segs else 0.0), zb + w - 0.004))
	for sx in [-0.002, 0.002]:
		for i in segs:
			var a: Vector3 = spine[i] + Vector3(sx, 0, 0)
			var b: Vector3 = spine[i + 1] + Vector3(sx, 0, 0)
			var c: Vector3 = edge[i + 1] + Vector3(sx * 0.3, 0, 0)
			var d: Vector3 = edge[i] + Vector3(sx * 0.3, 0, 0)
			for p in [a, b, c, a, c, d]:
				st.add_vertex(p)
	st.generate_normals()
	var blade := MeshInstance3D.new()
	blade.name = "carried_blade"
	blade.mesh = st.commit()
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = steel
	bmat.metallic = 0.6
	bmat.roughness = 0.35
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = bmat
	n.add_child(blade)
	return n


## Hair under a hat pressed into the crown (owner, 27 Dec 2026: "the hair style is smooshed by the hat"): every
## point of the visible hair above the band and outside the crown moved in to its wall (or down under its top).
## The hair mesh is copied first, so the shared kit isn't changed.
static func hat_press(fig: Node3D, hat_t: Transform3D, rb: float, rt: float, h: float) -> void:
	# (a hairstyle worn as its own layer is built after the hats: pressed then too, owner 30 Dec 2026: the head
	# and hair came through the top hat)
	var pend: Array = fig.get_meta("hat_presses", [])
	pend.append([hat_t, rb, rt, h])
	fig.set_meta("hat_presses", pend)
	var inv := hat_t.affine_inverse()
	for mi in fig.find_children("hair_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.visible or m.mesh == null:
			continue
		var skinned := m.skin != null and m.skeleton != NodePath()
		var t := mesh_xform(fig, m)
		if skinned:
			continue                              # (long hair is not worn under these hats)
		var ti := t.affine_inverse()
		var am := ArrayMesh.new()
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var q := inv * (t * v[i])
				if q.y < -0.002:
					continue
				var u := clampf(q.y / h, 0.0, 1.0)
				var lim := lerpf(rb, rt, u)
				var flat := Vector2(q.x, q.z)
				if flat.length() > lim:
					flat = flat.normalized() * lim
				q = Vector3(flat.x, minf(q.y, h), flat.y)
				v[i] = ti * (hat_t * q)
			arr[Mesh.ARRAY_VERTEX] = v
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.mesh.surface_get_format(si) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			am.surface_set_material(si, m.mesh.surface_get_material(si))
		m.mesh = am


## A skinned hair layer pressed into a hat's crown, as hat_press does for the kit's hair: each point above the band
## and outside the crown moved in to its wall, carried back through its own bones to where it rests.
static func hat_press_layers(fig: Node3D) -> void:
	var pend: Array = fig.get_meta("hat_presses", [])
	if pend.is_empty():
		return
	for mi in fig.find_children("garment_hair_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var skel := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skeleton != NodePath() else null
		if skel == null or m.skin == null:
			continue
		var ts := Transform3D()
		var node: Node = skel
		while node != null and node != fig:
			if node is Node3D:
				ts = (node as Node3D).transform * ts
			node = node.get_parent()
		_idle_pose(fig, skel)
		var mats := []
		for b in m.skin.get_bind_count():
			var bi := m.skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(m.skin.get_bind_name(b))
			mats.append(_gp(skel, bi) * m.skin.get_bind_pose(b) if bi >= 0 else Transform3D())
		var arr := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		var moved := false
		for i in v.size():
			var cx := Vector3.ZERO
			var cy := Vector3.ZERO
			var cz := Vector3.ZERO
			var co := Vector3.ZERO
			var tw := 0.0
			for j in per:
				var wt := w[i * per + j]
				if wt > 0.0:
					var mm := mats[bones[i * per + j]] as Transform3D
					cx += mm.basis.x * wt
					cy += mm.basis.y * wt
					cz += mm.basis.z * wt
					co += mm.origin * wt
					tw += wt
			if tw <= 0.0:
				continue
			var full := ts * Transform3D(Basis(cx / tw, cy / tw, cz / tw), co / tw)
			var q0 := full * v[i]
			var q := q0
			for pr in pend:
				var ht: Transform3D = pr[0]
				var l := ht.affine_inverse() * q
				if l.y < -0.002:
					continue
				var hh: float = pr[3]
				var lim := lerpf(float(pr[1]) - 0.008, float(pr[2]) - 0.008, clampf(l.y / hh, 0.0, 1.0))
				var flat := Vector2(l.x, l.z)
				if flat.length() > lim + 0.03:
					continue                            # (hair beside the hat, not under it)
				if flat.length() > lim:
					flat = flat.normalized() * lim
				l = Vector3(flat.x, minf(l.y, hh - 0.01), flat.y)
				q = ht * l
			if q.distance_to(q0) > 1e-6:
				v[i] = full.affine_inverse() * q
				moved = true
		if moved:
			arr[Mesh.ARRAY_VERTEX] = v
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.mesh = am


## Where a mesh hung on a bone (hair on the head) sits in the figure, by the bone's idle pose (see posed()).
static func mesh_xform(fig: Node3D, m: MeshInstance3D) -> Transform3D:
	var tb := Transform3D()
	var node: Node = m
	while node != null and node != fig:
		if node is BoneAttachment3D and node.get_parent() is Skeleton3D:
			var sk := node.get_parent() as Skeleton3D
			_idle_pose(fig, sk)
			var bi := sk.find_bone((node as BoneAttachment3D).bone_name)
			var tsk := Transform3D()
			var n2: Node = sk
			while n2 != null and n2 != fig:
				if n2 is Node3D:
					tsk = (n2 as Node3D).transform * tsk
				n2 = n2.get_parent()
			return tsk * (_gp(sk, bi) if bi >= 0 else Transform3D()) * tb
		if node is Node3D:
			tb = (node as Node3D).transform * tb
		node = node.get_parent()
	return tb
