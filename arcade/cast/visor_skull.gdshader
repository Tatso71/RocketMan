shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, depth_draw_never;

uniform float opacity : hint_range(0., 1.);

void fragment() {
	// The suit mesh stores gloss in the vertex alpha channel.
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ALPHA = opacity;
}
