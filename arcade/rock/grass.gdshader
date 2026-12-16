shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float elapsed;
uniform vec2 feet;
uniform float stride;

void vertex() {
	vec2 root = (MODEL_MATRIX * vec4(UV.y, 0., 0., 1.)).xy;
	vec2 d = root - feet;
	float contact = (1. - smoothstep(.08, .62, abs(d.x))) * (1. - smoothstep(.08, .45, abs(d.y)));
	float phase = root.x * 4. + root.y;
	float wind = .026 * sin(elapsed * 2.4 + phase) + .012 * sin(elapsed * 4.1 + phase * 2.);
	float bend = mix(clamp(d.x * 5., -1., 1.), stride, abs(stride));
	VERTEX.x += (wind + .19 * contact * bend) * UV.x * UV.x / MODEL_MATRIX[0].x;
	VERTEX.y *= 1. - .33 * contact * UV.x;
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
}
