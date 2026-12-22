shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform float ambient_darkness;

uniform sampler2D rays : filter_nearest, repeat_disable;
uniform vec2 focus; uniform vec2 eye; uniform vec2 pilot; uniform vec2 aim;
uniform sampler2D glows : filter_linear, repeat_disable;
uniform float reach; uniform float edge; uniform float flash;
uniform bool lit; uniform bool uv_filter;

void fragment() {
	vec2 p = focus + (UV - 0.5) * vec2(22.4, -12.6);
	vec2 d = p - eye;
	float r = length(d);
	float facing = dot(d, aim) / max(r, 0.0001);
	float angle = atan(d.y, d.x + 0.00001) / 6.2831853;
	float wall = texture(rays, vec2(fract(angle), 0.5)).r;
	float clear = 1.0 - smoothstep(wall - 0.05, wall + 0.38, r);
	float cone = 0.0;
	if (lit) {
		// Feather the visual cone independently of the direct-hit threshold.
		float angle_loss = max(0.0, 1.0 - facing);
		float core = 1.0 - smoothstep(0.0, 0.085, angle_loss);
		float side = 1.0 - smoothstep(0.12, 1.38, angle_loss / (1.0 - edge));
		float falloff = 1.0 - smoothstep(0.31, 1.0, r / reach);
		cone = mix(side, core, 0.42) * falloff;
	}
	float beam = clear * max(cone, flash * (1.0 - smoothstep(0.8, 7.0, r)));
	float glow = min(texture(glows, UV).r, 1.0);
	float boots = 1.0 - smoothstep(0.12, 0.92, length(p - pilot + vec2(0.0,0.55)));
	float suit = 1.0 - smoothstep(0.43, 1.08, length((p - pilot) * vec2(1.35,1.0)));
	float local = 1.0 - (1.0 - suit * 0.27) * (1.0 - boots * 0.14);
	float darkness = ambient_darkness * (1.0 - local) * (1.0 - beam * 0.92) * (1.0 - glow * 0.84);
	vec3 tint = vec3(0.015,0.022,0.065);
	tint += vec3(0.34,0.08,0.7) * glow;
	tint += (uv_filter ? vec3(0.38,0.2,0.94) : vec3(0.28,0.42,0.56)) * beam;
	COLOR = vec4(tint, darkness);
}
