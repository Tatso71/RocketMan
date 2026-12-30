shader_type canvas_item;
render_mode unshaded;
#include "res://arcade/rock/slab_tiles.gdshaderinc"

void fragment() {
	// Same projection and contact mask as the game, without scene lighting.
	vec2 border = slab_border(int(round(COLOR.a*255.)),COLOR.rg);
	vec3 stone = faceted_slab(UV,COLOR.b,border,.5,.5,.5);
	COLOR = vec4(stone*.92,1.);
}
