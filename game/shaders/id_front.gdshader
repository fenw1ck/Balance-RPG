// The third identification pass (tools/portraits.gd, PORTRAITS_ID=3): a garment's own flat colour on its outside,
// half as bright on its inside (seen across an opening, as a hood's lining), so the checks can tell them apart.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 col : source_color;
void fragment() {
	ALBEDO = FRONT_FACING ? col.rgb : col.rgb * 0.5;
}
