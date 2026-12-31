shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float age;
uniform float seed;
uniform float strength;
uniform bool ceiling;
float hash(vec2 p){return fract(sin(dot(p,vec2(23.13,71.73)))*17913.22);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float h=(ceiling?UV.y:1.-UV.y)*2.1-.12;
	float x=(UV.x-.5)*1.6;
	float t=age-.53*seed;
	float u=max(h,0.);
	float edge=smoothstep(-.11,.03,h)*(1.-smoothstep(1.43,1.96,h));
	float gust=noise(vec2(4.*x+seed*37.,2.8*u-1.6*t));
	float curl=x+.18*u*(gust-.5)+.1*u*sin(4.*u-2.6*t+seed*11.);
	float mist=gust+.5*noise(vec2(curl*9.,u*6.-3.2*t));
	float r=abs(curl)/(.11+u*.36);
	float smoke=(1.-smoothstep(.08,1.07,r))*smoothstep(.25,1.16,mist);
	float puff=0.;
	for(int i=0;i<3;i++){
		float a=t-float(i)*(1.57+.32*seed)-u*.64;
		puff+=smoothstep(.0,.18,a)*(1.-smoothstep(.32,1.25,a));
	}
	float steam=smoke*puff*(1.-smoothstep(.3,1.65,u))*(1.-smoothstep(.54,.79,abs(x)));
	vec3 color=vec3(.84,.77,.71);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	ALPHA=strength*edge*min(.93,.82*steam);
}
