shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform float warmup;
uniform float cooldown;
uniform float clock;
varying vec2 at;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;
}
void fragment(){
	float x=abs(UV.x-.5)*1.16;
	float rail=abs(x-.34);
	float rung=length(vec2(max(0.,x-.34),(fract(UV.y*3.)-.5)/3.));
	float d=min(rail,rung);
	float metal=1.-smoothstep(.032,.052,d);
	float core=1.-smoothstep(.006,.036,d);

	// Heat arrives through the uprights and travels inward from both welds.
	// Use world coordinates so neighbouring ladder segments meet continuously.
	float weld=floor(at.y*3.)+floor(at.x)*31.;
	float lag=.066*fract(sin(weld*13.47)*439.28);
	float across=clamp(1.-x/.34,0.,1.);
	float ripple=.5+.5*sin(at.y*5.7+at.x*2.9-clock*3.1);
	float start_rail=.13*(.5+.5*sin(at.y*3.7+at.x*4.2));
	float start_rung=.18+.49*across+lag;
	float start=mix(start_rail,start_rung,smoothstep(-.02,.04,rail-rung));
	float warmth=smoothstep(start,start+.26,warmup);
	// The middle loses heat first; the uprights retain a soft copper glow.
	float cooling=smoothstep(.22*(1.-across),1.-.39*across,cooldown);
	float intensity=warmth*(1.-cooling);
	float white=smoothstep(.74+.12*across,1.,warmup)*(1.-smoothstep(-.05,.10,cooldown));
	float ember=smoothstep(.06,.68,cooldown);
	vec3 red=mix(vec3(.94,.118,.008),vec3(.48,.081,.035),ember);
	vec3 center=mix(vec3(.96,.41+.09*ripple,.052),vec3(.98,.95,.62),white);
	vec3 color=mix(red,center,core*(1.-ember));
	float halo=exp(-d*12.)*(.25+.14*ripple+.62*white);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	ALPHA=intensity*min(.995,metal+halo);
}
