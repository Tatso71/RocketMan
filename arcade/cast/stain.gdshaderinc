uniform vec4 stain;
// Object-space islands stick to moving armour and shrink during rinsing.
float residue(vec3 pos) {
	vec3 p = pos * 19.;
	float patches = sin(p.x+.85*cos(p.y)) + sin(p.y+p.z) + .58*cos(2.6*p.z-p.x);
	patches += .31*sin(2.7*p.x+p.z)*cos(3.1*p.y) + .15*cos(6.*p.x-3.*p.y);
	float edge = mix(2.2,-.25,stain.a);
	return stain.a*smoothstep(edge-.13,edge+.07,patches);
}
