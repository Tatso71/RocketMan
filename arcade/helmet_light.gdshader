shader_type canvas_item;
render_mode unshaded, blend_disabled;

const float AMBIENT_VISIBILITY = 0.05;

uniform sampler2D rays : filter_nearest, repeat_disable;
uniform vec2 focus; uniform vec2 eye; uniform vec2 pilot; uniform vec2 aim;
uniform vec2 crystals[4];
uniform float reach; uniform float edge; uniform float flash; uniform float glow_radius;
uniform vec4 crystal_power;
uniform bool lit; uniform bool uv_filter;

// One angular depth row per source. Only the near face of a wall catches light.
float visibility(vec2 d, float r, float row) {
	float angle = atan(d.y, d.x + 0.00001) / 6.2831853;
	float wall = texture(rays, vec2(fract(angle), (row + 0.5) / 5.0)).r;
	if (row > 0.0) {
		// Diffuse violet spill fades into the first rock, within one tile.
		return 1.0 - smoothstep(wall - 0.20, wall + 0.84, r);
	}
	return 1.0 - smoothstep(wall - 0.05, wall + 0.38, r);
}

void fragment() {
	vec2 p = focus + (UV - 0.5) * vec2(22.4, -12.6);
	vec2 d = p - eye;
	float r = length(d);
	float facing = dot(d, aim) / max(r, 0.0001);
	float clear = visibility(d, r, 0.0);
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
	float glow = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 delta = p - crystals[i];
		float radius = length(delta);
		if (radius < glow_radius) {
			float power = mix(0.15, 1.0, crystal_power[i]);
			float t = radius / glow_radius;
			float falloff = exp(-4.44 * t * t) * (1.0 - smoothstep(0.77, 1.0, t));
			glow = max(glow, power * visibility(delta, radius, float(i + 1)) * falloff);
		}
	}
	float boots = 1.0 - smoothstep(0.12, 0.92, length(p - pilot + vec2(0.0,0.55)));
	float suit = 1.0 - smoothstep(0.43, 1.08, length((p - pilot) * vec2(1.35,1.0)));
	float local = 1.0 - (1.0 - suit * 0.27) * (1.0 - boots * 0.14);
	float darkness = (1.0 - AMBIENT_VISIBILITY) * (1.0 - local) * (1.0 - beam * 0.92) * (1.0 - glow * 0.84);
	vec3 tint = vec3(0.015,0.022,0.065);
	tint += vec3(0.34,0.08,0.7) * glow;
	tint += (uv_filter ? vec3(0.38,0.2,0.94) : vec3(0.28,0.42,0.56)) * beam;
	COLOR = vec4(tint, darkness);
}
