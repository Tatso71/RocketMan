shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color;
uniform vec4 region;
uniform int lights;
uniform int count;
void fragment(){
	vec2 q=region.xy+UV*region.zw;
	vec3 c=texture(art,q/vec2(1024.,1536.)).rgb;
	if(max(c.r,max(c.g,c.b))<.055) discard;
	if(q.y>790. && q.y<1090. && q.x>210. && q.x<804.){
		if(count!=3 && q.y>834. && q.y<1050.){
			c=vec3(.25,.07,.45);
		}
		for(int i=0;i<4;i++){
			if(i>=count) break;
			float r=length(q-vec2(632.+(float(i)-float(count-1)*.5)*86.,946.));
			if(r<34.) c=i<lights?vec3(1.,.94,1.):vec3(.19,.035,.28);
			if(i<lights)c+=vec3(.7,.32,.96)*exp(-r*.027);
		}
	}
	ALBEDO=c;
}
