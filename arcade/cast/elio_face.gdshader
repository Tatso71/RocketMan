shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform sampler2D expressions : filter_linear_mipmap, repeat_disable;
uniform int expression = 0;
void fragment() {
	vec2 uv = UV;
	// Align the eyes across the six poses in the first two atlas rows.
	float cell = float(expression);
	vec2 tile = vec2(mod(cell,3.),floor(cell/3.));
	vec2 center = vec2(.49,.485);
	if (tile.x == 1.) { center.x = .475; }
	if (tile.y == 1.) { center.y = .46; }
	vec4 face = texture(expressions,(clamp(uv-.5+center,.004,.996)+tile)/3.,-.65);
	if (face.a < .5) { discard; }
	ALBEDO = OUTPUT_IS_SRGB ? face.rgb : pow(face.rgb,vec3(2.2));
}
