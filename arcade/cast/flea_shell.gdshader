shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://arcade/cast/flea_dust.gdshaderinc"
uniform vec3 ink;
uniform float side;
uniform float wake;
uniform bool common;
uniform float depth;
varying vec3 local;
varying vec3 n;
void vertex(){
	local = VERTEX * 2.;
	n = normalize(transpose(inverse(mat3(MODELVIEW_MATRIX))) * NORMAL);
}
void fragment(){
	if(local.y < -.12 || local.z*side < 0.) discard;
	vec3 normal = normalize(n);
	float edge = min(local.y+.12,abs(local.z));
	vec3 skin = mix(vec3(.445,.119,.10),vec3(.72,.255,.155),smoothstep(.0,.97,local.y));
	skin *= .74+.26*smoothstep(.03,.13,edge);
	skin = weathered(skin,local,1.-smoothstep(.025,.34,edge));
	skin *= mix(.26,1.,smoothstep(.0,.038,abs(local.z)));
	// Signed distances on the shell keep all three sizes on one ink and glow mask.
	vec3 p = normalize(vec3(local.xy,abs(local.z)));
	float d = distance(p,normalize(vec3(-.39,.59+.05*side,.71))) - .303;
	d = min(d,distance(p,normalize(vec3(.39+.04*side,.73,.56))) - .215);
	d = min(d,distance(p,normalize(vec3(.16-.05*side,.255,.95))) - .128);
	float aa = clamp(fwidth(d)*.7,.008,.085);
	d += .018*sin(13.*p.x+5.*p.z)*sin(15.*p.y+side);
	float spot = 1.-smoothstep(-aa,aa,d);
	skin = mix(skin,vec3(.105,.026,.097),1.-smoothstep(.043-aa,.043+aa,d));
	skin = mix(skin,ink*(.92+.17*smoothstep(.34,.86,p.y)),spot);
	float light = .61+.5*dot(normal,normalize(vec3(.25,.82,.62)));
	vec3 paint = skin*light;
	paint += vec3(.12,.071,.088)*pow(1.-abs(normal.z),3.);
	vec3 glow = common ? vec3(.64,.62,.75) : ink*1.6+vec3(.13,.11,.08);
	float shade = mix(mix(.56,.69,spot),1.,depth);
	ALBEDO = mix(paint*shade,glow,wake*spot);
}
