shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float phase;
uniform float anger;
uniform float stun;
uniform float tint;
uniform float warning;
float disc(vec2 p,float r) {
	return 1.-smoothstep(r-.045,r+.045,length(p));
}
void fragment(){
	vec2 p = (UV-.5)*vec2(8.4,5.44)-vec2(1.44,0.);
	float u = clamp(-p.x*.205,0.,1.);
	float y = p.y+.65*u*sin(phase-6.*u);
	float fork = .14+u*.36+.11*sin(phase*.66-u*7.);
	float tail = (1.-smoothstep(.01,.12+.17*(1.-u),abs(abs(y)-fork)))*(1.-smoothstep(.66,1.,u))*step(p.x,0.);
	vec2 q = p*vec2(.78,1.+.045*sin(phase));
	float shell = disc(q,.93);
	float r = length(q);
	float core = disc(q-vec2(.18,.09),.51+.055*sin(phase));
	float grain = sin(p.x*11.+sin(p.y*8.))*cos(p.y*12.+p.x);
	vec3 rgb = mix(vec3(.84,.045,.002),vec3(1.,.51,.012),1.-smoothstep(.43,.88,r+.065*grain));
	rgb += vec3(.12,.29,.04)*core + vec3(.12,.24,.03)*smoothstep(.78,.93,r);
	for(int j=0;j<3;j++){
		vec2 spot = q-vec2(-.73+.39*float(j),j==1?-.77:-.57);
		float crust = disc(spot,.27-.044*float(j));
		rgb = mix(rgb,vec3(.055,.014,.019)+vec3(.24,.062,.025)*smoothstep(.06,.27,length(spot)),crust);
		shell = max(shell,crust);
	}
	rgb += vec3(.6,.56,.27)*disc(q-vec2(.5,-.4),.135);
	float glow = .52*exp(-1.35*r*r);
	ALBEDO = mix(vec3(.96,.105+.38*tail,.004),rgb,shell);
	ALBEDO *= vec3(1.-.09*abs(tint),1.+.38*tint,1.+.5*tint);
	// Retain the dark crust, hot centre and individual temperature differences.
	vec3 ember = ALBEDO*vec3(.79+.065*tint,.14,.53);
	ember += vec3(.12,.078,.024)*core + vec3(.03,.012,.017)*tail;
	ALBEDO = mix(ALBEDO,ember,anger);
	ALBEDO += warning*vec3(.22,.56,.27);
	ALBEDO *= 1.-.68*stun;
	ALPHA = max(max(.90*shell,.82*tail),glow*(1.+warning));
}
