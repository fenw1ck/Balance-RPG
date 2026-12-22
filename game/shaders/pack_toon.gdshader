// One finish for every free pack (owner, 22 Dec 2026): models by different artists read as one game.
// The model's own colour (texture x base) is pulled toward the biome's two-tone ramp (dark -> light),
// lit in toon steps without shine. ramp = 0 keeps the model's colours (animals); 1 recolours fully.
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.1, 0.2, 0.15, 1.0);
uniform vec4 light : source_color = vec4(0.4, 0.55, 0.4, 1.0);
uniform float ramp : hint_range(0.0, 1.0) = 1.0;
uniform float cut : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec4 t = use_tex ? texture(tex, UV) : vec4(1.0);
	if (t.a < cut) {
		discard;
	}
	vec3 own = t.rgb * base.rgb;
	float l = clamp(dot(own, vec3(0.299, 0.587, 0.114)) * 1.5, 0.0, 1.0);
	ALBEDO = mix(own, mix(dark.rgb, light.rgb, l), ramp);
	ROUGHNESS = 1.0;
}
