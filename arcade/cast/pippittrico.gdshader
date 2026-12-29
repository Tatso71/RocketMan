shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D parts : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec3 state;
varying flat float folded;

void vertex() {
	float phase = INSTANCE_CUSTOM.r * TAU;
	float spread = INSTANCE_CUSTOM.g;
	folded = step(1.5, UV2.x);
	state = INSTANCE_CUSTOM.gba;
	if (abs(UV2.x) > .5 && folded < .5) {
		// The wrist leads the outer membrane on the downstroke. Preserve
		// each bone's length while it swings out of the picture plane.
		float side = UV2.x;
		float arm = min(.278, .61 * UV2.y);
		float finger = max(0., .61 * UV2.y - .278);
		// In a shaft the wrist points up, the outer fan folds back down
		// alongside the body. Only the sleeping pose hides the wings.
		float flight = smoothstep(.40, 1., spread);
		float beat = sin(phase + side * .11);
		float angle = mix(1.03 + .055 * beat, .70 * beat - .04, flight);
		float tip = mix(-1.85, angle + .46 * sin(phase - 1.15) - .29, flight);
		float unfolding = smoothstep(.11, .4, spread);
		float reach = arm * cos(angle) + finger * cos(tip);
		float height = arm * sin(angle) + finger * sin(tip);
		VERTEX.x = side * (.095 + reach) * unfolding;
		VERTEX.y = (VERTEX.y + height) * unfolding;
		VERTEX.z = -.02 + .24 * height;
	}
	if (folded < .5) {
		VERTEX.y -= .029 * cos(phase - .3);
	}
}

void fragment() {
	if ((folded > .5) != (state.x < .13)) { discard; }
	vec4 tex = texture(parts, UV);
	if (tex.a < .035) { discard; }
	vec3 rgb = OUTPUT_IS_SRGB ? tex.rgb : pow(tex.rgb, vec3(.4545));
	// Keep the indigo silhouette quiet under steel. Only the veins pick
	// up the travelling storm. A bite ignites the attacking bat alone.
	float vein = smoothstep(.36, .98, rgb.b);
	rgb *= mix(.53, 1.02, state.x);
	rgb += vein * state.y * vec3(.12,.48,.56);
	float light = smoothstep(.22, 1., rgb.b + rgb.g * .38);
	vec3 gold = mix(vec3(.39,.21,.03),vec3(1.,.97,.04),sqrt(light));
	gold += smoothstep(.75,1.,light)*vec3(.0,.06,.71);
	rgb = mix(rgb,gold,state.z);
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	ALPHA = tex.a;
}
