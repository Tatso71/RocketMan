extends Node2D
# World-space billboard layer. Drawn with the same orthographic projection
# as the actor rig so the small effects stay sharp at any window size.
const Rush = preload("res://arcade/rush.gd")
const SCALE := 720.0/12.6
const CENTER := Vector2(640,360)
const FLIP := Vector2(1,-1)
const MINT := Color("58fff4")
const HONEY := Color("ffbf30")
var center := Vector2.ZERO
var s: Rush
var specks: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var glow: GradientTexture2D
var trail := PackedVector2Array()

# ANGLE uploads a separate mesh for each draw_colored_polygon. Small fans
# and quads share the 2D batch instead, even during large chain reactions.
func fill_shape(vertices: PackedVector2Array, tint: Color) -> void:
	var colors := PackedColorArray([tint])
	if vertices.size() <= 4:
		draw_primitive(vertices,colors,[])
		return
	var origin := Vector2.ZERO
	for v in vertices:
		origin += v
	origin /= vertices.size()
	var prev := vertices[-1]
	for v in vertices:
		draw_primitive([origin,prev,v],colors,[])
		prev = v

func segment(a: Vector2, b: Vector2, tint: Color, width: float) -> void:
	var n := a.direction_to(b).orthogonal()*(width*0.5)
	draw_primitive([a+n,b+n,b-n,a-n],[tint],[])

func stroke(points: PackedVector2Array, tint: Color, width: float) -> void:
	for i in range(1,points.size()):
		segment(points[i-1],points[i],tint,width)

func stroke_arc(p: Vector2, r: float, a: float, b: float, n: int, tint: Color, width: float) -> void:
	var prev := Vector2.from_angle(a)
	var outer := r+width*0.5
	var inner := r-width*0.5
	for i in range(1,n+1):
		var v := Vector2.from_angle(lerpf(a,b,float(i)/n))
		draw_primitive([p+prev*outer,p+v*outer,p+v*inner,p+prev*inner],[tint],[])
		prev = v

func disc(p: Vector2, r: float, tint: Color) -> void:
	var n := clampi(ceili(r*1.35),12,48)
	var prev := Vector2.RIGHT*r
	for i in range(1,n+1):
		var v := Vector2.from_angle(TAU*i/n)*r
		draw_primitive([p,p+prev,p+v],[tint],[])
		prev = v

func _ready() -> void:
	glow = GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1,.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,0.24,0.56,1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.72),Color(1,1,1,.19),Color(1,1,1,0)])

func screen(p: Vector2) -> Vector2:
	return CENTER+(p-center)*FLIP*SCALE

func halo(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow, Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false,color)

func sparkle(p: Vector2, r: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in 8:
		shape.append(p+Vector2.from_angle(i*PI/4)*r*(0.24 if i%2 else 1.0))
	fill_shape(shape,color)

func jewel(p: Vector2, r: float, gold: bool, spin: float) -> void:
	var tint := HONEY if gold else Color("50e2ff")
	halo(p,r*2.2,Color(tint,0.4))
	var x := r * (0.63+0.29*absf(sin(spin)))
	var a := p+Vector2(0,-r)
	var b := p+Vector2(x,-r*.35)
	var c := p+Vector2(x*.84,r*.42)
	var d := p+Vector2(0,r)
	var e := p+Vector2(-x*.87,r*.4)
	var f := p+Vector2(-x,-r*.34)
	var mid := p+Vector2(x*sin(spin)*0.46,-r*.16)
	fill_shape([a,b,c,d,e,f],Color("008ced"))
	fill_shape([a,b,mid,f],tint)
	fill_shape([a,mid,f],Color.WHITE)
	fill_shape([f,mid,d,e],Color("07d8ff"))
	fill_shape([b,c,d,mid],Color("0752c9"))
	fill_shape([mid,d,e],Color("84f4ff"))
	stroke([a,b,c,d,e,f,a],Color("d9ffff"),maxf(0.8,r*0.072))

func orb(p: Vector2,r: float, u: float) -> void:
	var tint := Color("ff5385").lerp(HONEY,u)
	halo(p,r*2.45,Color(tint,.52))
	disc(p,r*1.1,Color("221a39"))
	disc(p,r,tint)
	disc(p+Vector2(0,-r*.09),r*.84,Color("54296b"))
	disc(p+Vector2(-.08,-.2)*r,r*.68,Color("893ead"))
	sparkle(p,r*0.83,Color("fff68c"))
	stroke_arc(p,r*.84,3.54,4.76,16,Color.WHITE,r*.13)

func spray(p: Vector2, count: int, color: Color, force: float, size: float, shards: bool) -> void:
	for i in count:
		if specks.size()>=300:
			return
		var v := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(force*.24,force)
		if shards:
			v.y += 2.45
		var life := rng.randf_range(.27,.58)
		specks.append({"p":p,"v":v,"life":life,"total":life,"c":color.lightened(rng.randf()*0.22),"size":size*rng.randf_range(.38,1.22),"shard":shards})

func effect(e: Dictionary) -> void:
	match e.kind:
		"chips":
			spray(e.p,4,Color("b4533b" if e.value==1 else "cf723f"),6.6,10,true)
		"impact","burst","bot","hurt","friend","dash","win":
			var c := [HONEY,Color("ff638d"),Color("ffbe44"),Color("ff6252"),MINT,MINT,HONEY][["impact","burst","bot","hurt","friend","dash","win"].find(e.kind)] as Color
			var rad: float = e.value if e.kind == "burst" else 1.32
			flashes.append({"p":e.p,"r":rad,"u":0.0,"color":c,"speed":2.4 if e.kind=="burst" else 3.65})
			spray(e.p,36 if e.kind=="burst" else 13,c,rad*5.2,10,false)
			if e.kind=="bot":
				spray(e.p,10,Color("a64fb4"),7,11,true)
		"collect":
			spray(e.p,3,MINT,1.9,6,false)
		"land","jump":
			spray(e.p,5,Color("e18e62"),2.6,5,true)

func update_frame(dt: float, camera: Vector2) -> void:
	center = camera
	for i in range(specks.size()-1,-1,-1):
		var a: Dictionary = specks[i]
		a.life -= dt
		if a.life <= 0:
			specks.remove_at(i)
		else:
			a.p += a.v*dt
			a.v.y -= dt*(20 if a.shard else 4)
	for i in range(flashes.size()-1,-1,-1):
		var a: Dictionary = flashes[i]
		a.u += dt*a.speed
		if a.u>=1:
			flashes.remove_at(i)
	if dt>0:
		if s.boost>0 or s.thrust:
			trail.append(s.pos - Vector2(s.facing*.5,0.16))
		elif trail.size()>0:
			trail.remove_at(0)
		if trail.size()>10:
			trail.remove_at(0)
	queue_redraw()

# Short-lived forks jitter at a fixed rate independent of the frame rate.
func bolt(a: Vector2, b: Vector2, strength: float, seed_value: int, branches := true) -> void:
	var total := a.distance_to(b)
	if total < 3.0:
		return
	var count := clampi(ceili(total/13),3,38)
	var normal := a.direction_to(b).orthogonal()
	var path := PackedVector2Array([a])
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var glow_width := 13.0*strength
	var amplitude := minf(11,total*.09)*strength
	for i in range(1,count):
		var u := float(i)/count
		var point := a.lerp(b,u)+normal*random.randf_range(-amplitude,amplitude)
		path.append(point)
		if branches and i%5==2:
			var tip := point+a.direction_to(b)*random.randf_range(14,39)+normal*random.randf_range(-40,40)
			bolt(point,tip,.45,seed_value+i,false)
	path.append(b)
	stroke(path,Color("7134fc78"),glow_width*1.65)
	stroke(path,Color("009affca"),glow_width*.88)
	stroke(path,Color("4fffff"),glow_width*.42)
	stroke(path,Color.WHITE,maxf(.92,strength*2.7))

func electric_arc() -> void:
	var start := screen(s.pos+s.aim*Rush.TIP)
	var end := screen(s.endpoint)
	var phase := floori(s.time*31.0)
	var intensity := .77+.23*sin(s.time*56)
	halo(start,34*intensity,Color("20faffb8"))
	sparkle(start,12*intensity,Color.WHITE)
	bolt(start,end,s.charge,phase)
	if s.fork_time>0.0:
		bolt(end,screen(s.fork),.8,phase+53)
	halo(end,44*intensity,Color("0ab6ffde"))
	sparkle(end,15+4*sin(phase),Color("aeffff"))
	sparkle(end,8,Color.WHITE)
	for j in 8:
		var u := fposmod(s.time*4.6+.175*j,1.0)
		var n := Vector2.from_angle(2.4*j+s.time*3)
		segment(end+n*(8+u*19),end+n*(11+u*28),Color(MINT,1-u),2.6)

func _draw() -> void:
	if not s:
		return
	for i in range(1,trail.size()):
		segment(screen(trail[i-1]),screen(trail[i]),Color(MINT,.06*i),1.85*i)
	for f: Dictionary in s.friends:
		if s.joined.has(f.kind):
			continue
		var p := screen(f.p)
		if f.kind=="luccivola":
			halo(p,86+sin(s.time*3)*6,Color("caff633f"))
			for j in 8:
				var phase: float = j*1.44+s.time
				sparkle(p+Vector2(sin(phase*1.4)*54,cos(phase)*40),2+sin(phase),Color("fff569"))
		var y := 52.0+sin(s.time*4)*4
		var tip := p-Vector2(0,y)
		stroke([tip-Vector2(8,5),tip,tip+Vector2(8,-5)],Color("142937"),8)
		stroke([tip-Vector2(8,5),tip,tip+Vector2(8,-5)],Color("ffe678"),4)
	for g: Dictionary in s.loot:
		var p := screen(g.p)
		if p.x< -20 or p.x>1300 or p.y< -20 or p.y>740:
			continue
		var a := s.time*3+float(g.p.x)
		var launch := maxf(0.,1.-g.age/g.launch) if g.has("launch") else 0.
		if launch>0. and not g.v.is_zero_approx():
			segment(p,p-Vector2(g.v.x,-g.v.y)*3.2,Color(.25,.79,1.,.72*launch),3)
			sparkle(p,18*launch,Color(.81,.98,1.,launch))
		if g.has("floor_y"):
			var shade := screen(Vector2(g.p.x,g.floor_y))
			var width := 9.-.55*sin(s.time*3.7+g.phase)
			fill_shape([shade+Vector2(-width,0),shade+Vector2(-4,-1.7),shade+Vector2(4,-1.7),
					shade+Vector2(width,0),shade+Vector2(4,1.7),shade+Vector2(-4,1.7)],Color("0f09296a"))
			var glint := pow(maxf(0.,cos(s.time*3.1+g.phase)),12.)
			if glint>.05:
				sparkle(p+Vector2(-6,-6),6.*glint,Color(.82,1.,1.,glint))
		elif not g.has("launch"):
			p.y += 3*sin(a)
		jewel(p,(10 if g.value==1 else 12)+launch*4,g.value>1,a+launch*8)
	for b: Vector2 in s.placed:
		var p := screen(b)
		var pulse := .5+.5*sin(s.time*8.0+b.x)
		orb(p,16+2*pulse,pulse)
		stroke_arc(p,21+4*pulse,0,TAU,32,Color("ffa7e3a8"),1.8)
	if s.charge>0.0:
		electric_arc()
	for a: Dictionary in flashes:
		var p := screen(a.p)
		var u: float = a.u
		var r := float(a.r)*SCALE*(1.0-pow(1.0-u,3))
		halo(p, maxf(2,r*1.32),Color(a.color,(1-u)*0.63))
		stroke_arc(p,r,0,TAU,56,Color(a.color,1-u),8*(1-u))
		if u < .62:
			for i in 10:
				var n := Vector2.from_angle(TAU*i/10.0+0.3)
				var w := n.orthogonal()*maxf(0.35,r*.085)
				var base := p+n*r*.34
				fill_shape([base-w,base+n*r*(.74 if i%2 else .5),base+w],Color(1,.93,.58,1-u))
	for a: Dictionary in specks:
		var r := maxf(.4,float(a.size)*minf(1,a.life*5))
		var p := screen(a.p)
		if a.shard:
			var v := Vector2.from_angle(a.life*12)*r
			var w := v.orthogonal()*.73
			fill_shape([p-v,p+w,p+v,p-w],a.c)
			fill_shape([p-v,p+w,p+v],a.c.darkened(.38))
		else:
			sparkle(p,r,a.c)
