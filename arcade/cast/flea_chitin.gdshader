shader_type spatial;
render_mode unshaded;
#include "res://arcade/cast/flea_dust.gdshaderinc"

uniform bool leg = false;
varying vec3 point;
varying float head;

uniform float depth = 1.;

void vertex() {
	point = VERTEX;
	// The combined body mesh stores the gloss of each part in vertex alpha.
	head = step(.4, COLOR.a);
}

void fragment() {
	vec3 p = point * 9.;
	float groove = 0.;
	vec3 skin = vec3(.098,.091,.119);
	if (leg) {
		float h = point.y/.113 + .5;
		skin = mix(vec3(.033,.03,.046),vec3(.19,.177,.205),h);
		groove = 1.-smoothstep(.0,.09,abs(h-.64));
		p *= 1.65;
	} else if (head < .5) {
		float ring = (point.x + .21 + .26*point.y + 1.65*point.z*point.z)*17.;
		float width = clamp(fwidth(ring),.035,.25);
		groove = 1.-smoothstep(.025,.075+width,abs(fract(ring)-.5));
		skin += vec3(.042,.039,.045)*sin(6.283*ring);
	} else {
		skin = vec3(.107,.097,.126);
		p *= 1.35;
	}
	float recess = leg ? .0 : 1.-smoothstep(.0,.035,abs(point.x-.102));
	vec3 worn = weathered(skin,p,max(groove,recess));
	vec3 base = mix(vec3(dot(worn,vec3(.22,.6,.18))),worn,.32);
	float light = .73+.46*dot(NORMAL,normalize(vec3(-.2,.88,.5)));
	ALBEDO = mix(.7,1.,depth) * (base * light * (1.-.56*groove) + vec3(.103,.09,.127)*pow(1.-abs(NORMAL.z),2.));
}
