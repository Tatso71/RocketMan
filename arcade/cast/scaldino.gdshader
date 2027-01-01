shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D bell : source_color, filter_linear_mipmap;
uniform float clock;
uniform float heat;
uniform float flash;
void fragment() {
	vec2 p = UV;
	float x = p.x-.5;
	float wave = sin(15.*x+clock*4.)*.009 + sin(26.*x-clock*3.)*.006;
	p.y += wave*smoothstep(.25,.68,p.y);
	float inside = (1.-smoothstep(.1,.47,length(vec2(x,p.y-.5))));
	p.x += .013*sin(clock*4.+p.y*18.)*inside;
	p.y += .012*sin(clock*5.+x*14.)*inside;
	vec4 c = texture(bell,p);
	float pulse = .5+.5*sin(clock*6.-length(vec2(x,p.y-.65))*13.);
	float hot = heat*(.72+.28*pulse);
	vec3 glow = c.rgb * mix(vec3(.79,.54,.42),vec3(1.09,1.14,1.0),hot);
	glow += vec3(.24,.12,.02)*pulse*inside*c.g;
	ALBEDO = mix(glow,vec3(1.,.88,.59),flash*.8);
	ALPHA = c.a * min(1.,.72+.22*c.g+.16*hot+.1*smoothstep(.33,.44,abs(x)));
}
