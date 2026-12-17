shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform vec4 shape;
uniform float charge;
uniform float brightness;
uniform float seed;
uniform float elapsed;

float soft_union(float a, float b, float k) {
	float h = max(k - abs(a-b), 0.);
	return min(a,b) - .25*h*h/k;
}

float oval(vec2 p, vec2 radius) {
	return length(p/radius) - 1.;
}

void fragment() {
	vec2 p = (vec2(UV.x,1.-UV.y)-.5)*1.8;
	float time = elapsed*2.7 + seed*3.1;
	float squeeze = .026*sin(time) + .13*charge;
	p.y /= 1.-squeeze;
	p.x /= 1.+.68*squeeze;
	p.x -= (shape.w + .044*sin(time+.4))*p.y;
	float x = p.x/shape.x;
	float lip = .024*sin(x*6.+seed) + .04*x*x;
	vec2 q = vec2(x, (p.y+lip+.065)/shape.y);
	// A rounded dome with a softly scalloped, dripping lower rim.
	float dome = length(vec2(q.x*(1.+shape.z*q.y),max(q.y,0.)))-1.;
	float skirt = (-p.y-lip-.16)*3.6;
	float hat = -soft_union(-dome,-skirt,.29);
	for(int i=0;i<3;i++) {
		float k = float(i);
		float u = -.66+.63*k+.09*sin(seed+k);
		float drop = .07+.049*sin(seed*4.+k*5.+.6*sin(time));
		float bead = oval(vec2(x-u,p.y+.14),vec2(.115,drop+.05));
		hat = soft_union(hat,bead*.26,.085);
	}
	// Convert the implicit contour to metres so narrow drips keep a fine rim.
	float grad = length(vec2(dFdx(hat),dFdy(hat)));
	float dist = hat * length(dFdx(UV)*1.8) / max(grad,.0001);
	float aa = max(.002,length(dFdx(UV)*1.8)*.72);
	float cover = 1.-smoothstep(-aa,aa,dist);
	float width = .009+.006*charge;
	float rim = 1.-smoothstep(width-aa,width+aa,abs(dist));
	vec3 edge = mix(vec3(.08,.72,1.),vec3(.67,1.,1.),charge);
	vec3 gel = vec3(.005,.009,.025) + vec3(.018,.035,.068)*max(q.y,0.);
	vec2 spec = q-vec2(-.37,.64);
	spec.y -= spec.x*.42;
	gel += vec3(.36,.52,.67)*(.35*exp(-dot(spec,spec)*19.)+.64*(1.-smoothstep(.72,1.,length(spec/vec2(.19,.084)))));
	gel += vec3(.45,.66,.78)*exp(-length((q-vec2(-.62,.45))*vec2(28.,24.)));
	float glow = exp(-abs(dist)*25.)*(.25+.46*charge);
	if (brightness > 0.) {
		// Invert the silhouette, keeping a glossy highlight above the icy underside.
		gel = brightness*mix(vec3(.54,.84,1.),vec3(.97,1.,1.),smoothstep(-.4,.87,q.y)) + gel*.48;
		rim = 0.;
	} else {
		gel += edge*glow;
	}
	vec3 rgb = mix(brightness > 0. ? vec3(.16,.76,1.) : edge,gel,cover);
	rgb = mix(rgb,edge,rim);
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	ALPHA = max(cover,max(rim,glow));
}
