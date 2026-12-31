shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D skin : source_color, filter_linear_mipmap;

// Pigment follows each painted cutout through the joint rotations.
float patch_at(vec2 p,vec2 center,vec2 size,float tilt) {
	vec2 d = p-center;
	d.y += d.x*tilt;
	return 1.0-smoothstep(.78,1.05,length(d/size));
}

float markings(vec2 p) {
	p += 2.4*sin(p.yx*.21)+3.0*cos(p.xy*.09+p.yx*.053);
	float spots = 0.0;
	if (p.y<275.0 && p.x<405.0) {
		spots = patch_at(p,vec2(128,191),vec2(16,8),.32);
		spots += patch_at(p,vec2(168,173),vec2(10,6),.17);
		spots += patch_at(p,vec2(221,187),vec2(30,14),-.13);
		spots += patch_at(p,vec2(254,199),vec2(13,7),.12);
		spots += patch_at(p,vec2(295,184),vec2(11,7),.1);
		spots += patch_at(p,vec2(340,173),vec2(21,11),.5);
	} else if (p.y>480.0 && p.y<785.0 && p.x<405.0) {
		spots = patch_at(p,vec2(180,644),vec2(18,16),.6);
		spots += patch_at(p,vec2(234,581),vec2(36,20),.67);
		spots += patch_at(p,vec2(286,571),vec2(12,11),.38);
		spots += patch_at(p,vec2(341,538),vec2(18,16),.43);
		spots += patch_at(p,vec2(259,647),vec2(14,9),.75);
	}
	return min(spots,1.0);
}

// Preserve the painted creases and reflections under the olive skin.
void fragment() {
	vec4 tex = texture(skin,UV);
	vec3 c = OUTPUT_IS_SRGB ? tex.rgb : pow(tex.rgb,vec3(1.0/2.2));
	float sun = smoothstep(0.35,0.96,c.g);
	vec3 olive = vec3(.415*c.r+.39*c.g, .295*c.r+.82*c.g, .075*c.r+.24*c.g+.45*c.b);
	olive.g += .147*smoothstep(.35,.76,c.r);
	olive = mix(olive,vec3(1.0,.98,.69),sun*.76);
	vec3 pink = vec3(c.r*1.12,c.g*.26,c.r*.54+c.g*.32);
	olive = mix(olive,pink,markings(UV*vec2(textureSize(skin,0)))*.95);
	ALBEDO = (OUTPUT_IS_SRGB ? olive : pow(olive,vec3(2.2))) * COLOR.rgb;
	ALPHA = tex.a*COLOR.a;
}
