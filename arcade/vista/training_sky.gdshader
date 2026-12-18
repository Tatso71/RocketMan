shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
	p.x = VERTEX.x;
}

void fragment() {
	float altitude = max(0.0,p.y+0.12);
	vec3 sky = mix(vec3(.68,.75,.77),vec3(.20,.33,.47),smoothstep(0.,3.8,altitude));
	sky = mix(sky,vec3(.065,.13,.26),smoothstep(3.,11.,altitude));
	float sun = length(p-vec2(-3.1,4.7));
	sky += vec3(.38,.32,.22)*exp(-sun*.72);
	sky = mix(sky,vec3(1.,.96,.81),1.-smoothstep(.38,.40,sun));
	vec2 moon = (p-vec2(4.0,3.8))/.86;
	float r = length(moon);
	float sphere = sqrt(max(0.,1.-r*r));
	float light = max(0.,dot(vec3(moon,sphere),normalize(vec3(-.6,.7,.5))));
	vec3 lunar = mix(vec3(.21,.32,.45),vec3(.68,.78,.85),light);
	sky = mix(sky,lunar,(1.-smoothstep(.985,1.005,r))*.72);
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
