shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, depth_draw_never;

void fragment() {
	float t = UV.x;
	float x = UV.y;
	float light = (1.-smoothstep(.06,.79,t)) * (.63-.28*x-.21*x*x);
	float shine = exp(-abs(x+.64)*12.) * (1.-smoothstep(.12,.59,t));
	vec3 rgb = mix(vec3(.012,.036,.082),vec3(.12,.32,.49),light);
	rgb += vec3(.22,.49,.59)*shine + vec3(.18,.39,.45)*exp(-t*9.);
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	ALPHA = 1.-smoothstep(.42,.88,t);
}
