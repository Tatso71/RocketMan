shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;
uniform float elapsed;
uniform float offsets[17];

float hash(float n) {
	return fract(sin(n * 73.13) * 4375.13) - .5;
}

float jag(float x, float seed) {
	float k = floor(x) + seed;
	return mix(hash(k), hash(k+1.), fract(x));
}

void fragment() {
	float t = floor(elapsed * 19.);
	float x = UV.x;
	float u = x*16.;
	int index = min(int(u),15);
	float path = mix(offsets[index],offsets[index+1],u-float(index));
	float y = (UV.y-.5)*1.24-path;
	float d = abs(y);
	float branch = jag(x*10.,t*12.);
	float fork = abs(y-.41*branch);
	float core = 1.-smoothstep(.012,.012+max(.012,fwidth(y)),d);
	float spark = (1.-smoothstep(.003,.019,fork))*smoothstep(.06,.41,abs(jag(x*4.,t)));
	vec3 col = vec3(.09,.47,1.)*exp(-d*10.) + vec3(.16,.88,1.)*exp(-d*29.);
	col += vec3(1.,1.,.92)*core + vec3(.48,.87,1.)*spark;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
	ALPHA = .95;
}
