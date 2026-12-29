shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 signal_data;
uniform vec2 touch;
uniform bool waking;
uniform float bounce[25]; // up to five roots with five pearls each
uniform int touched_mask;
uniform int closed_mask;
uniform float age;
varying float lit;
varying float bloom;
varying vec2 local;
varying float ring;
void vertex() {
	lit = 1.;
	bloom = 1.;
	ring = 0.;
	local = UV2;
	if (UV.x<0.) {
		int id = int(UV.y);
		bool touched = (touched_mask & (1 << id)) != 0;
		if (age>=0.) {
			float delay = (-UV.x-1.)*.32;
			lit = smoothstep(.18,.32,bounce[id])*(1.-smoothstep(delay,delay+.13,age));
			if (touched) {
				lit = 0.;
				bloom = pow(1.-smoothstep(0.,.16,age),2.);
			} else if ((closed_mask & (1 << id)) != 0) {
				bloom = 0.;
			}
			if (touched && age<.52) {
				ring = 1.;
				VERTEX.xy += UV2*.4;
				local *= 3.5;
			}
		} else if (waking) {
			float t = bounce[id];
			if ((closed_mask & (1 << id)) != 0) {
				bloom = 1.32*smoothstep(0.,.46,t)-.43*smoothstep(.46,.76,t)+.11*smoothstep(.76,1.,t);
			}
			lit = smoothstep(.18,.32,t);
		}
		if (ring<.5 && bloom>1.) {
			VERTEX.xy += UV2*.16*(bloom-1.);
			local *= bloom;
		}
	} else if (UV.y>=0. && abs(UV.y-signal_data.x)<.25) {
		float kick = sin(6.28318*touch.y)*pow(1.-touch.y,2.);
		VERTEX.xy += vec2(.15,.12)*kick*(1.-smoothstep(.0,.32,abs(UV.x-touch.x)));
	}
}
void fragment() {
	float shade = COLOR.r*3.;
	vec3 bark = mix(vec3(.15,.047,.21), vec3(.61,.26,.68),shade);
	if (UV.x<0.) {
		float r = length(local);
		float edge = abs(r-mix(.65,3.35,1.-pow(1.-touch.y,2.)));
		if (ring>.5 && edge<.15*(1.-touch.y)) {
			ALBEDO = vec3(.45,1.,1.);
		} else {
			vec2 p = local/max(.001,bloom);
			float d = length(p);
			if (bloom<.02 || d>1.) discard;
			float a = atan(p.y,p.x)+UV.y*1.72;
			float sector = mod(a+PI/5.,TAU/5.)-PI/5.;
			vec2 petal = vec2(cos(sector)*d-.54,sin(sector)*d)/vec2(.45,.28);
			float rim = length(petal);
			if (rim>1. && d>.4) discard;
			vec3 petals = mix(vec3(.82,.59,1.),vec3(.44,.15,.87),smoothstep(.42,1.,rim));
			vec3 core = mix(vec3(1.,1.,.95),vec3(.36,.97,1.),smoothstep(.22,.48,d));
			vec3 center = mix(vec3(.16,.055,.26),core,lit);
			ALBEDO = mix(center,petals*(.72+.28*lit),smoothstep(.36,.52,d));
		}
	} else if (UV.y<-.5) {
		ALBEDO = bark*.63;
	} else {
		float pulse = (1.-smoothstep(.0,.18,abs(UV.x-signal_data.y)))*signal_data.z;
		float selected = 1.-step(.25,abs(UV.y-signal_data.x));
		float flash = (1.-smoothstep(.06,.3,abs(UV.x-touch.x)))*(1.-touch.y);
		float glow = selected*signal_data.z*(.34+flash+.9*pulse);
		ALBEDO = mix(bark,vec3(.12,.95,1.),min(glow,1.)) + selected*pulse*.55;
	}
}
