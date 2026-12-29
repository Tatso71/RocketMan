shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform float leaves;
uniform float swell;
uniform vec2 shake;
uniform float heat;
uniform float pulse;
uniform float burst;
void vertex() {
	// Leave room for the outer tips to flare beyond the resting silhouette.
	VERTEX.xy *= 1.22;
}
void fragment() {
	vec2 p = (UV-.5)*1.22;
	float r = length(p);
	float bulb = 1.-smoothstep(.21,.41,r);
	float a = atan(p.y,p.x+.00001);
	float flex = leaves*smoothstep(.23,.49,r);
	p += flex*vec2(-p.y,p.x)*(.067*cos(4.*a)+.038*sin(3.*a));
	p /= 1.+flex*(.14+.035*sin(5.*a));
	vec2 local = (p-bulb*shake)/(1.+bulb*swell);
	vec4 art = texture(skin,.5+local);
	float pore = smoothstep(.49,.78,art.g)*(1.-smoothstep(.09,.16,length(local)));
	ALBEDO = art.rgb*(1.+bulb*(.14*pulse+.56*heat)) + vec3(.55,.29,.88)*pore*(.32*pulse+heat);
	ALBEDO += vec3(.12,.58,1.)*burst*bulb*(.22+art.b+.5*pore);
	ALPHA = art.a;
}
