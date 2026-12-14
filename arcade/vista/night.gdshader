shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform float clock;
uniform bool nox;
varying vec2 p;

void vertex() {
	p = vec2(VERTEX.x,(MODEL_MATRIX * vec4(VERTEX,1.)).y);
}

float hash(vec2 v) {
	vec3 a = fract(v.xyx * vec3(.1031,.103,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

vec3 moon(vec3 bg, vec2 q, vec3 tint) {
	float r = length(q);
	float sphere = sqrt(max(0.,1.-r*r));
	float line = 1.-smoothstep(.988,1.008,r);
	vec3 sun = normalize(vec3(-.84,.61,-.39));
	float light = max(0.,dot(vec3(q,sphere),sun));
	float swirls = sin(20.*(q.y-.2*sphere+.07*sin(3.*q.x)));
	vec3 surface = vec3(.071,.077,.23)+tint*(light*(.9+.08*swirls)+.6*pow(1.-sphere,4.));
	return mix(bg+.36*tint*exp(-3.*abs(r-1.)),surface,line);
}

void fragment() {
	vec3 tint = nox ? vec3(.61,.35,1.) : vec3(.09,.89,.92);
	vec3 sky = mix(vec3(.02,.07,.22)+tint*.22,vec3(.012,.017,.089),smoothstep(.1,6.6,p.y));
	for(int i=1;i<=2;i++){
		vec2 cell = p*float(i)*1.74;
		float seed = hash(floor(cell));
		float d = length(fract(cell)-.15-.7*vec2(hash(floor(cell)+13.),seed));
		float pulse = .76+.24*sin(clock*1.6+seed*27.);
		sky += vec3(.79,.94,1.)*pulse*step(.74,seed)*(.88*exp(-d*d*880.)+.15*exp(-d*10.));
	}
	float x = p.x + clock*.19;
	float ribbon = p.y-3.1-.53*sin(.68*x)-.32*cos(x*.29)+.13*sin(1.48*x);
	float silk = .54+.19*sin(7.*x)+.09*sin(18.*x+.48*clock)+.07*sin(41.*x);
	sky += tint*(nox?.23:.58)*silk*smoothstep(-.26,.14,ribbon)*exp(-.91*abs(ribbon));
	sky += tint*.09*exp(-1.9*abs(ribbon+.38));
	if (nox) {
		sky = moon(sky,(p-vec2(4.5,3.98))/1.85,tint);
		sky = moon(sky,(p-vec2(1.52,3.1))/.46,vec3(.47,.67,1.));
	} else {
		sky = moon(sky,(p-vec2(-3.1,3.78))/1.08,vec3(.51,.84,1.));
	}
	sky += (hash(FRAGCOORD.xy)-.5)*.008;
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
