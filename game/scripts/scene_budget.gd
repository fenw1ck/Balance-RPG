class_name SceneBudget
## Keeps the 3D scenes inside the browser's frame (the performance plan, G1 for the 3D north: Crystal,
## the trail, Ken's yard, the station, the vista). Measured with tests/frame_probe_3d.gd, 16 Dec 2026: the
## cost was drawing (up to 870 draw calls and 370,000 triangles a frame in Ken's yard), not scripts (about
## 4 ms). Godot's own settings do the work:
## - built-in shapes (spheres, cylinders, tori, capsules) keep only the segments they need: a torus was
##   4,000 triangles, a sphere 4,000;
## - small things stop casting shadows (the shadow pass draws everything a second time) and the sun's
##   shadow reaches only as far as it shows;
## - far, small things fade out with visibility ranges, so they are not drawn at all.

const SHADOW_MIN := 0.6       # things smaller than this (m) cast no shadow
const FAR := 90.0             # small things are drawn out to here, then fade
const SMALL := 3.0            # what counts as small for fading (m across)


static func apply(root: Node) -> void:
	for n in root.find_children("*", "", true, false):
		if n is MeshInstance3D:
			_mesh(n)
		elif n is DirectionalLight3D and (n as DirectionalLight3D).shadow_enabled:
			var l := n as DirectionalLight3D
			l.directional_shadow_max_distance = minf(l.directional_shadow_max_distance, 60.0)
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	merge_statics(root)        # after the shapes are trimmed, so the merged meshes are the light ones


static func _mesh(mi: MeshInstance3D) -> void:
	var m := mi.mesh
	if m is SphereMesh:
		var s := m as SphereMesh
		s.radial_segments = mini(s.radial_segments, 16)
		s.rings = mini(s.rings, 8)
	elif m is CylinderMesh:
		var c := m as CylinderMesh
		c.radial_segments = mini(c.radial_segments, 14)
		c.rings = mini(c.rings, 1)
	elif m is TorusMesh:
		var t := m as TorusMesh
		t.rings = mini(t.rings, 18)
		t.ring_segments = mini(t.ring_segments, 8)
	elif m is CapsuleMesh:
		var cp := m as CapsuleMesh
		cp.radial_segments = mini(cp.radial_segments, 12)
		cp.rings = mini(cp.rings, 4)
	if m == null:
		return
	if mi.skeleton != NodePath():   # the dogs and people are always drawn; their small parts cast no shadow
		var sz := mi.get_aabb().size
		if maxf(sz.x, maxf(sz.y, sz.z)) < 0.3:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var size := mi.get_aabb().size * mi.global_transform.basis.get_scale().abs() if mi.is_inside_tree() else mi.get_aabb().size
	var across := maxf(size.x, maxf(size.y, size.z))
	var flat := size.y < 0.04 * maxf(size.x, size.z)      # the ground and ice: they take shadows, cast none
	if across < SHADOW_MIN or flat:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if across < SMALL and mi.visibility_range_end == 0.0:
		mi.visibility_range_end = FAR
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED   # fading blends: dearer than a pop at 90 m


## Static boxes and shapes in one mesh (owner's step 4, 17 Dec 2026: fewer draw calls). Under each parent,
## the unnamed, plain-coloured, opaque built-in shapes (benches, tables, dog houses, corridors) become one
## mesh with their colours in its vertices: one draw call where there were dozens. Named nodes (things the
## code moves or hides), textured, glowing or see-through ones, and skinned meshes are left alone.
static func merge_statics(root: Node) -> int:
	var merged := 0
	var parents: Array = [root] + root.find_children("*", "Node3D", true, false)
	for par in parents:
		var take: Array = []
		for c in par.get_children():
			if _mergeable(c):
				take.append(c)
		if take.size() < 3:
			continue
		for shadow in [true, false]:
			var parts: Array = []
			for c in take:
				var mi := c as MeshInstance3D
				if (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) == shadow:
					parts.append([mi.mesh, mi.transform, (mi.material_override as StandardMaterial3D).albedo_color])
			if parts.is_empty():
				continue
			var one := MeshInstance3D.new()
			one.name = "Merged"
			one.mesh = StationLabs.merged(parts)
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.85
			one.material_override = m
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			par.add_child(one)
		for c in take:
			par.remove_child(c)
			c.queue_free()
		merged += take.size()
	return merged


static func _mergeable(n: Node) -> bool:
	if not (n is MeshInstance3D) or not String(n.name).begins_with("@") or n.get_child_count() > 0 or n.get_script() != null:
		return false
	var mi := n as MeshInstance3D
	if not mi.visible or mi.skeleton != NodePath() or not (mi.mesh is PrimitiveMesh) or mi.mesh.get_surface_count() != 1:
		return false
	var m := mi.material_override as StandardMaterial3D
	if m == null or m.albedo_texture != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled \
			or m.albedo_color.a < 1.0 or m.vertex_color_use_as_albedo or m.cull_mode != BaseMaterial3D.CULL_BACK:
		return false
	return true


## Repeats of one mesh (the spruces round Ken's yard) drawn as one MultiMesh: a draw call for them all.
## Only for scenes that never move or hide a single one of them (the caller decides).
static func instance_repeats(root: Node3D, at_least := 4) -> int:
	var groups := {}
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.skeleton != NodePath() or not m.is_visible_in_tree() or m.get_child_count() > 0 or m.get_script() != null:
			continue
		var key := "%d/%d" % [m.mesh.get_instance_id(), m.material_override.get_instance_id() if m.material_override else 0]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(m)
	var done := 0
	var inv := root.global_transform.affine_inverse()
	for key in groups:
		var list: Array = groups[key]
		if list.size() < at_least:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = (list[0] as MeshInstance3D).mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, inv * (list[i] as MeshInstance3D).global_transform)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Instanced"
		mmi.multimesh = mm
		mmi.material_override = (list[0] as MeshInstance3D).material_override
		mmi.cast_shadow = (list[0] as MeshInstance3D).cast_shadow
		root.add_child(mmi)
		for m in list:
			(m as Node).queue_free()
		done += list.size()
	return done
