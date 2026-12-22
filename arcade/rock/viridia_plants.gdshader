shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D plants : source_color, filter_linear_mipmap, repeat_disable;
uniform bool ochre;
uniform bool ferrum;
uniform vec2 feet;
uniform float stride;
uniform float elapsed;
varying float species;
varying float contact;

void vertex() {
	vec2 base = MODEL_MATRIX[3].xy;
	vec2 d = base - feet;
	species = INSTANCE_CUSTOM.r;
	contact = (1. - smoothstep(.12,.85,abs(d.x))) * (1. - smoothstep(.12,.78,abs(d.y)));
	float h = 1. - UV.y;
	float bend = mix(clamp(d.x * 4.,-1.,1.),stride,abs(stride));
	float flex = species == 1. ? .36 : 1.;
	float sway = sin(elapsed*1.9 + base.x*2.) * .025;
	VERTEX.x += (sway + contact*bend*.36)*h*h*flex / MODEL_MATRIX[0].x;
	VERTEX.y -= contact*h*.42;
}

void fragment() {
	vec2 uv = vec2((species + UV.x)/3.,UV.y);
	vec4 texel = texture(plants,uv);
	if (ferrum) {
		// Isolate the copper foliage from its neutral matte at all mip levels.
		vec3 rgb = OUTPUT_IS_SRGB ? texel.rgb : pow(texel.rgb,vec3(.4545));
		float coverage = smoothstep(.14,.49,1. - rgb.b);
		texel.a *= coverage;
		rgb = max(vec3(0.),rgb - vec3(.24,.42,.49)*(1. - coverage));
		texel.rgb = OUTPUT_IS_SRGB ? rgb : pow(rgb,vec3(2.2));
	}
	if (ochre) {
		// Follow the existing folds and silhouette, keeping the alpha unchanged.
		vec4 sunward = texture(plants,uv - vec2(.006,.026));
		float edge = max(texel.a - sunward.a,0.);
		float fold = smoothstep(.045,.19,abs(texel.r - sunward.r)) * sunward.a;
		float tip = 1. - smoothstep(.12,.94,UV.y);
		vec3 amber = vec3(1.,.72,.32);
		if (!OUTPUT_IS_SRGB) { amber = pow(amber,vec3(2.2)); }
		texel.rgb *= .70 + .42*tip;
		texel.rgb = mix(texel.rgb,amber,(.14 + .86*tip)*(.74*edge + .31*fold + .12*tip));
	}
	ALBEDO = texel.rgb;
	ALPHA = texel.a * (1. - .63*contact);
}
