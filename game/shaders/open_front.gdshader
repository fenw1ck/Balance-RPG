// A coat's skirts, open down the front to match the coat above (UV2: where each point was across and up the
// figure when made; COLOR.r 1 in front).
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.42, 0.26, 0.16, 1.0);

void fragment() {
	float w = 0.08 + 0.06 * clamp((1.0 - UV2.y) / 0.7, 0.0, 1.0);
	if (COLOR.r > 0.5 && abs(UV2.x) < w) discard;
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
}
