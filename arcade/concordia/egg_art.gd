extends RefCounted

const Egg = preload("res://arcade/concordia/egg.gd")

# Keep antialiasing at one screen pixel, even for the tiny feet.
static func line(c: CanvasItem,points: PackedVector2Array,ink: Color,width: float,k: float) -> void:
	var scaled := Transform2D(0.,Vector2.ONE*k,0.,Vector2.ZERO)*points
	c.draw_polyline(scaled,ink,maxf(.65,width*k),true)

# Push the silk and its outline together. The tied end stays fixed.
static func stretch(v: Vector2,pressure: Vector2) -> Vector2:
	var weight := smoothstep(.47,1.,v.dot(pressure.normalized()))
	return v+pressure*weight

static func push_direction(cycle: int) -> Vector2:
	var direction := Vector2.from_angle(.36+.51*sin(cycle*2.7))
	if cycle%2:
		direction.x *= -1.
	return direction

static func shell(c: CanvasItem,e: Egg,p: Vector2,k: float) -> void:
	var t := e.age+absf(e.anchor.x)*.37
	var cycle := floori(t/1.53)
	var beat := fposmod(t,1.53)-.28-.28*sin(cycle*4.1)
	var push := .5*smoothstep(0.,.16,beat)*(1.-smoothstep(.16,.71,beat))
	var side_push := push_direction(cycle)
	var pressure := side_push*push*.165
	var ivory := Color("e6d6b7")
	c.draw_set_transform(p,-e.angle,Vector2(.36,.455))
	var outline := PackedVector2Array()
	for i in 48:
		outline.append(stretch(Vector2.from_angle(i*TAU/48.),pressure)*k)
	c.draw_colored_polygon(outline,Color("746958"))
	for i in 9:
		var u := i/8.
		c.draw_circle(Vector2(-.17,-.22)*u*k,(.97-u*.44)*k,Color("978971").lerp(Color("cdbfa3"),u),true,-1,true)
	# Soft silhouettes behind the weave, with one body pressing against it.
	for i in 3:
		var at := Vector2.from_angle(i*2.1+t*.39)*.42
		if i==0:
			var drift := smoothstep(.71,.96,beat)
			at = side_push.lerp(push_direction(cycle+1),drift)*(.48+.38*push)
		for j in 4:
			c.draw_circle(at*k,(.29-.041*j)*k,Color("514534",.12),true,-1,true)
	for i in 42:
		var a := i*2.39996
		var b := a+1.65+.61*sin(i*7.)
		var arc := PackedVector2Array()
		for j in 13:
			var u := j/12.
			var point := Vector2.from_angle(lerpf(a,b,u))*(1.-(.39+.32*cos(a*3.))*sin(u*PI))
			arc.append(stretch(point,pressure))
		line(c,arc,Color(ivory.lerp(Color("bdab89"),.25+.25*sin(i*3.7)),.72),.037,k)
	for i in 3-e.hp:
		var tear := PackedVector2Array()
		for j in 10:
			tear.append(Vector2(-.74+j*.15,.26-i*.65+sin(j*3.7)*.09))
		line(c,tear,Color("504436"),.067,k)
		line(c,tear,Color("b9a887"),.032,k)
	c.draw_set_transform(Vector2.ZERO)

# Two staggered sets of four legs. During stance the foot moves back by
# exactly the distance travelled by the body, even when the chase speeds up.
static func step_offset(phase: float) -> Vector2:
	var u := fposmod(phase/TAU,1.)
	var length := Egg.Spider.STEP_LENGTH
	if u<.55:
		return Vector2((.275-u)*length,0.)
	var t := (u-.55)/.45
	return Vector2(lerpf(-.275,.275,smoothstep(0.,1.,t))*length,-.055*pow(sin(PI*t),2.))

# Both pearl textures are shared by the whole swarm.
static var pearl: CanvasTexture
static var head_pearl: CanvasTexture

static func shell_texture(pattern: String) -> CanvasTexture:
	var image := Image.new()
	image.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs><radialGradient id="pearl" cx=".35" cy=".27" r=".72">
<stop stop-color="#fffef3"/><stop offset=".58" stop-color="#edf2e8"/>
<stop offset=".83" stop-color="#c1d5d9"/><stop offset="1" stop-color="#789bae"/></radialGradient></defs>
<circle cx="64" cy="64" r="63" fill="url(#pearl)"/>
""" + pattern + """
<ellipse cx="42" cy="28" rx="16" ry="10" transform="rotate(-29 42 28)" fill="white" opacity=".9"/>
</svg>""")
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(image)
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return texture

static func abdomen() -> CanvasTexture:
	if pearl==null:
		pearl = shell_texture("""
<path fill="#74909e" opacity=".56" d="M12 43 Q22 55 38 51 L52 58 Q68 65 88 47 L97 49 116 38 Q108 60 91 61 Q64 87 36 62 Q20 63 12 43 M11 68 Q21 79 37 74 Q63 96 87 73 L96 74 119 61 Q110 84 93 86 Q63 109 33 85 Q19 85 11 68"/>
<path fill="#fffdf3" opacity=".86" d="M20 53 Q38 65 44 61 L60 70 42 65 Q29 67 20 53 M76 87 L95 79 106 78 92 85Z"/>
<g fill="#839fa6" opacity=".6"><circle cx="71" cy="33" r="4"/><circle cx="83" cy="39" r="3"/><circle cx="60" cy="43" r="2"/><circle cx="36" cy="39" r="3"/></g>
""")
	return pearl

static func head_shell() -> CanvasTexture:
	if head_pearl==null:
		head_pearl = shell_texture("""
<path fill="#72939d" opacity=".58" d="M9 55 Q25 75 55 58 T116 42 Q94 39 69 60 Q29 90 9 55 M14 78 Q34 90 54 79 L78 70 Q64 83 46 89 Q24 92 14 78"/>
<path fill="#fffdf3" d="M18 45 Q30 61 53 52 L73 44 Q51 64 34 60Z M69 77 Q88 55 110 56 Q94 61 86 69Z"/>
<path fill="#94abb2" opacity=".75" d="M59 27 Q76 34 92 25 Q76 43 59 27 M30 94 L56 96 67 90 Q52 107 30 94"/>
""")
	return head_pearl

# Draw the contact shadow beneath the head so it follows the neck in both poses.
static var neck_shadow: GradientTexture2D

static func contact_shadow() -> GradientTexture2D:
	if neck_shadow==null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.,.62,.82,1.])
		ramp.colors = PackedColorArray([Color("1828352b"),Color("1828352b"),Color("18283510"),Color("18283500")])
		neck_shadow = GradientTexture2D.new()
		neck_shadow.gradient = ramp
		neck_shadow.fill = GradientTexture2D.FILL_RADIAL
		neck_shadow.fill_from = Vector2(.5,.5)
		neck_shadow.fill_to = Vector2(1.,.5)
	return neck_shadow

# Keep the bands attached to the joints as the leg flexes.
static func draw_leg(c: CanvasItem,root: Vector2,knee: Vector2,ankle: Vector2,foot: Vector2,k: float,far: bool) -> void:
	var silk := Color("91adb4" if far else "d8e6e5")
	var band := Color("527483" if far else "7999a4")
	var tip := Color("b1c9cc" if far else "f5f5e8")
	var points := PackedVector2Array([root,root.lerp(knee,.76),knee,knee.lerp(ankle,.24),
			knee.lerp(ankle,.78),ankle,ankle.lerp(foot,.38),foot])
	var colors := PackedColorArray([band.darkened(.15),silk.darkened(.09),band,tip,silk,band,silk,tip])
	c.draw_polyline_colors(Transform2D(0.,Vector2.ONE*k,0.,Vector2.ZERO)*points,colors,maxf(.85,.024*k),true)

static func spider(c: CanvasItem,b: Egg.Spider,p: Vector2,k: float) -> void:
	var rotation := -b.normal.angle()+PI*.5 if not b.jumping else -b.velocity.angle()-PI*.5
	var crouch := sin(PI*b.windup/.13)
	var facing := 1. if b.jumping or b.heading.dot(b.normal.orthogonal())>=0. else -1.
	c.draw_set_transform(p,rotation,Vector2(facing,1.))
	var sink := 0. if b.jumping else .013+.009*cos(2.*b.stride)+.041*crouch
	for layer in 2:
		for i in 4:
			var phase := b.stride+(i+layer)*PI
			var offset := step_offset(phase)
			var spread := (i-1.5)*.136
			var root := Vector2(spread*.37,sink)
			var foot := Vector2(spread+.043*(layer-.5),.16)+offset*(1.-crouch)
			var knee := Vector2(spread*1.12+.32*offset.x,-.047+.026*absf(spread)*5.+sink+.4*offset.y)
			if b.jumping:
				var side := 2.*layer-1.
				root = Vector2(side*.055,spread*.38)
				foot = Vector2(side*(.21+.047*sin(i*1.1)),spread*.81+.035*sin(phase))
				knee = Vector2(side*.176,spread*.7)
			var ankle := knee.lerp(foot,.65)+Vector2(signf(knee.x)*.019,-.009)
			draw_leg(c,root,knee,ankle,foot,k,layer==0)
	var body := Vector2.ZERO if b.jumping else Vector2(-.045,sink-.018)
	var head := Vector2(0,.077) if b.jumping else Vector2(.093,sink+.017)
	c.draw_texture_rect(abdomen(),Rect2((body-Vector2.ONE*.134)*k,Vector2.ONE*.268*k),false,b.shell_tint)
	var neck := head.move_toward(body,.013)
	c.draw_texture_rect(contact_shadow(),Rect2((neck-Vector2.ONE*.105)*k,Vector2.ONE*.21*k),false)
	c.draw_texture_rect(head_shell(),Rect2((head-Vector2.ONE*.075)*k,Vector2.ONE*.15*k),false,b.shell_tint)
	c.draw_set_transform(Vector2.ZERO)

static func draw(c,e: Egg,view: Rect2) -> void:
	var p: Vector2 = c.screen(e.pos)
	if e.hp>0:
		if view.has_point(p):
			shell(c,e,p,c.SCALE)
		return
	if e.age<Egg.GAS and view.has_point(p):
		var radius: float = e.gas_radius()*c.SCALE
		var fade := 1.-smoothstep(1.23,Egg.GAS,e.age)
		var burst := 1.-smoothstep(.15,.55,e.age)
		var front: float = c.SCALE*1.68*(1.-exp(-e.age*7.))
		for j in 12:
			var dir := Vector2.from_angle(j*2.4+.12*sin(j*5.+e.age*3.))
			var reach := .73+.13*sin(j*4.3)
			var at := p+dir*radius*reach
			var width := 14.+radius*(.54+.12*cos(j*2.8+e.age*4.))
			c.halo(at,width,Color(.42,.88,.25,.68*fade))
			c.halo(at-4.*Vector2.DOWN,width*.67,Color(.82,1.,.39,.49*fade))
			c.halo(p+dir*radius*.32,width,Color(.64,.93,.34,.24*fade))
			if burst>0.:
				var tip := p+dir*front*reach
				c.halo(tip,23.,Color(.78,1.,.19,.88*burst))
				c.draw_line(p.lerp(tip,.42),tip,Color(.9,1.,.47,.84*burst),3.*burst,true)
			for i in 2:
				var dust := dir.rotated(.23*i)*(.6+.32*sin(j*3.1+i*2.4+e.age))
				c.draw_circle(p+dust*radius,1.8,Color(.95,1.,.62,.76*fade))
				if e.age<.63:
					var scrap := p+dir.rotated(i*.22)*front*(.56+.23*i+.15*sin(j*2.))+Vector2(0,84.*e.age*e.age)
					c.draw_line(scrap,scrap+dir.orthogonal()*7.,Color(1.,1.,1.,1.-e.age/.63),2.,true)
	for bug in e.spiders:
		if not bug.dead and view.has_point(c.screen(bug.center)):
			spider(c,bug,c.screen(bug.center),c.SCALE)
