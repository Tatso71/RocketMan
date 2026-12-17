shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float hatch_top = .27;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

float groove(float distance,float width) {
	return 1.-smoothstep(width,width+max(fwidth(distance),.002),distance);
}

void fragment() {
	if (p.z>0. && abs(p.x)<.56 && p.y<hatch_top) discard;
	vec3 n=normalize(NORMAL);
	float band=abs(p.y-.34*p.x);
	float seam=min(abs(band-.251),abs(abs(p.y)-1.51));
	vec3 paint=mix(vec3(1.,.4,.035),vec3(1.,.959,.86),smoothstep(.21,.23,band));
	if(abs(p.y)>1.51) paint=vec3(1.,.51,.05);
	vec3 hull=normalize(p);
	float longitude=atan(hull.x,hull.z);
	float latitude=asin(hull.y);
	float panel_row=latitude>.32?.5:0.;
	float meridian=abs(fract(longitude*1.27324+panel_row)-.5);
	float latitude_seam=min(abs(latitude-.37),abs(latitude+.63));
	float panel_seam=min(latitude_seam,meridian*cos(latitude)*.82);
	float belt=smoothstep(.255,.285,band);
	float joints=max(groove(seam,.008),belt*groove(panel_seam,.0038));
	float bevel=belt*groove(abs(panel_seam-.013),.0025);
	float seal=groove(abs(band-.189),.0025);
	float marking=(1.-smoothstep(.009,.013,abs(band-.141)))*step(.38,longitude)*step(longitude,1.15);
	paint*=1.-.24*joints-.19*seal;
	paint+=.095*bevel+marking*vec3(.02,.17,.22);
	float stud=length(vec2((meridian-.033)*.82,latitude-.414));
	float fastener=belt*groove(stud,.011);
	paint=mix(paint,vec3(.39,.42,.46),fastener*.77);
	vec3 sun=normalize(vec3(-.44,.72,.56));
	float light=smoothstep(-.48,.78,dot(n,sun));
	vec3 c=paint*mix(vec3(.25,.28,.37),vec3(1.12,1.08,1.02),light);
	c+=vec3(.44,.55,.72)*pow(1.-max(0.,dot(n,VIEW)),3.);
	float reflection=max(0.,dot(n,normalize(sun+VIEW)));
	float gloss=mix(.19,.37,1.-belt);
	c+=vec3(1.,.86,.68)*pow(reflection,28.)*gloss;
	c+=vec3(.24,.35,.47)*smoothstep(.13,.74,n.x)*smoothstep(-.4,.4,n.y)*.45;
	c+=vec3(.17,.21,.25)*pow(reflection,88.)*fastener;
	c+=vec3(.23,.092,.03)*max(0.,-n.y);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
