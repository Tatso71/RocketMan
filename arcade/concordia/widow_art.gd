extends RefCounted

static func filtered(atlas: Texture2D) -> CanvasTexture:
	var texture := CanvasTexture.new()
	texture.diffuse_texture = atlas
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return texture

static var body: CanvasTexture
static var limbs: CanvasTexture
static var coal: CanvasTexture

# Cache the ivory variant only for Concordia. Keep the amber sac, silk and brood.
static func ivory(atlas: Texture2D, shell: bool) -> CanvasTexture:
	var img := atlas.get_image()
	img.clear_mipmaps()
	var low := Color("261c14")
	var mid := Color("cdb78a")
	var high := Color("fffbe1")
	var region := Rect2i(147,19,1263,463) if shell else Rect2i(Vector2i.ZERO,img.get_size())
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var c := img.get_pixel(x,y)
			if c.a<.01 or c.b<c.g*.94 or (shell and x<700 and c.b<c.r*.56):
				continue
			var u := clampf((c.r*.45+c.g*.28+c.b*.27)*1.6,0.,1.)
			var shade := low.lerp(mid,u/.42) if u<.42 else mid.lerp(high,(u-.42)/.58)
			shade.a = c.a
			img.set_pixel(x,y,shade)
	img.generate_mipmaps()
	return filtered(ImageTexture.create_from_image(img))

# Recolour the amber sac independently so highlights survive blackening.
static func charcoal(atlas: Texture2D) -> CanvasTexture:
	var img := atlas.get_image().get_region(Rect2i(ABDOMEN))
	img.clear_mipmaps()
	var dark := Color("14131d")
	var glint := Color("888196")
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x,y)
			if c.a>0.:
				var light := pow(c.get_luminance(),2.3)
				img.set_pixel(x,y,Color(dark.lerp(glint,light),c.a))
	img.generate_mipmaps()
	return filtered(ImageTexture.create_from_image(img))

const ABDOMEN := Rect2(147,19,480,463)
const HEAD := Rect2(876,83,534,338)
const BABY := Rect2(217,641,343,267)
const COCOON := Rect2(1002,528,304,482)
const BONE := [Rect2(414,94,427,180),Rect2(161,406,934,169),Rect2(62,722,880,114),Rect2(161,1006,927,170)]
# Pivot pairs in local atlas pixels. The tip curls down below the tarsus axis.
const BASE := [Vector2(75,90),Vector2(71,83),Vector2(42,59),Vector2(45,53)]
const END := [Vector2(355,90),Vector2(875,87),Vector2(865,61),Vector2(912,163)]

static func bone(c,i: int,a: Vector2,b: Vector2,width: float,tint: Color,flip: float,pose: Transform2D) -> void:
	var local: Vector2 = END[i]-BASE[i]
	var factor := Vector2(a.distance_to(b)/local.length(),width*flip/BONE[i].size.y)
	var angle := (b-a).angle()-(local*factor).angle()
	c.draw_set_transform_matrix(pose*Transform2D(angle,factor,0.,a))
	c.draw_texture_rect_region(limbs,Rect2(-BASE[i],BONE[i].size),BONE[i],tint)

	if i==3:
		# Tapered amber edge follows the painted curve in atlas coordinates.
		var edge := PackedVector2Array([Vector2(381,23),Vector2(522,33),Vector2(665,54),
			Vector2(793,87),Vector2(869,120),Vector2(912,163),Vector2(859,132),
			Vector2(785,106),Vector2(660,81),Vector2(520,65),Vector2(362,59)])
		c.draw_colored_polygon(edge,Color(1.,.61,.18,.94)*tint)

static func piece(c,region: Rect2,at: Vector2,size: Vector2,angle: float,tint: Color,pose := Transform2D.IDENTITY) -> void:
	c.draw_set_transform_matrix(pose*Transform2D(angle,Vector2(signf(size.x),1),0.,at))
	c.draw_texture_rect_region(body,Rect2(-size.abs()*.5,size.abs()),region,tint)

static func legs(c,m,p: Vector2,near: bool,tint: Color,pose: Transform2D) -> void:
	var k: float = c.SCALE*m.SIZE
	for j in 4:
		var i := j+(4 if near else 0)
		var side := -1. if j<2 else 1.
		var outer := j==0 or j==3
		var root := p+Vector2((j-1.5)*.084,.055 if near else -.01)*k
		var hip := root+Vector2(side*.12,-.06)*k
		var toe: Vector2 = p+(c.screen(m.feet[i])-p).rotated(m.angle)
		var ankle := toe-Vector2(side*(.13 if outer else .045),.41-.07*m.air-.12*m.crouch)*k
		# Angle the terminal claws along the sweep, then hook them forward.
		var front: bool = side*m.facing>0.
		ankle = ankle.lerp(toe+Vector2(.31*m.facing,-.09)*k,m.sweep)
		if front:
			ankle = ankle.lerp(toe-Vector2(.24*m.facing,.22)*k,m.grasp)
		# Two equal links fold above the hip-ankle chord. The terminal claw
		# stays aligned to the independently planted foot throughout the step.
		var d := ankle-hip
		var length: float = (.64 if outer else .48)*k*(1.-.21*m.crouch)
		var h := sqrt(maxf(0.,length*length-d.length_squared()*.25))
		var normal := d.orthogonal().normalized()*side
		# The inner pair folds toward the camera. Enforce the high knee
		# silhouette when the tip passes under its hip in side projection.
		var pole := Vector2(side*.42,-.91)
		var knee := hip+d*.5+normal.lerp(pole,smoothstep(-.78,-.18,normal.y)).normalized()*h
		knee = knee.lerp(hip+Vector2(-.31*m.facing,-.18 if outer else .03)*k,m.sweep)
		if m.curl>0.:
			knee = knee.lerp(p+Vector2(side*(.72 if outer else .5),-.24-.11*(i%2))*k,m.curl)
			ankle = ankle.lerp(p+Vector2(side*(.58 if outer else .39),.17+.08*(i%2))*k,m.curl)
		var width := k*(1.16 if near else .91)
		var joints := [root,hip,knee,ankle,toe]
		for n in joints.size():
			joints[n] = p+(joints[n]-p).rotated(-m.angle)
		for n in 4:
			bone(c,n,joints[n],joints[n+1],[.158,.157,.126,.118][n]*width,tint,side,pose)
	c.draw_set_transform(Vector2.ZERO)

static func draw(c,net,remains := false) -> void:
	if not body:
		body = ivory(preload("res://arcade/concordia/amber.png"),true)
		coal = charcoal(body.diffuse_texture)
		limbs = ivory(preload("res://arcade/concordia/legs.png"),false)
	var m = net.mother
	var k: float = c.SCALE
	var t: float = c.s.time
	var sign_x := -1. if m.facing<0. else 1.
	var p: Vector2 = c.screen(m.pos+m.body_offset(t))
	if m.hp>0 or remains:
		k *= m.SIZE
		if m.on_route or (m.phase==m.Phase.LEAP and absf(m.launch_angle)>.01):
			for i in 2:
				if not m.thread[i]:
					continue
				var x: float = m.route.position.x if i==0 else m.route.end.x
				var top: Vector2 = c.screen(Vector2(x,m.roof))
				var base: Vector2 = c.screen(Vector2(x,m.floor_y))
				var pull: float = smoothstep(0.,1.,1.-absf(x-m.pos.x)*.65)
				var mid := top.lerp(base,.5)+Vector2(k*.055*pull*sin(24.*t),0)
				c.draw_polyline(PackedVector2Array([top,mid,base]),Color(1.,.79,.44,.55*pull),1.35,true)
		var tint := Color.WHITE.lerp(Color(1.7,.35,.32),1.-smoothstep(0.,.21,t-m.hit_time))
		if m.hp==0:
			tint = tint.lerp(Color("615d72"),m.charred)
		# Flatten the shadow against the supporting rock, never on a silk line.
		for foot: Vector2 in m.feet:
			var normal := Vector2(0,1).rotated(m.angle)
			if c.s.world.solid(foot-normal*.012) and not c.s.world.solid(foot+normal*.012):
				c.draw_set_transform(c.screen(foot),-m.angle,Vector2(1.,.26))
				c.draw_circle(Vector2.ZERO,k*.088,Color(.085,.04,.055,.52*tint.a),true,-1.,true)
		c.draw_set_transform(Vector2.ZERO)
		# Compress the assembled silhouette in screen Y about the ground line.
		var ground_y: float = c.screen(m.pos-Vector2(0,.29)).y
		var pose := Transform2D(Vector2.RIGHT,Vector2(0,m.shell_scale),Vector2(0,ground_y*(1.-m.shell_scale)))
		legs(c,m,p,false,tint*Color(.58,.52,.65),pose)
		var egg: Vector2 = p+(m.abdomen(t)*Vector2(1,-1)).rotated(-m.angle)*c.SCALE
		var size: float = k*(1.055+.022*sin(t*4.)*(1.-m.curl)+.06*m.crouch)
		c.halo(pose*egg,size*1.52*m.shell_scale,Color(1.,.51,.05,(.26+.54*m.crouch)*tint.a*(1.-m.charred)))
		piece(c,ABDOMEN,egg,Vector2(sign_x,1.)*size,sign_x*(m.tilt-.13*m.crouch)+.17*m.sway-m.angle,tint,pose)
		if m.charred>0.:
			# The base sprite remains opaque underneath the ash.
			c.draw_texture_rect(coal,Rect2(-size*.5,-size*.5,size,size),false,Color(Color.WHITE,m.charred))
		var head := p+Vector2((.23+.14*m.bite+.09*m.squeeze)*m.facing,-.045+.08*m.bite-.12*m.squeeze).rotated(-m.angle)*k
		piece(c,HEAD,head,Vector2(.86*sign_x,.54)*k,sign_x*(.18+m.tilt+.19*m.crouch+.19*m.bite)-m.angle,tint,pose)
		legs(c,m,p,true,tint,pose)
		if m.hp>0 and t-m.hit_time<5.:
			var below: bool = m.roof-m.pos.y<1.1
			c._health_ticks(p+Vector2(0,k*(1.12 if below else -1.03)),m.HP,m.hp,smoothstep(0.,.25,5.-t+m.hit_time))
	if remains:
		return
	k = c.SCALE
	if net.held and m.wrap>.01:
		var turn: float = net.bundle_rotation()
		var center: Vector2 = c.s.pos+net.bundle_offset()
		var hero: Vector2 = c.screen(center)+Vector2(0,.21*k).rotated(turn)
		c.draw_set_transform(Vector2.ZERO)
		var contact: float = m.wrap*(1.-smoothstep(.7,1.14,center.y-m.floor_y))
		if contact>0.:
			var ground: Vector2 = c.screen(Vector2(center.x,m.floor_y))
			ground.x -= sin(turn)*k*.69
			c.draw_set_transform(ground,0.,Vector2(1.,.17))
			for j in 3:
				c.draw_circle(Vector2.ZERO,k*(.29-.07*j),Color(.06,.03,.02,.26*contact),true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
		var tension := 1.-smoothstep(.0,.45,m.hoist)
		if m.phase==m.Phase.RETURN or m.phase==m.Phase.FEED:
			for side in [-1,1]:
				var anchor: Vector2 = c.screen(net.rim(0 if side>0 else 2,net.center(t)))
				var end := hero+Vector2(side*.24,-.24)*k
				c.draw_line(anchor,anchor.lerp(end,m.anchor_reach),Color(.99,.84,.59,.9),k*.021,true)
		for i in 3:
			var jaw: Vector2 = p+Vector2((.58+.09*m.squeeze)*m.facing,.14+.045*i-.12*m.squeeze).rotated(-m.angle)*k*m.SIZE
			var tie := hero+Vector2(0,(i-1)*.27*m.wrap).rotated(turn)*k
			var bend: Vector2 = jaw.lerp(tie,.54)+Vector2(0,.034*k*(i+1)*(1.-m.tension))
			var silk := Color(1.,.85,.61,tension*m.wrap*.92)
			c.draw_polyline(PackedVector2Array([jaw,bend,tie]),silk,k*.019,true)
		piece(c,COCOON,hero,Vector2(.75,.99*m.wrap)*k,turn,Color(1,1,1,m.wrap))
	for j in m.brood.size():
		if not m.brood[j].is_finite():
			continue
		var kid: Vector2 = c.screen(m.brood[j])
		var u := smoothstep(j*.12,j*.12+.26,m.age) if net.held else 1.-smoothstep(.75,1.1,m.retreat_age)
		var goal: Vector2 = c.screen(c.s.pos if net.held else net.rays[m.PORTS[j]])
		if m.hp==0:
			u = m.child_scale(j)
			if m.age<m.FEAST_END:
				goal = c.screen(m.pos-Vector2(0,.29*(1.-m.shell_scale)))
		if u>0.:
			piece(c,BABY,kid,Vector2(.455,.377)*k*u,(goal-kid).angle()+.12*sin(t*28.+j*4.),Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)
