shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://arcade/cast/stain.gdshaderinc"
uniform sampler2D shell : source_color, filter_linear_mipmap;
varying vec3 local_point;
void vertex(){ local_point=VERTEX; }
void fragment(){
	vec3 base=texture(shell,UV).rgb;
	if(stain.a>.001){
		float light=dot(base,vec3(.3,.6,.1));
		vec3 coat=stain.rgb*(.54+.62*light);
		if(!OUTPUT_IS_SRGB) coat=pow(coat,vec3(2.2));
		base=mix(base,coat,residue(local_point)*smoothstep(.04,.31,light));
	}
	ALBEDO=base;
}
