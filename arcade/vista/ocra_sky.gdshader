shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform float clock;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
	p.x = VERTEX.x;
}

float hash(vec2 v) {
	vec3 a = fract(v.xyx * vec3(0.1031, 0.103, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 v) {
	vec2 c = floor(v);
	vec2 f = fract(v);
	f = f*f*(3.0 - 2.0*f);
	return mix(mix(hash(c), hash(c+vec2(1,0)),f.x),
		mix(hash(c+vec2(0,1)),hash(c+vec2(1,1)),f.x),f.y);
}

float mist(vec2 q) {
	return 0.53*noise(q) + 0.27*noise(q*2.15) + 0.14*noise(q*4.3)
		+ 0.06*noise(q*9.1);
}

vec3 giant(vec3 sky, vec2 v) {
	// The tilted front arc crosses the visible hemisphere.
	vec2 q = vec2(0.966*v.x + 0.259*v.y, 0.966*v.y - 0.259*v.x);
	float r = length(q);
	float belt = length(q * vec2(1.0, 7.7));
	float a = 1.0-smoothstep(0.985, 1.012, r);
	float h = sqrt(max(1.0-dot(q,q),0.0));
	float light = clamp(0.63*q.x + 0.57*q.y + h*0.42, 0.0, 1.0);
	float lat = q.y - 0.135*h + 0.012*sin(q.x*8.0+q.y*24.0) + 0.022*noise(q*9.0);
	float stripes = noise(vec2(1.0,lat*24.0)) + 0.3*noise(vec2(q.x*1.5,lat*53.0));
	vec3 marble = mix(vec3(0.38,0.51,0.96),vec3(1.0,0.76,0.76), stripes*0.62);
	marble = mix(marble,vec3(1.0,0.93,0.78),light*light);
	marble += vec3(0.29,0.34,0.36)*pow(1.0-h, 3.0);
	sky = mix(sky,marble,a*(0.45+light*0.53));
	float rings = smoothstep(1.29,1.37,belt) - smoothstep(2.16,2.24,belt);
	rings *= 1.0 - 0.78*smoothstep(1.55,1.58,belt)*(1.0-smoothstep(1.64,1.68,belt));
	rings *= 1.0 - 0.65*smoothstep(2.02,2.055,belt)*(1.0-smoothstep(2.07,2.11,belt));
	rings *= 0.54 + 0.14*cos(22.0*belt);
	return mix(sky,vec3(1.0,0.86,0.88),rings*(q.y < 0.0 ? 1.0 : 1.0-a));
}

void fragment() {
	float alt = max(p.y+0.15,0.0);
	vec3 sky = mix(vec3(1.0,0.79,0.69),vec3(0.53,0.78,1.0),smoothstep(0.0,2.35,alt));
	sky = mix(sky,vec3(0.11,0.40,0.87), smoothstep(1.4,6.6,alt));
	sky = mix(sky,vec3(0.07,0.20,0.58), smoothstep(6.6,12.0,alt));
	vec2 sun = p - vec2(-1.6,5.55);
	float d = length(sun);
	sky += vec3(1.05,0.71,0.35)*(0.55*exp(-d*0.82) + 0.4*exp(-d*d*3.1));
	sky = mix(sky,vec3(1.0,1.0,0.87), 1.0-smoothstep(0.43,0.46,d));
	vec2 planet = (p-vec2(4.0,2.89))/1.31;
	sky = giant(sky,planet);
	vec2 breeze = p - vec2(clock*0.054,0.0);
	vec2 q = breeze*vec2(0.5,1.35);
	float n = mist(q + 0.5*mist(breeze*vec2(1.3,1.95)));
	float opacity = smoothstep(0.576,0.712,n) * smoothstep(0.92,1.51,length(planet));
	float lit = smoothstep(0.0,0.24,n-mist(q+vec2(0.17,0.31)));
	vec3 clouds = mix(vec3(0.89,0.83,0.93),vec3(1.0,0.98,0.94),lit);
	sky = mix(sky,clouds,opacity*0.88);
	sky += (hash(FRAGCOORD.xy)-0.5)*0.007;
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
