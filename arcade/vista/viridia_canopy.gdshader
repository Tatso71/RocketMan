shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform int layer;
uniform bool viridia;
uniform bool desert;
uniform bool mycelium;
uniform bool ferrum;
uniform float clock;

void fragment() {
	float x = (UV.x - .5) * 96.;
	float h = 1. - UV.y;
	float u;
	float v = UV.y;
	if (mycelium) {
		if (layer == 0) {
			u = .51 + x/25.;
			v = 1. - h*16./8.4;
		} else {
			u = layer == 1 ? .35 + x/15. : .87 - x/7.;
		}
	} else if (ferrum) {
		if (layer == 0) {
			u = .51 + x/25.;
			v = 1. - h*16./8.2;
		} else {
			u = layer == 1 ? .48 + x/17. : .84 - x/9.;
		}
	} else if (desert) {
		if (layer == 0) {
			u = .53 + x/25.;
			v = 1. - h*16./7.8;
			v -= .113 * smoothstep(.5,.83,h*2.) * exp(-85.*(u-.424)*(u-.424));
		} else {
			u = layer == 1 ? .12 + x/17. : .87 - x/8.;
		}
	} else if (layer == 0) {
		u = .51 + x / 24.;
		v = 1. - h * 16. / 8.6;
	} else {
		float wind = .035*sin(clock*1.6 + x*.77) + .016*sin(clock*2.7 + x*1.2);
		// The fern strip is 3:1. Let the tips sway without warping the roots.
		x += wind*h*h;
		u = layer == 1 ? .24 + x / 10.95 : .84 - x / 4.8;
	}
	// Mirrored continuation keeps the edges joined while travelling.
	u = 1. - abs(mod(u,2.) - 1.);
	vec4 pixel = texture(art,vec2(u,v));
	if (layer == 0) {
		if (mycelium) {
			pixel.rgb = mix(pixel.rgb,vec3(.11,.08,.28),smoothstep(0.,.07,-v));
		} else if (ferrum) {
			pixel.rgb = mix(pixel.rgb,vec3(.55,.83,.76),smoothstep(0.,.065,-v));
		} else if (desert) {
			pixel.rgb = mix(pixel.rgb,vec3(.02,.52,.70),smoothstep(0.,.079,-v));
		} else {
			pixel.a *= smoothstep(-.25,0.,v);
		}
	} else if (layer == 2) {
		pixel.rgb *= vec3(.82,.93,.87);
	}
	ALBEDO = pixel.rgb;
	if (viridia) {
		// Anchor the shaded band to the terrain while the camera moves.
		float height = layer == 0 ? h * 16. : h * 3.65 - 1.74;
		float shade = 1. - smoothstep(.3, 3.8, height);
		ALBEDO = mix(pixel.rgb, vec3(.025,.19,.205), shade * (layer == 0 ? .79 : .69));
	}
	ALPHA = pixel.a;
}
