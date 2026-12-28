// A long coat's body, sleeves and cuffs as a shell just over the body, skinned with it (owner, 27 Dec 2026: the
// coat one garment from the shoulders to the hem, the cuffs a layer above the sleeves). Which parts are coat comes
// from the body's second map (R sleeves, 0.5 at the cuffs; G the coat's body, its front left open).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D extra_tex : filter_nearest;   // (blended, the sleeve edge passed through the cuffs' value and drew dark dots along it)
uniform vec4 coat_col : source_color = vec4(0.42, 0.26, 0.16, 1.0);
uniform float cuff_layer = 0.0;

void fragment() {
	vec4 x = texture(extra_tex, UV);
	bool cuff = x.r > 0.25 && x.r < 0.75;
	bool sleeve = x.r >= 0.75;
	bool body = x.g > 0.5;
	if (cuff_layer > 0.5) {
		if (!cuff) discard;
		ALBEDO = coat_col.rgb * 0.62;
	} else {
		if (!(body || sleeve || cuff)) discard;
		ALBEDO = coat_col.rgb;
	}
	ROUGHNESS = 0.9;
}
