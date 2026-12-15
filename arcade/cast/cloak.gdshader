shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// All suit parts share the same screen-space gaps, including the back faces.
// The terrain remains visible through the moving silhouette in Compatibility.
void fragment() {
	float scan = sin(FRAGCOORD.y * .32 - TIME * 6.0);
	float edge = pow(1.0 - clamp(abs(NORMAL.z), 0.0, 1.0), 1.7);
	if (mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) < .5 && edge < .52) {
		discard;
	}
	ALBEDO = mix(vec3(.02, .38, .56), vec3(.51, 1., .92), min(1., edge * 1.55 + .3 * smoothstep(.57, 1., scan)));
}
