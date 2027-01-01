shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float clock;
uniform int lava_index;
uniform vec4 palette[48];
varying vec2 point;
varying flat vec4 column;
varying float u;

void vertex() {
	column = INSTANCE_CUSTOM;
	u = VERTEX.x+.5;
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xy;
}

// Intersections of moving wave fronts concentrate highlights into a
// shifting net. Coordinates in metres keep the markings the same size.
float caustics(vec2 pos, float time) {
	vec2 p = pos * vec2(5.,8.);
	p += .79*sin(p.yx*.88+time) + .41*sin(p*1.35-time*1.51);
	vec2 wave = abs(sin(p+time*.36)+sin(p.yx*1.6-time*.68));
	float ridge = min(wave.x,wave.y);
	return 1.-smoothstep(.0,.24,ridge);
}

float bubbles(vec2 pos, float t, float acid) {
	// Each band rises at its own speed. The bubbles pass through column
	// boundaries and remain stationary relative to the world when digging.
	float band = floor(pos.x*2.7);
	float drift = fract(.179*band+.18);
	vec2 q = vec2(pos.x*2.7, pos.y*1.82-t*(.62+drift+acid*.37));
	vec2 id = floor(q);
	vec3 seed = fract(vec3(id.xyx)*vec3(.1031,.103,.0973));
	seed += dot(seed,seed.yzx+33.33);
	seed = fract((seed.xxy+seed.yzz)*seed.zyx);
	vec2 p = (fract(q)-.5-(seed.xy-.5)*vec2(.36,.52))/vec2(2.7,1.82);
	p.x += .027*sin(t*2.41+seed.z*32.);
	p /= .022+.046*seed.z*seed.z+acid*.011;
	float r = length(p);
	float flare = 1.-smoothstep(.04,.53,length(p-vec2(-.34,.4)));
	float rim = smoothstep(.36,.7,r);
	float presence = smoothstep(.16-.11*acid,.48-.19*acid,seed.z);
	return presence*(1.-smoothstep(.69,1.,r))*(.12+.55*rim+.77*flare);
}

void fragment() {
	float t = clock;
	float x = point.x;
	int flags = int(column.x) & 127;
	bool stream = (flags & 4) != 0;
	bool covered = !stream && (flags & 8) != 0;
	int base_color = (int(column.x) >> 7) * 3;
	bool lava = base_color==lava_index*3;
	float acid = palette[base_color].w;
	vec3 waterline = palette[base_color+0].rgb;
	vec3 deep = palette[base_color+1].rgb;
	vec3 bright = palette[base_color+2].rgb;
	vec3 color;
	float opacity;
	if (lava) {
		float wave = .017*sin(4.2*x+t*1.65)+.009*sin(9.3*x-t*2.15);
		if (stream) {
			float side = abs(u-column.z+.006*sin(7.*point.y+4.*t));
			float edge = side/column.w;
			float flow = .5+.5*sin(point.y*7.+t*9.+edge*3.);
			color = mix(waterline,deep,.15+.18*flow);
			color = mix(color,bright,.42*smoothstep(.72,1.,edge));
			opacity = 1.-smoothstep(column.w-.019,column.w+.004,side);
		} else {
			float slope = column.z*(1.-smoothstep(0.,.62,u))+column.w*smoothstep(.38,1.,u);
			float depth = covered ? 1. : column.y+slope+wave-point.y;
			float warmth = .47+.09*sin(x*3.+t*.75+point.y*4.);
			color = mix(deep,waterline,warmth+.48*exp(-max(depth,0.)*3.));
			color.g *= .73+.27*exp(-max(depth,0.)*4.);
			// Slow streaks below the skin, anchored in world space across tiles.
			float fold = sin(4.6*x+sin(7.*point.y+t*.43)+t*.36);
			float seam = sin(13.*point.y+1.9*fold+.72*sin(8.*x-t*.52)-t*.64);
			color *= 1.-.17*smoothstep(.72,.99,seam)*smoothstep(.03,.24,depth);
			color += vec3(.07,.035,.005)*smoothstep(.55,.98,-seam);
			color = mix(color,bright,.87*exp(-abs(depth)*27.));
			float band = floor(x*1.35);
			float seed = fract(sin(band*13.97)*432.73);
			float age = fract(t*(.23+.09*seed)+seed*7.);
			float r = length(vec2((fract(x*1.35)-.5)*.74,depth-.014));
			float size = (.055+.045*seed)*smoothstep(.55,.88,age);
			float bubble = smoothstep(.55,.68,age)*(1.-smoothstep(.88,.97,age))*(1.-smoothstep(size,size+.012,r));
			color = mix(color,mix(waterline,bright,smoothstep(.45,.94,r/max(.001,size))),bubble);
			opacity = max(bubble,smoothstep(-.018,.006,depth));
		}
	} else {
		float crest = sin(x*4.3+t*2.5)*.043 + sin(x*9.1-t*3.1)*.025 + sin(x*17.+t*3.8)*.008;
		// Only the narrow meniscus depends on the local height. A flooded
		// ceiling has no air interface and must not draw a second waterline.
		float slope = column.z*(1.-smoothstep(0.,.48,u))+column.w*smoothstep(.52,1.,u);
		float depth = covered ? 1. : column.y + slope + crest - point.y;
		float edge = (flags & 16) != 0 ? smoothstep(0.,.52,u) : 1.;
		if ((flags & 32) != 0) {
			edge *= 1.-smoothstep(.48,1.,u);
		}
		float surface = edge*(1.-smoothstep(.0,.52,depth));
		float shine = edge*(1.-smoothstep(.004,.045,abs(depth)));
		float foam = smoothstep(.08,.81,cos(x*9.+t*2.5) + .36*sin(x*18.-t*.62));
		float caustic = caustics(vec2(x,point.y+crest*.85),t*.97);
		float rays = sin(x*7.-point.y*1.7+t*.71)+sin(x*3.08-point.y*.8-t*.8);
		float beam = smoothstep(-.77,1.93,rays);
		float glints = smoothstep(.47,.95,sin(x*6.-t*1.58+sin(depth*43.+t*3.3)*2.1));
		float film = surface*exp(-max(depth,0.)*6.) * glints;
		float ripple = smoothstep(.63,.97,sin(depth*63.+1.78*sin(x*3.86+t*2.7))) * film;
		// World-space light passes through every connected strip, even when
		// the shaft and its side galleries have different water levels.
		float swell = sin(x*1.38-point.y*.87+t*.53)*sin(point.y*1.31+t*.39);
		vec3 body = mix(waterline,deep,.64+.055*swell-.08*acid);
		color = mix(body,waterline,surface*exp(-max(depth,0.)*3.8));
		color += (caustic*.089+beam*.13)*(1.+.5*surface)*bright;
		color += bright*(.34*film+.41*foam*shine+.62*ripple);
		float mask = smoothstep(-.029,.008,depth);
		if (MODEL_MATRIX[3].z > 0.) {
			opacity = (.19 + .095*beam + .11*caustic + .29*film)*mask;
			color = mix(color,bright,shine);
			opacity = max(opacity,shine*.94);
			float fizz = bubbles(point,t,acid)*smoothstep(.01,.13,depth);
			color = mix(color,bright,fizz);
			opacity += (1.-opacity)*fizz;
		} else {
			opacity = mask*.8 + .17*surface*exp(-abs(depth)*7.)*smoothstep(-.058,.01,depth);
			color += waterline*.21*surface*exp(-abs(depth)*6.);
		}
		if (stream) {
			// A strip has just two soft ends, regardless of how many cells it spans.
			float along = max(0.,column.y-point.y);
			float above = max(0.,point.y-column.z);
			float center = u-.5+.026*sin(t*4.3+point.y*3.4);
			float lane = floor(x*30.+.25*sin(t*4.7+point.y*3.));
			float seed = fract(sin(lane*13.97)*432.73);
			float rush = fract(seed+point.y*.87+t*(2.5+seed));
			float thread = smoothstep(.34,.99,rush)*(.21+.55*seed);
			float taper = smoothstep(.0,.32+.24*seed,along+crest*1.6);
			float spray = exp(-9.*above);
			float radius = (.046+.46*sqrt(column.w))*(.48+.52*taper)+.12*spray;
			// 8/16 join the sheet and 32/64 attach its mouth to a pool lip.
			float side = smoothstep(-.14,.14,center);
			float join_side = mix(mod(floor(float(flags)/8.),2.),mod(floor(float(flags)/16.),2.),side);
			float mouth = mix(mod(floor(float(flags)/32.),2.),floor(float(flags)/64.),side);
			join_side = max(join_side,mouth*(1.-smoothstep(.42,1.45,along)));
			float distance_to_center = abs(center)*(1.-join_side);
			float jet = 1.-smoothstep(radius-.078,radius+.018,distance_to_center+.028*seed);
			float fade = max(taper,mouth*smoothstep(-.01,.07,along+crest))*smoothstep(.0,.08,column.w);
			float current = .5+.5*sin(x*5.2+sin(x*3.+t*4.)+.4*sin(point.y*3.+t*9.));
			opacity = jet*fade*(MODEL_MATRIX[3].z > 0. ? .10+.24*thread : .56+.34*current);
			vec3 falling = mix(waterline,deep,.16+.15*current);
			color = mix(falling,bright,clamp(.07+.72*thread+.12*caustic+.7*spray,0.,1.));
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	ALPHA = min(opacity,1.);
}
