shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lightning : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 ages;


// A leader crosses the cloud bank before the return stroke and its weaker echo.
float strike(float age, float height) {
	float t = age - height * .093;
	float front = smoothstep(0., .045, t);
	float echo = exp(-abs(t-.245)*21.);
	return front * (exp(-max(0., t-.07)*7.) + .58*echo);
}

void fragment() {
	// Both exposures use the same mountain coordinates, even mid-strike.
	float u = (UV.x-.5)*1.5+.5;
	vec2 uv = vec2(1.-abs(mod(u,2.)-1.), UV.y);
	vec3 base = texture(valley,uv).rgb;
	vec3 flash = texture(lightning,uv).rgb;
	float left = strike(ages.x,uv.y);
	float middle = strike(ages.y,uv.y);
	float right = strike(ages.z,uv.y);
	float power = mix(left,middle,smoothstep(.22,.37,uv.x));
	power = mix(power,right,smoothstep(.76,.84,uv.x));
	ALBEDO = base + max(flash-base,vec3(0.))*power + base*power*.065;
}
