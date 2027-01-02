shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

// The mask is one texel per metre. Filtered offset taps soften contact
// shadows on the cave wall, even when the sun is behind the ceiling.
uniform sampler2D deposits : filter_linear, repeat_disable;
uniform bool illustrated_wall;
uniform bool concordia;
uniform vec3 wall_tint = vec3(1.0);
uniform float wall_contrast = 0.0;
uniform bool ochre;
uniform bool ferrum;
uniform sampler2D wall_art : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 map_origin;
uniform bool night;
uniform bool nox;
uniform bool training;
uniform int live_count = 0;
uniform vec3 live_caps[16];
uniform int tremor_count = 0;
uniform vec3 stone_tremors[16];
uniform sampler2D worm_field : filter_nearest, repeat_disable;
uniform sampler2D worm_shell : filter_linear, repeat_disable;
varying float pressure;
varying vec3 p;

// Material IDs from Burrow. UV.y varies the finish between neighbouring faces.
uniform bool duna = false;
uniform bool continuous_core = false;
uniform bool slab_edge_light = false;
uniform sampler2D sand_sources : filter_nearest, repeat_disable;
const int CORE = 5;
const int COMPACT = 6;
const int BRECCIA = 7;
const int ROOTS = 8;
const int SPORES = 9;
const int BLUE_CUBE = 11;

// Floor texels store exposed, endangered, independent plate warmth and flame.
uniform sampler2D thermal_field : filter_nearest, repeat_disable;
uniform vec2 thermal_origin;
uniform vec2 thermal_player;
uniform float thermal_time;
uniform sampler2D vent_sources : filter_nearest, repeat_disable;
uniform vec4 wave_timing = vec4(0.);

uniform sampler2D thermal_paths : filter_nearest, repeat_disable;
uniform float quake;
uniform float steam_start;
uniform float cooling_time;
uniform float cooling_stagger;
uniform float heat_phase;

float thermal_motion(ivec2 index){
	if(any(lessThan(index,ivec2(0))) || any(greaterThanEqual(index,textureSize(thermal_field,0)))) return 0.;
	vec4 heat=texelFetch(thermal_field,index,0);
	float phase=heat_phase-cooling_stagger*texelFetch(thermal_paths,index,0).b;
	float damage=heat.g*smoothstep(wave_timing.w,wave_timing.w+.08,phase)*(1.-smoothstep(wave_timing.y-.08,wave_timing.y,phase));
	return .011*quake+.018*max(damage,heat.a);
}

void vertex() {
	p = VERTEX;
	pressure = 0.;
	if(wave_timing.x>0. && VERTEX.z>0. && COLOR.a>.3){
		float seed=dot(UV2,vec2(37.1,92.4));
		vec2 origin=vec2(0.,1.)-thermal_origin;
		float motion;
		if(int(round(UV.x))==CORE){
			// Duplicate seam vertices must agree even across chunks and hot/cold boundaries.
			seed=COLOR.b*251.;
			ivec2 lo=ivec2(floor(p.xy+origin-.001));
			ivec2 hi=ivec2(floor(p.xy+origin+.001));
			motion=thermal_motion(lo);
			if(lo.x!=hi.x) motion=max(motion,thermal_motion(ivec2(hi.x,lo.y)));
			if(lo.y!=hi.y) motion=max(motion,thermal_motion(ivec2(lo.x,hi.y)));
			if(lo.x!=hi.x && lo.y!=hi.y) motion=max(motion,thermal_motion(hi));
		}else{
			motion=thermal_motion(ivec2(UV2+origin));
		}
		VERTEX.xy+=motion*vec2(sin(thermal_time*85.+seed),cos(thermal_time*109.-seed));
	}
	if (duna && UV.x != float(CORE) && UV2 != vec2(0.)) {
		bool backing = UV2.y > 128.;
		vec2 cell = UV2 - vec2(0.,backing ? 256. : 0.);
		vec3 wave = texelFetch(worm_field,ivec2(cell+map_origin),0).rgb;
		pressure = wave.z * (backing ? -1. : 1.);
		if (pressure>0.) {
			vec2 local = VERTEX.xy-cell-.5;
			float deep = 1.-length(wave.xy);
			VERTEX.xy += pressure*(wave.xy+deep*(local*.28+vec2(0.,.48)));
			VERTEX.z += pressure*.65;
		}
	}
	for (int i = 0; i < tremor_count; i++) {
		if (UV.x != float(CORE) && UV2 == stone_tremors[i].xy && VERTEX.z > 0.) {
			VERTEX.x += stone_tremors[i].z;
		}
	}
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

// The geology stays fixed when moving or removing a sand outlet.
#include "res://arcade/rock/vulcania_heat.gdshaderinc"

vec2 slab_seed(vec2 cell) {
	// Preserve the two broad joints of the original riverbed.
	if (cell.y==0. && (cell.x==-1. || cell.x==0.)) {
		return vec2(0.,.5)+sign(cell.x+.5)*vec2(.45,-.08);
	}
	if (cell.x==-1. && (cell.y==-2. || cell.y==-1.)) {
		return vec2(-1.08/5.1,-1.)+sign(cell.y+1.5)*vec2(.08,.47);
	}
	return cell+.19+.62*vec2(hash(cell+4.),hash(cell-13.));
}

// Distance to the joint, facing, mineral variation and opening width.
vec4 slab_field(vec2 point) {
	vec2 scale = vec2(5.1,3.88);
	vec4 source = texture(sand_sources,(point+map_origin)/vec2(textureSize(sand_sources,0)));
	vec2 delta = point-source.xy;
	vec2 local = source.z>.5 ? delta : delta.yx;
	// Scale the opening along the joint only. Keep the rock grain in world units.
	float along = local.y*2./max(1.,source.w);
	float opening = step(.5,source.w)*(1.-smoothstep(.15,1.35,length(vec2(local.x,along))));
	vec2 wear = vec2(grain(point*1.6),grain(point*1.8+8.))-.5;
	vec2 q = (point-vec2(12.58,-7.)+wear*.22*(1.-.52*opening))/scale+vec2(0.,.5);
	vec2 first = vec2(0.), second = vec2(0.);
	vec2 best = vec2(10.);
	for (int j=-1; j<=1; j++) {
		for (int i=-1; i<=1; i++) {
			vec2 site = slab_seed(floor(q)+vec2(float(i),float(j)));
			float d = dot(q-site,q-site);
			if (d<best.x) {
				second = first;
				first = site;
				best = vec2(d,best.x);
			} else if (d<best.y) {
				second = site;
				best.y = d;
			}
		}
	}
	vec2 axis = (second-first)/scale;
	float edge = .5*(best.y-best.x)/length(axis);
	if (opening>0.) {
		float crack = local.x+.12*sin(local.y*4.)+.18*wear.x;
		float seam = abs(crack)+.55*(1.-smoothstep(.0,.45,opening));
		if (seam<edge) {
			edge = seam;
			axis = sign(crack)*(source.z>.5 ? vec2(1.,-.25) : vec2(.25,1.));
		}
	}
	float depth = .014+.016*grain(point*4.)+.078*opening;
	edge += .038*(grain(point*9.)-.5)+.055*(grain(point*3.6)-.5);
	return vec4(edge-depth,dot(normalize(axis),vec2(-.52,.85)),hash(first),opening);
}

// Angular fragments embedded in a darker matrix. The two nearest
// distances define the fracture between adjoining pieces.
vec3 breccia(vec2 point, vec3 matrix) {
	vec2 grid = floor(point);
	vec2 f = fract(point);
	vec2 dist = vec2(8.);
	float tint = 0.;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = vec2(float(x),float(y));
			vec2 key = grid + cell;
			vec2 offset = cell + .14 + .72*vec2(hash(key),hash(key+19.7)) - f;
			float d = dot(offset,offset);
			if (d < dist.x) {
				dist = vec2(d,dist.x);
				tint = hash(key+5.23);
			} else {
				dist.y = min(dist.y,d);
			}
		}
	}
	float gap = dist.y-dist.x;
	vec3 pebble = mix(vec3(.58,.195,.125),vec3(.99,.74,.43),tint*tint);
	if (night) { pebble *= vec3(.82,.78,.87); }
	return mix(matrix,pebble,smoothstep(.04,.16,gap)*(.67+.33*tint));
}



float cutline(vec2 q,vec2 a,vec2 b,float w,float v){
 vec2 u=b-a; float k=clamp(dot(q-a,u)/dot(u,u),0.,1.);
 return length(q-a-u*k)-mix(w,v,k);
}
float crack(vec2 q, int pattern){
 float d=1.;

 if (pattern == -1) {
  d=min(d,cutline(q,vec2(0.0,0.0),vec2(-0.09,0.1),0.026,0.019));
  d=min(d,cutline(q,vec2(-0.09,0.1),vec2(-0.07,0.15),0.019,0.012));
  d=min(d,cutline(q,vec2(-0.07,0.15),vec2(-0.19,0.23),0.012,0.009));
  d=min(d,cutline(q,vec2(-0.19,0.23),vec2(-0.23,0.38),0.009,0.001));
  d=min(d,cutline(q,vec2(0.0,0.0),vec2(0.12,0.04),0.024,0.017));
  d=min(d,cutline(q,vec2(0.12,0.04),vec2(0.17,0.02),0.017,0.012));
  d=min(d,cutline(q,vec2(0.17,0.02),vec2(0.31,0.09),0.012,0.007));
  d=min(d,cutline(q,vec2(0.31,0.09),vec2(0.4,0.06),0.007,0.001));
  d=min(d,cutline(q,vec2(0.0,0.0),vec2(0.02,-0.12),0.026,0.016));
  d=min(d,cutline(q,vec2(0.02,-0.12),vec2(-0.04,-0.18),0.016,0.012));
  d=min(d,cutline(q,vec2(-0.04,-0.18),vec2(0.0,-0.31),0.012,0.005));
  d=min(d,cutline(q,vec2(0.0,-0.31),vec2(-0.04,-0.41),0.005,0.001));
  d=min(d,cutline(q,vec2(-0.09,0.1),vec2(-0.21,0.08),0.013,0.007));
  d=min(d,cutline(q,vec2(-0.21,0.08),vec2(-0.31,0.14),0.007,0.001));
  d=min(d,cutline(q,vec2(0.17,0.02),vec2(0.21,-0.07),0.011,0.006));
  d=min(d,cutline(q,vec2(0.21,-0.07),vec2(0.29,-0.11),0.006,0.001));
  d=min(d,cutline(q,vec2(-0.04,-0.18),vec2(-0.15,-0.21),0.009,0.005));
  d=min(d,cutline(q,vec2(-0.15,-0.21),vec2(-0.21,-0.29),0.005,0.001));
  d=min(d,cutline(q,vec2(-0.19,0.23),vec2(-0.14,0.31),0.006,0.001));
 } else {
  d=min(d,cutline(q,vec2(-0.3,-0.39),vec2(-0.17,-0.24),0.001,0.024));
  d=min(d,cutline(q,vec2(-0.17,-0.24),vec2(-0.17,-0.17),0.024,0.038));
  d=min(d,cutline(q,vec2(-0.17,-0.17),vec2(0.01,-0.03),0.038,0.049));
  d=min(d,cutline(q,vec2(0.01,-0.03),vec2(-0.02,0.09),0.049,0.034));
  d=min(d,cutline(q,vec2(-0.02,0.09),vec2(0.13,0.16),0.034,0.027));
  d=min(d,cutline(q,vec2(0.13,0.16),vec2(0.17,0.29),0.027,0.017));
  d=min(d,cutline(q,vec2(0.17,0.29),vec2(0.28,0.42),0.017,0.001));
  d=min(d,cutline(q,vec2(0.01,-0.03),vec2(0.12,-0.09),0.034,0.022));
  d=min(d,cutline(q,vec2(0.12,-0.09),vec2(0.17,-0.18),0.022,0.013));
  d=min(d,cutline(q,vec2(0.17,-0.18),vec2(0.31,-0.22),0.013,0.001));
  d=min(d,cutline(q,vec2(-0.02,0.09),vec2(-0.15,0.16),0.021,0.011));
  d=min(d,cutline(q,vec2(-0.15,0.16),vec2(-0.22,0.28),0.011,0.001));
  d=min(d,cutline(q,vec2(-0.17,-0.17),vec2(-0.29,-0.14),0.018,0.006));
  d=min(d,cutline(q,vec2(-0.29,-0.14),vec2(-0.41,-0.17),0.006,0.001));
  d=min(d,cutline(q,vec2(0.17,0.29),vec2(0.1,0.37),0.009,0.001));
 }
 return d+(grain(q*68.)-.5)*.009+(grain(q*141.)-.5)*.005;
}

#include "res://arcade/rock/slab_tiles.gdshaderinc"

void fragment() {
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	n *= sign(n.z);
	NORMAL = mat3(VIEW_MATRIX) * n;
	vec3 color = COLOR.rgb;
	vec2 step_uv = 1.0 / vec2(textureSize(deposits,0));
	vec2 uv = (p.xy + map_origin) * step_uv;
	vec3 mask = texture(deposits,uv).rgb;
	vec3 halo = vec3(0.05,0.93,1.0)*mask.g + vec3(0.47,1.0,0.12)*mask.b;
	float sun = dot(n, normalize(vec3(-0.49,0.88,0.44)));
	if (int(round(UV.x)) == BLUE_CUBE) {
		vec2 local = abs(fract(p.xy)-.5);
		float edge = max(local.x,local.y);
		float bevel = 1.-smoothstep(.0,.018,abs(edge-.37));
		float shine = pow(max(0.,sin(p.x*3.1-p.y*1.8-TIME*1.8)),26.);
		color *= .77+.34*sun+.20*n.y;
		color += vec3(.54,.84,1.)*(.52*bevel+.30*shine+.5*max(n.y,0.));
		color = mix(color, vec3(.016,.16,.44), smoothstep(.47,.5,edge));
		ALBEDO = color*.08;
	} else if (COLOR.a < 0.3) {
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
		int rock = int(round(UV.x));
		if (rock == ROOTS || rock == SPORES) {
			// Winding, luminous tendrils or dense pulsing fungal tissue.
			float wave = sin(q.y*4.6+sin(q.y*1.7)+.18*sin(TIME*2.));
			float vine = abs(sin(9.*q.x+1.6*wave+.2*coarse));
			float edge = 1.-smoothstep(.2,.8,vine);
			float pulse = .5+.5*sin(q.y*5.-3.*TIME+wave);
			vec3 fibre = mix(vec3(.02,.15,.19),vec3(.11,.76,.53),edge);
			fibre += vec3(.72,1.,.31)*(1.-smoothstep(.08,.26,vine))*(.33+.67*pulse);
			if (rock == SPORES) {
				float pod = grain(q*5.+vec2(.5*wave,TIME*.6));
				fibre = mix(vec3(.05,.23,.19),vec3(.63,1.,.12),smoothstep(.13,.74,pod));
				fibre += vec3(.46,.93,.12)*smoothstep(.54,.65,pod)*pulse;
			}
			color = fibre;
		} else if (rock == COMPACT) {
			// Tilted seams run through the whole formation, including its bevels.
			float bed = q.y-.21*q.x+.091*grain(q*1.8)+.021*coarse;
			float strata = fract(bed*4.2+.16*sin(bed*9.1)+.09*sin(q.x*1.54+bed*3.));
			color *= .72+.40*grain(vec2(q.x*.62,bed*14.));
			color *= .59+.41*smoothstep(.01,.20,strata);
			color += vec3(.26,.32,.34)*smoothstep(.76,.97,strata);
		} else if (rock == BRECCIA) {
			color = breccia(q*vec2(3.35,4.2)+coarse*.19,color);
		} else if (rock == CORE && continuous_core) {
			vec2 border = slab_border(int(round(UV.y)),COLOR.rg);
			color = faceted_slab(UV2,COLOR.b,border,coarse,grit,dust);
			// Catch light inside the silhouette, only facing an open cell.
			if (slab_edge_light && border.x < .13) {
				vec2 local = COLOR.rg-.5;
				vec2 side = abs(local.x)>abs(local.y) ? vec2(sign(local.x),0.) : vec2(0.,sign(local.y));
				float air = 1.-texture(deposits,uv+side*.5*step_uv).r;
				float edge = 1.-smoothstep(.0,.13,border.x);
				color += slab_lip * air * edge * (.17+.09*grit+.08*side.y);
			}
		} else if (rock == CORE) {
			// A glassy fracture reflects broad cold streaks across black facets.
			float reflection = fract(q.x*.89-q.y*.61+n.x*.26+UV.y);
			float sheen = 1.-smoothstep(.01,.24,abs(reflection-.61));
			float rim = pow(1.-abs(n.z),2.);
			color += (ochre ? vec3(.54,.31,.14) : vec3(.24,.35,.55))*(sheen*.66+rim*1.45);
			color += (ochre ? vec3(.74,.52,.24) : vec3(.38,.51,.73))*(1.-smoothstep(.0,.034,abs(reflection-.72)));
		}
		if (continuous_core && rock==CORE) {
			color *= .96+.08*dust;
		} else if (training) {
			color *= .91+coarse*.10+grit*.07;
		} else {
			color *= 0.72+coarse*.12+grit*.17+dust*.17+band*.10;
		}
		float glow = max(0.0,sun-0.64);
		color *= 0.67 + sun * 0.5;
		if (p.z < -1.) {
			float garden = texture(deposits,uv-vec2(0.,.86)*step_uv).a;
			float roof = texture(deposits,uv+vec2(0.,0.46)*step_uv).r;
			float floor_ao = texture(deposits,uv-vec2(0.,0.41)*step_uv).r;
			float wall = texture(deposits,uv+vec2(0.46,0.)*step_uv).r
					+ texture(deposits,uv-vec2(0.46,0.)*step_uv).r;
			if (p.z < -2.95) {
				color = color*.56 + (training ? vec3(.045,.054,.067) : (night ? vec3(.009,.015,.04) : vec3(.086,.054,.084)));
				color *= 1.02 - 0.47*roof - 0.29*floor_ao - 0.21*wall;
				if (!training) {
					color += vec3(.022,.005,.051)*sin(p.x*1.86 + p.y*.9);
					color += floor_ao * (night ? vec3(.01,.042,.08) : vec3(.17,.063,.022));
				}
			}
			vec3 bloom = mix(vec3(0.,.38,.55),vec3(.39,.12,.43),smoothstep(8.,13.,-p.y));
			if (night) {
				bloom = nox ? vec3(.48,.12,.7) : vec3(.02,.51,.61);
				garden = .6*garden+.44*texture(deposits,uv-vec2(0.,1.4)*step_uv).a;
				garden *= .82+.18*sin(TIME*2.7+.97*p.x);
			}
			if (!training) {
				color += bloom * (garden+.04) * (.8+.36*sun);
			}
			color += halo*.44;
			ALBEDO = color * 0.35;
			if (illustrated_wall) {
				vec4 slab = vec4(0.);
				vec2 origin = p.xy;
				if (duna) {
					slab = slab_field(p.xy);
					origin += vec2(7.1,4.2)*slab.z;
				}
				vec2 st = origin / vec2(21.,-10.5) + vec2(.43,.11);
				st += vec2(.049*sin(.56*p.y + .15*p.x),.065*sin(.46*p.x + .21*p.y));
				st = 1. - abs(mod(st,2.) - 1.);
				if (concordia) {
					// One continuous limestone wall, also visible through mined floors.
					vec2 strata = vec2(p.x,-p.y) / 15. + vec2(.43,.11);
					strata += .042 * sin(p.yx * .52 + p.xy * .18);
					st = 1. - abs(mod(strata,2.) - 1.);
				}
				vec3 backdrop = texture(wall_art,st).rgb;
				float shade = 1. - .48*roof - .32*floor_ao - .23*wall;
				ALBEDO *= .24;
				color = color*.19 + (OUTPUT_IS_SRGB ? backdrop : pow(backdrop,vec3(.4545))) * max(.12,shade) * .63;
				if (concordia) {
					vec3 limestone = OUTPUT_IS_SRGB ? backdrop : pow(backdrop,vec3(.4545));
					color = limestone * vec3(.64,.62,.72) * max(.35,shade) + halo*.18;
				}
				if (duna) {
					float sediment = dot(color,vec3(.32,.54,.14));
					color = vec3(.068,.012,.058)+sediment*vec3(1.34,.51,.58);
					color += vec3(.42,.15,.035)*smoothstep(.20,.39,sediment);
					color = mix(color,vec3(.27,.118,.215),.29)*(.71+.49*slab.z);
					float bevel = 1.-smoothstep(.0,.11+.085*coarse,slab.x);
					color *= .78+.22*smoothstep(.0,.38,slab.x);
					color *= 1.+.48*bevel*min(0.,slab.y);
					color += vec3(.15,.077,.064)*bevel*max(0.,slab.y);
					float chip = 1.-smoothstep(.005,.032,abs(slab.x-.035-.026*coarse));
					color += vec3(.19,.084,.056)*chip*max(.0,slab.y)*(.24+.76*coarse);
					color += vec3(.19,.109,.065)*slab.w*bevel*max(.0,slab.y);
					color = mix(vec3(.054,.014,.042),color,smoothstep(-.012,.013,slab.x));
					// Sand lodges on broken ledges, leaving the recess itself in shadow.
					if (slab.w>.18 && abs(slab.x)<.28) {
						float pocket = grain(p.xy*6.3)*.65+grit*.35;
						float bank = slab.w*(.035+.19*smoothstep(.28,.85,pocket));
						float lip = smoothstep(-.044,-.006,slab.x);
						float sand = lip*(1.-smoothstep(bank-.04,bank+.012,slab.x+.045*(dust-.5)));
						sand *= smoothstep(.19,.62,slab.w)*smoothstep(.20,.49,pocket);
						vec3 honey = mix(vec3(.48,.22,.095),vec3(.99,.74,.34),dust*.62+grit*.38);
						color = mix(color,honey*(.82+.18*slab.y),sand);
					}
					// Sample the surface mask so only actual openings admit sunlight.
					float ray = p.x-.34*p.y;
					float opening = 1.-texture(deposits,(vec2(ray,-.5)+map_origin)*step_uv).r;
					float beam = opening*smoothstep(-5.,-.8,p.y)*max(.0,shade);
					color += vec3(.95,.50,.16)*beam*(.62+.38*grain(vec2(ray*16.,0.)));
				}
				color *= wall_tint;
				// Scale all channels together to preserve the petrol tint in the shadows.
				float wall_luma = dot(color,vec3(.2126,.7152,.0722));
				color *= 1.0 + wall_contrast * (2.0 * smoothstep(.06,.43,wall_luma) - 1.0);
			}
		} else {
			vec3 tint = mix(vec3(1.,0.54,0.26), vec3(0.51,0.75,1.), smoothstep(7.,23.,-p.y));
			if (night) {
				tint = nox ? vec3(.48,.36,.91) : vec3(.12,.67,1.);
				color += texture(deposits,uv+vec2(0.,.17)*step_uv).a*tint*.16;
			}
			if (concordia) { tint = vec3(.70,1.,.58); }
			if (training) { tint = vec3(.83,.88,.95)*.32; }
			color += tint * glow * max(color.r,color.b)*0.68;
			color += tint * max(0.,dust+grit-1.6)*.52;
			// Directional copper sheen on the bevels, never tied to hidden ore.
			if (ferrum && rock == 0) {
				float edge = smoothstep(.16,.68,1. - abs(n.z));
				float glint = pow(max(0.,dot(n,normalize(vec3(-.57,.60,.56)))),8.);
				color += vec3(.92,.44,.14) * (edge*.33 + glint*.54);
			}
			color += halo * 0.22;
			ALBEDO = color * 0.22;
		}
	}
	if (live_count > 0) {
		float power = 0.;
		for (int i = 0; i < live_count; i++) {
			vec2 delta = live_caps[i].xy - p.xy;
			float falloff = max(0., 1.-dot(delta,delta)/8.);
			vec3 dir = normalize(vec3(delta,p.z < -1. ? 1.4 : -.65));
			float facet = .35+.65*max(dot(n,dir),0.);
			power += live_caps[i].z*facet*falloff*falloff;
		}
		color += vec3(.045,.31,.64)*power/(1.+.62*power);
	}

 if(UV.x < -0.5){
 int pattern=int(round(UV.x));
 vec2 q=p.xy-UV2-vec2(.5);
 float d=crack(q,pattern);
 float e=.004;
 vec2 grad=normalize(vec2(crack(q+vec2(e,0.),pattern)-d,crack(q+vec2(0.,e),pattern)-d)+vec2(.000001));
 float shade=dot(grad,normalize(vec2(.48,-.88)));
 float bevel=.022;
 float rim=1.-smoothstep(.0,bevel,d);
 vec3 stone=color;
 color=mix(color,stone*(1.+shade*.82)+vec3(.17,.13,.09)*max(0.,shade),rim);
 vec3 inner=vec3(.055,.041,.067)+stone*max(0.,shade)*.43*smoothstep(-bevel*1.6,0.,d);
 color=mix(inner,color,smoothstep(-.003,.003,d));
 ALBEDO*=smoothstep(-.01,.018,d);
 }
	if (pressure<0.) {
		vec2 local = (p.xy-UV2+vec2(0.,256.))-.5;
		vec2 uv = (vec2(1816.,372.)+clamp(local,vec2(-.6),vec2(.6))*vec2(260.,-260.))/vec2(2172.,724.);
		vec3 shell = texture(worm_shell,uv).rgb;
		color = mix(color,shell*.85,smoothstep(0.,.22,-pressure));
	} else if (pressure>0.) {
		vec2 local = p.xy-UV2-.5;
		float rim = smoothstep(.34,.54,length(local));
		float lift = smoothstep(0.,.18,pressure);
		color += pressure*vec3(.67,.29,.07);
		color += lift*rim*mix(vec3(-.2,-.12,-.12),vec3(.51,.23,.06),smoothstep(-.25,.25,local.y));
	}
	if(wave_timing.x>0.){
		if(p.z < -1.) {
			color=pressure_vent(color,p);
		}else if(COLOR.a>.55 || p.z<.2){
			vec2 cell=int(round(UV.x))==CORE ? floor(p.xy-COLOR.rg+.5) : UV2;
			color=basalt_front(color,p,cell,sun);
		}
	}
	EMISSION = OUTPUT_IS_SRGB ? color : pow(max(vec3(0.),color),vec3(2.2));
}

void light() {
	float power = LIGHT_IS_DIRECTIONAL ? 0.038 : 0.75;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT),0.)*power*LIGHT_COLOR*ATTENUATION;
}
