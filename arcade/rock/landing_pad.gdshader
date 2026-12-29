shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform bool weathered_deck = false;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	n *= sign(n.z);
	// A bright sky above a darker horizon, reflected in brushed champagne metal.
	float y = weathered_deck ? fract(p.y) - .5 : p.y + .5;
	float horizon = smoothstep(-.075,.055,y + n.y*.27);
	vec3 tint = mix(vec3(.79,.76,.80),vec3(1.,1.,.99),horizon);
	float grain = sin(p.y*291. + sin(p.x*3.1))*.012;
	vec3 metal = COLOR.rgb * (tint + grain + .32*n.y);
	// Keep the glint continuous over the row. The camera moves it across the bevels.
	float u = fract((p.x-.56*y-.26*CAMERA_POSITION_WORLD.x+.37*n.x)*.34);
	float sheen = 1.-smoothstep(.01,.20,abs(u-.48));
	float glint = 1.-smoothstep(.0,.032,abs(u-.59));
	metal += vec3(.79,.9,1.)*(.16*sheen+.09*glint+.17*abs(n.x))*COLOR.r;
	if (weathered_deck) {
		float grit = fract(sin(dot(floor(p.xy*vec2(95.,88.)),vec2(21.3,17.4)))*1517.);
		float streaks = sin(p.x*11.+2.65*sin(p.x*6.53))+sin(p.y*26.+p.x*3.)*.25;
		float patina = smoothstep(.72,1.52,streaks+grit*.77-.3);
		float rust = patina*smoothstep(.18,.48,abs(y-.5));
		metal = mix(metal,metal*vec3(.62,.42,.35),rust*.75);
		metal += vec3(.053)*(grit-.52);
		metal *= 1.-.18*smoothstep(.39,.5,abs(fract(p.x)-.5))*patina;
	}
	ALBEDO = OUTPUT_IS_SRGB ? metal : pow(max(metal,vec3(0.)),vec3(2.2));
}
