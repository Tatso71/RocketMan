shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
#include "res://arcade/rock/storm.gdshaderinc"
uniform float front;
varying float height;

void vertex() {
	height = VERTEX.y;
}

float noise1(float t, float seed) {
	vec2 x = floor(t)+vec2(0.,1.);
	vec2 v = fract(sin(x*91.23+seed)*458.81);
	return mix(v.x,v.y,fract(t))-.5;
}

void fragment() {
	// Distances are in metres along and across the actual edge, at every angle.
	float span = UV2.x;
	float t = clamp(UV.x/span,0.,1.);
	float s = t*span;
	float seed = UV2.y;
	float weight = mix(COLOR.r,COLOR.g,t);
	float jitter = .092*noise1(s*6.,seed)+.042*noise1(s*15.,seed+7.);
	float bend = jitter*smoothstep(0.,.12,min(s,span-s));
	float d = length(vec2(UV.x-s,UV.y-bend));
	float aa = max(.003,.5*length(vec2(dFdx(UV.x),dFdy(UV.x))));
	float width = mix(.002,.016,weight);
	float core = 1.-smoothstep(width-aa,width+aa,d);
	float halo = exp(-d*18.)*(1.-smoothstep(.12,.19,d));
	float power = storm_envelope(front,height)*weight;
	ALBEDO = vec3(.06,.68,1.)*halo+vec3(.74,1.,1.)*core;
	ALPHA = power;
}
