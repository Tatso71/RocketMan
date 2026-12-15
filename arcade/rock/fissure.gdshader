shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec3 bedrock;
uniform bool moss;
uniform bool basalt;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

float ridge(float x) {
	return abs(fract(x)-.5)-.25;
}

// Narrow fractures taper away from the broken corners into the wall.
float crack(vec2 p, vec2 a, vec2 b, float width) {
	vec2 v = b-a;
	float u = clamp(dot(p-a,v)/dot(v,v),0.,1.);
	return length(p-a-v*u)-width*(1.-u);
}

void fragment() {
	vec2 p = point/.335;
	float offset = fract(dot(floor(MODEL_MATRIX[3].xy),vec2(.31,.17)));
	float scale = basalt ? 1.65 : 2.45;
	float left = .66*(p.y-1.11*p.x-.36)+.23*ridge(p.x*scale+offset);
	float right = p.x+.23*p.y-.61+.20*ridge(p.y*scale+.3);
	float sill = .17*p.x-p.y-.46+.16*ridge(p.x*scale+offset);
	float d = max(left,max(right,sill));
	// Blunt the corners so the opening looks eroded.
	d = max(d,max(p.y-.73,max(p.x-.71,-p.x-.79)));
	float edge = max(.018,fwidth(d)*.7);
	float split = min(crack(p,vec2(.38,.60),vec2(.60,1.10),.07),
		crack(p,vec2(-.58,-.43),vec2(-1.22,-.76),.08));
	split = min(split,crack(p,vec2(.56,-.27),vec2(.99,-.64),.065));
	// Only the upward-facing ledge catches ambient light. The recess
	// stays black even while a resident is squeezing out of the hole.
	float x = right==d ? p.y : p.x;
	float chip = floor(ridge(x*scale+d*.65+offset)*8.)*.095;
	// Offset the outer break from the inner cut, so the chips have
	// different thicknesses instead of tracing the hole with a stroke.
	float rim = .18+.23*ridge(1.28*x+.43)+.11*ridge(x*3.1+offset);
	vec3 stone = bedrock;
	if (moss) {
		// Matte patches of moss between the broken faces on Viridia.
		float tuft = ridge(p.x*3.+offset)+ridge(p.y*2.);
		stone = mix(stone,vec3(.18,.45,.37),step(.055,tuft)*step(.02,d));
	} else if (basalt) {
		stone += vec3(.086,.08,.102)*step(.0,chip);
	} else {
		stone = mix(stone,vec3(.27,.18,.30),.27);
		stone *= .68+.16*step(.0,ridge(4.*(p.y+.26*p.x)));
	}
	float plane = sill==d ? .98 : (left==d ? .79 : .49);
	vec3 rock = stone*(plane+chip)*(.60+.40*step(.08+chip*.33,d));
	vec3 inside = vec3(.013,.009,.023);
	vec3 c = mix(inside,rock,smoothstep(-edge,edge,min(d,split)));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c,vec3(0.)),vec3(2.2));
	ALPHA = 1.-smoothstep(-.015,.09,min(d-rim,split));
}
