shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float clock;
uniform float haze;
uniform bool wind;
uniform bool night;
uniform bool nox;
varying vec3 p;

void vertex() {
	p = VERTEX;
	if (wind) {
		float gust = 0.06*sin(clock*1.98 + VERTEX.x*0.71) + 0.025*cos(clock*4.2 + VERTEX.x*1.18);
		VERTEX.x += gust * VERTEX.y * VERTEX.y;
	}
}

float grain(vec2 v) {
	vec3 a = fract(v.xyx * vec3(0.1031, 0.103, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec3 rock = COLOR.rgb;
	if (wind) {
		rock += vec3(0.22,0.12,0.04) * smoothstep(0.28,1.3,p.y);
	} else {
		vec2 q = vec2(p.x + p.z*0.14, p.y + p.z*0.025);
		float grit = grain(floor(q*64.0));
		float strata = sin((q.y + 0.08*sin(q.x*4.2))*42.0);
		float chip = grain(floor(q*vec2(16.0,28.0)));
		rock *= 0.95+0.07*grit + 0.03*chip + 0.019*strata;
		rock += (0.074 * step(0.982,grit) + 0.04 * step(0.97,chip)) * (1.0-1.6*haze);
		// Blue atmospheric scattering separates the different plateaux.
		vec3 dust = mix(vec3(0.97,0.60,0.46),vec3(0.53,0.54,0.86), smoothstep(0.10,1.52,p.y));
		rock = mix(rock,dust,haze);
	}
	rock *= mix(vec3(0.72,0.59,0.74),vec3(1.0),smoothstep(0.0,0.22,p.y+0.03));
	if (night) {
		vec3 mist = nox ? vec3(.22,.15,.46) : vec3(.06,.32,.49);
		rock = vec3(.012,.019,.082) + mist*(haze*1.14+.24)*pow(rock.r,1.8);
	}
	ALBEDO = OUTPUT_IS_SRGB ? rock : pow(rock,vec3(2.2));
}
