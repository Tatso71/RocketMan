shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 center;
uniform float lift = 0.0;
varying vec3 p;

void vertex() {
	p = VERTEX - center;
}

float pool(vec2 v) {
	return exp(-dot(v,v)*5.8);
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float x = abs(p.x);
	float y = p.y;
	float lamp = pool(vec2(x,y)-vec2(.90,2.16));
	float panel = pool(p.xy-vec2(.867,1.38));
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	if (lift > 0.0 && y + lift >= 1.96) {
		discard;
	}
	if (x < 1.24 && y > 0.17 && y < 2.45 && p.z < 1.06) {
		float openness = smoothstep(0.0,0.32,min(y-0.17,2.45-y));
		float rear = 1.0-smoothstep(-0.49,0.88,p.z);
		float edge = smoothstep(0.93,1.24,x);
		float shadow = max(1.0-openness,edge)*rear;
		paint *= vec3(1.04,1.01,0.96) - shadow*vec3(0.56,0.55,0.45);
		paint *= 1.0 - 0.27*rear;
		paint += vec3(0.0,0.27,0.25)*panel*(1.0-smoothstep(0.20,0.74,p.z));
		paint += vec3(0.42,0.25,0.034)*lamp;
	} else if (y > 0.0) {
		n *= sign(n.z);
		float gleam = pow(max(dot(n,vec3(0.32,0.55,0.77)),0.0),18.0);
		paint += vec3(0.35,0.29,0.15)*gleam;
		paint += vec3(0.086,0.127,0.185)*max(-n.x,0.0);
		paint += vec3(0.17,0.073,0.015)*max(-n.y,0.0);
		float grime = 1.0-smoothstep(0.08,0.56,y);
		paint *= vec3(1.0)-grime*vec3(0.14,0.175,0.27);
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.0)),vec3(2.2));
}
