// A garment built in Blender as a single sewn piece (owner, 27 Dec 2026; Art-Assets engine/people/garments.py).
// COLOR.r its shade (1 cloth, 0.62 a turned-back cuff), COLOR.g its creases (the collar's fold); its inside darker
// than its outside, for depth; matte.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.5, 0.5, 1.0);

void fragment() {
	vec3 c = col.rgb * COLOR.r * COLOR.g;
	if (!FRONT_FACING) c *= 0.72;
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
