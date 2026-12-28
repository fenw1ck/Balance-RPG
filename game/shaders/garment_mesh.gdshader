// A garment built in Blender as a single sewn piece (owner, 27 Dec 2026; Art-Assets engine/people/garments.py).
// COLOR.r its shade (1 cloth, 0.62 a turned-back cuff, less in shadow), COLOR.g its creases (the collar's fold),
// COLOR.b how dark its inside is (the lining darker, for depth; a facing or a collar's stand barely); matte.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// the collar's shadow on the coat's own body (a map in the body's texture; owner 28 Dec 2026)
uniform sampler2D shadow_tex : source_color, hint_default_white, filter_linear;
uniform float shadow_on = 0.0;
// a garment's own drawn detail (the Henley's placket, pockets, yoke, cuff seams and buttons) from its approved map,
// by the body's texture coordinates: G its shade (0.64 plain cloth: col is lifted by that), A < 0.75 a button
uniform sampler2D detail_tex : filter_linear;
uniform float detail_on = 0.0;
uniform float detail_plain = 0.64;       // (the map's plain cloth: past its edge, the piece is that)

void fragment() {
	vec3 c = col.rgb * COLOR.r * COLOR.g;
	if (detail_on > 0.5) {
		// (only where the map has the garment: past its edge the map is empty, G 0 and A 0, which read as a dark
		// fleck and a button along the piece's edges)
		vec4 dt = texture(detail_tex, UV);
		c *= dt.r > 0.5 ? dt.g : detail_plain;
		if (dt.r > 0.97 && dt.a > 0.25 && dt.a < 0.75) c = vec3(0.96, 0.94, 0.9);
	}
	if (!FRONT_FACING) c *= COLOR.b;
	if (shadow_on > 0.5 && FRONT_FACING) c *= texture(shadow_tex, UV).r;                          // its inside: the lining darker, a facing barely
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
