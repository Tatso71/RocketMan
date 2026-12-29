shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform float limits[96];
uniform float outline[96];
uniform float age;
uniform float seconds;
uniform float growth;
uniform float radius;
float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p = (UV-.5)*vec2(2.,-2.);
	float r = length(p);
	float angle = atan(p.y,p.x+.00001);
	float ray = fract(angle/TAU)*96.;
	int i = int(ray)%96;
	float wall = mix(limits[i],limits[(i+1)%96],fract(ray))/radius;
	float extent = mix(outline[i],outline[(i+1)%96],fract(ray));
	if (r>=min(wall,growth*extent)) discard;

	// Advect the same billows outward from the pores, then let them drift up.
	float u = r/max(.001,growth*extent);
	vec2 q = p*(4.5/max(.06,growth))-vec2(0.,age*1.6);
	float roll = noise(q+vec2(age,-age));
	q += vec2(roll-.5,.5-noise(q.yx+.65))*.52;
	float n = noise(q)*.48+noise(q*2.7+age)*.30+noise(q*7.)*.15+noise(q*14.)*.07;
	float front = 1.-smoothstep(.58+.27*n,1.,u);
	float fade = 1.-smoothstep(.25,.82+.18*n,age);
	float rise = smoothstep(.08,.38,seconds);
	float lobes = smoothstep(.12,.87,n);
	float fog = rise*front*fade*(.25+.36*lobes)*mix(.21,1.,smoothstep(.04,.37,u));
	vec3 smoke = mix(vec3(.008,.015,.11),vec3(.12,.26,.79),lobes*lobes);
	// Five jets aligned with the flower's outer pores. Each widens into a tuft.
	float jet = 0.;
	if (seconds<.61) {
		float turn = angle-PI*.5+.17*(roll-.5)+.22*r*sin(6.*angle);
		float plume = .5+.5*cos(turn*5.);
		float width = smoothstep(.0,.56,seconds);
		float stream = smoothstep(.8-width*.64,1.,plume);
		float tip = .80+.15*sin(3.*angle+.7)+.09*(n-.5);
		float head = 1.-smoothstep(tip-.28,tip,u);
		float tail = 1.-smoothstep(.13+.32*r,.40+.21*r,seconds);
		jet = head*tail*mix(1.,stream,smoothstep(.01,.075,r));
		jet *= smoothstep(.0,.025,seconds)*(.61+.23*n);
	}
	vec3 vapor = mix(vec3(.08,.26,1.),vec3(.53,.93,1.),jet*jet);
	ALBEDO = mix(smoke,vapor,jet);
	ALPHA = (fog+(1.-fog)*jet)*smoothstep(0.,.08,wall-r);
}
