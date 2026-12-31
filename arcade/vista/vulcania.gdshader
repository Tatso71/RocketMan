shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;

float hash(vec2 p) {return fract(sin(dot(p,vec2(41.3,73.7)))*17361.7);}
float cloud(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 uv=UV;
	vec2 d=vec2((uv.x-.756)*2.,.286-uv.y);
	float t=clock*.12;
	// Rising eddies stay within the smoke above the crater.
	float plume=smoothstep(.018,.11,d.y)*(1.-smoothstep(.055,.105+d.y*.76,abs(d.x+.23*d.y)));
	vec2 q=d*19.-vec2(-.21,.86)*t;
	float roll=cloud(q)*.7+cloud(q*2.7)*.3;
	uv+=plume*vec2(.021,.034)*(vec2(roll,cloud(q+7.))-.5);
	vec3 rgb=texture(panorama,uv).rgb;
	rgb=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(.4545));
	rgb*=.93+plume*(roll-.5)*.8;
	float glow=exp(-length(d)*23.)*(.17+.08*sin(t*4.3)+.04*sin(t*9.));
	if(abs(d.x)<.16 && d.y>-.025 && d.y<.2){
		float ember_time=clock*.03;
		for(int j=0;j<24;j++){
			float i=float(j);
			float a=fract(ember_time*(.42+.24*hash(vec2(i,1.)))+hash(vec2(i,3.)));
			vec2 pos=vec2((hash(vec2(i,6.))-.5)*.26*a,(.21+.46*hash(vec2(i,9.)))*a*(1.-a));
			vec2 delta=(d-pos)*vec2(520.,400.);
			glow+=.52*exp(-dot(delta,delta))*smoothstep(0.,.09,a)*(1.-smoothstep(.55,1.,a));
		}
	}
	rgb=min(rgb+glow*vec3(1.,.51,.1),vec3(.965,.87,.79));
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}
