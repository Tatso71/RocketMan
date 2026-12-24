extends RefCounted

enum State { HIDDEN, ROLL, REBOUND, STRIKE, LAND, RETURN }
const CENTER := Vector2(0,.35)
const HALF := Vector2(.39,.34)
const OPEN_TIME := .17
const REBOUND_TIME := .24
const AIR_TIME := .52
const LAND_TIME := .36
var pause_rng := RandomNumberGenerator.new()
var hesitation := 0.
const AMBUSH_RANGE := 2.35
const REACH := 1.28
const RADIUS := .42
var state := State.HIDDEN
var home: Vector2
var start: Vector2
var direction := 1.
const DIG_TIME := .54
var age := DIG_TIME+.1
var angle := 0.
var flash := 0.
var tucked := false
var ambush := false
const FLASH_TIME := .18
const RIPPLE_TIME := .42
var ripple := 0.
var failed_edge := Vector2.INF
var failed_distance := 0.
var missing_landing := Vector2.INF
var reached := false
var missed := 0.
var span := 0.
var returning := false
var discharged := false

func _init(p: Vector2) -> void:
	home = p

func exposed() -> bool:
	return state==State.LAND or (state==State.STRIKE and opening()>=.5)

func rolling() -> bool:
	return state in [State.ROLL,State.RETURN,State.REBOUND]

func opening() -> float:
	if state==State.STRIKE and tucked:
		return smoothstep(.045,OPEN_TIME,age)
	return 0. if rolling() or state==State.HIDDEN else 1.

func dig_offset() -> float:
	if state!=State.HIDDEN or age>=DIG_TIME:
		return 0.
	var u := age/DIG_TIME
	return .16*direction*sin(TAU*3.*u)*(1.-smoothstep(.2,1.,u))

func sink() -> float:
	return smoothstep(0.,DIG_TIME,age) if state==State.HIDDEN else 0.

func rebound(h,w) -> void:
	if state not in [State.ROLL,State.RETURN]:
		return
	returning = state==State.RETURN
	start = h.origin
	span = 0.
	for i in range(1,13):
		var offset := -direction*.1*i
		if not floor_at(w,start+Vector2(offset,0)):
			break
		span = offset
	enter(State.REBOUND)

func _bounce(h,w) -> void:
	var u := minf(1.,age/REBOUND_TIME)
	var next := start+Vector2(span*u*(2.-u),1.04*u*(1.-u))
	if w.blocked(next+CENTER,HALF):
		next.y = start.y
	if not w.blocked(next+CENTER,HALF):
		angle -= (next.x-h.origin.x)/RADIUS
		h.origin = next
	if u>=1.:
		enter(State.RETURN if returning else State.ROLL)

func enter(next: State) -> void:
	if next==State.LAND:
		# Skipping the next draw after a pause gives one longer stop in three.
		if hesitation==0. and pause_rng.randf()<.5:
			hesitation = pause_rng.randf_range(.25,.4)
		else:
			hesitation = 0.
	state = next
	age = 0.

func floor_at(w,p: Vector2) -> bool:
	return w.solid(p-Vector2(0,.05)) and not w.blocked(p+CENTER,HALF)

func leap(h,w,dx: float,back := false) -> void:
	ambush = state==State.HIDDEN and not back
	tucked = rolling()
	returning = back
	discharged = false
	reached = false
	start = h.origin
	if absf(dx)>.01:
		direction = signf(dx)
	span = direction*minf(absf(dx),1.85)
	if not floor_at(w,start+Vector2(span,0)):
		span = 0.
	enter(State.STRIKE)

func _land(h,s) -> void:
	if not returning and not reached and h.origin.distance_to(s.pos) >= start.distance_to(s.pos)-.1:
		failed_edge = start
		failed_distance = s.pos.distance_to(start+CENTER)
		var landing := start+Vector2(clampf(s.pos.x-start.x,-1.85,1.85),0.)
		missing_landing = Vector2.INF if floor_at(s.world,landing) else landing
	enter(State.RETURN if returning else State.LAND)

func _jump(h,s) -> void:
	var u := minf(1.,age/AIR_TIME)
	var advance := 1.-pow(1.-u,2.7) if tucked or ambush else smoothstep(0.,1.,u)
	var next := start+Vector2(span*advance,3.12*u*(1.-u))
	angle -= (next.x-h.origin.x)/RADIUS
	if s.world.blocked(next+CENTER,HALF):
		_land(h,s)
		return
	h.origin = next
	if not returning and not discharged and u>=.48:
		discharged = true
		flash = FLASH_TIME
		ripple = RIPPLE_TIME
		var burst_center := next+CENTER
		var aim: Vector2 = s.pos-burst_center
		reached = aim.length()<=REACH and s.world.clear_path(burst_center,s.pos)
		if reached and s.invulnerable<=0. and s.hearts>0.:
			var side := signf(aim.x) if absf(aim.x)>.01 else direction
			var supported: bool = s.world.blocked(s.pos-Vector2(0,.04),s.HALF)
			s._hurt(.5,Vector2(side,0.),h.kind)
			if not is_zero_approx(s.vel.x):
				s.start_vine_kick(side,s.pos.x,supported)
	if u>=1.:
		_land(h,s)

func _roll(h,w,dx: float,dt: float) -> void:
	var back := state==State.RETURN
	var left := maxf(0.,absf(dx)-(0. if back else 1.45))
	if left<.01:
		if back:
			home = h.origin
			enter(State.HIDDEN)
		else:
			leap(h,w,dx)
		return
	direction = signf(dx)
	var travel := direction*minf(left,dt*8.6*smoothstep(.04,.18,age))
	var next: Vector2 = h.origin+Vector2(travel,0)
	if floor_at(w,next):
		h.origin = next
		angle -= travel/RADIUS
		if not back and absf(travel)>=left:
			leap(h,w,dx-travel)
	elif not w.solid(next-Vector2(0,.05)) and floor_at(w,h.origin+Vector2(direction*minf(absf(dx),1.85),0)):
		leap(h,w,dx,back)
	elif back:
		home = h.origin
		enter(State.HIDDEN)
	else:
		leap(h,w,dx)

func step(h,s,dt: float) -> void:
	var previous_age := age
	var before := state
	var charged := discharged
	_advance(h,s,dt)
	if h.origin.distance_squared_to(s.pos)>100.:
		return
	if state==State.HIDDEN and previous_age<DIG_TIME:
		for i in 3:
			var beat := DIG_TIME*(i+.25)/3.
			if previous_age<beat and age>=beat:
				s.emit("pod_dig" if i==0 else "pod_gravel",h.origin)
	if before==State.HIDDEN and state==State.STRIKE and not returning:
		s.emit("pod_emerge",h.origin)
	if state!=before:
		match state:
			State.ROLL,State.RETURN: s.emit("pod_roll",h.origin)
			State.STRIKE: s.emit("pod_leap",h.origin)
			State.LAND: s.emit("pod_land",h.origin)
	if discharged and not charged:
		s.emit("pod_shock",h.origin+CENTER)

func _advance(h,s,dt: float) -> void:
	var w = s.world
	age += dt
	ripple = maxf(0.,ripple-dt)
	flash = maxf(0.,flash-dt)
	var delta: Vector2 = s.pos-h.origin-CENTER
	var sees: bool = w.clear_path(h.origin+CENTER,s.pos)
	missed = 0. if sees else missed+dt
	if state==State.REBOUND:
		_bounce(h,w)
		return
	if state==State.STRIKE:
		_jump(h,s)
		return
	if not floor_at(w,home):
		for offset in [1,-1,2,-2,3,-3]:
			var ledge := home+Vector2(offset,0)
			if floor_at(w,ledge):
				home = ledge
				if state==State.HIDDEN and abs(offset)==1:
					leap(h,w,offset,true)
					return
				break
	if not w.solid(h.origin-Vector2(0,.05)):
		h.fall_speed = minf(9.,h.fall_speed+20.*dt)
		var down: Vector2 = h.origin-Vector2(0,h.fall_speed*dt)
		h.origin.y = ceilf(down.y) if w.solid(down) else down.y
		if state==State.HIDDEN:
			enter(State.RETURN)
		return
	h.fall_speed = 0.
	h.origin.y = roundf(h.origin.y)
	if failed_edge.is_finite():
		var closer: bool = s.pos.distance_to(failed_edge+CENTER)<failed_distance-.45
		var restored := missing_landing.is_finite() and floor_at(w,missing_landing)
		# A failed pursuit elsewhere must not suppress a point-blank ambush at home.
		var at_nest := state==State.HIDDEN and sees and delta.length()<=REACH
		if missed>.24 or closer or restored or at_nest:
			failed_edge = Vector2.INF
	var alert := sees and not failed_edge.is_finite()
	if state==State.HIDDEN:
		if alert and age>=DIG_TIME and delta.length()<=AMBUSH_RANGE:
			leap(h,w,delta.x)
		return
	if missed>.24 and state!=State.RETURN:
		enter(State.RETURN)
	if state==State.RETURN and alert and delta.length()<3.8:
		enter(State.ROLL)
	match state:
		State.RETURN: _roll(h,w,home.x-h.origin.x,dt)
		State.ROLL: _roll(h,w,delta.x,dt)
		State.LAND:
			if age>=LAND_TIME+hesitation:
				if failed_edge.is_finite():
					enter(State.RETURN)
				elif absf(delta.x)>2.:
					enter(State.ROLL)
				else:
					leap(h,w,delta.x)
