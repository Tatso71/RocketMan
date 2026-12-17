shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform float seconds;
void fragment() {
	float u=UV.y;
	float x=abs(UV.x-.5)*2.;
	float heat=(1.-u)*(1.-u);
	float flutter=.88+.09*cos(62.*u-seconds*80.)+.03*sin(88.*seconds);
	float cone=exp(-x*x*10./max(.005,heat*flutter));
	vec3 c=vec3(.09,.44,1.)*exp(-x*x*3.)+vec3(.42,1.,1.)*cone*1.6;
	ALBEDO=c+vec3(1.)*exp(-x*x*92.-u*4.);
	ALPHA=heat*flutter*exp(-x*x*5.);
}
