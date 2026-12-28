extends RefCounted

static var cloud: ImageTexture

static func draw(h, chart) -> void:
	var t := Time.get_ticks_msec()*.001
	var a: Vector2 = chart.project(chart.centres[1])
	var b: Vector2 = chart.project(chart.centres[2])
	_storm(h,(a+b)*.5,a.direction_to(b).orthogonal(),a.distance_to(b)*.5,t)
	a = chart.project(chart.centres[7])
	b = chart.project(chart.centres[8])
	_belt(h,(a+b)*.5,a.direction_to(b).orthogonal(),a.distance_to(b),t,chart.project(chart.Atlas.SUN))

# Overlapping cloud banks. Positions are fractions of the gap in chart space.
const BANK := [
	Vector3(-.14,-.27,.53),Vector3(.18,-.22,.47),Vector3(-.2,.09,.55),
	Vector3(.11,.29,.49),Vector3(.02,.01,.72),Vector3(-.04,-.09,.61)
]

static func _cloud() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.frequency = .028
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 44.
	var img := Image.create(256,256,false,Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var n := noise.get_noise_2d(x,y)
			var edge := Vector2(x-128,y-128).length()/128.-n*.42
			var pink := smoothstep(-.3,.52,noise.get_noise_2d(x*.45+300,y*.45))
			var tint := Color("6559b7").lerp(Color("ec419e"),pink)
			var light := smoothstep(.24,.84,edge)*clampf(.55+n,.1,1.)
			img.set_pixel(x,y,Color(Color("03051a").lerp(tint,light),1.-smoothstep(.42,.91,edge)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _storm(h, center: Vector2, axis: Vector2, span: float, t: float) -> void:
	if cloud == null:
		cloud = _cloud()
	for i in BANK.size():
		var bank: Vector3 = BANK[i]
		var drift := Vector2.from_angle(t*.036+i)*.009
		var p := center+span*(Vector2(bank.x,bank.y)+drift)
		var size := Vector2.ONE*span*bank.z
		h.draw_texture_rect(cloud,Rect2(p-size*.5,size),false,Color(1,1,1,.88))
	for i in 3:
		var period := 2.43+i*.71
		var clock := t+i*1.14
		var phase := fmod(clock,period)
		if phase>.51:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(clock/period)+59+i*319
		var location := Vector2.from_angle(i*TAU/3.+rng.randf_range(-.7,.7))*rng.randf_range(.1,.28)
		var direction := axis.rotated(rng.randf_range(-PI,PI))*span*rng.randf_range(.55,1.)
		_bolt(h,center+location*span,direction,phase,rng)

static var bolts: Array[ImageTexture] = []

# Bake a continuous falloff around each channel, including the joints.
static func _channel(img: Image, start: Vector2, end: Vector2, width: float, rng: RandomNumberGenerator, fork: bool) -> void:
	var prev := start
	var steps := 22 if fork else 8
	var offset := 0.
	for i in range(1,steps+1):
		var u := float(i)/steps
		offset = offset*.61+rng.randf_range(-1.,1.)*width*9.
		var point := start.lerp(end,u)+Vector2(0,offset*sin(PI*u))
		var radius := width*(1.-u*.85)
		var bounds := Rect2(prev,Vector2.ZERO).expand(point).grow(7.).intersection(Rect2(0,0,160,96))
		for y in range(int(bounds.position.y),int(bounds.end.y)):
			for x in range(int(bounds.position.x),int(bounds.end.x)):
				var pixel := Vector2(x,y)
				var d := pixel.distance_to(Geometry2D.get_closest_point_to_segment(pixel,prev,point))
				var core := 1.-smoothstep(0.,radius+.65,d)
				var alpha := maxf(core,.55*exp(-d/(radius*2.+.45)))
				if alpha>img.get_pixel(x,y).a:
					img.set_pixel(x,y,Color(Color("925aff").lerp(Color("f3faff"),core),alpha))
		if fork and i in [5,11,15]:
			var tip := point+Vector2(rng.randf_range(12.,30.),rng.randf_range(13.,26.)*(-1 if i==11 else 1))
			_channel(img,point,tip,.6,rng,false)
		prev = point

static func _bolt(h, mid: Vector2, direction: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	if bolts.is_empty():
		var pattern := RandomNumberGenerator.new()
		pattern.seed = 919
		for i in 6:
			var img := Image.create(160,96,false,Image.FORMAT_RGBA8)
			_channel(img,Vector2(9,48),Vector2(151,48),1.55,pattern,true)
			img.generate_mipmaps()
			bolts.append(ImageTexture.create_from_image(img))
	var light := pow(1.-phase/.51,2.)*(.65+.35*cos(phase*46.))
	var span := direction.length()
	h.halo(mid,span*.31,Color(.55,.45,1.,light))
	var size := Vector2(1.,.6)*span*.35
	h.draw_set_transform(mid,direction.angle())
	h.draw_texture_rect(bolts[rng.randi_range(0,bolts.size()-1)],Rect2(-size*.5,size),false,Color(1,1,1,light))
	h.draw_set_transform(Vector2.ZERO)

static var rocks: Array[ImageTexture] = []

# Bake rough relief and impact rims once. Adjacent height samples give the
# illuminated slopes, including the shadow on the inside of each crater.
static func _rock(seed_value: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = .045
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pits: Array[Vector3] = []
	for i in 10:
		pits.append(Vector3(rng.randf_range(-.65,.65),rng.randf_range(-.65,.65),rng.randf_range(.06,.23)))
	var heights := PackedFloat32Array()
	heights.resize(96*96)
	var img := Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in range(1,95):
		for x in range(1,95):
			var uv := Vector2(x-48,y-48)/40.
			var rough := noise.get_noise_2d(x,y)
			var depth := .88-uv.length_squared()+rough*.27
			if depth<=0.:
				continue
			var z := sqrt(depth)+rough*.04+noise.get_noise_2d(x*4,y*4)*.021
			for pit in pits:
				var d := uv.distance_to(Vector2(pit.x,pit.y))/pit.z
				if d<1.4:
					z += pit.z*(.18*(1.-smoothstep(0.,.38,absf(d-1.)))-.5*(1.-smoothstep(.28,1.,d)))
			heights[y*96+x] = maxf(.01,z)
	for y in range(1,95):
		for x in range(1,95):
			var k := y*96+x
			if heights[k]<=0.:
				continue
			var normal := Vector3(heights[k-1]-heights[k+1],heights[k-96]-heights[k+96],.054).normalized()
			# Local +X faces the star. Rotate the baked relief with the light.
			var light := normal.dot(Vector3(.99,0.,.14))
			var shade := smoothstep(-8.,31.,x-48.)
			var tint := Color("242337").lerp(Color("d6b38a"),smoothstep(-.2,1.,light)*(.09+.91*shade))
			img.set_pixel(x,y,tint)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _belt(h, center: Vector2, axis: Vector2, span: float, t: float, sun: Vector2) -> void:
	if rocks.is_empty():
		for i in 7:
			rocks.append(_rock(319+i*97))
	var rng := RandomNumberGenerator.new()
	rng.seed = 172
	for i in 86:
		var u := ((i*31)%86+rng.randf())/86.*1.18-.59
		var drift := .012*sin(t*.35+i)
		var p := center+span*(axis*(u+drift)+axis.orthogonal()*(rng.randf_range(-.1,.1)+u*u*.43-.05))
		var r := span*rng.randf_range(.007,.021)
		if i%7==0:
			r = span*rng.randf_range(.032,.054)
		r *= lerpf(1.,.14,smoothstep(.15,.59,absf(u)))
		var size := Vector2(r*2.35,r*rng.randf_range(1.7,2.6))
		h.draw_set_transform(p,p.angle_to_point(sun))
		h.draw_texture_rect(rocks[rng.randi_range(0,rocks.size()-1)],Rect2(-size*.5,size),false)
	h.draw_set_transform(Vector2.ZERO)
