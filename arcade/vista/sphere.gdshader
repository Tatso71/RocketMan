shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	if (p.z>0. && abs(p.x)<.56 && p.y<.14) discard;
	vec3 n=normalize(NORMAL);
	float band=abs(p.y-.34*p.x);
	float seam=min(abs(band-.251),abs(abs(p.y)-1.51));
	vec3 paint=mix(vec3(1.,.4,.035),vec3(1.,.959,.86),smoothstep(.21,.23,band));
	if(abs(p.y)>1.51) paint=vec3(1.,.51,.05);
	paint*=.49+.51*smoothstep(.008,.025,seam);
	vec3 sun=normalize(vec3(-.44,.72,.56));
	float light=smoothstep(-.48,.78,dot(n,sun));
	vec3 c=paint*mix(vec3(.39,.36,.48),vec3(1.09,1.04,1.),light);
	c+=vec3(.44,.55,.72)*pow(1.-max(0.,dot(n,VIEW)),3.);
	c+=vec3(.39,.32,.26)*pow(max(0.,dot(n,normalize(sun+VIEW))),42.);
	c+=vec3(.23,.092,.03)*max(0.,-n.y);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
