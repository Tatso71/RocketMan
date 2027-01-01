shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

// Coordinates in metres relative to the mouth. The game clock stops on pause.
uniform float travel;
uniform float gust;
uniform float curl;
uniform float launch_side;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.103,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 u = fract(p);
	u = u*u*(3. - 2.*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),
		mix(hash(i+vec2(0.,1.)),hash(i+1.),u.x),u.y);
}

void fragment() {
	vec2 p = (UV-.5)*vec2(5.2,-2.8) + vec2(0.,.26);
	float edge = smoothstep(-.78,-.46,p.y)*(1.-smoothstep(1.1,1.58,p.y));
	edge *= 1.-smoothstep(1.89,2.54,abs(p.x));
	float x = abs(p.x);
	float y = p.y;
	float flow = x+travel;
	float reach = 2.45;
	float width = .34+.24*x;
	if (launch_side!=0.) {
		// The plume leaves the mouth along the same arc as the suit.
		x = p.x*launch_side;
		y -= x*(.65-.15*x);
		reach = .55+travel*.65;
		flow = x-travel;
		width = .38+.24*max(x,0.);
		edge *= smoothstep(-.66,-.12,x);
	} else {
		// Narrow the funnel into the closing jaws.
		y += .18*curl - .11*p.x + .14*sin(2.4*p.x+travel);
		reach -= 1.42*curl;
	}
	float lane = y/width;
	float mask = (1.-smoothstep(.45,1.16,abs(lane)))*(1.-smoothstep(.35*reach,reach,x));
	vec2 q = vec2(flow*1.55, lane*4.5);
	float eddy = noise(q*.63);
	q.y += .8*eddy;
	float dust = .62*noise(q)+.26*noise(q*2.7)+.12*noise(q*7.);
	float haze = mask*(.12+.44*curl)*smoothstep(.14,.79,dust);
	float streak = mask*smoothstep(.60,.88,noise(q*vec2(1.1,4.)))*(.3+.65*eddy);
	// Curved, tapering ribbons crossing the front of the vortex at different heights.
	for (int i=0;i<5;i++) {
		float k = float(i);
		float offset = .72-.36*k;
		float phase = 2.7*flow+4.1*k+.35*p.x;
		float path = offset+.14*sin(phase*.56+k)+.075*(eddy-.5);
		float taper = smoothstep(-.55,.97,cos(phase));
		float d = abs(lane-path)*width;
		float ink = 1.-smoothstep(.002,.008+.021*taper,d);
		streak += mask*taper*(.78*ink+.3*(1.-smoothstep(0.,.09,d)));
	}
	// Billows curl around Elio only once the grab is confirmed.
	if (curl>0.) {
		vec2 z = (p+vec2(0.,.1*curl))/vec2(1.1,.66);
		float r = length(z);
		float turn = atan(z.y,z.x+.00001)+r*2.1+travel*1.53;
		vec2 v = vec2(cos(turn),sin(turn))*r;
		float fluff = .68*noise(v*4.)+.32*noise(v*11.);
		float cloud = curl*(1.-smoothstep(.39,1.14,r+.31*(.5-fluff)));
		haze += cloud*(.27+.54*fluff);
		float tip = sin(3.*turn + .37*fluff);
		streak += cloud*smoothstep(.08,.38,r)*smoothstep(.61,.99,tip)*.72;
	}
	float grit = smoothstep(.91,.99,noise(vec2(flow*26.,lane*21.)))*mask;
	vec3 sand = mix(vec3(.53,.29,.19),vec3(.98,.76,.53),dust);
	ALBEDO = mix(sand,vec3(1.,.96,.81),smoothstep(.02,.52,streak+grit));
	ALPHA = gust*edge*clamp(haze+streak+grit,0.,.9);
}
