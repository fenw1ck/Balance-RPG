shader_type spatial;
// Woven straw (owner, 31 Dec 2026 at 17:52: a sun hat "will have a woven pattern"): strands over and under, each a
// little rounded and lighter down its middle, the crossings shaded. UV in metres along and across the weave.
render_mode cull_disabled;
uniform vec4 col : source_color = vec4(0.91, 0.82, 0.54, 1.0);
uniform float density = 170.0;          // (strands a metre: about 6 mm each)

void fragment() {
	vec2 g = UV * density;
	vec2 f = fract(g);
	vec2 i = floor(g);
	float over = mod(i.x + i.y, 2.0);
	float along = smoothstep(0.0, 0.18, f.x) * smoothstep(1.0, 0.82, f.x);
	float across = smoothstep(0.0, 0.18, f.y) * smoothstep(1.0, 0.82, f.y);
	float s = mix(across * (0.82 + 0.18 * sin(f.x * PI)), along * (0.82 + 0.18 * sin(f.y * PI)), over);
	float grain = 0.96 + 0.04 * sin((g.x * 0.37 + g.y * 0.53) * 9.0);
	ALBEDO = col.rgb * mix(0.62, 1.04, s) * grain;
	ROUGHNESS = 0.88;
}
