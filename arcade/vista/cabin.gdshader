shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 center;
uniform bool landing_gear = false;
uniform float lift = 0.0;
#include "res://arcade/vista/cinematic_light.gdshaderinc"
varying vec3 p;

void vertex() {
	p = VERTEX - center;
}

void fragment() {
	if (lift > 0.0 && p.y + lift >= 1.93) discard;
	vec3 paint = COLOR.rgb;
	if(landing_gear){
		// Local coordinates keep the brushed finish fixed during deployment.
		float grain = fract(sin(dot(floor(p*180.),vec3(7.7,31.2,17.4)))*527.5);
		float metal = smoothstep(.02,.14,paint.b-paint.r);
		float gleam = pow(max(0.,cos(38.*abs(p.x)+20.*p.y)),6.);
		paint *= .95+.09*grain+.045*sin(p.y*165.)*metal;
		paint += vec3(.24,.26,.29)*gleam*metal;
		if(p.y<.055) paint *= .72+.28*smoothstep(.15,.32,fract(p.x*23.));
	}
	if(cinematic_light){
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		n*=dot(n,VIEW)>=0.?1.:-1.;
		float led=smoothstep(.22,.6,paint.g-paint.r)*smoothstep(.38,.84,paint.b);
		paint=mix(shade_in_space(paint,n,VIEW,.24),paint,led*.68);
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.)),vec3(2.2));
}
