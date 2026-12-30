shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform int mode;
uniform vec2 span;
uniform float clock;
uniform float inset;
uniform float gust;
uniform float warning;
uniform float front;
uniform bool reverse_flow;
uniform float lane_offset;
uniform float stops[5];

float hash(vec2 p) {
	vec3 u = fract(p.xyx*vec3(.1031,.1030,.0973));
	u += dot(u,u.yzx+33.33);
	return fract((u.x+u.y)*u.z);
}

float noise_at(vec2 p) {
	vec2 i=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
	           mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

float grit(vec2 p) {
	vec2 i=floor(p);
	vec2 d=fract(p)-.2-.6*vec2(hash(i),hash(i+7.));
	return (1.-smoothstep(.025,.16,length(d)))*step(.70,hash(i-9.));
}

// Local x runs along the joint and local y points away from it.
float motes(vec2 point, float radius) {
	float grains = 0.;
	for (int i=0;i<16;i++) {
		vec2 seed = vec2(float(i),float(mode));
		float speed = hash(seed+3.1);
		float phase = clock*(.57+.56*speed)+hash(seed+1.)+1.8*warning*warning;
		float age = fract(phase);
		float drift = hash(vec2(floor(phase),float(i)+8.));
		float crosswind = (drift-.5)*radius*(.96-.42*warning);
		float advance = age*(2.-age)*(.15+.34*speed+.47*warning);
		vec2 at = vec2(crosswind+.052*sin(age*4.+speed*6.),advance);
		if (mode==1) {
			at.x -= .23*age*age*(1.-warning);
		}
		float fade = smoothstep(0.,.16,age)*(1.-smoothstep(.45,1.,age));
		float size = .012+.013*speed;
		grains += fade*(1.-smoothstep(size*.32,size+.008,length(point-at)));
	}
	return grains;
}

void fragment() {
	vec2 p = vec2(UV.x,1.-UV.y)*span;
	float remaining = 0.;
	if (mode!=0) {
		if (reverse_flow) {
			if (mode==1) { p.x = span.x-p.x; } else { p.y = span.y-p.y; }
		}
		int lane = clamp(int(floor((mode==1 ? p.y : p.x)+lane_offset)),0,4);
		remaining = stops[lane]-(mode==1 ? span.x-p.x : p.y);
		if (remaining<=0.) { discard; }
	}
	float radius = .5*(mode==1 ? span.y : span.x);
	if (mode!=0 && gust==0. && warning==0.) {
		vec2 local = mode==1 ? vec2(p.y-span.y*.5,span.x-p.x-inset) : vec2(p.x-span.x*.5,p.y-inset);
		if (abs(local.x)>.55*radius+.3 || local.y>.85) { discard; }
	}
	float t = clock+.035*sin(5.*clock);
	float dust = 0.;
	float flecks = 0.;
	float crest = 0.;
	float side_fade = 1.;
	if (mode!=0) {
		// Both sheets use the same flow field in coordinates along and across the jet.
		float extent = mode==1 ? span.x : span.y;
		float x = (mode==1 ? span.x-p.x : p.y)-inset;
		float y = mode==1 ? p.y-span.y*.5 : p.x-span.x*.5;
		float advection = x-16.*t;
		float roll = noise_at(vec2(.93*x-7.*t,2.4*y+.35*sin(2.*x+5.*t)));
		float f = front*extent-x-inset+.48*(roll-.5)-.44*y*y/(radius*radius);
		float wake = smoothstep(-.12,.25,f);
		// Feather the combined opacity, including bright grains and the leading crest.
		// Narrow streams keep a solid centre. Wider ones break up along both edges.
		float eddy = noise_at(vec2(1.7*x-4.2*t,y*3.1+roll));
		float fringe = mix(roll,eddy,.58);
		float feather = min(.68*radius,.68)*mix(.7,1.26,fringe);
		side_fade = smoothstep(0.,feather,radius-abs(y));
		side_fade *= smoothstep(0.,mix(.32,.92,fringe),remaining);
		float edge = smoothstep(-.14,.12,x);
		float fan = mode==2 ? 1. : 1.-smoothstep(.15,.43,abs(y)/radius-.36*x-.23*roll);
		float u = y+.15*(roll-.5)+.055*sin(x*3.1+8.*t+3.*y);
		float clumps = noise_at(vec2(.58*advection,4.2*u+roll));
		float lace = noise_at(vec2(advection*1.6,22.*u+clumps*3.));
		float jet = exp(-.72*max(0.,x))*fan;
		float skim = exp(-5.*(mode==1 ? p.y : radius-abs(y)))*(.22+.58*lace);
		float pressure = edge*fan*gust;
		crest = pressure*(1.-smoothstep(.02,1.3,abs(f)))*(.48+.57*clumps);
		dust = pressure*wake*(.07+.35*roll+.29*clumps+.29*lace*lace+.44*jet+skim)+.49*crest;
		flecks = pressure*wake*(grit(vec2(advection*1.4,u*23.))+.72*grit(vec2(x*4.-41.*t,y*14.+roll)));
		p = vec2(y,x);
	} else {
		float air = p.x+MODEL_MATRIX[3].x;
		float y = p.y+.13*sin(air*1.6+3.*t+p.y*2.);
		float flow = air+10.*t;
		float eddy = noise_at(vec2(flow*.5,2.*y));
		float thread = noise_at(vec2(flow*.91,y*16.+eddy*2.));
		float edge = exp(-.48*p.y);
		dust = edge*(.12+.55*eddy+.3*thread*thread)*(gust+.24*warning);
		flecks = edge*(gust+.4*warning)*grit(vec2(flow*2.2,y*12.));
	}
	if (mode!=0) {
		if (gust<1. && abs(p.x)<.55*radius+.3 && p.y<1.15) {
			float pulse = .38+.62*smoothstep(.22,.74,noise_at(vec2(clock*1.25,float(mode)*3.)));
			float trickle = (1.-gust)*mix(pulse,1.,warning);
			float haze = 1.-smoothstep(.04,.52,length(p*vec2(.84/radius,1.)));
			dust += .19*trickle*haze*noise_at(p*6.-vec2(0.,clock*1.4));
			flecks += trickle*motes(p,radius);
		}
		float jets = smoothstep(.03,.16,p.y)*(1.-smoothstep(.18,1.4,p.y));
		float trail = jets*(1.-smoothstep(.12,.48,abs(p.x/radius+.09*sin(p.y*6.-t*6.))));
		dust += trail*(warning+.55*gust)*noise_at(p*vec2(8.,4.)-vec2(0.,t*7.));
		flecks += trail*warning*grit(p*10.-vec2(0.,t*16.));
	}
	vec3 c = mix(vec3(.48,.16,.038),vec3(1.,.65,.21),smoothstep(.0,.8,dust));
	c = mix(c,vec3(1.,.91,.56),clamp(crest*.8+flecks,0.,1.));
	ALPHA = clamp(dust+flecks,0.,.97)*side_fade;
	ALBEDO = OUTPUT_IS_SRGB ? sqrt(c) : c;
}
