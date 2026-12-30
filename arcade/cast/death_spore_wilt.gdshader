shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D flower : source_color, filter_linear_mipmap;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float height;

void vertex() {
	float h = 1.0 - UV.y;
	float tension = smoothstep(0.0, 0.13, progress) * (1.0 - smoothstep(0.38, 1.0, progress));
	float phase = progress * 18.0 - h * 5.2;
	float curl = tension * smoothstep(0.0, 0.6, h);
	float a = curl * (0.50 * sin(phase) + 0.18 * sin(phase * 2.0));
	vec2 pivot = vec2(0.0, height * 0.0625);
	vec2 local = VERTEX.xy - pivot;
	local.x *= 1.0 - 0.25 * curl * (1.0 + cos(phase));
	VERTEX.xy = pivot + mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * local;
	VERTEX.x += height * 0.13 * curl * sin(phase + 1.5);
	VERTEX.y -= height * h * (0.12 * tension + 0.09 * smoothstep(0.6,1.0,progress));
}

void fragment() {
	vec4 tex = texture(flower, UV);
	float fade = smoothstep(0.03,0.9,progress);
	ALBEDO = mix(tex.rgb,vec3(0.004,0.002,0.005) + tex.rgb * 0.014,fade);
	ALPHA = tex.a;
}
