shader_type spatial;
render_mode unshaded;
uniform vec3 accent : source_color;
void fragment(){
	vec2 p=abs(UV-.5)*vec2(.18,.29);
	vec2 q=p-vec2(.062,.117);
	float edge=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);
	if(edge>.028) discard;
	vec3 steel=mix(vec3(.12,.17,.29),vec3(.94,.91,.83),.54+.43*cos(UV.y*10.));
	vec3 c=steel*(.8+.2*sin(UV.x*18.));
	c=mix(c,vec3(.04,.06,.13),smoothstep(.021,.027,edge));
	if(edge<.008) c=accent*(1.-.5*UV.y)+.16*steel;
	if(p.y<.074 && p.x<.054) {
		c=vec3(.04,.06,.12);
		if(p.x<.038 && abs(p.y-.031)<.012) c=mix(accent,vec3(1.),.66);
	}
	ALBEDO=c;
}
