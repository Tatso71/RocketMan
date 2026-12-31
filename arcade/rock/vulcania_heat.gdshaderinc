// A fixed pressure field per pulse. Pockets expand out of recessed seams
// towards the camera, with no phase shift along either screen axis.
float pocket(vec2 at,float cycle){
	vec2 q=at*.36+vec2(cycle*4.73,cycle*1.72);
	return .68*grain(q)+.32*grain(2.37*q+13.);
}

vec3 basalt_front(vec3 stone,vec3 point,vec2 cell,float sun){
	vec2 at=point.xy;
	ivec2 pixel=ivec2(cell+vec2(0.,1.)-thermal_origin);
	if(any(lessThan(pixel,ivec2(0))) || any(greaterThanEqual(pixel,textureSize(thermal_field,0)))) return stone;
	vec4 floor_data=texelFetch(thermal_field,pixel,0);
	float phase=heat_phase;
	float age=phase-wave_timing.z;
	bool plate=floor_data.b>0. || floor_data.a>0.;
	vec4 node=texelFetch(thermal_paths,pixel,0);
	if(!plate && (age<0. || node.z<0.)) return stone;
	float grit=grain(at*29.);
	float warp=grain(at*4.)+.24*grain(at*11.);
	float recess=1.-smoothstep(.18,.48,point.z);
	float mass=.49*floor_data.b+.51*floor_data.a;
	if(!plate){
		float cool_start=wave_timing.y+cooling_stagger*node.z;
		float cool=1.-smoothstep(cool_start,cool_start+cooling_time,phase);
		float ignition=smoothstep(wave_timing.w-.52,wave_timing.w,phase-cooling_stagger*node.z);
		float distance_from_joint=length(at-cell-node.xy);
		float delay=node.z+.40*distance_from_joint+.08*(warp-.5);
		float red=smoothstep(delay,delay+.39,age);
		mass=red*(.59+.41*ignition)*cool;
		if(floor_data.g<.5) mass*=.38+.25*warp;
	}
	// The recess is a mottled red reflection, never a solid yellow polygon.
	float body=mass*(.62+.28*sun+.21*warp+.11*grit);
	vec3 ember=mix(stone,vec3(.85,.125,.027),clamp(body,0.,.92));
	ember+=vec3(.11,.072,.018)*body*grit;
	ember+=vec3(.16,.049,.01)*mass*recess*warp;
	return ember;
}

vec3 pressure_vent(vec3 wall,vec3 point){
	vec2 at=point.xy;
	float age=mod(thermal_time,wave_timing.x)-steam_start;
	if(age<0. || age>6.5) return wall;
	float cycle=floor(thermal_time/wave_timing.x);
	float force=pocket(at,cycle);
	float glow=smoothstep(.37,.73,force)*smoothstep(1.,2.8,age)*(1.-smoothstep(4.,6.36,age));
	wall+=vec3(.21,.046,.013)*glow*grain(at*3.)*(1.-smoothstep(-4.12,-3.85,point.z));
	float away=smoothstep(3.2,5.6,distance(at,thermal_player));
	away*=smoothstep(1.,2.,abs(at.x-12.5));
	if(away==0.) return wall;
	vec2 id=floor(at/5.);
	ivec2 index=ivec2(id-floor(thermal_origin/5.));
	if(any(lessThan(index,ivec2(0))) || any(greaterThanEqual(index,textureSize(vent_sources,0)))) return wall;
	vec4 source=texelFetch(vent_sources,index,0);
	if(source.z<=0.) return wall;
	vec2 q=at-source.xy;
	float seed=hash(id+17.);
	float variation=pocket(source.xy,cycle)+.42*(source.z-.36);
	age-=.39*(1.-variation);
	if(variation<.3 || age<0.) return wall;
	away*=smoothstep(.3,.53,variation);
	away*=1.-smoothstep(1.14,1.35,abs(q.y));
	float active=away*smoothstep(0.,.56,age)*(1.-smoothstep(2.49+.46*seed,3.54+.7*seed,age));
	if(q.y>0.){
		float rise=q.y-age*1.23;
		float roll=grain(vec2(q.x*3.,rise*2.));
		float r=abs(q.x+.19*sin(4.*rise)+.36*(roll-.5));
		float puff=(1.-smoothstep(.02,.21+.38*q.y,r))*smoothstep(-.37,.38,-rise);
		puff*=smoothstep(0.,.22,q.y)*(1.-smoothstep(.55,1.77,q.y));
		wall=mix(wall,vec3(.78,.70,.65),min(.88,1.28*puff*active*roll));
	}
	return wall;
}
