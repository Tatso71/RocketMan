shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
#include "res://arcade/rock/storm.gdshaderinc"
uniform vec3 storm_fronts = vec3(-100.0);
varying vec2 world;
varying float offset_x;

void vertex() {
	world = VERTEX.xy;
	offset_x = COLOR.r-.5;
}

float jitter(float t, float seed) {
	vec2 x = floor(t)+vec2(0.,1.);
	vec2 v = fract(sin(x*91.23+seed)*458.81);
	return mix(v.x,v.y,fract(t))-.5;
}

void fragment() {
	float power = 0.;
	for (int i=0; i<3; i++) {
		power = max(power,storm_envelope(storm_fronts[i],world.y));
	}
	float x = abs(offset_x);
	float seed = floor(world.y)*19.+floor(world.x-offset_x)*7.+sign(offset_x)*3.;
	float tick = floor(storm_fronts.x*2.);
	float rail = abs(x-.34+jitter(world.y*13.,tick)*.09);
	float arc = abs(fract(world.y)-.5+jitter(x*8.,seed+tick)*.31);
	float d = min(rail,arc+max(0.,x-.34));
	ALBEDO = vec3(.04,.64,1.)*exp(-d*13.)+vec3(.76,1.,1.)*(1.-smoothstep(.006,.026,d));
	ALPHA = power;
}
