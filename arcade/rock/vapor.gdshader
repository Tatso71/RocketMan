shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float clock;
uniform float opacity = 1.;
uniform float spread = 1.;
uniform vec2 span;
uniform bool pink;
uniform bool scorpion;
uniform vec3 petrol;
uniform vec3 scorpion_glint;
uniform sampler2D density_mask : hint_default_white, filter_linear, repeat_disable;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	float t = clock + MODEL_MATRIX[3].x;
	vec2 p = point * 2. / span;
	// Counter-rotating currents seen through the pocket of coloured gas.
	float front = step(0.,MODEL_MATRIX[3].z);
	vec2 q = point * 1.4 + vec2(.27*sin(t*.71+p.y*2.7),-.29*t);
	q.x += front*1.77;
	vec2 curl = vec2(noise_at(q+1.23),noise_at(q+4.77))-.5;
	float lobes = noise_at(q + curl*.73);
	float flecks = noise_at(q*2.14 - curl*1.9 + vec2(0.,.62*t));
	float wisps = noise_at(q*4.4 + curl*2.7 - vec2(t*.3,0.));
	float vapor = lobes*.62 + flecks*.26 + wisps*.12;
	vec2 edge = p + .13*curl;
	float shape = dot(edge,edge);
	float field = 1.-shape+(vapor-.49)*1.36;
	float density = smoothstep(-.21,.33,field);
	float rim = exp(-12.*abs(field-.24)) * (1.-.42*p.y);
	float light = smoothstep(.32,.77,vapor+.1*p.y);
	vec3 dark = scorpion ? petrol * .55 : pink ? vec3(.55,.015,.42) : vec3(.035,.48,.19);
	vec3 bright = scorpion ? petrol * 1.32 : pink ? vec3(1.,.26,.82) : vec3(.61,.96,.095);
	vec3 lime = scorpion ? scorpion_glint : pink ? vec3(1.,.78,.91) : vec3(.95,1.,.42);
	vec3 color = mix(dark,bright,.24+light*.76);
	float fold = exp(-12.*abs(vapor-.57));
	color = mix(color,lime,.43*rim+.14*light+.11*fold);
	float alpha = density*(.37+.41*vapor+.15*rim);
	if (front > .5) {
		alpha *= .29;
		color = mix(color,lime,.34*light);
	}
	float outer = min(span.x*.5-abs(point.x),span.y*.5-abs(point.y));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	// Stir the moving density field along the vapour's currents.
	vec2 uv = (point + curl*.085)/span+.5;
	vec2 dx = vec2(.075/span.x,0.);
	vec2 dy = vec2(0.,.075/span.y);
	float remaining = .4*texture(density_mask,uv).r + .15*(
		texture(density_mask,uv+dx).r + texture(density_mask,uv-dx).r +
		texture(density_mask,uv+dy).r + texture(density_mask,uv-dy).r);
	float expansion = 1. - smoothstep(spread,spread+.13,length(p));
	ALPHA = alpha * smoothstep(-.35,.04,outer) * remaining * opacity * expansion;
}
