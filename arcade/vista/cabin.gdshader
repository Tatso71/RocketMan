shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 center;
uniform float lift = 0.0;
varying vec3 p;

void vertex() {
	p = VERTEX - center;
}

void fragment() {
	if (lift > 0.0 && p.y + lift >= 1.93) discard;
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
}
