// A folded collar (owner, 27 Dec 2026). UV.y across it: 0 its base on the coat, 0.5 the fold, 1 its loose edge.
// The side facing the neck (inside the fold) is darker, for depth; a crease along the fold and a line along the loose
// edge give it definition; matte, so it never catches the light as white.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.42, 0.26, 0.16, 1.0);

void fragment() {
	vec3 c = albedo.rgb;
	// which side faces the neck: its normal pointing in toward the body's axis
	vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 pw = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 axis = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 to_axis = axis.xz - pw.xz;
	bool inner = dot(nw.xz, to_axis) > 0.0;
	// its outside faces up into the light where the coat's back faces away from it: toned down to read as the
	// same cloth (it read as white from behind, owner 27 Dec 2026); the inside darker still, for depth
	c *= inner ? 0.6 : 0.84;
	float d_fold = abs(UV.y - 0.5);
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.06, d_fold));      // the fold's crease
	c *= mix(0.8, 1.0, smoothstep(0.0, 0.05, 1.0 - UV.y));   // the loose edge
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
