uniform vec3 slab_dark;
uniform vec3 slab_light;
uniform vec3 slab_mineral;
uniform vec3 slab_lip;

// Nearest outer edge, including the end of a shared edge at a reentrant corner.
// xy = distance and amount of upward-facing polish. Bit order matches slab_tiles.gd.
vec2 slab_border(int bits, vec2 uv) {
	vec2 dist = vec2(1.);
	float top = 1.;
	if ((bits & 1)==0) { dist.y = uv.y; }
	if ((bits & 2)==0) { dist.x = 1.-uv.x; }
	if ((bits & 4)==0) { dist.y = min(dist.y,1.-uv.y); top = 1.-uv.y; }
	if ((bits & 8)==0) { dist.x = min(dist.x,uv.x); }
	float edge = min(dist.x,dist.y);
	if ((bits & 19)==3) { edge = min(edge,length(uv-vec2(1.,0.))); }
	if ((bits & 38)==6) { top = min(top,length(uv-vec2(1.))); }
	if ((bits & 76)==12) { top = min(top,length(uv-vec2(0.,1.))); }
	if ((bits & 137)==9) { edge = min(edge,length(uv)); }
	return vec2(min(edge,top),top);
}

// A broad central plane bounded by oblique cuts in component coordinates.
// Local edge polish follows the actual silhouette, including inner cavities.
vec3 faceted_slab(vec2 uv, float variation, vec2 border, float coarse, float grit, float dust) {
	// Fold per fragment so a face may cross the middle of any tile.
	vec2 v = 1.-abs(mod(uv,2.)-1.);
	v.y = 1.-v.y;
	if (variation<.4) { v.x = 1.-v.x; }
	v.x += .26*(variation-.5)*(v.y-.5);
	v.y += .14*(variation-.5)*(v.x-.5);
	float crown = .068+.328*v.x-v.y;
	float right = v.x+.52*v.y-.954;
	float left = .19-v.x-.53*(v.y-.13);
	float base = v.y-.84+.3*v.x;
	float cut = v.y+1.05*v.x-1.036;
	float slope = .55*v.x+.64*v.y;
	float light = .12+.46*slope;
	if (cut>0.) { light = .68-.58*cut-.26*v.x; }
	if (base>0.) { light = .47-1.2*base-.13*v.x; }
	if (left>0.) { light = .65-1.7*left-.66*v.y; }
	if (right>0.) {
		light = .09+.18*right;
		if (v.y+.34*v.x<.61) { light += .17; }
	}
	if (crown>0. && right<crown*.55 && left<crown*1.6) {
		light = .79+.17*v.x-.55*crown;
		if (v.y>.61*v.x-.126) { light -= .17; }
	}
	float bevel = 1.-smoothstep(.0,.13,border.y);
	float rim = 1.-smoothstep(.0,.032,border.y);
	vec3 stone = mix(slab_dark,slab_light,clamp(light,0.,1.));
	float glint = exp(-12.*length((v-vec2(.735,.31))*vec2(1.45,1.)));
	glint += exp(-15.*length(v-vec2(.19,.13)))+exp(-13.*length(v-vec2(.24,.775)));
	stone += slab_mineral*(.45*glint+.16*bevel);
	stone *= .70+.30*smoothstep(.0,.075,border.x);
	stone += slab_lip*(.63*rim+.25*bevel);
	return stone*(.875+.085*coarse+.09*grit+.075*dust);
}
