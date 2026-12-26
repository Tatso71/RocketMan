shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform float charge;
uniform float pulse;
uniform bool dormant;
void fragment(){
	vec3 c = texture(sheet,UV).rgb;
	// Match the iron-rich ledge without tinting the hot interior.
	float value = dot(c,vec3(.30,.55,.15));
	vec3 rust = mix(vec3(.24,.065,.028),vec3(.98,.62,.35),clamp(value*1.65,0.,1.));
	float rock = smoothstep(.018,.11,value)*(1.-smoothstep(.48,.93,c.r));
	c = mix(c,rust,rock*(dormant ? .84 : .66));
	if (dormant) {
		vec2 px = UV*vec2(1536.,1024.);
		// Follow the dark fault below the three diagonal cuts.
		float mouth = (1.-smoothstep(.035,.22,value))*(1.-smoothstep(5.,11.,abs(px.y-398.)));
		c += mouth*pulse*vec3(1.6,.44,.035);
		for (int i=0;i<3;i++) {
			vec2 delta = px-vec2(237.+float(i)*23.,376.);
			vec2 axis = vec2(34.,-49.);
			float d = length(delta-axis*clamp(dot(delta,axis)/dot(axis,axis),0.,1.));
			if (float(i)<charge) {
				c += min(charge-float(i),1.)*vec3(1.,.20,.005)*exp(-d*.15);
				c += min(charge-float(i),1.)*vec3(1.,.78,.10)*(1.-smoothstep(1.,4.,d));
			}
		}
	}
	ALBEDO = c;
}
