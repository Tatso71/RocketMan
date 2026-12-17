shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 center;
uniform float lift = 0.0;
#include "res://arcade/vista/cinematic_light.gdshaderinc"
varying vec3 p;

void vertex() {
	p = VERTEX - center;
}

void fragment() {
	if (lift > 0.0 && p.y + lift >= 1.93) discard;
	vec3 paint = COLOR.rgb;
	if(cinematic_light){
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		n*=dot(n,VIEW)>=0.?1.:-1.;
		float led=smoothstep(.22,.6,paint.g-paint.r)*smoothstep(.38,.84,paint.b);
		paint=mix(shade_in_space(paint,n,VIEW,.24),paint,led*.68);
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.)),vec3(2.2));
}
