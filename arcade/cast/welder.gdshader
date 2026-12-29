shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float charge;
uniform bool firing;
uniform float width;
uniform float clock;

void fragment() {
	float x = abs(UV.x-.5);
	float edge = x-width*.5;
	float guide = 1.-smoothstep(.004,.016,abs(edge));
	float glow = exp(-14.*max(edge,0.));
	vec2 impact = vec2(UV.x-.5, (1.-UV.y)*2.);
	float angle = atan(impact.x,impact.y+.0001);
	float streak = pow(max(0.,cos(angle*19.+sin(angle*8.)*2.)),12.);
	float extent = .18+.13*sin(floor(angle*6.)*42.+clock*26.);
	float spark = streak*(1.-smoothstep(.0,extent,length(impact)));
	float jet = 1.-smoothstep(-.012,.012,edge);
	float hot = .76+.18*sin(16.*UV.y-55.*clock)+.06*sin(67.*UV.y+41.*clock);
	float ends = pow(abs(UV.y*2.-1.),16.);
	if (firing) {
		ALBEDO = vec3(1.,.29,.025)*glow + vec3(1.,.88,.52)*jet*hot + vec3(1.,.57,.12)*spark;
		ALPHA = clamp(glow*.68+jet+ends*.25*glow+spark,0.,1.);
	} else {
		ALBEDO = vec3(1.,.4,.03);
		ALPHA = (.25+.75*charge)*(.8*guide+.16*glow+.65*ends*glow);
	}
}
