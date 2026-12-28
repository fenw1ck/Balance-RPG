// A garment built in Blender as a single sewn piece (owner, 27 Dec 2026; Art-Assets engine/people/garments.py).
// COLOR.r its shade (1 cloth, 0.62 a turned-back cuff, less in shadow), COLOR.g its creases (the collar's fold),
// COLOR.b how dark its inside is (the lining darker, for depth; a facing or a collar's stand barely); matte.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// the collar's shadow on the coat's own body (a map in the body's texture; owner 28 Dec 2026)
uniform sampler2D shadow_tex : source_color, hint_default_white, filter_linear;
uniform float shadow_on = 0.0;

void fragment() {
	vec3 c = col.rgb * COLOR.r * COLOR.g;
	if (!FRONT_FACING) c *= COLOR.b;
	if (shadow_on > 0.5 && FRONT_FACING) c *= texture(shadow_tex, UV).r;                          // its inside: the lining darker, a facing barely
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
