shader_type spatial;
// A person's body with their clothes painted on in layers (owner, 26 Dec 2026): the skin, then each garment
// where its mask says (R shirt, G trousers, B boots) in the person's colour, the shirt's knit or trim detail
// from the mask's alpha, then an upper layer (Acorn's vines) over everything. Clothes that change the outline
// (hair, hats, coat hems, skirts) are shapes of their own.

uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform sampler2D over_tex : source_color, filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 top_col : source_color = vec4(1.0);      // multiplies the knit (a mid grey, as the shells were)
uniform vec4 trouser_col : source_color = vec4(0.23, 0.23, 0.23, 1.0);
uniform vec4 boot_col : source_color = vec4(0.29, 0.2, 0.15, 1.0);
uniform float use_mask = 1.0;
uniform float use_over = 0.0;

void fragment() {
	vec3 c = texture(skin_tex, UV).rgb * skin_tint.rgb;
	vec4 m = texture(mask_tex, UV) * use_mask;
	c = mix(c, top_col.rgb * texture(mask_tex, UV).a, m.r);
	c = mix(c, trouser_col.rgb, m.g);
	c = mix(c, boot_col.rgb * texture(mask_tex, UV).a / 0.64, m.b);
	vec4 o = texture(over_tex, UV);
	c = mix(c, o.rgb, o.a * use_over);
	ALBEDO = c;
	ROUGHNESS = mix(0.55, 0.85, clamp(m.r + m.g + m.b, 0.0, 1.0));
}
