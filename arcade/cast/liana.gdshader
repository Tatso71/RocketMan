shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float span;
uniform float turns;
uniform float curl;
varying vec3 shade;
void vertex(){
	float u = 0.5 - VERTEX.y;
	float a = TAU * turns * u;
	VERTEX.y = -span*u;
	VERTEX.x += curl*sin(a)*sin(PI*u);
	VERTEX.z += 0.09*cos(a);
	float light = clamp(dot(NORMAL, normalize(vec3(-0.45,0.0,0.89))),0.,1.);
	shade = mix(vec3(.055,.15,.025),vec3(.46,.64,.105),light*light);
	shade += vec3(.19,.16,.055)*pow(light,22.);
	shade *= mix(.24,1.,smoothstep(.15,.83,span*u));
}
void fragment(){
	ALBEDO = OUTPUT_IS_SRGB ? shade : pow(shade, vec3(2.2));
}
