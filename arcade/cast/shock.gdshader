shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float rim=pow(1.-abs(normalize(NORMAL).z),4.);
	ALBEDO=vec3(.012,.017,.065)+vec3(.12,.58,.84)*rim;
}
