shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform bool nox;
varying float seed;

void vertex() {
	seed = MODEL_MATRIX[3].x*2.7 + MODEL_MATRIX[3].y*.8;
}

void fragment() {
	vec2 p = UV - .5;
	vec3 tint = nox ? vec3(.56,.24,1.) : vec3(.04,.94,.95);
	float pulse = .9+.1*sin(TIME*2.7+seed);
	float fog = .43*exp(-dot(p,p)*24.)+.3*exp(-dot(p,p)*96.);
	float glints = 0.;
	for (int i=0;i<7;i++) {
		float offset = float(i)*1.815+seed;
		float t = fract(.18*TIME+offset);
		vec2 spore = p-vec2(.26*sin(offset*3.)+.054*cos(5.*t+offset),.25-.68*t);
		glints += (1.-smoothstep(.002,.011,length(spore)))*sin(t*3.14159);
	}
	vec3 glow = tint*fog*pulse+glints*(tint+.42);
	ALBEDO = OUTPUT_IS_SRGB ? glow : pow(glow,vec3(2.2));
	ALPHA = .84;
}
