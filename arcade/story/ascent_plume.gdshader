shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform float throttle : hint_range(0.0, 1.0) = 1.0;
uniform float phase = 0.0;

void fragment() {
	float y = UV.y;
	float ripples = .93 + .07 * sin(y * 28.0 - TIME * 34.0 + phase);
	float width = mix(.36, .025, pow(y, .75)) * ripples;
	float edge = abs(UV.x - .5) / width;
	float sheath = 1.0 - smoothstep(.15, 1.0, edge);
	float core = (1.0 - smoothstep(.0, .39, edge)) * (1.0 - smoothstep(.04, .58, y));
	float tail = pow(1.0 - y, 1.8);
	ALBEDO = mix(vec3(.12,.58,1.0), vec3(.87,.99,1.0), core);
	ALPHA = (sheath * .55 + core * .45) * tail * mix(.55, 1.0, throttle);
}
