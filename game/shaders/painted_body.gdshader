shader_type spatial;
// A person's body with their clothes painted on in layers (owner, 26 Dec 2026): the skin, then each garment
// where its mask says (R shirt, G trousers, B boots) in the person's colour, the shirt's knit or trim detail
// from the mask's alpha, then an upper layer (Acorn's vines) over everything. Clothes that change the outline
// (hair, hats, coat hems, skirts) are shapes of their own.

uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
varying float skin_v;                    // (how much of it here is bare skin, not cloth painted on)
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform sampler2D over_tex : source_color, filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 top_col : source_color = vec4(1.0);      // multiplies the knit (a mid grey, as the shells were)
uniform vec4 trouser_col : source_color = vec4(0.23, 0.23, 0.23, 1.0);
uniform vec4 boot_col : source_color = vec4(0.29, 0.2, 0.15, 1.0);
uniform float use_mask = 1.0;
uniform float use_over = 0.0;
// shirts and coats (owner, 27 Dec 2026): a second map, R the sleeves (0.5 at the cuffs), G a coat's body with its
// front open, B a shirt's open neck, A a shirt's own detail (placket, collar, yoke, pockets) in place of the knit
uniform sampler2D extra_tex : filter_linear_mipmap;
uniform float shirt_mode = 0.0;
uniform float coat_mode = 0.0;
uniform vec4 coat_col : source_color = vec4(0.42, 0.26, 0.16, 1.0);
// necklines (owner, 27 Dec 2026): R a clean scoop, G a V in front; neck_mode 1 scoop, 2 V
uniform sampler2D neck_tex : filter_linear_mipmap;
uniform float neck_mode = 0.0;
uniform float coat_neck = 0.0;
// garments as layers (owner, 27 Dec 2026): where a layer over the body covers it fully (hide_tex B) the body isn't
// drawn, and with top_off the top is no longer painted on (it's a layer of its own)
uniform sampler2D hide_tex : filter_nearest;
uniform float hide_on = 0.0;
// how far in from the hidden part's edge the body stays drawn, in texels of hide_tex (a sewn garment, which stands
// off the body, needs it: seen at a slant its edge doesn't reach the edge of what it hides; owner 28 Dec 2026)
uniform float hide_erode = 0.0;
uniform float top_off = 0.0;
uniform sampler2D hide_tex2 : filter_nearest;      // a second layer over the body (trousers)
uniform float hide_on2 = 0.0;
uniform sampler2D hide_tex3 : filter_nearest;      // a third (boots, under sewn trousers)
uniform float hide_on3 = 0.0;
uniform float boots_off = 0.0;           // (sandals: bare feet, no boots painted on; 31 Dec 2026)
uniform float trousers_off = 0.0;        // under a long coat: the shirt stops at the coat's top edge (neck_tex B)

void fragment() {
	if (hide_on > 0.5 && texture(hide_tex, UV).b > 0.5) {
		if (hide_erode <= 0.0) discard;
		vec2 tx = hide_erode / vec2(textureSize(hide_tex, 0));
		if (texture(hide_tex, UV + vec2(tx.x, 0.0)).b > 0.5 && texture(hide_tex, UV - vec2(tx.x, 0.0)).b > 0.5
				&& texture(hide_tex, UV + vec2(0.0, tx.y)).b > 0.5 && texture(hide_tex, UV - vec2(0.0, tx.y)).b > 0.5)
			discard;
	}
	if (hide_on3 > 0.5 && texture(hide_tex3, UV).b > 0.5) {
		vec2 tx3 = max(hide_erode, 1.0) / vec2(textureSize(hide_tex3, 0));
		if (texture(hide_tex3, UV + vec2(tx3.x, 0.0)).b > 0.5 && texture(hide_tex3, UV - vec2(tx3.x, 0.0)).b > 0.5
				&& texture(hide_tex3, UV + vec2(0.0, tx3.y)).b > 0.5 && texture(hide_tex3, UV - vec2(0.0, tx3.y)).b > 0.5)
			discard;
	}
	if (hide_on2 > 0.5 && texture(hide_tex2, UV).b > 0.5) {
		if (hide_erode <= 0.0) discard;
		vec2 tx2 = hide_erode / vec2(textureSize(hide_tex2, 0));
		if (texture(hide_tex2, UV + vec2(tx2.x, 0.0)).b > 0.5 && texture(hide_tex2, UV - vec2(tx2.x, 0.0)).b > 0.5
				&& texture(hide_tex2, UV + vec2(0.0, tx2.y)).b > 0.5 && texture(hide_tex2, UV - vec2(0.0, tx2.y)).b > 0.5)
			discard;
	}
	vec3 c = texture(skin_tex, UV).rgb * skin_tint.rgb;
	vec4 m = texture(mask_tex, UV) * use_mask;
	vec4 x = texture(extra_tex, UV);
	float det = mix(texture(mask_tex, UV).a, x.a, shirt_mode);
	float shirt_w = m.r * (1.0 - x.b * shirt_mode) * (1.0 - top_off);   // the open neck shows the skin
	vec4 nk = texture(neck_tex, UV);
	shirt_w *= 1.0 - step(0.5, neck_mode) * (1.0 - step(1.5, neck_mode)) * nk.r - step(1.5, neck_mode) * nk.g;
	shirt_w *= 1.0 - coat_neck * nk.b;
	c = mix(c, top_col.rgb * det, shirt_w);
	// a coat over it: its body and sleeves in the coat's colour, the cuffs a darker leather
	float coat_w = m.r * coat_mode * max(x.g, step(0.25, x.r));
	vec3 cc = coat_col.rgb * mix(1.0, 0.62, step(0.25, x.r) * (1.0 - step(0.75, x.r)));
	c = mix(c, cc, coat_w);
	c = mix(c, trouser_col.rgb, m.g * (1.0 - trousers_off));
	c = mix(c, boot_col.rgb * texture(mask_tex, UV).a / 0.64, m.b * (1.0 - boots_off));
	vec4 o = texture(over_tex, UV);
	c = mix(c, o.rgb, o.a * use_over);
	ALBEDO = c;
	skin_v = 1.0 - clamp(shirt_w + coat_w + m.g * (1.0 - trousers_off) + m.b * (1.0 - boots_off) + o.a * use_over, 0.0, 1.0);
	ROUGHNESS = mix(0.72, 0.85, clamp(m.r + m.g + m.b, 0.0, 1.0));   // (skin less shiny: 30 Dec 2026, the light upper chest had washed out to a pale patch)
}


// (bare skin lit as skin is: the light carried a little round into its shade, and warm, reddish there, as light
// scattered under the skin comes back; not flat grey. Owner, 31 Dec 2026 at 17:52: the skin on Joy Walking's breasts
// had shaded grey-blue. Cloth painted on keeps plain light.)
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lam = clamp(ndl, 0.0, 1.0);
	float wrapd = clamp((ndl + 0.45) / 1.45, 0.0, 1.0);
	vec3 warm = mix(vec3(1.0, 0.55, 0.45), vec3(1.0), smoothstep(-0.1, 0.55, ndl));
	vec3 d = mix(vec3(lam), vec3(wrapd) * warm, skin_v * 0.85);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sp = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(16.0, 40.0, skin_v)) * mix(0.03, 0.045, skin_v) * lam;
	SPECULAR_LIGHT += sp * ATTENUATION * LIGHT_COLOR;
}
