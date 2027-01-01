shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D backdrop : hint_screen_texture, filter_linear;
uniform float clock;
uniform float heat;
void fragment(){
	vec2 p = UV-.5;
	float r=length(p)*2.2;
	float waves=sin(p.x*34.+clock*3.+sin(p.y*24.+clock*2.))+sin(p.y*27.+clock*4.);
	float edge=r+.035*waves;
	float halo=(1.-smoothstep(.72,1.05,edge)) * heat;
	float ripple=sin(edge*21.-clock*7.+waves*.5);
	vec2 offset=vec2(waves,ripple)*.002*halo;
	vec3 bg=texture(backdrop,SCREEN_UV+offset).rgb;
	vec3 amber=vec3(.95,.29,.035);
	ALBEDO=bg+amber*(.14+.07*ripple+.20*exp(-abs(edge-.9)*18.));
	ALPHA=halo*.80;
}
