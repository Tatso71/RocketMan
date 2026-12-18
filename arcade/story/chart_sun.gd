extends RefCounted

const SIZE := 512
const EXTENT := 1.55
static var texture: ImageTexture

static func _surface() -> ImageTexture:
	if texture:
		return texture
	var noise := FastNoiseLite.new()
	noise.seed = 923
	noise.frequency = 1.
	noise.fractal_octaves = 4
	var img := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := (Vector2(x+.5,y+.5)*2./SIZE-Vector2.ONE)*EXTENT
			var d := p.length()
			if d>1.5:
				continue
			var sun := Color.TRANSPARENT
			if d<1.01:
				var z := sqrt(maxf(0.,1.-d*d))
				var v := Vector3(p.x,p.y,z)
				var turbulence := noise.get_noise_3dv(v*3.)
				var grain := noise.get_noise_3dv(v*24.+Vector3.ONE*turbulence*2.)
				var heat := .16+.56*z+.58*turbulence+.48*grain
				sun = Color("ef4810").lerp(Color("ffb019"),smoothstep(-.17,.54,heat))
				sun = sun.lerp(Color("fff69b"),smoothstep(.42,1.08,heat))
				sun = sun.lerp(Color("fffacf"),.65*smoothstep(.33,.56,grain))
				sun = sun.lerp(Color("ffe778"),.78*smoothstep(.965,1.,d))
			if d>.98:
				var radial := p/d
				var stream := noise.get_noise_2dv(radial*19.+p*2.)
				var plume := noise.get_noise_2dv(radial*4.+p)
				var height := maxf(.018,.075+.10*stream+.09*plume)
				var fade := exp(-maxf(0.,d-1.)/height)*(1.-smoothstep(1.25,1.5,d))
				var corona := Color("ff6114").lerp(Color("ffcf45"),fade*fade)
				corona.a = fade*.87
				sun = sun.lerp(corona,smoothstep(.994,1.006,d))
			img.set_pixel(x,y,sun)
	img.generate_mipmaps()
	texture = ImageTexture.create_from_image(img)
	return texture

static func draw(h, p: Vector2, zoom: float) -> void:
	var r := 19.*zoom
	var t := Time.get_ticks_msec()*.001
	h.halo(p,r*(4.+.12*sin(t*.71)),Color("ff832875"))
	h.halo(p,r*2.15,Color("ffad3ab0"))
	var extent := Vector2.ONE*r*EXTENT
	h.draw_texture_rect(_surface(),Rect2(p-extent,extent*2.),false)
	if zoom<.8:
		return
	for angle: float in [-2.27,-.28,1.23]:
		var points := PackedVector2Array()
		var height := .17+.055*sin(t*.68+angle*4.)+.055*cos(angle*3.)
		for j in 33:
			var a := PI*j/32.
			var arch := Vector2(.982+height*sin(a),(.12+.05*sin(angle*2.))*cos(a)+.04*sin(a*2.)+.07*sin(a)*cos(angle))
			points.append(p+arch.rotated(angle)*r)
		h.draw_polyline(points,Color("ff601648"),r*.052,true)
		h.draw_polyline(points,Color("ffb438c0"),maxf(.75,r*.021),true)
		h.draw_polyline(points,Color("fff394ac"),maxf(.4,r*.009),true)
