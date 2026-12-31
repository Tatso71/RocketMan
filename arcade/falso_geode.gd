extends RefCounted

const NAME := "Falso Geode"
const LIMIT := 2.
const WARNING := .36
const SNAP := .36
const SPIT := .32
enum State { CLOSED, WARN, SNAP_SHUT, HOLD, SPIT, REST }

var caught_at := Vector2.ZERO
var missed := false
var state := State.CLOSED
var age := 0.
var origin: Vector2
var side := 1.
var effort := 0.
var last := 0
var idle := 0.

func _init(at: Vector2) -> void:
	origin = at

func enter(next: State) -> void:
	state = next
	age = 0.

func struggle(x: float, dt: float) -> void:
	# Holding a key, keyboard repeat and stick drift cannot build progress.
	idle += dt
	effort = maxf(0.,effort-.64*dt*smoothstep(.15,.24,idle))
	if absf(x)>.55 and int(signf(x))!=last:
		last = int(signf(x))
		idle = 0.
		effort = minf(1.,effort+.12)

func step(s,dt: float) -> void:
	age += dt
	var delta: Vector2 = s.pos-origin-Vector2(0.,s.HALF.y)
	var near := absf(delta.x)<.86 and absf(delta.y)<.54
	match state:
		State.CLOSED:
			if absf(delta.x)<1.36 and absf(delta.y)<.54 and not s.climbing and not s.captor and s.invulnerable<=0. and s.world.clear_path(s.pos,origin+Vector2(0,.6)):
				side = -s.facing if absf(delta.x)<.01 else signf(delta.x)
				enter(State.WARN)
				s.emit("agave_draw",origin)
		State.WARN:
			var reachable: bool = not s.climbing and not s.captor and s.invulnerable<=0. and absf(delta.y)<.54 and s.world.clear_path(s.pos,origin+Vector2(0,.6))
			if age<WARNING:
				# Pull only along the ground. Jumping or backing out breaks the draft.
				if reachable and absf(delta.x)<1.36 and s.vel.y<=0.:
					var strength := smoothstep(.075,.21,age)*(1.-smoothstep(.88,1.36,absf(delta.x)))
					var inward := clampf(-delta.x*9.,-5.,5.)
					s.vel.x = lerpf(s.vel.x,inward,1.-exp(-19.*strength*dt))
				return
			if not near or not reachable or s.vel.y>0. or s.world.blocked(origin+Vector2(0,s.HALF.y),s.HALF):
				missed = true
				enter(State.REST)
				return
			missed = false
			caught_at = s.pos
			s.captor = self
			s.vel = Vector2.ZERO
			s.climbing = false
			s.thrust = false
			s.boost = 0.
			s.vine_kick_left = 0.
			s.winding = 0.
			s.charge = 0.
			s.invulnerable = SNAP+LIMIT+.1
			enter(State.SNAP_SHUT)
		State.SNAP_SHUT:
			var target := origin+Vector2(0,s.HALF.y)
			var next := caught_at.lerp(target,1.-pow(1.-minf(1.,age/(SNAP*.64)),3.))
			s.pos = s.world.slide(s.pos,Vector2(next.x-s.pos.x,0.),s.HALF)
			s.pos = s.world.slide(s.pos,Vector2(0.,next.y-s.pos.y),s.HALF)
			if age>=SNAP:
				effort = 0.
				idle = 0.
				last = 0
				s.emit("agave_snap",origin)
				enter(State.HOLD)
		State.HOLD:
			if effort>=1. or age+1e-7>=LIMIT:
				s.captor = null
				enter(State.SPIT)
				if effort<1.:
					s.lose_hearts(1.,NAME)
				s.invulnerable = 1.8
				s.grip_lock = .32
				if s.world.blocked(s.pos+Vector2(.6*side,0),s.HALF):
					side *= -1.
				s.apply_knockback(Vector2(side*10.,7.))
				s.emit("stir",origin)
		State.SPIT:
			if age>SPIT:
				enter(State.REST)
		State.REST:
			if age>1. and not near:
				enter(State.CLOSED)

static func fits(world,at: Vector2) -> bool:
	var cell := Vector2i(at.floor())
	return world.cells.has(cell+Vector2i.UP) and not world.cells.has(cell) and not world.cells.has(cell+Vector2i.DOWN) and not world.ladders.has(cell)
