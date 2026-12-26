shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec4 region;
uniform int lights;
uniform int count;
uniform vec4 accent : source_color;
void fragment(){
	vec2 q=region.xy+UV*region.zw;
	vec3 c=texture(art,q/vec2(1024.,1536.)).rgb;
	if(max(c.r,max(c.g,c.b))<.055) discard;
	// Replace purple enamel, preserving the original highlights and bevels.
	float violet = min(c.b-c.g,c.r-c.g);
	float mask = smoothstep(.015,.13,violet);
	vec3 enamel = accent.rgb*max(c.b,c.r);
	c=mix(c,enamel+vec3(c.g*.38),mask);
	if(q.y>790. && q.y<1090. && q.x>210. && q.x<804.){
		if(count!=3 && q.y>834. && q.y<1050.){
			c=accent.rgb*(.69+.25*smoothstep(0.,1.,(1050.-q.y)/216.));
		}
		for(int i=0;i<4;i++){
			if(i>=count) break;
			float r=length(q-vec2(632.+(float(i)-float(count-1)*.5)*86.,946.));
			if(r<34.) c=i<lights?vec3(1.,.94,1.):accent.rgb*.24;
			if(i<lights)c+=accent.rgb*exp(-r*.027);
		}
	}
	// Boost midtones and enamel contrast without tinting the ivory shell.
	float luma=dot(c,vec3(.2126,.7152,.0722));
	vec3 vivid=mix(vec3(luma),c,1.35);
	ALBEDO=clamp(vivid+.36*c*(1.-clamp(c,0.,1.)),0.,1.);
}
