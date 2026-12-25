shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, repeat_disable;
uniform sampler2D frame : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 accent : source_color;
uniform int index;
uniform float shine;
float border(vec2 p) {
	vec2 q = abs(p)-vec2(.416,.666);
	return length(max(q,0.))+min(max(q.x,q.y),0.)-.084;
}
void fragment(){
	vec2 p=(UV-.5)*vec2(1.,1.5);
	float d=-border(p);
	if(d<0.) discard;
	vec3 col=texture(frame,UV).rgb;
	if(index>=0){
		vec2 f=abs(p);
		float cut=min(d,.672-f.y+.375-f.x);
		if(cut<.05){
			// Recolour only the cyan inlays and their reflected light.
			float light=smoothstep(.04,.44,min(col.g,col.b)-col.r);
			col=mix(col,accent.rgb*max(col.g,col.b)+vec3(.32*col.r),light);
			if(cut>.043) col=mix(vec3(.13,.18,.26),accent.rgb,.42);
		}else{
			col=vec3(.025,.055,.12)+.14*accent.rgb*exp(-abs(p.y-.36)*19.);
			vec2 uv=(p-vec2(0.,-.13))/1.14+.5;
			uv=clamp(uv,.004,.996);
			if(p.y<.36){
				if(index==1){
					vec2 local=(p+vec2(.0,.13))/.84;
					vec4 planet=texture(art,local+.5);
					float r=length(local);
					float stars=fract(sin(dot(floor(p*95.),vec2(54.7,32.1)))*2357.);
					col+=vec3(.025,.43,.44)*exp(-abs(r-.48)*11.)+step(.992,stars)*.55;
					if(r<.5) col=mix(col,planet.rgb+vec3(.06,.22,.21)*smoothstep(.42,.50,r),planet.a);
				}else if(index==3){
					col=texture(art,uv).rgb;
				}else{
					col=texture(art,(vec2(0.,float(index/2))+uv)*.5).rgb;
				}
			}
			else if(p.y<.374) col=accent.rgb;
		}
	}
	ALBEDO=col+vec3(.22,.31,.36)*pow(max(0.,1.-abs(p.x+p.y*.46-shine)*2.),3.);
}
