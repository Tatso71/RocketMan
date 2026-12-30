shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float light = dot(n, normalize(vec3(-0.55,0.7,0.5)));
	vec3 pearl = mix(vec3(0.54,0.46,0.85), vec3(0.59,0.93,1.), 0.5+0.5*n.x);
	ALBEDO = mix(pearl, vec3(1.), smoothstep(-0.45,0.7,light));
	ALBEDO += vec3(0.36)*pow(1.-abs(n.z),3.);
}
