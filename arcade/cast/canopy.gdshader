shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D leaves : source_color,filter_linear;
uniform vec2 anchor;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec4 c=texture(leaves,vec2(UV.x,UV.y));
	float d=anchor.y-wp.y+.026*sin(wp.x*16.);
	float x=abs(wp.x-anchor.x);
	float ao=smoothstep(.02,.53,d);
	float bud=smoothstep(.21,.56,length(vec2(x+.035,d-.53)));
	ALBEDO=c.rgb*COLOR.rgb*mix(vec3(.055,.15,.13),vec3(.89,.95,.77),ao)*mix(.35,1.,bud)*(wp.z<-.4?.65:1.);
	ALPHA=c.a*COLOR.a*smoothstep(-.11,-.03,c.g-c.r)*smoothstep(.15,.55,c.g);
}
