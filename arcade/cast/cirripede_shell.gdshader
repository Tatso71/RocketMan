shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D shell_art : source_color, filter_linear_mipmap;
uniform float charge;
uniform float firing;
uniform bool charred;

void fragment() {
	vec4 tex = texture(shell_art, UV);
	vec3 c = tex.rgb;
	if (charred) {
		c = vec3(.045 + .77 * dot(c, vec3(.35,.52,.13)));
	} else {
		vec3 amber = vec3(c.r*1.35, c.g*.86+c.r*.46, c.b*.44);
		float heat = smoothstep(.12, .76, c.r) * (1.0 - .65 * smoothstep(.38, .98, UV.y));
		vec3 red = mix(c * vec3(.82,.85,.9), vec3(.88*c.r, .47*c.g + .05*c.r, .63*c.b + .025*c.r), heat);
		c = mix(mix(c, amber, charge), red, firing);
	}
	ALBEDO = c;
	ALPHA = tex.a;
}
