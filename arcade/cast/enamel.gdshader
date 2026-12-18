shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 tint;
uniform float gloss;
uniform bool visor;
uniform bool grouped;
uniform int illustration = 0;
uniform vec4 stain;
varying vec3 local_point;
varying vec3 surface_normal;

void vertex() {
	local_point = VERTEX;
	surface_normal = normalize(transpose(inverse(mat3(MODELVIEW_MATRIX))) * NORMAL);
}

void fragment() {
	vec3 base = grouped ? COLOR.rgb : tint;
	float sheen = grouped ? COLOR.a * 4. - 1. : gloss;
	// A solid tint reads at a distance. Patches of gloss stay on the
	// moving suit panels, leaving rubber, lights and visor glass readable.
	if (stain.a > .001 && sheen >= 0. && (base.r > .49 || illustration > 0)) {
		vec3 p = local_point * 13.;
		float spread = sin(p.x+.7*cos(p.y)) + sin(p.y+p.z) + .4*cos(2.6*p.z-p.x);
		float mask = smoothstep(.32,.54,spread);
		vec3 coat = mix(stain.rgb * vec3(.77,.85,.85),stain.rgb * 1.18,mask);
		base = mix(base,coat,stain.a);
		sheen += .45*mask*stain.a;
	}
	vec3 n = normalize(surface_normal);
	float ndv = abs(n.z);
	float key = dot(n, normalize(vec3(0.44, 0.83, 0.55)));
	float sky = smoothstep(-0.29, 0.85, key);
	float rim = pow(1.0 - ndv, 3.0);
	vec3 bounce = vec3(1., .46, .22) * pow(max(0., -n.y), 4.) * 0.24;
	vec3 paint = base * mix(vec3(.62,.42,.52),vec3(1.14,1.10,1.03),sky) + bounce;
	paint += vec3(.18,.31,.52) * smoothstep(.51,1.,-n.x * .73 + n.y * .67);
	float glint = max(0.,dot(n,normalize(vec3(.27, .54, .82))));
	paint += sheen * (pow(glint, 88.)*.67 + pow(glint, 8.)*.12);
	paint = mix(paint, vec3(1.,.94,.76), rim * smoothstep(-.2,.3,n.y));
	paint *= .61 + .39 * smoothstep(0.,.35,ndv);
	if (visor) {
		// Different horizons for the reflected sky and the turquoise ground.
		vec3 frame = paint;
		float y = local_point.y + .21*local_point.x*local_point.x;
		float range = length((local_point.xy - vec2(.11,.21))*vec2(1.,1.24));
		paint = mix(vec3(.01,.035,.093),vec3(.02,.37,.56),smoothstep(.0,.47,y));
		paint += vec3(0.,.61,.64) * smoothstep(.01,.53,-y);
		paint += vec3(.02,.67,.95) * exp(-range*8.) + 1.3*(1.-smoothstep(.023,.12,range));
		paint += vec3(.03,.055,.084) * smoothstep(.0,.019,y-.019*sin(26.*local_point.x)-.017*sin(40.*local_point.x));
		paint += vec3(.25,.48,.56) * rim;
		paint *= smoothstep(.02,.32,ndv);
		vec2 uv = abs(local_point.xy)*2.;
		float radius = pow(dot(uv*uv,uv),1./3.);
		paint = mix(paint, vec3(.08,.043,.075),smoothstep(.828,.85,radius));
		paint = mix(paint, frame + vec3(.15,.14,.02),smoothstep(.875,.89,radius));
		paint = mix(paint, frame,smoothstep(.907,.948,radius));
	}
	if (illustration > 0) {
		int style = illustration;
		float grain = fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.99,78.23)))*4375.5);
		if (style == 1 || style == 9 || style == 14) {
			vec3 facet = normalize(cross(dFdx(local_point),dFdy(local_point)));
			paint = base * (.63 + .62 * abs(dot(facet,normalize(vec3(.4,.8,.6)))));
			if (style == 14) paint += .42 * abs(facet.zxy);
		} else if (style == 2 || style == 11 || style == 15) {
			paint = base * (key>.45 ? 1.12 : (key>-.1 ? .85 : .55));
			if (style == 2) paint *= .89 + .11*cos(FRAGCOORD.y*2.);
			if (ndv<.23) paint *= .25;
		} else if (style == 4 || style == 5 || style == 17) {
			paint = base * (.76 + sky*.3) + vec3(.23,.72,1.)*pow(1.-ndv,1.8);
			if (style == 17) paint += .6*pow(glint,35.);
		} else if (style == 10 || style == 19 || style == 6) {
			float hatch = step(.58,fract((FRAGCOORD.x+FRAGCOORD.y)*.23));
			paint = base * (key>.1 ? 1. : .45+.32*hatch);
			if (ndv<.3) paint *= .08;
			if (style == 10) paint = vec3(dot(paint,vec3(.3,.6,.1)));
		} else if (style == 7 || style == 12) {
			paint = base*(.63+.45*sky+.13*sin(local_point.y*133.)) + pow(glint,24.)*.66;
		} else {
			paint = base*(.65+.43*sky) + .09*rim;
			paint *= 1.+(grain-.5)*(style==8 ? .34 : .12);
		}
	}
	if (sheen < 0.) {
		paint = base;
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint, vec3(0.)), vec3(2.2));
}
