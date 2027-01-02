extends RefCounted

const ITEM := "spider_slime"
const COUNT := 20
const GAS := 2.2
const Flea = preload("res://arcade/hotel_flea.gd")
const UP := Vector2(0,1)

class Spider extends Flea:
	const STEP_LENGTH := .32
	var shell_tint: Color
	var velocity: Vector2
	var cooldown: float
	var phase: float
	var jumping := true
	var windup := 0.
	var impulse := Vector2.ZERO
	var dead := false

	func _init(p: Vector2,i: int) -> void:
		super(p)
		rng.seed = hash([p,i])
		# Five neutral values, four subtle variations each. Keep movement RNG untouched.
		var shade := 1. - .70*(.14*(i%5) + .013*floori(i/5.))
		shell_tint = Color(shade,shade,shade)
		phase = i*2.39996
		stride = phase
		velocity = Vector2.from_angle(phase)*rng.randf_range(2.,5.)
		cooldown = .35+i*.066

	func jump(v: Vector2) -> void:
		jumping = true
		velocity = v
		windup = 0.
		normal = Vector2.ZERO

	# At a convex corner only the edge of the collision box may touch rock.
	# Move along the exposed face until the body clears the lip of the shaft.
	func clear_corner(world,delta: Vector2) -> void:
		var corner := center.round()
		for tangent: Vector2 in [Vector2.RIGHT,UP]:
			var across := tangent.orthogonal()
			if not world.blocked(center+across*delta.dot(across),HALF):
				continue
			var edge := HALF.dot(tangent)+.001
			var offset := (center-corner).dot(tangent)
			if absf(offset)>edge or is_zero_approx(offset):
				continue
			var shift := tangent*(signf(offset)*edge-offset)
			var next := center+shift
			if not world.blocked(next,HALF) and not world.blocked(next+across*delta.dot(across),HALF):
				center = next
				velocity = across*velocity.dot(across)
				return
		# A map boundary or a closed notch has no free tangent.
		velocity = -velocity.limit_length(4.)

	func move(s,dt: float) -> void:
		cooldown -= dt
		var goal: Vector2 = s.pos-center
		var hunt: bool = s.belt.cloak<=0. and goal.length_squared()<81. and s.world.clear_path(center,s.pos)
		if jumping:
			velocity.y = maxf(-14.,velocity.y-16.*dt)
			var delta := velocity*dt
			var next := center+delta
			center = s.world.slide(center,delta,HALF)
			if not center.is_equal_approx(next):
				settle(s.world)
				jumping = normal==Vector2.ZERO
				if jumping:
					clear_corner(s.world,delta)
				else:
					cooldown = maxf(cooldown,rng.randf_range(.27,.91))
			return
		if windup>0.:
			windup -= dt
			if windup<=0.:
				jump(impulse)
			return
		var tangent := normal.orthogonal()
		var pursuit := goal if hunt else home-center
		var along := tangent.dot(pursuit)
		if (hunt or pursuit.length()>FREE_RADIUS) and absf(along)>.22:
			heading = tangent*signf(along)
		if cooldown<=0. and (hunt or center.distance_to(home)>FREE_RADIUS or rng.randf()<dt*.55):
			# Ballistic leap, aimed once before the legs compress.
			var duration := rng.randf_range(.42,.72)
			var target := goal if hunt else heading*rng.randf_range(1.,3.)
			target += Vector2(rng.randf_range(-.42,.42),-.22)
			impulse = (target/duration+UP*8.*duration).limit_length(10.)
			impulse += normal*maxf(0.,2.-normal.dot(impulse))
			windup = .13
			return
		var travel := dt*(2.15 if hunt else .83)*(.88+.21*sin(phase+s.time*9.))
		stride = fposmod(stride+travel*TAU/STEP_LENGTH,TAU)
		if not crawl_surface(s.world,center+heading*travel):
			jump(heading)

var anchor: Vector2
var pos: Vector2
var hp := 3
var angle := 0.
var spin := 0.
var age := 0.
var gas_hit := false
var spiders: Array[Spider] = []

static func valid(w,c: Vector2i) -> bool:
	return w.planet=="Concordia" and w.cells.has(c+Vector2i.DOWN) and not w.cells.has(c) and not w.cells.has(c+Vector2i.UP) and not w.rung(c) and not w.rung(c+Vector2i.UP)

func _init(c: Vector2i) -> void:
	anchor = Vector2(c)+Vector2(.5,1.)
	pos = anchor-UP*1.23

func hit(s,dir: Vector2) -> void:
	if hp<=0:
		return
	hp -= 1
	spin = (1. if dir.x>=0. else -1.)*(2.1 if hp==2 else 3.2)
	if hp==0:
		age = 0.
		s.world.silk_supports.erase(Vector2i(anchor.floor()))
		s.drop(pos,1,ITEM)
		for i in COUNT:
			spiders.append(Spider.new(pos,i))

func gas_radius() -> float:
	return 1.68*smoothstep(0.,.46,age)

func step(s,dt: float) -> void:
	age += dt
	if hp>0:
		var rest := .012*sin(age*1.42+anchor.x)
		spin += ((rest-angle)*30.-spin*2.35)*dt
		angle = clampf(angle+spin*dt,-.62,.62)
		var next := anchor-UP.rotated(angle)*1.23
		if s.world.blocked(next,Vector2(.36,.43)):
			spin *= -.4
			angle = UP.angle_to(anchor-pos)
		else:
			pos = next
		return
	if age<GAS and not gas_hit and s.hearts>0 and s.invulnerable<=0. and pos.distance_to(s.pos)<gas_radius() and s.world.clear_path(pos,s.pos):
		gas_hit = true
		s.lose_hearts(1.,"Gas urticante")
		s.spider_safe = s.time+.7
	for bug in spiders:
		if bug.dead or bug.center.distance_squared_to(s.pos)>625.:
			continue
		bug.move(s,dt)
		if age<.5 or s.time<s.spider_safe or s.invulnerable>0. or s.hearts<=0 or s.belt.cloak>0.:
			continue
		var gap: Vector2 = (bug.center-s.pos).abs()
		if gap.x<s.HALF.x+.13 and gap.y<s.HALF.y+.13 and s.world.clear_path(bug.center,s.pos):
			s.lose_hearts(.125,"Ragnetti bianchi")
			s.spider_safe = s.time+.7
			bug.jump(Vector2(3.2 if bug.center.x>s.pos.x else -3.2,4.))
