extends RefCounted

const NAME := "Scaldino"
const ITEM := "ember_core"
const MAX_HP := 5
const HALF := Vector2(.42,.32)
const RADIUS := 2.
const WARNING := .70
const BURN := 1.65
const COOL := 1.5
enum State { IDLE, FOLLOW, CHARGE, HOT, REST }
var state := State.IDLE
var hp := MAX_HP
var center: Vector2
var velocity := Vector2.ZERO
var trailing := Vector2.ZERO
var age := 0.
var heat := 0.
var memory := 0.
var last_seen: Vector2
var next_burn := 0.
var bar_left := 0.
var flash := 0.
var seed_phase: float

func _init(p: Vector2) -> void:
	center = p
	last_seen = p
	seed_phase = fposmod(p.x*.83+p.y*.47,TAU)

func hit(h,s,damage := 1) -> void:
	if h.gone:
		return
	hp = maxi(0,hp-damage)
	bar_left = 5.
	flash = .22
	if hp>0:
		velocity += s.pos.direction_to(center)*1.6
		return
	h.gone = true
	age = 0.
	s.album.record("scaldino",s.world.planet)
	s.drop(center,1,ITEM)
	s.emit("impact",center)

func _enter(next: State) -> void:
	state = next
	age = 0.

func step(h,s,dt: float) -> void:
	age += dt
	if h.gone:
		return
	bar_left = maxf(0.,bar_left-dt)
	flash = maxf(0.,flash-dt)
	var distance := center.distance_to(s.pos)
	var sees: bool = distance<(6. if state==State.IDLE else 9.) and not s.at_ship() and not s.captor and s.world.clear_path(center,s.pos)
	if sees:
		last_seen = s.pos
		memory = 1.4
	else:
		memory = maxf(0.,memory-dt)
	var t: float = s.time+seed_phase
	var target: Vector2 = last_seen+Vector2(0.,.11+.10*sin(t*3.))
	var speed := 3.6
	var gap := 1.48
	if state==State.IDLE and sees:
		_enter(State.FOLLOW)
	if state==State.FOLLOW:
		if memory<=0.:
			_enter(State.IDLE)
		elif sees and distance<2.65:
			_enter(State.CHARGE)
	if state==State.IDLE:
		target = h.origin+Vector2(.44*sin(t*1.35),.17*sin(t*2.7))
		speed = 1.5
		gap = 0.
	elif state==State.CHARGE:
		heat = smoothstep(0.,WARNING,age)
		speed = 1.7
		if age>=WARNING:
			_enter(State.HOT)
			next_burn = 0.
	elif state==State.HOT:
		speed = 3.15
		if age>=BURN:
			_enter(State.REST)
		elif sees and distance<RADIUS and age>=next_burn:
			if s.invulnerable<=0.:
				s.lose_hearts(.5,NAME)
			next_burn = age+1.
	elif state==State.REST:
		heat = 1.-smoothstep(0.,.85,age)
		speed = .7
		gap = 2.4
		if age>=COOL:
			_enter(State.FOLLOW if memory>0. else State.IDLE)
	var delta := target-center
	var desired := delta.normalized()*clampf((delta.length()-gap)*4.,-speed,speed)
	velocity = velocity.lerp(desired,1.-exp(-7.*dt))
	trailing = trailing.lerp(velocity,1.-exp(-4.5*dt))
	for axis in [0,1]:
		var next := center
		next[axis] += velocity[axis]*dt
		if not s.world.blocked(next,HALF):
			center = next
		else:
			velocity[axis] = 0.
