shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_disable;
varying float height;
varying float root_depth;

void vertex() {
	// The Sprite3D pivot is the planting point. Measure height after wind and bending.
	height = (MODEL_MATRIX * vec4(VERTEX, 0.)).y;
	vec4 root = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xy, min(-.12,MODEL_MATRIX[3].z), 1.);
	root_depth = root.z/root.w;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	root_depth = root_depth*.5+.5;
	#endif
}

void fragment() {
	vec4 leaf = texture(foliage, UV);
	ALBEDO = leaf.rgb;
	ALPHA = leaf.a;
	// Let the existing terrain depth buffer mask the stem along the chipped rim.
	DEPTH = mix(root_depth, FRAGCOORD.z, smoothstep(.015,.047,height));
}
