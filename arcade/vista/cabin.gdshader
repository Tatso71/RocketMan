shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 center;
uniform float lift = 0.0;
varying vec3 p;

void vertex() {
	p = VERTEX - center;
}

void fragment() {
	if (lift > 0.0 && p.y + lift >= 1.93) discard;
	vec3 paint = COLOR.rgb;
	vec2 glass = (p.xy-vec2(0.,1.28))/.289;
	float radius = length(glass);
	if (p.z>1.6 && radius<.995 && paint.b>paint.r*1.25) {
		float rim=pow(radius,3.);
		float reflection=exp(-pow((glass.y-.49+.26*glass.x)*5.,2.));
		paint=mix(vec3(.016,.09,.16),vec3(.05,.46,.66),(1.-smoothstep(-.9,.78,glass.y)));
		paint+=vec3(.35,.76,.9)*reflection*(1.-rim)*.52+vec3(.04,.23,.35)*rim;
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.)),vec3(2.2));
}
