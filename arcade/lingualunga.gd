extends RefCounted

const NAME := "Lingualunga"
const HALF := Vector2(.46,.36)
const REACH := 4.5
const CHARGE := .60
const OPEN_TIME := .05
const LOST_TIME := .18
const LOAD := .105
const REEL_TIME := .145
const Storm = preload("res://arcade/duna_storm.gd")
enum State { REST, CROUCH, HOP, FALL, INFLATE, STRIKE, PULL, REEL, RECOVER, DEAD }

var center: Vector2
var facing := -1.
var state := State.REST
var age := 0.
var health := 3.0
var flash := 0.
var attack := false
var escaping := false
var tracking := false
var lost := 0.
var last_seen_x := 0.
var span := 0.
var apex := 0.
var duration := .31
var cover := 1.
var since_landing := 1.

var velocity := Vector2.ZERO
var tongue := 0.
var reach := 0.
var cooldown := 0.
var rng := RandomNumberGenerator.new()
var wait := 1.

func _init(feet: Vector2) -> void:
	center = feet+Vector2(0,HALF.y)
	rng.seed = hash(feet)
	wait = rng.randf_range(.65,1.5)

func buried() -> float:
	return smoothstep(0.,1.,cover)

func enter(next: State) -> void:
	state = next
	age = 0.

func hit(h,s,bomb := false) -> void:
	if health<=0:
		return
	var protected := buried()>=.5
	var damage := 3. if bomb else 1.
	health = maxf(0.,health-damage*(.5 if protected else 1.))
	s.album.record("lingualunga",s.world.planet)
	flash = .14
	if health==0:
		h.gone = true
		tongue = 0.
		enter(State.DEAD)
	elif cover>0. and state==State.REST:
		var delta: Vector2 = s.pos-center
		tracking = delta.length()<=REACH+1. and s.world.clear_path(center,s.pos)
		attack = tracking
		escaping = not tracking
		lost = 0.
		last_seen_x = s.pos.x
		facing = -1. if delta.x<0. else 1.
		if escaping:
			facing *= -1.
		enter(State.CROUCH)
	elif not escaping and state!=State.CROUCH:
		if tongue>0.:
			retract()
		elif state not in [State.HOP,State.FALL]:
			enter(State.RECOVER)

func retract() -> void:
	reach = tongue
	enter(State.REEL)

func _gust(s, x: float) -> bool:
	if not s.sandstorm or Storm.force(s.time)<.06:
		return false
	var body := Rect2(Vector2(x,s.pos.y)-s.HALF,s.HALF*2.)
	for jet in s.sandstorm.jets:
		if jet.area.intersects(body):
			for i in ceili(jet.width+jet.offset):
				if jet.strip(i,Storm.front(s.time)).intersects(body):
					return true
	return false

func _arc(u: float) -> Vector2:
	# Fast launch and a little braking before the feet touch down.
	return Vector2(facing*span*lerpf(u,smoothstep(0.,1.,u),.32),4.*apex*u*(1.-u))

func _clear_arc(world) -> bool:
	var landing := center+_arc(1.)
	if not world.solid(landing-Vector2(0,HALF.y+.04)):
		return false
	for i in range(1,25):
		if world.blocked(center+_arc(i/24.),HALF):
			return false
	return true

func _jump(s) -> void:
	var desired := clampf(absf(s.pos.x-center.x)-1.12,0.,1.35) if attack else 1.08
	if escaping:
		desired = 3.8
	var found := false
	span = desired
	while span>.1:
		apex = .94 if escaping else (.50 if attack else .23)
		if _clear_arc(s.world):
			found = true
			break
		apex = .19
		if _clear_arc(s.world):
			found = true
			break
		span -= .25
	if not found:
		span = 0.
		if not attack and not escaping:
			facing *= -1.
			_land()
			return
		apex = .19
	duration = .39 if escaping else (.31 if attack else .205)
	enter(State.HOP)

func _land() -> void:
	if state in [State.HOP,State.FALL]:
		since_landing = 0.
	velocity = Vector2.ZERO
	if escaping:
		escaping = false
		cooldown = .32
		enter(State.REST)
	elif attack and state==State.HOP:
		enter(State.INFLATE)
	else:
		enter(State.REST)

func _hop(world,dt: float) -> void:
	var u := minf(1.,age/duration)
	var motion := _arc(u)-_arc(maxf(0.,(age-dt)/duration))
	velocity = motion/dt
	var target := center+motion
	center = world.slide(center,motion,HALF)
	if center.distance_squared_to(target)>.000001 or u>=1.:
		if world.blocked(center-Vector2(0,.005),HALF):
			_land()
		else:
			velocity = Vector2.ZERO
			enter(State.FALL)

# A brief occlusion during a jump should not trigger a retreat. Use the
# last visible position, never the player's location behind a wall.
func _watch(s,delta: Vector2,dt: float) -> void:
	if escaping or s.hearts<=0.:
		return
	var radius := REACH+(1.8 if tracking else 1.)
	if delta.length_squared()<=radius*radius and s.world.clear_path(center,s.pos):
		tracking = true
		last_seen_x = s.pos.x
		lost = 0.
	elif tracking:
		lost += dt
		if lost>=LOST_TIME and state not in [State.HOP,State.FALL,State.REEL,State.PULL]:
			if tongue>0.:
				retract()
				return
			tracking = false
			attack = false
			escaping = true
			facing = 1. if last_seen_x<center.x else -1.
			enter(State.CROUCH)

func step(h,s,dt: float) -> void:
	age += dt
	since_landing += dt
	flash = maxf(0.,flash-dt)
	cooldown = maxf(0.,cooldown-dt)
	var hide := state==State.REST and not tracking and (age>.09 or cover>=1.)
	cover = move_toward(cover,1. if hide else 0.,dt/(.24 if hide else LOAD))
	if state==State.DEAD:
		return
	var world = s.world
	var delta: Vector2 = s.pos-center
	var gap := delta.x*facing
	if state not in [State.HOP,State.FALL] and not world.blocked(center-Vector2(0,.01),HALF):
		tongue = 0.
		velocity = Vector2.ZERO
		enter(State.FALL)
	_watch(s,delta,dt)
	match state:
		State.REST:
			attack = tracking and lost==0. and cooldown<=0. and s.hearts>0. and absf(delta.x)<REACH+1. and absf(delta.y)<.8
			if attack or (tracking and age>=wait):
				if attack:
					facing = -1. if delta.x<0. else 1.
				elif rng.randf()<.28:
					facing *= -1.
				wait = rng.randf_range(.5,1.07)
				enter(State.CROUCH)
		State.CROUCH:
			if age>=LOAD:
				_jump(s)
		State.HOP:
			_hop(world,dt)
		State.FALL:
			velocity.y -= 20.*dt
			center = world.slide(center,Vector2(velocity.x*dt,0),HALF)
			var dy := velocity.y*dt
			var before := center.y
			center = world.slide(center,Vector2(0,dy),HALF)
			if dy>0. and center.y<before+dy-.001:
				velocity.y = 0.
			elif dy<0. and world.blocked(center-Vector2(0,.005),HALF):
				_land()
		State.INFLATE:
			if age>=CHARGE:
				enter(State.STRIKE)
		State.STRIKE:
			if age<OPEN_TIME:
				return
			var limit: float = world.reach(center,Vector2(facing,0),REACH)
			tongue = minf(limit,REACH*(1.-pow(1.-minf(1.,(age-OPEN_TIME)/.16),2.)))
			if gap>=0. and gap<=tongue+s.HALF.x and absf(delta.y)<=s.HALF.y+.04 and world.clear_path(center,s.pos) and s.hearts>0. and s.invulnerable<=0.:
				tongue = gap
				enter(State.PULL)
			elif tongue>=limit-.001:
				retract()
		State.PULL:
			if gap<0. or gap>REACH+.4 or absf(delta.y)>s.HALF.y+.06 or age>1.5 or not world.clear_path(center,s.pos) or _gust(s,s.pos.x):
				retract()
				return
			tongue = gap
			if gap<=.71:
				s._hurt(.5,Vector2(facing*4.,3.),NAME)
				retract()
				return
			var pull := -facing*minf(gap-.65,dt*lerpf(3.,7.,smoothstep(0.,.35,age)))
			var target: Vector2 = world.slide(s.pos,Vector2(pull,0.),s.HALF)
			if _gust(s,target.x) or absf(target.x-s.pos.x)<.001:
				retract()
				return
			s.climbing = false
			s.vel.x = 0.
			s.pos = target
		State.REEL:
			tongue = reach*(1.-smoothstep(0.,REEL_TIME,age))
			if age>=REEL_TIME:
				enter(State.RECOVER)
		State.RECOVER:
			if age>=.29:
				cooldown = .9
				enter(State.REST)
