// A garment as its own layer (owner, 27 Dec 2026): a shell over the layer beneath, made from the body's own surface
// so it moves exactly with it. Its map: R where the garment is (crisp edges: neckline, cuffs, hem), G its detail
// (placket, pockets, yoke, seams; 0.64 is plain cloth).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D garment_tex : filter_linear;   // (no mipmaps: averaged across UV seams, they cut cracks)
uniform vec4 col : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// a layer over this one (the coat over the Henley): where it covers fully (its map's B), this isn't drawn
uniform sampler2D hide_tex : filter_nearest;
uniform float hide_on = 0.0;
// a shadow cast on it by the garment over it (the coat's collar: two triangles inside the V, owner 28 Dec 2026)
uniform sampler2D shadow_tex : source_color, hint_default_white, filter_linear;
uniform float shadow_on = 0.0;

void fragment() {
	vec4 g = texture(garment_tex, UV);
	if (g.r < 0.5) discard;
	if (hide_on > 0.5 && texture(hide_tex, UV).b > 0.5) discard;
	ALBEDO = col.rgb * g.g;

	if (g.a < 0.75) ALBEDO = vec3(0.96, 0.94, 0.9);     // its buttons
	ROUGHNESS = 0.85;
}
