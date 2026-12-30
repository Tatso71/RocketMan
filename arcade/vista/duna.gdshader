shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ridge : filter_linear, repeat_disable;
uniform float camera_x;

// Clamp the sky to the camera. Overscan the near layer to cover both ends of the map.
void fragment() {
	vec2 far_uv = UV;
	far_uv.x += camera_x * .047 * smoothstep(.34,.405,UV.y);
	vec2 near_uv = (UV-.5)*.84+vec2(.5+camera_x*.13,.445);
	float far_edge = texture(ridge,vec2(far_uv.x,.5)).r;
	float near_edge = texture(ridge,vec2(near_uv.x,.5)).r;
	// Continue the sunlit haze below the distant ridge wherever it is revealed.
	vec3 distant = texture(panorama,far_uv).rgb;
	vec3 sand = texture(panorama,near_uv).rgb;
	vec3 haze = OUTPUT_IS_SRGB ? vec3(1.,.845,.62) : vec3(1.,.68,.35);
	vec3 pale = mix(distant,haze,.56);
	pale = mix(pale,vec3(dot(pale,vec3(.3,.6,.1))),.42);
	distant = mix(distant,pale,smoothstep(far_edge-.018,far_edge+.009,UV.y));
	float cover = smoothstep(-.0014,.0014,near_uv.y-near_edge);
	ALBEDO = mix(distant,sand,cover);
}
