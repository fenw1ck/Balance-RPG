// A garment as its own layer (owner, 27 Dec 2026): a shell over the layer beneath, made from the body's own surface
// so it moves exactly with it. Its map: R where the garment is (crisp edges: neckline, cuffs, hem), G its detail
// (placket, pockets, yoke, seams; 0.64 is plain cloth).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D garment_tex : filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.5, 0.5, 0.5, 1.0);

void fragment() {
	vec4 g = texture(garment_tex, UV);
	if (g.r < 0.5) discard;
	ALBEDO = col.rgb * g.g;
	ROUGHNESS = 0.85;
}
