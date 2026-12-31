shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform float clock;
uniform float heat;
uniform float burn;
uniform float width;
uniform float seed_offset;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.3,73.7)))*17361.7);}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
// Keep the rock surface at local y=0 regardless of the flame headroom.
varying float height_m;
void vertex(){
	height_m=VERTEX.y;
}
void fragment(){
	vec2 p=vec2(UV.x*width,height_m);
	float x=p.x, y=p.y;
	float m=smoothstep(0.,.09+.38*max(y,0.),min(x,width-x))*smoothstep(-.86,-.61,y);
	float t=clock+seed_offset;
	// Hot air pulls the upper flame sideways. The base stays fixed to the rock.
	float h=max(y,0.);
	float drift=noise(vec2(3.2*x,3.*h-3.1*t))-.5;
	float u=x+.46*h*drift+.08*h*sin(10.*h-5.*t+3.*x);
	vec2 q=vec2(4.5*u,2.7*h-3.6*t);
	float roll=noise(q)+.45*noise(q*2.15+vec2(4.,-.57*t))+.17*noise(q*5.);
	float fuel=noise(vec2(4.*u+.25*roll,t*.89));
	// Each rising tongue thins independently. Only the faint tail reaches the fade.
	float curl=noise(vec2(8.7*u+drift,3.8*h-4.2*t));
	float taper=1.-smoothstep(.87+.16*curl,1.39,h);
	float lift=smoothstep(.22,.72,h)*(.47*curl+.16*drift-.17);
	float plume=.59*roll+.50*fuel-.28+lift-h-.48*h*(1.-smoothstep(.0,.32,min(x,width-x)));
	float fire=burn*smoothstep(-.075,.012,y)*smoothstep(-.095,.055,plume)*(1.-.78*smoothstep(.48,1.15,h));
	float core=smoothstep(.03,.56,plume);

	float haze=burn*exp(-abs(y)*3.)*(.23+.32*fuel);
	vec3 flame=mix(vec3(.81,.125,.027),vec3(.97,.48,.052),smoothstep(-.05,.21,plume));
	flame=mix(flame,vec3(.976,.86,.46),core*core);
	vec3 col=mix(vec3(.72,.107,.046),vec3(.962,.66,.2),core);
	col=mix(col,flame,fire);
	// Sparse embers rise independently of each other and fade before the quad edge.
	vec2 grid=vec2(12.*x,3.8*y);
	float id=floor(grid.x);
	grid.y-=t*(2.+hash(vec2(id,3.))*2.4);
	vec2 cell=floor(grid);
	vec2 delta=fract(grid)-vec2(.5+.32*sin(t*4.+cell.y+id),.5);
	float spark=heat*step(.69,hash(cell))*(1.-smoothstep(.035,.18,length(delta*vec2(1.,1.62))));
	spark*=smoothstep(.05,.29,h)*(1.-smoothstep(.52,1.22,h));
	col=mix(col,vec3(.975,.84,.42),spark);
	float steam=noise(vec2(5.*u,3.*h-1.6*t))+.34*noise(vec2(9.*u,6.*h-2.7*t));
	float mist=burn*smoothstep(.21,.54,h)*(1.-smoothstep(.67,1.32,h))*smoothstep(.45,1.12,steam);
	col=mix(col,vec3(.86,.78,.70),mist);
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
	ALPHA=m*taper*min(.985,fire+haze+spark+.46*mist);
}
