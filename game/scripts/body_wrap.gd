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
				if absf(q.x) < 0.26 and q.y > 0.85 and q.y < 1.66:
					out.append(q)
		if out.size() > 0:
			return out
	return out


## A mesh's vertices as the figure stands (skinned by its skeleton's pose: the bind pose is a T-pose, the
## figure stands with its arms down), in the figure's space.
static func posed(fig: Node3D, m: MeshInstance3D) -> PackedVector3Array:
	var t := Transform3D()
	var node: Node = m
	while node != null and node != fig:
		if node is Node3D:
			t = (node as Node3D).transform * t
		node = node.get_parent()
	var arr := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var skel := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skeleton != NodePath() else null
	var out := PackedVector3Array()
	if skel == null or m.skin == null or arr[Mesh.ARRAY_BONES] == null:
		for p in v:
			out.append(t * p)
		return out
	# the skeleton's transform, not the mesh's own: skinned vertices are placed by the bones
	var ts := Transform3D()
	node = skel
	while node != null and node != fig:
		if node is Node3D:
			ts = (node as Node3D).transform * ts
		node = node.get_parent()
	_idle_pose(fig, skel)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var mats := []
	for b in m.skin.get_bind_count():
		var bi := m.skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(m.skin.get_bind_name(b))
		mats.append(skel.get_bone_global_pose(bi) * m.skin.get_bind_pose(b) if bi >= 0 else Transform3D())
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
static func strap(fig: Node3D, side: float, r: float, col: Color, hip_y := 0.98, hip_x := 0.15) -> MeshInstance3D:
	var key := "%s|%s|%s|%s" % [_key(fig), side, r, hip_y]
	var path: PackedVector3Array = _cache.get(key, PackedVector3Array())
	if path.is_empty():
		path = _path(torso_points(fig), side, r, hip_y, hip_x)
		_cache[key] = path
	return tube(path, r, col)


static func _key(fig: Node3D) -> String:
	var s := ""
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).visible and String(mi.name).begins_with("outfit_"):
			s += String(mi.name)
	var m := fig.get_child(0)
	return s + String(m.scene_file_path if m else "")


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
	var n := 10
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
		for k in ROUND:
			var a := TAU * k / ROUND
			var d := Vector2(sin(a), -cos(a))
			var best := 0.0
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


## A garment that hangs from y_top to y_hem round the body, as close as `ease`, widening by `flare` at the hem
## (more toward the bottom). y_from..y_to draws only part of it (a ribbon on a skirt, an apron's band) on the
## same shape; arc < TAU makes a panel centred at `facing` (0 the front, PI the back).
static func skirt(fig: Node3D, y_top: float, y_hem: float, col: Color, flare := 0.0, ease := 0.012,
		y_from := INF, y_to := INF, arc := TAU, facing := 0.0) -> MeshInstance3D:
	var y0 := y_top if y_from == INF else y_from
	var y1 := y_hem if y_to == INF else y_to
	var rows := maxi(2, int(absf(y0 - y1) / 0.03) + 1)
	var cols := ROUND if arc >= TAU - 0.001 else maxi(3, int(ROUND * arc / TAU) + 1)
	var grid := []
	for i in rows:
		var y := lerpf(y0, y1, float(i) / (rows - 1))
		var t := clampf((y_top - y) / maxf(y_top - y_hem, 0.01), 0.0, 1.0)
		var r := hang(fig, y_top, y_hem, y)
		var row := []
		for j in cols:
			var a := facing + (TAU * j / ROUND if arc >= TAU - 0.001 else lerpf(-arc * 0.5, arc * 0.5, float(j) / (cols - 1)))
			var f := fposmod(a / TAU * ROUND, ROUND)
			var k := int(f)
			var rad := lerpf(r[k], r[(k + 1) % ROUND], f - k) + ease + flare * t * t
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


## The outline a garment hanging from y_top has at y: it never narrows as it falls past the widest part above
## (it hangs from the hips), so every piece on the same garment (its ribbon, an apron) shares one shape.
static func hang(fig: Node3D, y_top: float, y_hem: float, y: float) -> PackedFloat32Array:
	var r := outline(fig, y_top).duplicate()
	var yy := y_top
	while yy > y + 0.0001:
		yy = maxf(yy - 0.03, y)
		var o := outline(fig, yy)
		var t := clampf((y_top - yy) / maxf(y_top - y_hem, 0.01), 0.0, 1.0)
		for k in ROUND:
			r[k] = maxf(o[k], r[k] - 0.002) if t > 0.25 else o[k]
	return r


## A band round the body (a sash, an obi), close to it.
static func band(fig: Node3D, y0: float, y1: float, col: Color, ease := 0.01) -> MeshInstance3D:
	return skirt(fig, y1, y0, col, 0.0, ease)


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
	for i in n:
		var a := TAU * i / n                       # 0 the front (-z)
		var h := top - lerpf(drop_front, drop_back, (1.0 - cos(a)) * 0.5)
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
		if not (mi as MeshInstance3D).visible:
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
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var front_z := 0.0                                   # the eyes' front
	for mi in fig.find_children("eyes", "MeshInstance3D", true, false):
		for q in posed(fig, mi):
			front_z = minf(front_z, q.z)
	# the cups: bigger than the eyeballs, covering from just below the brows to the cheekbones, their lenses in
	# the plane through the brows and cheekbones (the face's own tilt), in front of the eyes, the nose and the
	# bridge of the nose (owner, 26 Dec 2026)
	var skull := skull_points(fig)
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
	if up:
		cy = hairline(fig) + 0.024
		var hz := 0.0
		for q in head_points(fig):
			if absf(q.y - cy) < 0.01 and absf(q.x) < 0.05:
				hz = minf(hz, q.z)
		cz = hz - 0.01
		tilt = -0.6                                      # resting on the head, facing up and out
	var cups: Array[Vector3] = []
	for e in eyes:
		var c := Vector3(e.x * 1.08, cy, cz)
		cups.append(c)
		var cup := A_cyl(0.026, 0.018, frame)
		cup.rotation = Vector3(PI * 0.5 - tilt, 0, 0)
		cup.position = c
		n.add_child(cup)
		var g := A_cyl(0.021, 0.004, glass)
		g.rotation = cup.rotation
		g.position = c + cup.basis * Vector3(0, -0.01, 0)
		n.add_child(g)
	var bz := minf(nose_z - 0.008, cz) if not up else cz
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
	var pts := head_points(fig)
	var eyes := eye_centres(fig)
	var ey: float = (eyes[0].y + eyes[1].y) * 0.5
	var top := -INF
	for q in pts:
		top = maxf(top, q.y)
	var edge := hairline(fig) + 0.018                     # a band of hair shows under the hood's front edge
	var bottom := ey - 0.15
	var rows := 14
	var grid := []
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
	for i in rows + 1:
		var y := lerpf(top + ease, bottom, float(i) / rows)
		var row := []
		for k in ROUND:
			var a := TAU * k / ROUND
			var d := Vector2(sin(a), -cos(a))
			var best := 0.0
			for q in pts:
				if absf(q.y - y) < 0.012:
					best = maxf(best, (q.x - cx) * d.x + (q.z - cz) * d.y)
			if i == 0:
				best = 0.0
			row.append(Vector3(cx + d.x * (best + ease), y, cz + d.y * (best + ease)))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows:
		for k in ROUND:
			var a := TAU * (k + 0.5) / ROUND
			var y: float = (grid[i][k] as Vector3).y
			if y < edge and absf(wrapf(a, -PI, PI)) < 1.25:     # open round the face below the edge
				continue
			var k2 := (k + 1) % ROUND
			for v in [grid[i][k], grid[i][k2], grid[i + 1][k], grid[i][k2], grid[i + 1][k2], grid[i + 1][k]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "hood"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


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
