shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform int layer;
varying vec3 pos;
varying vec3 normal_local;

void vertex() {
	pos = VERTEX;
	normal_local = NORMAL;
}

float grain(vec2 q) {
	vec3 v = fract(q.xyx*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec3 n = normalize(normal_local);
	float x = pos.x;
	float z = COLOR.b*5.;
	float grit = grain(floor(pos.xy*63.))-.5;
	float light = smoothstep(-.24,.32,-n.x+.035);
	float rim = exp(-z*4.5)*(.25+.75*light);
	vec3 ash = mix(vec3(.16,.20,.31),vec3(.46,.51,.61),light);
	ash += vec3(.51,.32,.16)*rim;
	// Follow the local slope. Fade frequencies above the pixel grid.
	float phase = z*(layer==2?24.:30.)+2.6*sin(2.4*x+z)+.9*sin(5.*x-z)+.35*sin(x*12.+z);
	float detail = 1.-smoothstep(1.7,3.8,fwidth(phase));
	float ripple = sin(phase)+.28*sin(phase*2.);
	ash += vec3(.078,.076,.085)*(layer==2?1.:.51)*detail*ripple*smoothstep(.02,.58,z);
	ash *= 1.-.79*COLOR.r;
	float key = smoothstep(.08,.75,dot(n,normalize(vec3(-1.,.31,-.24))));
	vec3 rock = mix(vec3(.047,.063,.133),vec3(1.,.75,.52),key);
	rock += .065*max(0.,n.y)+.025*grit;
	vec3 col = mix(ash,rock,COLOR.g);
	col += .035*grit;
	// Keep the nearest bank unchanged and darken the ash towards the horizon.
	float depth = clamp((-pos.z-11.)/18.,0.,1.);
	col = mix(col,vec3(.075,.095,.19),.69*depth);
	col += vec3(.08,.095,.13)*depth*rim;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col,vec3(0.)),vec3(2.2));
}
