shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float phase;
uniform float start;
uniform float end_heat;
uniform float cooling;
uniform float stagger;

float hash1(float x){return fract(sin(x*53.41)*13464.63);}
float noise1(float x){
	float f=fract(x);
	return mix(hash1(floor(x)),hash1(floor(x)+1.),f*f*(3.-2.*f))-.5;
}

void fragment(){
	// Both UV axes measure metres along and across this particular edge.
	// Seed each segment independently without projecting
	// the texture onto a world axis (nearly perpendicular edges would smear).
	float span=UV2.y;
	float s=clamp(UV.x,0.,span);
	float age=phase-start-UV2.x;
	float fade=1.-smoothstep(end_heat+stagger*UV2.x,end_heat+stagger*UV2.x+cooling,phase);
	float spread=smoothstep(0.,.72,age);
	float front=1.-smoothstep(.0,.21,abs(age));
	float gap=COLOR.r;
	bool tongue=COLOR.a<.5;
	float seed=hash1(floor(span*127.)+floor(gap*437.));
	float u=s+seed*17.;
	float rough=noise1(u*14.)+.51*noise1(u*36.)+.22*noise1(u*81.);
	float pin=smoothstep(0.,.075,min(s,span-s));
	float taper=1.;
	float tail=min(.14,span*.48);
	if(COLOR.g>.5) taper*=smoothstep(0.,tail,s);
	if(COLOR.b>.5) taper*=smoothstep(0.,tongue?span:tail,span-s);
	float bend=.040*rough*pin*(tongue?.58:1.);
	float y=UV.y-bend;
	float d=length(vec2(UV.x-s,y));
	float width=(.014+.028*gap)*(.53+.62*spread+.47*noise1(u*19.))*taper;
	if(tongue) width*=.84;
	float aa=clamp(.5*length(vec2(dFdx(UV.y),dFdy(UV.y))),.001,.032);
	float core=1.-smoothstep(.18*width-aa,width+aa,d);
	float rim=1.-smoothstep(.7*width,2.2*width+aa,d);
	float filament=0.;
	if(!tongue && span>.29){
		float along=(s-(span-.27)*(.13+.64*seed))/.27;
		float side=hash1(13.+seed*43.)<.5?-1.:1.;
		float drift=(.135+.11*seed)*along+.054*noise1(u*18.)*smoothstep(.0,.2,along);
		float fork=abs(y-side*drift);
		float twig=abs(y-side*(drift-.223*(along-.38)));
		filament=max(1.-smoothstep(.003,.023+aa,fork),
			smoothstep(.38,.47,along)*(1.-smoothstep(.0,.013+aa,twig)));
		filament*=smoothstep(.0,.12,along)*(1.-smoothstep(.61,.96,along))*smoothstep(.18,.48,seed);
		filament*=smoothstep(.0,.22,age-.45*max(0.,along))*(1.-smoothstep(.21,.277,abs(UV.y)))*pin;
	}
	float glow=exp(-d*19.)*(1.-smoothstep(.20,.27,d));
	vec3 col=mix(vec3(.69,.027,.009),vec3(.967,.20,.012),rim*.73);
	col=mix(col,vec3(.98,.94,.33+.37*front),max(core,.85*filament));
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
	ALPHA=smoothstep(-.07,.06,age)*fade*sqrt(taper)*min(.99,core+.85*rim+.58*glow+.84*filament);
}
