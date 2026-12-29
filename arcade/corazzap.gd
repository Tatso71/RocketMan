extends RefCounted
## A ground patrol. Neither Elio nor the storm controls its rhythm.
const NAME := "Corazzap"
const SCALE_ITEM := "electric_scale"
const HALF := Vector2(.48,.35)
const WARNING := .30
const DASH_SPEED := 12.
const GRAVITY := 24.
# At full speed the shell travels just under two metres before touching down.
const LAUNCH_SPEED := 1.95
enum State { WALK, CHARGE, DASH, BRAKE, TURN }
var state := State.WALK
var center: Vector2
var facing := 1.
var speed := 0.
var falling := 0.
var stride := 0.
var age := 0.
var duration := 1.
var initial_speed := 0.
var touching := false
var kicked := 0
const TRAIL_TIME := .17
var wake := PackedVector3Array() # World x, y and expiry time.
var rng := RandomNumberGenerator.new()

func _init(feet: Vector2) -> void:
	center = feet + Vector2(0,HALF.y)
	rng.seed = hash(feet)
	_enter(State.WALK,rng.randf_range(.8,1.6))

func _enter(next: State, seconds: float) -> void:
	initial_speed = speed
	state = next
	age = 0.
	duration = seconds

func _pace(dt: float) -> void:
	age += dt
	var u := smoothstep(0.,duration,age)
	match state:
		State.WALK:
			speed = lerpf(initial_speed,1.18,smoothstep(0.,.26,age))
			if age>=duration:
				_enter(State.CHARGE,WARNING)
		State.CHARGE:
			speed = lerpf(initial_speed,.25,u)
			if age>=duration:
				kicked = 0
				_enter(State.DASH,rng.randf_range(.42,.83))
		State.DASH:
			speed = lerpf(initial_speed,DASH_SPEED,smoothstep(0.,.13,age))
			if age>=duration:
				_enter(State.BRAKE,.22)
		State.BRAKE:
			speed = lerpf(initial_speed,.65,u)
			if age>=duration:
				_enter(State.WALK,rng.randf_range(.75,1.9))
		State.TURN:
			speed = 0.
			if age>=duration:
				_enter(State.WALK,rng.randf_range(.6,1.3))

func _move(world, dt: float) -> void:
	falling = minf(14.,falling+GRAVITY*dt)
	var landing: Vector2 = world.slide(center,Vector2(0,-falling*dt),HALF)
	var airborne := falling<=0. or center.y-landing.y >= falling*dt-.00001
	var rise := landing.y-center.y
	center = landing
	if airborne:
		if falling<0. and rise < -falling*dt-.00001:
			falling = 0.
		center = world.slide(center,Vector2(facing*speed*dt,0),HALF)
		return
	falling = 0.
	_pace(dt)
	if state==State.TURN:
		return
	var dx := facing*speed*dt
	var next := center+Vector2(dx,0)
	var toe := next+Vector2(facing*.32,-HALF.y-.05)
	if world.blocked(next,HALF):
		facing *= -1.
		speed = 0.
		_enter(State.TURN,.24)
		return
	# A lone tile still gives enough room to charge. Only a wall turns us around.
	if state!=State.DASH and not world.solid(toe):
		if state!=State.CHARGE:
			_enter(State.CHARGE,WARNING)
		speed = 0.
		return
	var floor_probe := Vector2(0,-HALF.y-.05)
	if state==State.DASH and world.solid(center+floor_probe) and not world.solid(next+floor_probe):
		speed = DASH_SPEED
		falling = -LAUNCH_SPEED
	center = next
	var step_length := lerpf(.65,1.18,smoothstep(1.2,DASH_SPEED,speed))
	stride = fmod(stride+absf(dx)*TAU/step_length,TAU)

func step(h,s,dt: float) -> void:
	if h.gone:
		return
	var previous := state
	_move(s.world,dt)
	if previous!=State.DASH and state==State.DASH:
		s.emit("corazzap_dash",center)
	while not wake.is_empty() and wake[0].z<=s.time:
		wake.remove_at(0)
	if speed>4. and (wake.is_empty() or wake[-1].z<s.time+TRAIL_TIME-.012):
		wake.append(Vector3(center.x-facing*.54,center.y,s.time+TRAIL_TIME))
	if state==State.DASH and falling==0. and kicked<3 and age>=kicked*.055:
		var foot := -.23 if kicked!=1 else .19
		s.emit("corazzap_gravel",center+Vector2(facing*foot,.05-HALF.y),facing)
		kicked += 1
	if s.corazzap_gas>0:
		for cloud in s.gas_bursts:
			if cloud.color==s.corazzap_gas and cloud.covers(s.world,center):
				h.gone = true
				s.emit("corazzap_pop",center)
				s.drop(center,1,SCALE_ITEM)
				s.loot[-1].pickup_delay = .45
				return
	var gap: Vector2 = center-s.pos
	var contact: bool = absf(gap.x)<HALF.x+s.HALF.x and absf(gap.y)<HALF.y+s.HALF.y
	if contact and not touching and s.invulnerable<=0. and s.hearts>0. and s.world.clear_path(center,s.pos):
		var side := facing if is_zero_approx(gap.x) else -signf(gap.x)
		s._hurt(.5,Vector2(side*8.,6.),"Scossa di Corazzap",false,"ladder_shock")
		s.emit("corazzap_shock",center.lerp(s.pos,.5))
	touching = contact
