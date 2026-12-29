shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount;
uniform vec2 focus;
void fragment(){
	vec2 d = (SCREEN_UV-focus)*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float extra = clamp(amount-1.,0.,2.);
	float edge = smoothstep(.14,.66-.085*extra,length(d));
	float fog = min(amount,1.)*edge;
	vec3 view = textureLod(scene,SCREEN_UV,(3.5+extra)*fog).rgb;
	COLOR = vec4(mix(view,vec3(.12,.22,.57),fog*.31),1.);
}
