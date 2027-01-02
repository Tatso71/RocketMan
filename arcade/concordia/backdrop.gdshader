shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ridge : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform float travel;
varying vec2 view_position;

void vertex() {
	view_position = VERTEX.xy;
}

float mirror_x(float x) {
	return 1. - abs(mod(x, 2.) - 1.);
}

void fragment() {
	float x = view_position.x;
	float h = view_position.y;
	vec3 air = texture(sky, vec2(mirror_x(.49+(x+.018*travel)/29.), 1.-(h-1.6)/11.15)).rgb;
	// Keep every silk strand attached to both of its summits during camera travel.
	vec2 peak_uv = vec2(mirror_x(.48+(x+.122*travel)/25.), 1.-(h+.28)/7.75);
	vec4 peaks = texture(ridge,peak_uv);
	float haze = .12+.51*(1.-smoothstep(.85,3.55,h));
	vec3 mist = OUTPUT_IS_SRGB ? vec3(.79,.91,.86) : vec3(.595,.807,.711);
	vec3 rgb = mix(air,mix(peaks.rgb,mist,haze),peaks.a*(1.-smoothstep(.974,1.,1.-peak_uv.y)));
	// A low saddle between the groves keeps the two end trees from touching.
	float u = mod(.62+(x+.355*travel)/25.6,1.25)-.125;
	float v = 1.-(h+1.83)/6.44;
	float gap = u < .5 ? u+.125 : u-1.125;
	vec4 saddle = texture(valley,vec2(.5+gap*.9,v));
	vec4 trees = texture(valley,vec2(u,v));
	float grove = smoothstep(.003,.04,min(u,1.-u));
	saddle.a *= 1.-smoothstep(.17,.225,abs(gap));
	rgb = mix(rgb,mix(saddle.rgb,mist,.24),saddle.a);
	ALBEDO = mix(rgb,mix(trees.rgb,mist,.135),trees.a*grove*smoothstep(.0,.017,v));
}
