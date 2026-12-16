shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform vec3 tint;
uniform float clock;
uniform float charge;
uniform bool empty_core;
uniform bool divisible;
uniform float separating;
uniform int shape;
varying vec3 sphere;

void vertex() {
	sphere = VERTEX * 2.;
	float x = sphere.x;
	float y = sphere.y;
	float t = clock * 4.;
	// A tapered crown on the floater, two soft lobes on the low green blob.
	float taper = shape == 1 ? .28 : .13;
	float ripple = sin(4.*x + t) * cos(2.*y - t*.41);
	VERTEX.x *= 1. - taper*y + .05*sin(5.*y+t);
	VERTEX.y += .041*ripple + (shape == 2 ? .066*sin(5.*x + .55*sin(t)) : .0);
	if (shape == 3 && divisible) {
		// Two rounded lobes with a soft notch down the centre.
		float pinch = exp(-14.*x*x);
		VERTEX.y *= .98 - (.40 + .05*sin(t*1.7))*pinch;
		VERTEX.y += .04*x*sin(t);
		VERTEX.z *= 1. - .36*pinch;
	}
	if (shape == 1) {
		VERTEX.x += .13*y*y + .07*y;
	} else {
		VERTEX.y = max(VERTEX.y,-.46);
	}
}

void fragment() {
	vec3 n = normalize(sphere);
	float rim = 1. - max(0., n.z);
	vec3 sky = vec3(.16,.19,.32);
	vec3 core = mix(vec3(.048,.038,.16), tint, .09);
	vec3 jelly = mix(core, sky, .5*smoothstep(.22,.96,n.y));
	jelly += tint*(.15+.12*charge)*exp(-4.*dot(n.xy,n.xy));
	float base = smoothstep(.18,1.,-n.y + .26*rim);
	float edge = smoothstep(.34,.95,rim);
	jelly = mix(jelly, tint, max(base,edge*.9));
	jelly += tint*rim*(.36+charge*.9);
	jelly += vec3(1.,.86,.64)*(.52*pow(rim,5.) + .19*base*base);
	// Broad softbox reflection and two hard glints in the upper left.
	vec2 p = mat2(vec2(.84,-.54),vec2(.54,.84))*n.xy;
	float spot = length((p-vec2(-.04,.81))*vec2(4.7,12.));
	float dot_light = length(p-vec2(-.36,.74));
	jelly += vec3(.87,.86,1.)*(.39*exp(-spot*spot*.14)+.84*(1.-smoothstep(.72,1.1,spot)));
	jelly += vec3(1.,.93,.77)*(1.-smoothstep(.04,.081,dot_light));
	jelly += vec3(.46,.29,.45)*exp(-58.*dot(n.xy-vec2(.65,.5),n.xy-vec2(.65,.5)));
	jelly += tint*pow(charge,3.)*.45;
	if (shape == 4) {
		float pulse = .5 + .5*sin(clock*19.);
		jelly = mix(jelly, vec3(1.,.88,.065), .18+.24*charge);
		vec2 flicker = vec2(.55,.28*sin(clock*7.));
		jelly += vec3(1.,1.,.79)*(.45+.55*pulse)*
			(exp(-165.*dot(n.xy-flicker,n.xy-flicker))+exp(-110.*dot(n.xy+flicker,n.xy+flicker)));
	}
	if (shape == 3) {
		float seam = exp(-100.*n.x*n.x);
		jelly = mix(jelly, vec3(1.,.34,.1), .23+.18*base);
		if (divisible) {
			jelly += vec3(1.,.74,.25)*(.4+.15*sin(clock*7.))*seam;
			jelly += vec3(1.,.91,.73)*exp(-160.*dot(n.xy-vec2(.51,.57),n.xy-vec2(.51,.57)));
		}
		jelly += vec3(1.,.79,.44)*separating*.54;
	}
	if (shape == 6) {
		// Shed little cells from the rim inward, keeping the eyes until late.
		if (charge > .27) {
			vec2 cell = floor(n.xy * 9.);
			float noise = fract(sin(dot(cell,vec2(12.9898,78.233))) * 43758.5453);
			float life = .53*noise + .47*n.z - smoothstep(.27,.98,charge);
			if (life < 0.) { discard; }
			jelly = mix(jelly,vec3(1.,.79,.97),1.-smoothstep(.0,.11,life));
		}
		// Dark eye mask and pointed sides leave the belly clear for the loot.
		vec2 q = vec2(abs(n.x),n.y-.42);
		float mask = length(vec2(q.x*.98,(q.y-.12*q.x)*4.));
		jelly = mix(jelly,vec3(.055,.024,.105),1.-smoothstep(.77,.85,mask));
		float eye = length((q-vec2(.31,.035))*vec2(.75,1.5));
		jelly = mix(jelly,vec3(1.,.86,.34),1.-smoothstep(.085,.12,eye));
	}
	// The slow current identifies a blob with no collectible gem.
	if (empty_core) {
		float radius = length(n.xy);
		float turn = 10.*radius - clock*2.8;
		float curl = dot(n.xy,vec2(cos(turn),sin(turn)));
		jelly += tint*.6*exp(-140.*curl*curl-5.*radius*radius);
	}
	ALBEDO = OUTPUT_IS_SRGB ? jelly : pow(jelly,vec3(2.2));
}
