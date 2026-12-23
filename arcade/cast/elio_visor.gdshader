shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, depth_draw_never;
varying vec3 point;
void vertex() { point = VERTEX; }
void fragment() {
	vec2 p = vec2(point.x, -point.y);
	float radius = length(p)*2.;
	float rim = smoothstep(.61,.99,radius);
	vec3 glass = mix(vec3(.015,.66,.72),vec3(.01,.94,.98),rim);
	float shade = 1.-smoothstep(-.40,-.22,p.y-.48*p.x*p.x);
	glass *= 1.-.78*shade;
	float reflection = length(vec2((radius-.871)*11.,(p.y+.139)*8.));
	float shine = smoothstep(.18,.34,p.x)*(1.-smoothstep(.6,1.,reflection));
	glass = mix(glass,vec3(.73,1.,1.),shine);
	ALPHA = clamp(.139+.51*rim+.42*shade+.46*shine,0.,1.);
	ALBEDO = OUTPUT_IS_SRGB ? glass : pow(glass,vec3(2.2));
}
