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
uniform float flat_plain = 1.0;          // (a piece with no map, as a skirt: its cloth as the tops' plain cloth)
// embroidery (owner, 30 Dec 2026): its own colours over the cloth, A where it's stitched, by UV
uniform sampler2D emb_tex : source_color, filter_linear;
uniform float emb_on = 0.0;
uniform float lining = 0.0;              // (clothes, not hair: their inside a little darker than the cloth)

// ribbing (owner, 28 Dec 2026: the sweater's collar and cuffs): UV2.x the place round the neck or arm in metres,
// UV2.y 1 where it's ribbed; soft ribs 7 mm apart, in place of the map's knit
uniform float rib_pitch = 0.007;

void fragment() {
	vec3 c = col.rgb * COLOR.r * COLOR.g;
	// (UV2.y: 1 a collar's rib; 10 + metres from a hem or cuff's edge, ribbed within 3.5 cm of it; between them,
	// where a face runs from one to the other, plain cloth)
	float aa = clamp(1.5 - 2.0 * fwidth(UV2.x) / rib_pitch, 0.0, 1.0);   // (faded where finer than the screen shows)
	float rib = 0.88 + 0.12 * smoothstep(-0.4, 0.4, sin(6.2832 * UV2.x / rib_pitch));
	bool collar = UV2.y > 0.5 && UV2.y < 1.5;
	bool band = UV2.y > 9.5 && UV2.y - 10.0 < 0.035;
	if (collar) {
		c *= detail_plain * mix(0.94, rib, aa);
	} else if (band) {
		c *= 0.56 * mix(0.94, rib, aa);                                   // (a band, darker)
	} else if (UV2.y > 9.5 && UV2.y - 10.0 < 0.09) {
		c *= detail_plain;                         // (plain just above the band: the map's old band edge streaked)
	} else if (detail_on > 0.5) {
		// (only where the map has the garment: past its edge the map is empty, G 0 and A 0, which read as a dark
		// fleck and a button along the piece's edges)
		vec4 dt = texture(detail_tex, UV);
		c *= dt.r > 0.5 ? dt.g : detail_plain;
		if (dt.r > 0.97 && dt.a > 0.25 && dt.a < 0.75) c = vec3(0.96, 0.94, 0.9);
	} else {
		c *= flat_plain;
	}
	if (emb_on > 0.5 && FRONT_FACING) {
		vec4 em = texture(emb_tex, UV);
		c = mix(c, em.rgb * COLOR.r * COLOR.g, em.a);
	}
	// (its inside, where it shows: a little darker than its cloth; owner's rule, 30 Dec 2026)
	if (!FRONT_FACING) {
		// (owner, 30 Dec 2026, 19:43: a little darker than the cloth, not a white version of it)
		if (lining > 0.5) c = col.rgb * 0.72 * COLOR.r * COLOR.g * flat_plain;
		else c *= COLOR.b;
	}
	if (shadow_on > 0.5 && FRONT_FACING) c *= mix(1.0, texture(shadow_tex, UV).r, COLOR.a);                          // its inside: the lining darker, a facing barely
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
