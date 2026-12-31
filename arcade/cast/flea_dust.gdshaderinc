// Local coordinates keep the dirt attached to each moving part.
float flea_hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float flea_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(flea_hash(cell), flea_hash(cell + vec2(1.,0.)), t.x),
		mix(flea_hash(cell + vec2(0.,1.)), flea_hash(cell + vec2(1.)), t.x), t.y);
}

float volume_noise(vec3 p) {
	vec2 slice = p.xy + floor(p.z) * vec2(37.,17.);
	return mix(flea_noise(slice), flea_noise(slice+vec2(37.,17.)), smoothstep(0.,1.,fract(p.z)));
}

vec3 weathered(vec3 color, vec3 point, float deposit) {
	float pixel = max(length(dFdx(point)),length(dFdy(point)));
	float coarse = volume_noise(point*4.3);
	float grit = mix(.5, volume_noise(point*19.), 1.-smoothstep(.035,.12,pixel));
	float sand = mix(.5, volume_noise(point*86.), 1.-smoothstep(.009,.028,pixel));
	float dirt = .48*coarse + .32*grit + .2*sand;
	float dust = smoothstep(.58,.88,dirt + .28*deposit);
	vec3 stain = color * (.54 + .72*dirt + .46*(sand-.5));
	return mix(stain, vec3(.67,.395,.215)*(.44+.8*sand), dust*.64);
}
