shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float clock;
uniform vec2 span;
uniform float bend;
uniform vec3 floor_offsets = vec3(0.);
varying vec2 point;

float hash(float n) {
	return fract(sin(n * 17.57) * 157.247);
}

void vertex() {
	point = VERTEX.xy;
}

void fragment() {
	float t = clock + MODEL_MATRIX[3].x * 0.9;
	float drop = span.y*.5-point.y;
	float center = MODEL_MATRIX[3].x;
	float column = floor(center+point.x)-floor(center-span.x*.5);
	float y = point.y + span.y*.5-floor_offsets[int(clamp(column,0.,2.))];
	if (y < -.12) { discard; }
	// The stream bends over the rock lip. Strands accelerate downhill.
	float lip = exp(-4.0*max(drop,0.));
	float x = (point.x + bend*lip + .035*sin(t*2.1-.6*drop)) / span.x;
	// A narrow dark spring fans out over the wet stone before turning down.
	float inlet = drop+.042-.35*x*x+.014*sin(22.*x+t*3.);
	float lane = floor(x*37.);
	float edge = abs(x) + .053*hash(lane) + .014*sin(drop*4.+t*7.);
	float width = .50 - .046*exp(-2.*abs(y-.8)) + .048*exp(-y*4.);
	float stream = (1.-smoothstep(width-.07,width+.04,edge+.103*lip)) * smoothstep(-.018,.027,inlet);
	float v = sqrt(max(0.,drop)+.15);
	float stripe = fract(hash(lane)-v*.92+t*(.92+.33*hash(lane+3.)));
	float glint = smoothstep(.54,.91,stripe) * (.28+.72*hash(lane*2.1));
	float thread = smoothstep(.61,.86,hash(lane)) * (.68+.32*sin(t*4.-v*7.));
	float spray = exp(-1.35*x*x-14.*y*y);
	float froth = smoothstep(-.5,.75,sin(x*37.+t*9.)+.52*cos(x*57.-y*22.-t*11.));
	float base = 1.-smoothstep(.42,.98,abs(x));
	float film = base*(1.-smoothstep(.025,.092,abs(y-.011*sin(23.*x+5.*t))));
	float foam = base * (1.-smoothstep(.065,.14+.17*froth,abs(y-.03)));
	float haze = exp(-3.5*x*x)*smoothstep(-.15,.28,drop);
	vec3 cyan = mix(vec3(.015,.33,.72),vec3(.04,.90,.93),.76-abs(x)+.13*sin(12.*x+t*1.6));
	cyan += (.65*glint+.23*thread)*vec3(.88,.96,1.);
	float crest = inlet-.125+.02*sin(17.*x+t*4.);
	cyan *= mix(vec3(.07,.31,.52),vec3(1.),smoothstep(0.,.17,inlet));
	cyan += vec3(.45,.64,.65)*exp(-45.*abs(crest))*(.45+.55*thread);
	float opacity;
	if (MODEL_MATRIX[3].z > 0.) {
		// Thin runoff over the floor and a translucent curtain over the suit.
		cyan = mix(cyan,vec3(.79,1.,1.),clamp(film*.59+foam*.67,0.,1.));
		opacity = max(film*.84+foam*.42,spray*.45);
		opacity = max(opacity,stream*(.09+.18*glint+.13*thread));
	} else {
		opacity = stream*.82 + haze*.19 + spray*.46;
		cyan += spray * vec3(.51,.71,.83);
	}
	ALBEDO = OUTPUT_IS_SRGB ? cyan : pow(cyan,vec3(2.2));
	ALPHA = clamp(opacity,0.,1.) * smoothstep(-.117,-.057,y) * smoothstep(-.11,-.06,drop);
}
