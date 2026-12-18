shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
	p.x = VERTEX.x;
}

float hash(vec2 v) {
	vec3 a = fract(v.xyx * vec3(0.1031, 0.103, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 v) {
	vec2 c = floor(v);
	vec2 f = fract(v);
	f = f*f*(3.0 - 2.0*f);
	return mix(mix(hash(c), hash(c+vec2(1,0)),f.x),
		mix(hash(c+vec2(0,1)),hash(c+vec2(1,1)),f.x),f.y);
}

float mist(vec2 q) {
	return 0.53*noise(q) + 0.27*noise(q*2.15) + 0.14*noise(q*4.3)
		+ 0.06*noise(q*9.1);
}

float stars(vec2 q) {
	vec2 cell = floor(q);
	float id = hash(cell);
	vec2 d = fract(q)-.16-.68*vec2(hash(cell+17.),hash(cell-8.));
	float bright = pow(id,18.);
	float core = 1.-smoothstep(.0,.026+.042*bright,length(d));
	float rays = max(0.,1.-abs(d.x*d.y)*850.)*max(0.,1.-length(d)*6.);
	return step(.78,id)*(.28+.7*bright)*(core+.5*bright*rays);
}

void fragment() {
	vec3 sky = mix(vec3(.17,.145,.32),vec3(.015,.026,.092),smoothstep(1.,7.8,p.y));
	vec2 dust = vec2(p.x*.27,(p.y-5.8-.32*p.x)*.59);
	float cloud = mist(dust*1.8);
	float ribbon = exp(-2.*abs(dust.y+cloud-.6));
	sky += mix(vec3(.08,.15,.32),vec3(.29,.12,.32),cloud)*ribbon*mist(dust*6.+cloud*2.);
	sky += vec3(.8,.87,1.)*(stars(p*3.)+.48*stars(p*6.7));
	vec2 s = p-vec2(-3.45,2.88);
	float d = length(s);
	sky += vec3(1.,.42,.16)*(.52*exp(-d*.63)+.91*exp(-d*2.7));
	sky += vec3(1.,.69,.34)*(.33*exp(-abs(s.y)*29.-abs(s.x)*.8)+.8*exp(-d*4.));
	sky = mix(sky,vec3(1.,.99,.85),1.-smoothstep(.39,.42,d));
	sky = clamp(sky,vec3(0.),vec3(1.));
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
