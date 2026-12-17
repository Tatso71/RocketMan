uniform bool cinematic_light = false;
uniform vec3 cinematic_sun;
uniform float portal_fill = 0.;
uniform float planet_fill = 0.;

vec3 shade_in_space(vec3 paint,vec3 normal,vec3 view,float gloss){
	vec3 sun=normalize(cinematic_sun);
	float direct=max(dot(normal,sun),0.);
	float edge=pow(1.-clamp(dot(normal,view),0.,1.),3.);
	float portal=max(dot(normal,normalize(vec3(.64,.12,-.75))),0.);
	float bounce=max(dot(normal,normalize(vec3(-.72,-.18,.22))),0.);
	vec3 diffuse=vec3(.19,.22,.28)+vec3(1.,.88,.75)*pow(direct,.73)*.86;
	diffuse+=vec3(.10,.30,.62)*portal*portal_fill*.83;
	diffuse+=vec3(.30,.155,.074)*bounce*planet_fill*.36;
	vec3 reflection=normalize(sun+view);
	float spec=pow(max(dot(normal,reflection),0.),27.)*smoothstep(0.,.26,direct);
	vec3 rim=edge*vec3(.08,.14,.24)*(.25+.75*direct);
	return paint*diffuse+vec3(1.,.9,.8)*spec*gloss+rim;
}
