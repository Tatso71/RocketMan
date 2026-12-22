shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform float clock;

void fragment() {
	vec3 sky = mix(vec3(.18,.67,.85), vec3(.98,.97,.72), smoothstep(.3,1.,UV.y));
	vec2 ray = vec2((UV.x-.32)*2.25, UV.y-.64);
	sky += vec3(.18,.14,.08)*exp(-9.*length(ray));
	float cloud = sin(UV.x*18.+clock*.04)*.012 + sin(UV.x*33.)*.007;
	sky += .09*exp(-1900.*pow(abs(UV.y-.72+cloud),2.));
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
