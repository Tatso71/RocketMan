shader_type spatial;
render_mode unshaded;
uniform float glow;
void fragment(){
	vec2 p=(UV-.5)*vec2(26.,10.);
	vec3 c=vec3(.016,.039,.106)+vec3(.03,.14,.27)*exp(-length(p*vec2(.32,.54)));
	c+=vec3(.075,.04,.16)*exp(-abs(p.y+.32*p.x+1.));
	c+=vec3(.06,.48,.73)*exp(-abs(p.y-2.8)*6.-abs(p.x)*.58);
	c+=vec3(.5,.3,.04)*glow*exp(-length(p)*.96);
	vec2 s=p*6.;
	float n=fract(sin(dot(floor(s),vec2(13.71,51.25)))*2731.);
	if(n>.91)c+=vec3(.78,.89,1.)*exp(-length(fract(s)-.5)*15.)*(.65+.35*sin(TIME*2.+n*250.));
	ALBEDO=c;
}
