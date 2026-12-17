shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://arcade/vista/cinematic_light.gdshaderinc"
uniform vec3 glass_center;
uniform float hull_radius;
uniform float hull_center;
uniform float lift;
varying vec2 pane;

void vertex() {
	pane = VERTEX.xy;
	vec2 offset = glass_center.xy + pane - vec2(0.,hull_center);
	float surface = sqrt(max(.02,hull_radius*hull_radius-dot(offset,offset)));
	VERTEX.z = VERTEX.z*.30+surface-1.69;
	// Correct the lens normal for the compression and curve of the hull.
	float nz = NORMAL.z/.30;
	NORMAL = normalize(vec3(NORMAL.xy+offset/surface*nz,nz));
}

void fragment() {
	if (lift>0. && glass_center.y+pane.y+lift>=1.93) discard;
	vec3 n=normalize(NORMAL);
	vec3 view=normalize(VIEW);
	vec3 reflected=reflect(-view,n);
	float facing=max(0.,dot(n,view));
	float fresnel=.045+.83*pow(1.-facing,4.6);
	vec3 sun=cinematic_light?normalize(cinematic_sun):normalize(vec3(-.42,.78,.46));
	float glint=pow(max(0.,dot(reflected,sun)),87.);
	float sheen=pow(max(0.,dot(reflected,sun)),16.);
	float sky_band=exp(-pow((reflected.y-.38)*3.1,2.));
	vec3 sky=mix(vec3(.026,.061,.118),vec3(.21,.41,.58),sky_band);
	if(!cinematic_light){
		sky+=vec3(.28,.39,.45)*smoothstep(.20,.39,reflected.y);
	}
	float portal=pow(max(0.,dot(reflected,normalize(vec3(.64,.12,-.75)))),17.);
	float edge=pow(clamp(length(pane)/.31,0.,1.),6.);
	float inner=1.-edge;
	vec3 glass=vec3(.018,.069,.105)*(.47+.53*inner);
	glass+=sky*(fresnel+.28*inner);
	float planet_reflection=pow(max(0.,dot(reflected,normalize(vec3(-.68,.04,-.73)))),12.);
	glass+=vec3(.19,.28,.40)*planet_reflection*planet_fill*.62;
	glass+=vec3(.17,.33,.52)*edge*fresnel*.42;
	glass+=vec3(.94,.89,.76)*(.78*glint+.18*sheen);
	glass+=vec3(.12,.48,.86)*portal_fill*portal*.70;
	ALBEDO=OUTPUT_IS_SRGB?glass:pow(max(glass,vec3(0.)),vec3(2.2));
}
