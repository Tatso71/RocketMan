extends Node3D
const Plant = preload("res://arcade/death_spore.gd")
static var textures := {}
var flower: Plant
var seeds: Array[Sprite3D] = []
var stem := MeshInstance3D.new()
var wilt := ShaderMaterial.new()

# Use the same branch endpoints for the editor icon and the individual moving seeds.
static func _seed() -> String:
	var svg := '<circle r="37" fill="url(#halo)"/>'
	for i in range(-8,9):
		var length := 38.-absf(i)*.9+2.*sin(i*7.)
		svg += '<path transform="rotate(%s)" d="M0 -6 Q-5 -19 0 -%s" fill="none" stroke="#ff9244" stroke-width="1.85"/>'%[i*8,length]
	return svg+'<circle r="13" fill="#ff6117"/><circle cy="-1" r="11.6" fill="url(#sun)"/><circle cx="-4" cy="-6" r="3" fill="white"/>'

static func texture(count: int, full := true) -> Texture2D:
	var key := count if full else -count
	if textures.has(key):
		return textures[key]
	var size := 512 if count else 80
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">'%[size,size]
	svg += """<defs>
	<radialGradient id="halo"><stop stop-color="#ff9211"/><stop offset=".46" stop-color="#ff7011" stop-opacity=".46"/><stop offset="1" stop-color="#ff3d00" stop-opacity="0"/></radialGradient>
	<radialGradient id="sun" cx="35%" cy="28%" r="80%"><stop stop-color="#fff"/><stop offset=".5" stop-color="#ffffac"/><stop offset="1" stop-color="#ff9423"/></radialGradient>
	<linearGradient id="leaf" x2="0%" y2="100%"><stop stop-color="#ff9963"/><stop offset=".38" stop-color="#dc4828"/><stop offset=".8" stop-color="#872123"/><stop offset="1" stop-color="#420f20"/></linearGradient>
	</defs>"""
	if count==0:
		svg += '<g transform="translate(40 40)">'+_seed()+'</g>'
	else:
		svg += '<path d="M251 498 C215 386 302 377 252 224 L262 224 C320 365 233 411 269 498Z" fill="url(#leaf)"/><path d="M256 480 C232 402 300 368 257 230" fill="none" stroke="#ffac55" stroke-width="4"/>'
		for i in 8:
			svg += '<g transform="translate(256 508) scale(%s 1) rotate(%s)"><path d="M0 0 Q-31 -81 -96 -92 Q-34 -107 9 -10Z" fill="url(#leaf)" stroke="#9e2b20" stroke-width="2"/><path d="M-1 -8 Q-42 -87 -94 -92 Q-39 -92 -1 -8" fill="#ff8960"/></g>'%[1 if i%2 else -1,24.-floori(i/2.)*21.]
		var dots := ""
		for i in count:
			var offset := Plant.tip(count,i)*512./Plant.height(count)
			var angle := rad_to_deg(-offset.angle())
			var length := offset.length()
			var bend := sin(i*13.7)*17.
			var path := 'M0 0 C%s %s %s %s %s 0'%[length*.44,bend,length*.69,-bend*1.7,length]
			svg += '<g transform="translate(256 224) rotate(%s)">'%angle
			svg += '<path d="%s" stroke="#9c341b" stroke-width="8" fill="none"/><path d="%s" stroke="#ffad44" stroke-width="4" fill="none"/>'%[path,path]
			svg += '<path d="M%s %s q15 -22 31 -21 l5 -7 m-5 7 l8 1" stroke="#ef7831" stroke-width="2" fill="none"/></g>'%[length*.65,-bend*.5]
			if full:
				dots += '<g transform="translate(%s %s) scale(%s)">'%[256.+offset.x,224.-offset.y,Plant.SEED_SIZE*512./(80.*Plant.height(count))]+_seed()+'</g>'
		svg += '<circle cx="256" cy="224" r="22" fill="url(#sun)"/>'
		for i in 16:
			svg += '<ellipse transform="translate(256 224) rotate(%s)" cy="-14" rx="2.6" ry="9" fill="#ffcc72" stroke="#ae5220"/>'%(i*22.5)
		svg += dots
	var img := Image.new()
	img.load_svg_from_string(svg+'</svg>')
	img.generate_mipmaps()
	textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

func _sprite(tex: Texture2D, width: float, z: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.pixel_size = width/tex.get_width()
	sprite.position.z = z
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	return sprite

func setup(plant: Plant) -> void:
	flower = plant
	var height := Plant.height(plant.count)
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE*height
	plane.subdivide_depth = 30
	plane.subdivide_width = 12
	wilt.shader = preload("res://arcade/cast/death_spore_wilt.gdshader")
	wilt.set_shader_parameter("flower",texture(plant.count,false))
	wilt.set_shader_parameter("height",height)
	stem.mesh = plane
	stem.material_override = wilt
	add_child(stem)
	stem.position = Vector3(plant.base.x,plant.base.y+height*.5,-.28)
	for i in plant.count:
		seeds.append(_sprite(texture(0),Plant.SEED_SIZE,-.22))
	sync(0.)

func sync(t: float) -> void:
	stem.visible = flower.rooted
	if flower.dead:
		wilt.set_shader_parameter("progress",flower.death_age/Plant.WILT_TIME)
	stem.rotation.z = flower.tilt()
	var middle := flower.base+Vector2(0,Plant.height(flower.count)*.5).rotated(stem.rotation.z)
	stem.position = Vector3(middle.x,middle.y,-.28)
	for i in flower.count:
		var seed := seeds[i]
		seed.visible = flower.rooted and not flower.dead and flower.timers[i]<Plant.POP_TIME
		if seed.visible:
			var point := flower.tip_position(i)
			seed.position = Vector3(point.x,point.y,-.22)
			seed.rotation.z = .14*sin(3.*t+i*2.7)
			seed.scale = Vector3.ONE*maxf(.001,flower.bloom_scale(i))
			seed.modulate = Color.WHITE*(.92+.08*sin(4.*t+i*1.75))
			seed.modulate.a = 1.
	var used := flower.count
	for flying in flower.airborne:
		if used==seeds.size():
			seeds.append(_sprite(texture(0),Plant.SEED_SIZE,.16))
		var seed := seeds[used]
		seed.visible = true
		seed.position = Vector3(flying.p.x,flying.p.y,.16)
		seed.rotation.z = .42*sin(3.*t+flying.phase)
		used += 1
	for i in range(used,seeds.size()):
		seeds[i].visible = false
