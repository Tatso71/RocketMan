shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	n *= sign(n.z);
	// A bright sky above a darker horizon, reflected in brushed champagne metal.
	float y = p.y + .5;
	float horizon = smoothstep(-.075,.055,y + n.y*.27);
	vec3 tint = mix(vec3(.79,.76,.80),vec3(1.,1.,.99),horizon);
	float grain = sin(p.y*291. + sin(p.x*3.1))*.012;
	vec3 metal = COLOR.rgb * (tint + grain + .32*n.y);
	// Keep the glint continuous over the row. The camera moves it across the bevels.
	float u = fract((p.x-.56*y-.26*CAMERA_POSITION_WORLD.x+.37*n.x)*.34);
	float sheen = 1.-smoothstep(.01,.20,abs(u-.48));
	float glint = 1.-smoothstep(.0,.032,abs(u-.59));
	metal += vec3(.79,.9,1.)*(.16*sheen+.09*glint+.17*abs(n.x))*COLOR.r;
	ALBEDO = OUTPUT_IS_SRGB ? metal : pow(max(metal,vec3(0.)),vec3(2.2));
}
