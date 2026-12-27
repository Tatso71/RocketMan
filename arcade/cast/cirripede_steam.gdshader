shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float flow;
uniform float warning;
uniform float clock;
uniform float vent_seed;
uniform float tail = 0.;
float hash(vec2 p) {
	vec3 q = fract(p.xyx * .1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void fragment(){
	float x=UV.x;
	vec2 p=vec2(8.*x-clock*(1.6+flow*13.4),UV.y*5.);
	float n=noise(p)*.58+noise(p*2.7)*.29+noise(p*6.2)*.13;
	float y=UV.y-.5+x*(noise(p*.52)-.5)*.32;
	float width=.032+x*(.12+.32*n);
	float a=1.-smoothstep(.0,width,abs(y));
	ALBEDO=vec3(.86,.91,1.)+n*.14;
	float fade_in=smoothstep(0.,mix(.19,.045,flow),x);
	float opacity=a*(.42+n)*mix(.35*warning,1.,flow)*fade_in*(1.-smoothstep(.52,1.,x));
	if (tail>0.) {
		float rear=1.5*tail-.5*tail*tail;
		opacity*=smoothstep(rear-.14,rear+.025,x)*(1.-smoothstep(.15,1.,tail));
	}
	// Tiny cinders share the warning quad and the paused simulation clock.
	if (flow==0. && warning>0.) {
		float glow=0.;
		for(int i=0;i<32;i++){
			float id=float(i)+vent_seed;
			float cycle=clock*(1.55+hash(vec2(id,3.))*1.65)+hash(vec2(id,7.));
			vec2 key=vec2(id,floor(cycle));
			float age=fract(cycle);
			float spread=hash(key+12.)*2.-1.;
			float travel=.38+.56*hash(key+27.);
			vec2 ember=vec2(.035+travel*age*(1.75-.75*age),
				.5+spread*(.065+.36*age)+.055*(hash(key+44.)-.5));
			vec2 d=(UV-ember)*vec2(1.05,1.25)/(.62+.52*hash(key+81.));
			float r=length(d);
			float spark=1.-smoothstep(.009,.039,r);
			glow=max(glow,(spark+.26*(1.-smoothstep(.02,.085,r)))*(1.-smoothstep(.54,1.,age)));
		}
		glow=clamp(glow*warning*1.45,0.,1.);
		ALBEDO=mix(ALBEDO,vec3(1.,.32+.51*glow,.07),smoothstep(0.,.18,glow));
		opacity=max(opacity,glow);
	}
	ALPHA=opacity;
}
