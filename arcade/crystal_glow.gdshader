shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D shadow : filter_nearest, repeat_disable;
uniform float radius;
uniform float power;

void fragment() {
	vec2 d = (UV - 0.5) * vec2(2.0, -2.0);
	float t = length(d);
	float angle = atan(d.y, d.x + 0.00001) / 6.2831853;
	float wall = texture(shadow, vec2(fract(angle), 0.5)).r;
	float clear = 1.0 - smoothstep(wall - 0.20, wall + 0.84, t * radius);
	float falloff = exp(-4.44 * t * t) * (1.0 - smoothstep(0.77, 1.0, t));
	COLOR = vec4(mix(0.15, 1.0, power) * clear * falloff, 0.0, 0.0, 1.0);
}
