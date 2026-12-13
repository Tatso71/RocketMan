shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;

uniform vec3 tint;
uniform float opacity;

void fragment() {
	vec2 xy = UV * 2. - 1.;
	float falloff = max(0.,1. - length(xy));
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ALPHA = falloff * falloff * opacity;
}
