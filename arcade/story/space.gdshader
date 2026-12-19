shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float cue;
uniform float portal_cue;
uniform float portal_power;
uniform float yaw;
uniform float pitch;
uniform vec3 sun_direction;
uniform float focal = 1.302545;
uniform float ocra_range = 22000.;
uniform bool training_planet = false;
uniform bool isolated_disc = false;
uniform float isolated_fill : hint_range(0., 1.) = 0.;
uniform bool title_orbit = false;
uniform sampler2D earth_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float title_pullback : hint_range(0., 1.) = 0.;
uniform float title_suction : hint_range(0., 1.) = 0.;


float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}

float dust(vec2 p) {
	float n=0., a=.53;
	for(int i=0;i<6;i++) {
		n+=a*noise(p);
		p=mat2(vec2(1.63,1.28),vec2(-1.28,1.63))*p+3.1;
		a*=.49;
	}
	return n;
}

vec3 stars(vec2 p, float density, float scale) {
	vec2 id=floor(p*density);
	float lum=hash(id+169.);
	vec2 d=fract(p*density)-.14-.72*vec2(hash(id),hash(id+39.));
	d*=720./density;
	float k=pow(lum,8.);
	float r=length(d);
	float twinkle=.9+.1*sin(seconds*2.7+lum*353.);
	float core=exp(-dot(d,d)/(scale*(.29+1.05*k)));
	float glow=exp(-r*.53)*k*.43;
	float flare=exp(-abs(d.x*d.y)*1.5-r*.22)*pow(k,9.);
	vec3 tint=mix(vec3(.44,.67,1.),vec3(1.,.79,.58),hash(id-87.));
	return (core+glow+flare)*twinkle*(tint+.29)*(.13+1.3*k);
}

vec3 sky(vec2 p) {
	vec2 q=p;
	vec2 gas=q*vec2(2.8,4.);
	float a=dust(gas+4.);
	float b=dust(gas*2.+a*2.8);
	float lane=abs(q.y-.82+q.x*.46+(a-.5)*.8);
	float veil=exp(-lane*4.)*(.25+b*b*2.);
	float strands=dust(gas*6.+3.*b);
	vec3 col=vec3(.009,.013,.046);
	col+=vec3(.09,.17,.33)*pow(a,2.);
	col+=mix(vec3(.028,.25,.49),vec3(.56,.13,.36),smoothstep(.31,.77,a))*
		veil*(.1+1.28*strands*strands);
	col*=.52+.65*smoothstep(.22,.62,b);
	col+=stars(q,42.,.58)*.68+stars(p,17.,1.16);
	return col;
}

// Centri in longitudine e latitudine, raggio sulla sfera unitaria.
const vec3 CRATERS[28] = {
	vec3(.55,.22,.17), vec3(.90,-.43,.145), vec3(.21,-.37,.11),
	vec3(-.25,.48,.20), vec3(.48,.65,.085), vec3(.81,.17,.052),
	vec3(.36,.03,.063), vec3(1.32,.42,.125), vec3(-.68,-.10,.16),
	vec3(-.99,.53,.105), vec3(.14,.81,.062), vec3(.65,-.67,.074),
	vec3(1.09,-.13,.052), vec3(.39,-.55,.041), vec3(-.10,.08,.113),
	vec3(-.68,-.65,.115),
	vec3(.49,-.28,.044), vec3(.38,-.16,.024), vec3(.71,-.36,.033),
	vec3(.77,.03,.026), vec3(.98,.31,.036), vec3(.09,-.63,.068),
	vec3(.48,-.79,.038), vec3(1.13,-.39,.031), vec3(.28,.29,.034),
	vec3(.08,-.13,.027), vec3(-.34,-.52,.05), vec3(1.22,.07,.07)
};

// Altezza e gradiente radiale analitico, senza deformazioni del contorno.
vec4 crater_relief(vec3 point) {
	vec4 relief = vec4(0.);
	for (int i=0;i<28;i++) {
		vec3 crater = CRATERS[i];
		vec3 center = vec3(sin(crater.x)*cos(crater.y),sin(crater.y),cos(crater.x)*cos(crater.y));
		vec3 delta = point-center;
		float radius = crater.z*mix(.94,.70,smoothstep(.04,.15,crater.z));
		float d2 = dot(delta,delta);
		if (d2<1.69*radius*radius) {
			float d = sqrt(d2);
			float r = d/radius;
			float wall = clamp((r-.45)/.52,0.,1.);
			float bowl = -.142*(1.-wall*wall*(3.-2.*wall));
			float slope = .142*6.*wall*(1.-wall)/.52;
			float width = mix(.125,.075,smoothstep(.03,.095,radius));
			float u = (r-.98)/width;
			float rim = .42*width*exp(-u*u);
			slope -= 2.*u*rim/width;
			vec3 outward = (delta-point*dot(delta,point))/max(d,.00001);
			relief += vec4(outward*slope,radius*(bowl+rim));
		}
	}
	return relief;
}

vec3 rotate_lunar(vec3 point,float angle) {
	// Inclina insieme terreno e direzione della luce di nove gradi.
	point.yz = mat2(vec2(.987688,-.156434),vec2(.156434,.987688))*point.yz;
	float c = cos(angle);
	float s = sin(angle);
	return vec3(c*point.x+s*point.z,point.y,-s*point.x+c*point.z);
}

vec3 training_surface(vec3 n, float t, vec3 sun) {
	float spin = 6.283185*t/86400.;
	vec3 point = rotate_lunar(normalize(n),spin);
	vec3 light_dir = rotate_lunar(sun,spin);
	vec4 relief = crater_relief(point);
	float h = relief.w;
	vec3 normal = normalize(point-relief.xyz);
	float horizon = smoothstep(-.025,.045,dot(point,light_dir));
	float direct = max(0.,dot(normal,light_dir))*horizon;
	if (h<0. && direct>0.) {
		vec3 ray = point*(1.+h)+light_dir*max(.008,-h*4.);
		float clearance = length(ray)-1.-crater_relief(normalize(ray)).w;
		direct *= mix(.28,1.,smoothstep(-.004,.003,clearance));
	}
	// Proiezione triplanare: nessun meridiano converge al polo.
	vec3 weights = point*point;
	weights *= weights;
	weights /= dot(weights,vec3(1.));
	float mare = dot(weights,vec3(dust(point.yz*4.6),dust(point.zx*4.6),dust(point.xy*4.6)));
	vec3 gray = mix(vec3(.43,.47,.51),vec3(.83,.82,.77),smoothstep(.27,.71,mare));
	float grit = dot(weights,vec3(noise(point.yz*96.),noise(point.zx*96.),noise(point.xy*96.)));
	gray *= (.92+.13*grit)*clamp(1.+h*9.,.79,1.12);
	float ambient = clamp(1.+h*6.,.76,1.);
	float lighting = pow(direct,.73)*1.21+.035*ambient;
	if (isolated_disc) {
		// Fill the night side for the stellar map while keeping crater relief.
		vec3 fill_dir = rotate_lunar(normalize(vec3(-.4,.15,1.)),spin);
		float fill = .45*ambient+.13*max(0.,dot(normal,fill_dir))+.60*lighting;
		lighting = mix(lighting,fill,isolated_fill);
	}
	return gray*lighting+vec3(.014,.02,.031);
}

vec3 planet(vec3 bg,vec2 v,float radius,float t,vec3 sun) {
	vec2 p=v/radius;
	float r=length(p);
	vec3 n=vec3(p,sqrt(max(0.,1.-r*r)));
	float light=dot(n,sun);
	float lit=smoothstep(-.35,.8,light);
	vec3 atm=mix(vec3(.035,.25,.67),vec3(.56,.92,1.),lit);
	if (training_planet) {
		atm = mix(vec3(.09,.15,.23),vec3(.56,.72,.81),lit)*.64;
	}
	bg+=atm*exp(-abs(r-1.)*20.)*(.09+.75*lit);
	if(r<1.002) {
		vec2 uv=vec2(atan(n.x,max(.0001,n.z)),asin(clamp(n.y,-1.,1.)));
		uv+=vec2(6.283185*t/86400.,0.);
		float plate=dust(uv*3.2);
		float dunes=dust(uv*17.+plate*6.);
		float land=smoothstep(.42,.47,plate+.2*dunes-.09);
		vec3 rock=mix(vec3(.36,.087,.07),vec3(1.,.65,.32),dunes);
		vec3 sea=mix(vec3(.018,.087,.21),vec3(.13,.62,.65),plate);
		vec3 base=mix(sea,rock,land);
		float cloud=dust(uv*vec2(5.,11.)+vec2(.00001*t,plate*3.)+dunes*.6);
		base=mix(base,vec3(1.,.9,.76),smoothstep(.46,.79,cloud)*.89);
		vec3 body=base*pow(max(0.,light),.63)*1.55;
		body+=vec3(.09,.07,.19)*exp(-abs(light)*5.)+vec3(.015,.021,.063);
		body+=atm*pow(1.-n.z,3.)*(.23+lit);
		body+=vec3(.18,.36,.63)*lit*pow(1.-n.z,1.24);
		body+=vec3(1.,.78,.53)*exp(-abs(r-1.)*110.)*lit;
		if (training_planet) {
			body = training_surface(n,t,sun)+atm*pow(1.-n.z,2.)*.46;
		}
		bg=mix(bg,body,1.-smoothstep(.997,1.002,r));
	}
	return bg;
}

vec3 vortex(vec3 bg,vec2 d,float power,float t) {
	float r=length(d);
	float rad=.245*power;
	float a=atan(d.y,d.x);
	float x=r/max(.001,rad);
	float s=t*2.65;
	vec2 spiral=vec2(cos(a+s-x*3.),sin(a+s-x*3.));
	float filaments=dust(spiral*3.5+vec2(x*12.,t*1.6));
	float wave=dust(spiral*1.75+vec2(x*4.8,t));
	float edge=x-1.+.23*(wave-.5)+.07*(filaments-.5);
	float ridge=abs(edge);
	float ring=exp(-ridge*46.)+.37*exp(-ridge*8.);
	float streaks=pow(max(0.,sin(edge*94.+filaments*14.+s)),5.);
	vec3 ice=vec3(.09,.77,1.);
	vec3 violet=vec3(.51,.15,1.);
	vec3 tint=mix(violet,ice,smoothstep(.25,.68,wave+.12*sin(2.*a+s)));
	vec3 jet=tint*(.16+1.55*filaments*filaments)*exp(-ridge*3.9);
	jet+=tint*streaks*exp(-ridge*4.)*.52;
	jet+=vec3(.75,1.,1.)*ring*(.46+filaments);
	jet+=vec3(.16,.33,.94)*exp(-ridge*1.6)*wave;
	float well=1.-smoothstep(.67,1.13,x);
	vec3 tunnel=vec3(.013,.012,.084)+.66*stars(spiral*x*1.8,24.,1.3);
	tunnel+=vec3(.15,.43,1.)*exp(-x*7.)*(2.+sin(t*12.));
	float flare=exp(-abs(d.y)*260.-abs(d.x)*4.);
	return mix(bg,tunnel,well*power)+jet*sqrt(power)+ice*flare*.64*power;
}

// Project a sphere onto the sky. Its limb is at sin(angle) = radius / distance.
vec2 disc_coords(vec3 view,vec3 center,float radius){
	vec3 axis=normalize(center);
	vec3 right=normalize(cross(vec3(0.,1.,0.),axis));
	vec3 up=cross(axis,right);
	return vec2(dot(view,right),dot(view,up))*length(center)/radius;
}

vec3 sun_on_disc(vec3 light,vec3 center){
	vec3 axis=normalize(center);
	vec3 right=normalize(cross(vec3(0.,1.,0.),axis));
	vec3 up=cross(axis,right);
	return vec3(dot(light,right),dot(light,up),-dot(light,axis));
}

vec3 space_view(vec2 screen_uv) {
	float t=cue;
	vec2 p=screen_uv*vec2(1.7777778,1.);
	float flight=max(0.,t-7.);
	vec2 hole=vec2(1.15-.045*(clamp(t,4.9,9.1)-6.5),.44);
	vec2 d=p-hole;
	float power=portal_power;
	float impulse=exp(-flight*6.)*step(7.,t);
	float ripple=length(d)-flight*1.2;
	vec2 ray=d/max(length(d),.001);
	vec2 q=p+ray*(power*.034*exp(-abs(length(d)-.26*power)*13.)+impulse*.12*exp(-abs(ripple)*48.));
	vec3 view=normalize(vec3(q-vec2(.888889,.5),focal));
	view.yz=mat2(vec2(cos(pitch),-sin(pitch)),vec2(sin(pitch),cos(pitch)))*view.yz;
	view.xz=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)))*view.xz;
	vec2 sky_uv=vec2(atan(view.x,view.z),asin(view.y))*1.302545+vec2(.888889,.5);
	vec3 bg=sky(sky_uv)+stars(sky_uv,6.,1.8)*.55;
	// Circular orbit in km and seconds. Use the same camera displacement for both bodies.
	float angle=seconds*sqrt(398600./22000.)/22000.;
	vec3 start=vec3(sin(-.98),0.,cos(-.98))*ocra_range;
	vec3 cenere=vec3(sin(-.98+angle),0.,cos(-.98+angle))*ocra_range;
	vec3 ocra=normalize(vec3(sin(-.69),-.23,cos(-.69)))*110000.+(cenere-start);
	vec2 disc=disc_coords(view,ocra,3200.);
	float radial=length(disc);
	float aa=max(fwidth(radial),.001);
	vec3 ocra_sun=sun_on_disc(sun_direction,ocra);
	if(radial>.88 && radial<1.6) {
		float daylight=smoothstep(-.65,.85,dot(disc/radial,ocra_sun.xy));
		float altitude=max(0.,radial-1.);
		vec3 haze=mix(vec3(.44,.10,.065),vec3(1.,.61,.26),daylight);
		bg+=haze*(.46*exp(-altitude*23.)+.19*exp(-altitude*6.5));
	}
	if(radial<1.+aa) {
		vec3 n=vec3(disc,sqrt(max(0.,1.-dot(disc,disc))));
		float incidence=dot(n,ocra_sun);
		float light=max(0.,incidence);
		vec2 uv=vec2(atan(n.x,max(.001,n.z)),asin(clamp(n.y,-1.,1.)));
		float sand=dust(uv*1.8);
		float bands=.5+.5*sin(uv.y*9.+sand*7.);
		vec3 sandstone=mix(vec3(.58,.14,.025),vec3(1.,.72,.19),.55*sand+.45*bands);
		vec3 night=mix(vec3(.16,.042,.052),vec3(.39,.098,.058),smoothstep(-1.,.03,incidence));
		vec3 body=night*(.78+.38*sand)+sandstone*pow(light,.72)*1.42;
		body+=vec3(1.,.59,.18)*pow(1.-n.z,2.)*(.09+.66*light);
		bg=mix(bg,body,1.-smoothstep(1.-aa*.5,1.+aa*.5,radial));
	}
	bg=planet(bg,disc_coords(view,cenere,6000.),1.,seconds,sun_on_disc(sun_direction,cenere));
	if(power>.001) {
		bg=vortex(bg,d,power,seconds);
	}
	float spark=exp(-abs(portal_cue-5.22)*6.)+.9*exp(-abs(t-7.)*12.)+exp(-abs(portal_cue-8.94)*11.);
	bg+=vec3(.55,.88,1.)*spark*(exp(-abs(d.y)*340.-abs(d.x)*2.5)+3.*exp(-length(d)*21.));
	bg+=vec3(.36,.59,1.)*impulse*(exp(-abs(ripple)*68.)+.32);
	bg*=1.-.52*dot(screen_uv-.5,screen_uv-.5);
	return bg;
}

vec3 earth_orbit(vec2 uv) {
	vec2 p = uv*vec2(1.777778,1.);
	vec2 hole = vec2(1.55,.43);
	vec2 d = p-hole;
	float distance_to_hole = length(d);
	vec2 direction = d/max(.001,distance_to_hole);
	// Sampling stars further out pulls their apparent positions into the throat.
	float grab = title_suction*portal_power*.12*exp(-distance_to_hole*4.8);
	vec2 star_uv = p+vec2(seconds*.00045,0.)+direction*grab;
	// Near Earth the sky is clear, with only distant stars and the local debris.
	vec3 bg = vec3(.003,.005,.012)+stars(star_uv,42.,.58)*.56+
		stars(star_uv,17.,1.16)*.74+stars(star_uv,6.,1.8)*.48;
	vec2 centre = mix(vec2(.13,.46),vec2(.17,.48),title_pullback);
	float radius = mix(.85,.70,title_pullback);
	vec2 disc = (p-centre)/radius;
	float radial = length(disc);
	vec3 sun = normalize(vec3(.78,.45,.65));
	float rim_light = .22+.78*smoothstep(-.4,.75,dot(normalize(vec2(disc.x,-disc.y)+vec2(.0001)),sun.xy));
	float altitude = max(0.,radial-1.);
	bg += vec3(.10,.55,1.)*rim_light*(.79*exp(-altitude*60.)+.37*exp(-altitude*13.));
	if (radial<1.002) {
		vec3 n = vec3(disc.x,-disc.y,sqrt(max(0.,1.-radial*radial)));
		// Tilt the north Atlantic toward the camera, with Italy visible to the right.
		float tilt = radians(43.);
		vec3 geography = vec3(n.x,n.y*cos(tilt)+n.z*sin(tilt),n.z*cos(tilt)-n.y*sin(tilt));
		float longitude = atan(geography.x,geography.z)/6.283185+.383333+seconds*.00024;
		float latitude = acos(clamp(geography.y,-1.,1.))/3.141593;
		vec2 surface = vec2(longitude,latitude);
		vec3 albedo = texture(earth_map,surface).rgb;
		albedo = mix(albedo,vec3(dot(albedo,vec3(.2126,.7152,.0722))),.08);
		// A separate rolling cloud layer makes the globe read as a living planet.
		vec2 weather = surface*vec2(12.,6.)+vec2(seconds*.004,0.);
		float flow = dust(weather*.54);
		float cover = dust(weather+vec2(flow*2.7,-flow*1.6));
		float mediterranean = length((surface-vec2(.535,.267))*vec2(2.,1.));
		float clouds = smoothstep(.47,.71,cover)*.82*mix(.18,1.,smoothstep(.035,.11,mediterranean));
		albedo = mix(albedo,vec3(.83,.88,.92),clouds);
		float light = max(0.,dot(n,sun));
		vec3 body = albedo*(.13+.92*pow(light,.70))+vec3(.009,.025,.055)*light;
		float fresnel = pow(1.-n.z,3.8);
		body += vec3(.10,.47,1.)*fresnel*(.30+1.55*light);
		bg = mix(bg,body,1.-smoothstep(.998,1.002,radial));
	}
	if (portal_power>.001) {
		// Sparse radial streaks accelerate inward as the Sfera loses its grip.
		float sector = (atan(d.y,d.x)+3.141593)*8.276057;
		float lane = floor(sector);
		float offset = hash(vec2(lane,17.));
		float phase = fract(seconds*(1.15+1.6*offset)+hash(vec2(lane,83.)));
		float head = mix(.14,.66,pow(1.-phase,1.48));
		float side = abs(fract(sector)-mix(.22,.78,offset));
		float radial_offset = (distance_to_hole-head)/(.022+.065*title_suction);
		float streak = exp(-pow(side/.062,2.)-radial_offset*radial_offset);
		float visible = smoothstep(.11,.18,distance_to_hole)*(1.-smoothstep(.52,.74,distance_to_hole));
		bg += vec3(.46,.79,1.)*streak*visible*title_suction*(.20+.65*offset);
		bg = vortex(bg,d/.68,portal_power,seconds);
	}
	return bg;
}

void fragment() {
	if (title_orbit) {
		COLOR = vec4(earth_orbit(UV),1.);
	} else if (isolated_disc) {
		vec2 disc = (UV-.5)*2.5;
		vec3 sun = normalize(vec3(.83,-.65,.25));
		vec3 body = planet(vec3(0.),disc,1.,0.,sun);
		float edge = length(disc)-1.;
		float opacity = 1.-smoothstep(-.003,.003,edge);
		opacity += (1.-opacity)*.38*exp(-max(edge,0.)*25.);
		COLOR = vec4(body/max(.25,opacity),opacity*COLOR.a);
	} else {
		COLOR = vec4(space_view(UV),1.);
	}
}
