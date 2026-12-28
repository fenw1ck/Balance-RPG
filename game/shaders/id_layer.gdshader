// The identification render's colour for a garment layer (tools/portraits.gd, PORTRAITS_ID=1): flat blue, drawn
// only where the layer is drawn in the game (its map's R, less where a layer over it hides it), so the measured
// check's holes aren't the layer's invisible part.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D garment_tex : filter_linear;
uniform sampler2D hide_tex : filter_nearest;
uniform float hide_on = 0.0;

void fragment() {
	if (texture(garment_tex, UV).r < 0.5) discard;
	if (hide_on > 0.5 && texture(hide_tex, UV).b > 0.5) discard;
	ALBEDO = vec3(0.0, 0.0, 1.0);
}
