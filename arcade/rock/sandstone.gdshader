shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

// The mask is one texel per metre. Filtered offset taps soften contact
// shadows on the cave wall, even when the sun is behind the ceiling.
uniform sampler2D deposits : filter_linear, repeat_disable;
uniform vec2 map_origin;
uniform bool night;
uniform bool nox;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

float hash(vec2 v) {
	vec3 v3 = fract(vec3(v.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v3 += dot(v3, v3.yzx + 33.33);
	return fract((v3.x + v3.y) * v3.z);
}

float grain(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
	           mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	n *= sign(n.z);
	NORMAL = mat3(VIEW_MATRIX) * n;
	vec3 color = COLOR.rgb;
	vec2 step_uv = 1.0 / vec2(textureSize(deposits,0));
	vec2 uv = (p.xy + map_origin) * step_uv;
	vec3 mask = texture(deposits,uv).rgb;
	vec3 halo = vec3(0.05,0.93,1.0)*mask.g + vec3(1.0,0.58,0.02)*mask.b;
	float sun = dot(n, normalize(vec3(-0.49,0.88,0.44)));
	if (COLOR.a < 0.3) {
		// Crystal cuts. Opaque so bright inclusions occlude each other.
		float glint = pow(max(0.0,dot(n,normalize(vec3(-0.31,0.45,0.84)))),16.);
		float shimmer = pow(max(0.,sin(p.x*3.1-p.y*1.8-TIME*1.8)),28.);
		color += (glint+.72*shimmer)*vec3(0.5,0.45,0.36);
		ALBEDO = vec3(0.);
	} else if (night && COLOR.a < .55 && p.z < -.5) {
		color *= .94+.13*sin(TIME*2.7+.97*p.x);
		ALBEDO = vec3(0.);
	} else {
		vec2 q = p.xy + vec2(p.z*0.08,p.z*0.073);
		float coarse = grain(q*5.);
		float grit = grain(q*26.);
		float dust = grain(q*58.);
		float band = grain(vec2(q.x*1.6,(q.y+q.x*.24+coarse*.03)*8.));
		color *= 0.72+coarse*.12+grit*.17+dust*.17+band*.10;
		float glow = max(0.0,sun-0.64);
		color *= 0.67 + sun * 0.5;
		if (p.z < -1.) {
			float garden = texture(deposits,uv-vec2(0.,.86)*step_uv).a;
			float roof = texture(deposits,uv+vec2(0.,0.46)*step_uv).r;
			float floor_ao = texture(deposits,uv-vec2(0.,0.41)*step_uv).r;
			float wall = texture(deposits,uv+vec2(0.46,0.)*step_uv).r
					+ texture(deposits,uv-vec2(0.46,0.)*step_uv).r;
			if (p.z < -2.95) {
				color = color*.56 + (night ? vec3(.009,.015,.04) : vec3(.086,.054,.084));
				color *= 1.02 - 0.47*roof - 0.29*floor_ao - 0.21*wall;
				color += vec3(.022,.005,.051)*sin(p.x*1.86 + p.y*.9);
				color += floor_ao * (night ? vec3(.01,.042,.08) : vec3(.17,.063,.022));
			}
			vec3 bloom = mix(vec3(0.,.38,.55),vec3(.39,.12,.43),smoothstep(8.,13.,-p.y));
			if (night) {
				bloom = nox ? vec3(.48,.12,.7) : vec3(.02,.51,.61);
				garden = .6*garden+.44*texture(deposits,uv-vec2(0.,1.4)*step_uv).a;
				garden *= .82+.18*sin(TIME*2.7+.97*p.x);
			}
			color += bloom * (garden+.04) * (.8+.36*sun);
			color += halo*.44;
			ALBEDO = color * 0.35;
		} else {
			vec3 tint = mix(vec3(1.,0.54,0.26), vec3(0.51,0.75,1.), smoothstep(7.,23.,-p.y));
			if (night) {
				tint = nox ? vec3(.48,.36,.91) : vec3(.12,.67,1.);
				color += texture(deposits,uv+vec2(0.,.17)*step_uv).a*tint*.16;
			}
			color += tint * glow * max(color.r,color.b)*0.68;
			color += tint * max(0.,dust+grit-1.6)*.52;
			color += halo * 0.22;
			ALBEDO = color * 0.22;
		}
	}
	EMISSION = OUTPUT_IS_SRGB ? color : pow(max(vec3(0.),color),vec3(2.2));
}

void light() {
	float power = LIGHT_IS_DIRECTIONAL ? 0.038 : 0.75;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT),0.)*power*LIGHT_COLOR*ATTENUATION;
}
