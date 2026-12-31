shader_type spatial;
render_mode unshaded, cull_back;
varying vec2 plane;

uniform float depth = 1.;

void vertex() {
	plane = VERTEX.xz * 2.;
}

void fragment() {
	float t = (1. - plane.x) * .5;
	float z = plane.y;
	float border = length(plane);
	float aa = clamp(fwidth(z), .012, .15);
	float rim = smoothstep(.91 - aa, .98, border);
	float stem = abs(z - .18 * sin(t * 3.14));
	float branch = abs(abs(z) - t * (.52 + .52 * t));
	float veins = (1. - smoothstep(.012, .035 + aa, min(stem, branch))) * (1. - smoothstep(.72, 1., t));
	vec3 film = mix(vec3(1.,.68,.37), vec3(.91,.82,1.), smoothstep(.08,.95,t));
	float shine = pow(max(0.,cos(plane.x * 6. + z * 1.4)), 8.);
	float line = max(rim, veins);
	ALBEDO = mix(.7,1.,depth) * (mix(film, vec3(1.,.88,.59), line) + .16 * shine);
	ALPHA = .32 + .39 * line + .18 * shine;
}
