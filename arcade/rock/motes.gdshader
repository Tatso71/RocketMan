shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float opacity = 1.;
uniform float clock;
uniform vec2 span;
uniform vec3 floor_offsets = vec3(0.);
uniform int kind;
uniform bool pink;
uniform bool scorpion;
uniform vec3 scorpion_glint;
uniform sampler2D density_mask : hint_default_white, filter_linear, repeat_disable;
varying float strength;
varying vec2 gas_uv;

void vertex() {
	vec4 seed = COLOR;
	float t = clock + MODEL_MATRIX[3].x*1.8;
	vec2 corner = UV*2.-1.;
	float life;
	if (kind == 0) {
		// Ballistic spray with a longer axis along the instantaneous speed.
		life = fract(t*(1.34+.85*seed.b) + seed.g);
		float side = seed.r < .5 ? -1. : 1.;
		float height = .19+.51*seed.b;
		float launch = side*(.27+.54*seed.a);
		float origin = (seed.r-.5)*span.x*.82;
		float center = MODEL_MATRIX[3].x;
		float column = floor(center+origin)-floor(center-span.x*.5);
		float x = origin + launch*life;
		float y = floor_offsets[int(clamp(column,0.,2.))] + .025 + height*4.*life*(1.-life);
		vec2 up = normalize(vec2(launch,height*4.*(1.-2.*life)));
		vec2 drop = corner*(.018+.042*seed.g);
		VERTEX.xy = vec2(x,y-.5*span.y) + up*drop.y*1.42 + vec2(-up.y,up.x)*drop.x*.74;
	} else {
		// Spores drift on slower eddies.
		float rate = .13 + .21*seed.b;
		life = fract(t*rate+seed.g);
		float size = .018+.035*seed.b;
		float sway = sin(t*2.16+seed.b*46.) * .125;
		float arc = sqrt(4.*life*(1.-life));
		VERTEX.xy = vec2((seed.r-.5)*span.x*.91*arc+sway, (life-.5)*span.y)+corner*size;
	}
	VERTEX.z = .29*seed.a;
	gas_uv = VERTEX.xy/span+.5;
	strength = smoothstep(0.,.13,life)*(1.-smoothstep(.85,1.,life));
}

void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float alpha = 1.-smoothstep(.71,1.,r);
	vec3 color = vec3(.86,1.,1.);
	if (kind == 1) {
		color = scorpion ? scorpion_glint : pink ? vec3(1.,.7,.89) : vec3(.9,1.,.29);
		alpha = .96*(1.-smoothstep(.17,.8,r))+.12*(1.-r);
		alpha *= texture(density_mask,gas_uv).r;
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	ALPHA = opacity*clamp(alpha*strength,0.,1.);
}
