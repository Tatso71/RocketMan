extends RefCounted

const NAME := "Falso Geode"
const LIMIT := 2.
const PRESSES := 14
const PULL_TIME := .43
const SNAP := .36
const REOPEN := .1
const SPIT := .32
const GRIP_TIME := PULL_TIME+SNAP+LIMIT+REOPEN
enum State { CLOSED, PULL, SNAP_SHUT, HOLD, REOPEN, SPIT, REST }
const GRIPPING := [State.PULL,State.SNAP_SHUT,State.HOLD,State.REOPEN]

var caught_at := Vector2.ZERO
var momentum := 0.
var deadline := 0.
var state := State.CLOSED
var age := 0.
var origin: Vector2
var side := 1.
var effort := 0.
var last := 0
var idle := 0.
var gravel_reach := Vector2.ZERO

func _init(at: Vector2) -> void:
	origin = at

func enter(next: State) -> void:
	state = next
	age = 0.

func _floor_reach(world,dir: int) -> float:
	var cell := Vector2i(origin.floor())
	var reach := 0.
	for distance in [1,2]:
		cell.x += dir
		if world.occupied(cell) or not world.occupied(cell+Vector2i.UP):
			break
		reach = distance+.4
	return reach

func struggle(x: float, dt: float) -> void:
	# Holding a key, keyboard repeat and stick drift cannot build progress.
	idle += dt
	effort = maxf(0.,effort-.85*dt*smoothstep(.16,.24,idle))
	if absf(x)>.55 and int(signf(x))!=last:
		last = int(signf(x))
		idle = 0.
		effort += 1./PRESSES
		if effort>=1.-1e-7:
			effort = 1.

func _can_draw(s,delta: Vector2) -> bool:
	if absf(delta.x)>=1.36 or absf(delta.y)>=.54 or not s.grounded or s.climbing or s.thrust:
		return false
	if s.captor or s.gripping_agave or s.hearts<=0.:
		return false
	# The ship protects against damage, but walking into the jaws still starts the struggle.
	if s.invulnerable>0. and s.time>=s.respawn_shield_until:
		return false
	# Check the full swept suit, including the helmet at the mouth.
	return not s.world.blocked(s.pos-delta*.5,s.HALF+delta.abs()*.5)

func _take(s,delta: Vector2) -> void:
	side = -s.facing if absf(delta.x)<.01 else signf(delta.x)
	gravel_reach = Vector2(_floor_reach(s.world,-1),_floor_reach(s.world,1))
	caught_at = s.pos
	momentum = clampf(-side*s.vel.x*PULL_TIME/maxf(.01,absf(delta.x)),0.,2.)
	deadline = s.time+GRIP_TIME+.25
	s.captor = self
	s.belt.cancel_recall(s)
	s.vel = Vector2.ZERO
	s.buffer = 0.
	s.thrust = false
	s.boost = 0.
	s.vine_kick_left = 0.
	s.winding = 0.
	s.charge = 0.
	s.invulnerable = GRIP_TIME
	enter(State.PULL)
	s.emit("agave_draw",origin)

func valid_grip(s) -> bool:
	# Simulation time freezes with pause. A stalled or removed trap cannot own input.
	return state in GRIPPING \
		and s.time<deadline and not s.ended and not s.belt.arriving and s.hearts>0. \
		and s.pos.distance_to(origin+Vector2(0.,s.HALF.y))<1.5 \
		and s.hazards.any(func(h): return h.geode==self and not h.gone)

func release(s,spit := false) -> void:
	if s.captor!=self:
		return
	s.captor = null
	s.buffer = 0.
	if not spit:
		enter(State.REST)
		s.invulnerable = maxf(s.respawn_shield_until-s.time,minf(s.invulnerable,.2))
		return
	enter(State.SPIT)
	s.respawn_shield_until = 0.
	s.invulnerable = 1.8
	if effort<1.:
		s.lose_hearts(1.,NAME)
	else:
		s.geode_escape_until = s.time+s.invulnerable
	s.grip_lock = .32
	s.coyote = 0.
	s.apply_knockback(Vector2(side*10.,7.))
	s.emit("stir",origin)

func step(s,dt: float) -> void:
	# A cancelled grip must never pull Elio back or hide him in the shell.
	if state in GRIPPING and s.captor!=self:
		enter(State.REST)
		return
	age += dt
	var target := origin+Vector2(0.,s.HALF.y)
	var delta: Vector2 = s.pos-target
	match state:
		State.CLOSED:
			if _can_draw(s,delta):
				_take(s,delta)
		State.PULL:
			# Preserve the incoming stride and brake to a stop exactly at the mouth.
			var u := minf(1.,age/PULL_TIME)
			var progress := smoothstep(0.,1.,u)+momentum*u*(1.-u)*(1.-u)
			var next := caught_at.lerp(target,progress)
			if s.world.blocked(next,s.HALF):
				release(s)
				return
			s.pos = next
			if u>=1.:
				enter(State.SNAP_SHUT)
		State.SNAP_SHUT:
			if age>=SNAP:
				effort = 0.
				idle = 0.
				last = 0
				s.emit("agave_snap",origin)
				enter(State.HOLD)
		State.HOLD:
			if effort>=1. or age+1e-7>=LIMIT:
				if s.world.blocked(s.pos+Vector2(.6*side,0),s.HALF):
					side *= -1.
				enter(State.REOPEN)
		State.REOPEN:
			if age+1e-7>=REOPEN:
				release(s,true)
		State.SPIT:
			if age>SPIT:
				enter(State.REST)
		State.REST:
			if age>1. and (absf(delta.x)>=1.36 or absf(delta.y)>=.54):
				enter(State.CLOSED)

static func fits(world,at: Vector2) -> bool:
	var cell := Vector2i(at.floor())
	return world.cells.has(cell+Vector2i.UP) and not world.cells.has(cell) and not world.cells.has(cell+Vector2i.DOWN) and not world.ladders.has(cell)
