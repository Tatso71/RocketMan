extends RefCounted

const Regen = preload("res://arcade/regeneration.gd")
const NAME := "Soffialia"
const HEARTS := 5
const CHARGE := .6
const LIFE := 2.45
const RANGE := 3.65
const HEIGHT := .68
enum Phase { REST, CHARGE_UP, BLOW, TIRED, RETURN }
var phase := Phase.REST
var body := {"wounds":0., "heal":0.}
var age := 0.
var side := 1.
var home: Vector2
var center: Vector2
var source: Vector2
var wind := 1.
var cloud := LIFE
var width := 0.
var tick_left := 0.
var dead := false

const HALF := Vector2(.35,.38)
static var bark: Image
var rng := RandomNumberGenerator.new()
var angle := 0.
var rest_angle := 0.
var landing_angle := 0.
var from: Vector2
var destination: Vector2
var bend: Vector2
var duration := 0.
var dart := Vector2.ZERO
var wing_phase := 0.
var start_angle := 0.

# Match the mirrored, warped wall projection in sandstone.gdshader.
static func on_bark(p: Vector2) -> bool:
	if not bark:
		bark = preload("res://arcade/rock/viridia_roots.png").get_image()
		if bark.is_compressed():
			bark.decompress()
	var u := pingpong(p.x/21.+.43+.049*sin(.56*p.y+.15*p.x),1.)
	var v := pingpong(p.y/-10.5+.11+.065*sin(.46*p.x+.21*p.y),1.)
	var c := bark.get_pixel(roundi(u*(bark.get_width()-1)),roundi(v*(bark.get_height()-1)))
	return c.r>.28 and c.r>1.25*c.g and c.g>1.6*c.b

static func perch(w,p: Vector2) -> Vector2:
	for ring in 11:
		for i in maxi(1,ring*8):
			var q := p+Vector2.from_angle(TAU*i/maxi(1,ring*8))*.22*ring
			if not w.blocked(q,HALF) and w.clear_path(p,q) and on_bark(q):
				return q
	return Vector2.INF

func settle(w,seed_value: int) -> void:
	rng.seed = seed_value
	var q := perch(w,home)
	if q.is_finite():
		home = q
	center = home
	destination = home
	rest_angle = rng.randf_range(-.65,.65)
	wing_phase = rng.randf_range(0.,TAU)
	angle = rest_angle

func _curve(u: float) -> Vector2:
	return from.lerp(destination,u)+(bend+dart*sin(PI*5.*u))*sin(PI*u)

func _route(w,q: Vector2,arc: Vector2) -> bool:
	if w.blocked(q,HALF) or not w.clear_path(center,q):
		return false
	from = center
	destination = q
	bend = arc
	dart = Vector2.ZERO
	var samples := maxi(5,ceili((center.distance_to(q)+arc.length()*PI)*6.))
	for i in range(1,samples):
		if w.blocked(_curve(float(i)/samples),HALF):
			return false
	return true

func _next_perch(s) -> void:
	var w = s.world
	var base := rng.randf_range(0.,TAU)
	var best := -INF
	var chosen := Vector2.INF
	var arc := Vector2.ZERO
	for i in 80:
		var q := center+Vector2.from_angle(base+i*2.39996)*rng.randf_range(1.7,5.4)
		if q.distance_to(home)<1.7 or not on_bark(q):
			continue
		var score := minf(3.6,q.distance_to(home))
		if not on_bark(home.lerp(q,.5)):
			score += 3.
		if q.distance_to(s.pos)>3.2:
			score += 1.
		if score<=best:
			continue
		var occupied := false
		for other in s.hazards:
			if other.moth and other.moth!=self and not other.gone and other.moth.destination.distance_to(q)<1.:
				occupied = true
				break
		if occupied:
			continue
		var sweep := center.direction_to(q).orthogonal()*.58
		if _route(w,q,sweep) or _route(w,q,-sweep) or _route(w,q,Vector2.ZERO):
			best = score
			chosen = q
			arc = bend
	if not chosen.is_finite():
		# A confined pocket can have just one accessible root.
		chosen = home
		if not (_route(w,home,Vector2(0,.35)) or _route(w,home,Vector2.ZERO)):
			chosen = center
		else:
			arc = bend
	from = center
	destination = chosen
	bend = arc
	# Keep the entire zigzag clear, including the turns between bursts.
	dart = center.direction_to(chosen).orthogonal()*rng.randf_range(.26,.46)
	for i in range(1,81):
		if w.blocked(_curve(i/81.),HALF):
			dart = Vector2.ZERO
			break
	landing_angle = rng.randf_range(.17,.65)*(-1. if rest_angle>0. else 1.)
	# Preserve the full lifetime of the last cloud even on immediate reactivation.
	duration = maxf(LIFE-CHARGE+.04,center.distance_to(chosen)/3.2)
	age = 0.
	phase = Phase.BLOW

func _init(origin: Vector2) -> void:
	home = origin
	destination = home
	center = home

func prepare(aim: Vector2,w) -> void:
	start_angle = angle
	side = -1. if aim.x<center.x else 1.
	var launch := center+Vector2(side*.55,clampf(aim.y-center.y+.15,-1.25,.84))
	if not _route(w,launch,Vector2(0,.32)) and not _route(w,launch,Vector2.ZERO):
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.ZERO]:
			if _route(w,center+dir*.55,Vector2.ZERO):
				break
	phase = Phase.CHARGE_UP
	age = 0.

func hit(h,s) -> void:
	if dead:
		return
	if Regen.wound(body,HEARTS):
		dead = true
		h.gone = true
		age = 0.
		s.album.record("soffialia",s.world.planet)
		s.drop(center,1,"fairy_wing_piece")
	elif phase==Phase.REST:
		prepare(s.pos,s.world)

func _pollen(s,dt: float) -> void:
	if cloud>=LIFE:
		return
	cloud += dt
	tick_left = maxf(0.,tick_left-dt)
	var front := RANGE*(1.-pow(1.-minf(1.,cloud/.72),2.))
	width = s.world.reach(source,Vector2(wind,0),front)
	var delta: Vector2 = s.pos-source
	if cloud<LIFE and tick_left<=0. and s.hearts>0. and s.invulnerable<=0. and delta.x*wind>=0. and delta.x*wind<=width and absf(delta.y)<=HEIGHT and s.world.clear_path(source,s.pos):
		s.lose_hearts(.5,NAME)
		tick_left = 1.

func step(s,dt: float) -> void:
	age += dt
	_pollen(s,dt)
	if dead:
		return
	Regen.recover(body,dt)
	if phase!=Phase.REST:
		wing_phase = fmod(wing_phase+dt*TAU*(10.5+1.3*sin(age*12.)),TAU)
	var visible: bool = center.distance_to(s.pos)<3.15 and s.world.clear_path(center,s.pos)
	match phase:
		Phase.REST:
			if visible:
				prepare(s.pos,s.world)
		Phase.CHARGE_UP:
			var u := clampf(age/CHARGE,0.,1.)
			center = _curve(u*u*(2.-u))
			angle = lerp_angle(start_angle,side*.32,smoothstep(0.,.75,u))
			if age>=CHARGE:
				source = center
				wind = side
				cloud = 0.
				width = 0.
				_next_perch(s)
		Phase.BLOW,Phase.TIRED,Phase.RETURN:
			var u := minf(1.,age/duration)
			# Five quick surges with a positive glide speed between them.
			var progress := u-.85*sin(10.*PI*u)/(10.*PI)
			var next := _curve(progress+progress*progress*(1.-progress))
			if s.world.blocked(next,HALF):
				_next_perch(s)
				return
			var bank := lerpf(angle,center.direction_to(next).x*.48,1.-exp(-dt*17.))
			center = next
			angle = lerp_angle(bank,landing_angle,smoothstep(.72,1.,u))
			if u>=1.:
				center = destination
				home = center
				rest_angle = landing_angle
				phase = Phase.REST
				age = 0.
			elif u>.72:
				phase = Phase.RETURN
			elif age>.4:
				phase = Phase.TIRED
