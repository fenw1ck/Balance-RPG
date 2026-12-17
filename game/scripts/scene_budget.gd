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
	if m == null or mi.skeleton != NodePath():
		return                     # the dogs and people keep their shadows and are always drawn
	var size := mi.get_aabb().size * mi.global_transform.basis.get_scale().abs() if mi.is_inside_tree() else mi.get_aabb().size
	var across := maxf(size.x, maxf(size.y, size.z))
	var flat := size.y < 0.04 * maxf(size.x, size.z)      # the ground and ice: they take shadows, cast none
	if across < SHADOW_MIN or flat:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if across < SMALL and mi.visibility_range_end == 0.0:
		mi.visibility_range_end = FAR
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED   # fading blends: dearer than a pop at 90 m
