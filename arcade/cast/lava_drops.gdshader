shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform float elapsed;
uniform float pour;
uniform float depth;
varying float strength;
varying float warmth;
varying float above_floor;

void vertex() {
	// Two short bursts, one just ahead of the front and one behind the tail.
	vec4 seed = COLOR;
	bool trailing = seed.a > .5;
	float launch = trailing ? pour-.04+.28*seed.g : -.17+.19*seed.g;
	float age = max(elapsed-launch,0.);
	float distance_fallen = 12.*age*age;
	float radius = .019+.064*seed.b*seed.b;
	float x = (seed.r-.5)*(.76+.32*age);
	vec2 size = vec2(radius,radius*(1.+min(.74,age*1.5)));
	vec2 corner = UV*2.-1.;
	VERTEX.xy = vec2(x,-distance_fallen)+corner*size*1.7;
	VERTEX.z = .12+.17*seed.b;
	above_floor = depth+VERTEX.y;
	strength = smoothstep(.02,.11,age)*(1.-smoothstep(depth-size.y*1.7,depth,distance_fallen));
	strength *= 1.-smoothstep(.42,.85,age);
	if (trailing) {
		strength *= 1.-smoothstep(-.09,.24,elapsed-pour-sqrt(depth/12.));
	}
	warmth = seed.b;
}

uniform float luminance_scale = 1.;

void fragment() {
	float r = length((UV*2.-1.)*1.7);
	vec3 rgb = mix(vec3(1.,.26,.012),vec3(1.,.96,.42),1.-smoothstep(.12,.95,r));
	rgb.g *= .72+.28*warmth;
	rgb *= luminance_scale;
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	ALPHA = smoothstep(0.,.035,above_floor)*strength*max(1.-smoothstep(.77,1.04,r),.27*(1.-smoothstep(.86,1.7,r)));
}
