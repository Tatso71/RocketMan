shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform float front;
uniform float power;
uniform float clock;
void fragment() {
	vec4 tex = texture(skin,UV);
	float crystal = smoothstep(.3,.72,tex.g)*smoothstep(.48,.8,tex.b);
	float pulse = 1.-smoothstep(.03,.24,abs(UV.x-front*.88));
	float wave = .5+.5*cos(UV.x*15.0-UV.y*6.0-clock*32.0);
	float ridges = smoothstep(.10,.62,tex.b-tex.r*.62);
	float energy = power*(.10+crystal+(.38+.55*wave)*ridges);
	ALBEDO = tex.rgb + vec3(.24,.83,1.)*pulse*(.25+crystal) + vec3(.15,.89,1.)*energy;
	float charge = max(front,0.);
	ALBEDO += vec3(.08,.38,.98)*charge*(.48+ridges+wave*.4);
	float alpha = tex.a;
	if (charge>0.0 && UV.y<.65) {
		float fire = .56+.24*sin(UV.x*41.+clock*23.)+.20*sin(UV.x*68.-clock*30.);
		float plume = texture(skin,UV+vec2(.014*sin(clock*19.+UV.y*27.),.19*charge*fire)).a;
		float fringe = (1.-alpha)*plume*charge*smoothstep(.0,.08,UV.y);
		ALBEDO = mix(ALBEDO,vec3(.04,.48,1.),fringe);
		alpha += fringe*.85;
	}
	ALPHA = alpha;
}
