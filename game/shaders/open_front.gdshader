// A coat's skirts, open down the front, their edges starting exactly where the coat's body has its front edges at
// the waist (edge_l, edge_r: measured) and opening a little as they hang (UV2: where each point was across and up
// the figure when made; COLOR.r 1 in front).
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.42, 0.26, 0.16, 1.0);
uniform float edge_l = -0.08;
uniform float edge_r = 0.08;

void fragment() {
	float widen = 0.06 * clamp((1.02 - UV2.y) / 0.7, 0.0, 1.0);
	if (COLOR.r > 0.5 && UV2.x > edge_l - widen && UV2.x < edge_r + widen) discard;
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
}
