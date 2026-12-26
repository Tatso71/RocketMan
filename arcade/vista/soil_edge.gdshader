shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform vec3 shade : source_color;
uniform vec3 soil : source_color;
uniform vec3 rim : source_color;
uniform bool roots;
varying vec2 world;

float hash(float n){
	return fract(sin(mod(n,8192.)*12.9898)*4375.5453);
}
float ridge(float x){
	float i=floor(x);
	return mix(hash(i),hash(i+1.),smoothstep(0.,1.,fract(x)));
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;
}
void fragment(){
	float x=world.x;
	float d=-world.y;
	float grit=hash(floor(x*105.)+137.*floor(d*105.))-.5;
	float hill=.6*ridge(x*1.6)+.28*ridge(x*6.)+.12*ridge(x*23.);
	float lip=.025+.19*hill+.024*grit;
	float depth=.17+.54*hill+.12*ridge(x*11.+7.)+.035*grit;
	float band=d+.075*sin(x*3.)+.03*sin(x*8.)+.022*grit;
	vec3 earth=mix(soil,shade,smoothstep(.0,depth,d));
	earth*=.92+.12*sin(37.*band)+.26*grit;
	float cap=(roots?.19:.09)*ridge(x*4.+2.);
	earth=mix(earth,rim*(.65+.6*hill+.28*grit),1.-smoothstep(.0,.12,d+lip-cap));
	float opacity=smoothstep(-lip,-lip+.055,d)*(1.-smoothstep(depth*.36,depth+.34,d));
	if(roots && d>0.){
		for(int i=0;i<2;i++){
			float u=x*(1.15+float(i)*.83)+float(i)*3.2;
			float k=hash(floor(u)+float(i)*27.);
			float t=d/(.45+1.6*k);
			float offset=fract(u)-.5+.14*sin(6.*t+20.*k)+.06*sin(14.*t+k);
			float width=(.04+.06*k)*(1.-smoothstep(.05,1.,t));
			float root=1.-smoothstep(width,width+.013,abs(offset));
			root*=smoothstep(.03,.24,d)*(1.-smoothstep(.78,1.,t));
			vec3 bark=mix(shade,soil,1.-smoothstep(-width,width+.001,offset));
			earth=mix(earth,bark*(1.+.2*grit),root);
			opacity=max(opacity,root*.94);
		}
	}
	ALBEDO=earth;
	ALPHA=opacity;
}
