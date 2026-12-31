shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform float clock;
uniform float height;
uniform float offset;
uniform float half_width;
uniform float elapsed;
uniform float fall_time;
uniform float pour;

// Union of three rounded fingers of melt. The centre leads the two sides.
float cap(float x, float y, float wobble) {
	float bulb = length(vec2(x, max(.38-y,0.)*.86))-.327;
	float left = length(vec2(x+.254, max(.51+wobble-y,0.)))-.165;
	float right = length(vec2(x-.25, max(.59-wobble-y,0.)))-.17;
	float side = min(left,right);
	float blend = max(.13-abs(side-bulb),0.);
	return min(side,bulb)-blend*blend/.52;
}

uniform float luminance_scale = 1.;

void fragment() {
	float y = UV.y * height;
	float x = (UV.x - .5) * 2.6;
	// Follow falling parcels of melt. The streaks stretch as they accelerate.
	float t = sqrt((offset+y+.06)/12.) - clock;
	float drift = sin(17.*t+1.4*(offset+y))*.024 + sin(47.*t)*.013;
	float d = abs(x+drift);
	float edge = half_width + .022*sin(t*53.+x*14.) + .016*sin(t*81.-x*11.);
	// Continue the leading cap below the floor as the stream lands.
	float front = height-y+max(0.,elapsed-fall_time)*9.;
	float tail = y+max(0.,pour-elapsed)*5.;
	float wobble = .095*sin(12.*clock);
	float tip = max(cap(x+drift,front,wobble),cap(-x-drift,tail,-wobble));
	float boundary = mix(tip,d-edge,smoothstep(.57,.94,min(front,tail)));
	float core = 1.-smoothstep(-.017,.014,boundary);
	float fade = smoothstep(0.,.024,front)*smoothstep(0.,.37,tail);
	float landing = smoothstep(0.,.11,elapsed-fall_time);
	float vein = sin(x*19.+sin(t*16.)*.8+sin(x*14.+t*11.))*.19;
	vein += .12*sin(x*39.-t*8.+sin(24.*t))+.07*sin(89.*x+t*17.);
	float heat = clamp(.93-1.6*d+vein+.08*sin(41.*t+9.*x),0.,1.);
	vec3 lava = mix(vec3(.64,.035,.024),vec3(1.,.29,.018),smoothstep(.0,.44,heat));
	lava = mix(lava,vec3(1.,.91,.23),smoothstep(.4,.91,heat));
	lava = mix(lava,vec3(1.,1.,.77),smoothstep(.87,1.,heat));
	float pool = landing*(1.-smoothstep(0.,.19,height-y));
	lava = mix(lava,vec3(1.,.97,.52),pool*.9);
	vec3 rgb = mix(vec3(1.,.20,.018),lava,core);
	rgb *= luminance_scale;
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	float bloom = .53*exp(-5.4*max(boundary,0.))*smoothstep(0.,.38,min(front,tail));
	ALPHA = max(core,bloom)*fade;
}
