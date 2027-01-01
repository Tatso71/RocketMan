extends RefCounted
## Native hazards and environmental lava vents start at authored encounter sites. Electric fungi have a separate circuit system. Heights use the same metre grid as the excavated cells.
const Flea = preload("res://arcade/hotel_flea.gd")
var flea: Flea
const Geode = preload("res://arcade/falso_geode.gd")
var geode: Geode
const Jelly = preload("res://arcade/scaldino.gd")
var jelly: Jelly
const Bomber = preload("res://arcade/bombardino.gd")
var bomber: Bomber
const Frog = preload("res://arcade/lingualunga.gd")
var frog: Frog
const Bloom = preload("res://arcade/death_spore.gd")
var bloom: Bloom
const Beetle = preload("res://arcade/gemmivoro.gd")
var beetle: Beetle
const Worm = preload("res://arcade/verme.gd")
var worm: Worm
const Moth = preload("res://arcade/soffialia.gd")
const MOTH := Moth.NAME
var moth: Moth
const Colony = preload("res://arcade/pippittrico.gd")
const BAT := "Pippittrico" # Persistent map key, distinct from Colony.NAME.
const Welder = preload("res://arcade/welder.gd")
const Rails = preload("res://arcade/fulmen_mine.gd").RAILS
const Spore = preload("res://arcade/miopia.gd")
var spore: Spore
const Armadillo = preload("res://arcade/corazzap.gd")
var armadillo: Armadillo
var welder: Welder
var swarm: Colony
const Vent = preload("res://arcade/cirripede.gd")
var vent: Vent

static func cirripede(cell: Vector2i, data: Array):
	var n: Vector2i=Vent.NORMALS[data[0]]
	var base:=Vector2(cell)+Vector2(.5,.5)-Vector2(n)*.5
	var h=new(Vent.NAME,base)
	h.support=cell-n
	h.vent=Vent.new(data,base)
	return h

const RUMBLE := "Rimbombo"
const Rumble = preload("res://arcade/rimbombo.gd")
var rumble: Rumble
const SEED := "Saltabaccello"
const Seed = preload("res://arcade/saltabaccello.gd")
var seedling: Seed
const LIANA := "Liana affamata"
const AGAVE := "Agave infame"
const GasBurst = preload("res://arcade/gas_burst.gd")
const DEATH_TIME := .72
const SCORPION := "Scorpiondino"
const CACTUS := "Sputaspine"
const OCRA := [AGAVE,SCORPION,CACTUS]
const GRIP_TIME := .5
var draining := false
var first_drain := false
const STEM_RETURN := .38
var spit_side := 1.
const BAIT := Vector2(0,.63)
const STINGER := Vector2(-.2,.95)
const CACTUS_CENTER := Vector2(0,.32)
var left_lip := true
var right_lip := true
const SPINES := 12
const PODS_UP := 1.7
const SPINES_START := PODS_UP+.2
const REGROW := 5.
# Interleave opposite sides of the cluster, independently of pod inflation.
const SPINE_RANK := [3,8,1,6,9,10,5,0,7,4,11,2]
const STONE_TREMOR := .55
const STINGER_RADIUS := .34
const SCORPION_RUN := 4.6
const TAIL_SEARCH := .35
const CHASE_WARNING := 1.5
const SCORPION_SPEED := 5.2
const ATTACKS_BEFORE_FLIGHT := 3
const FUNGUS := "Fungo a soffietto"
const SPIKE := "Spuntoni di fondale"
const QUARTZ := "Spuntoni di quarzo" # Shared map and sprite key.
const QUARTZ_NAME := "Cristallo baionetta"
const DISPLAY_NAMES := {QUARTZ:QUARTZ_NAME,BAT:Colony.NAME}
const LAVA := "Cascata di lava"
const HALF_STREAM := .42
const POUR := 2.4
const COOL := 2.6
const STAGGER := .26
const ENCOUNTERS := {
	"Fulmen":{Welder.STRAIGHT:[Rails[0]],Welder.DOUBLE:[Rails[1]],Welder.HEAVY:[Rails[2]],BAT:preload("res://arcade/fulmen_mine.gd").ROOSTS},
	"Viridia":{SEED:[Vector2(9.5,0)],LIANA:[Vector2(-12.5,-1)]},
	"Ocra":{QUARTZ:[Vector2(17.5,-4),Vector2(18.5,-4),Vector2(19.5,-4)],LAVA:[Vector2(-35.5,-28)]},
	"Nox":{FUNGUS:[Vector2(17.5,-15)]},
	"Abisso":{SPIKE:[Vector2(-12.5,-19),Vector2(-11.5,-19)]},
}
const DELAY := {MOTH:Moth.CHARGE,SEED:Seed.OPEN_TIME,LIANA:.45,AGAVE:0.,SCORPION:1.,CACTUS:.9,FUNGUS:.7,SPIKE:1.,QUARTZ:.85,LAVA:1.35}
const SPORE_RADIUS := 1.3
const SPIKE_TIME := .75
enum Phase { IDLE, WARNING, ACTIVE, REST, FLEE, SEARCH, CLIMB, BURROW, DYING, ROLL }
var facing := -1.
var death_roll := 0.
var death_ground_time := 0.
var death_tip := Vector2.ZERO
var death_shell := Vector2.ZERO
const BURROW_TIME := .62
var remind_refuge := false
var aim_point := Vector2.ZERO
var stride := 0.
var fall_speed := 0.
var recoil := 0.
var countering := false
var roll_speed := 0.
var roll_angle := 0.
var unroll_time := 0.
const ROLL_OPEN := .18
var chase_on_exit := false
var nest_burst := false
var tail_clock := 0.
var proximity_ready := true
var jump_start := Vector2.ZERO
var jump_end := Vector2.ZERO
var jump_time := -1.
var hop_time := -1.
var tried_lip := false
const HOP_DURATION := .24
var jumped := false
var standing_time := 0.
var drop_x := INF
var shaft := Vector2.INF
var landing := Vector2.INF
var route_retry := 0.
const JUMP_DURATION := .68
const JUMP_HALF := Vector2(.38,.32)
var strike_from := STINGER
const CENTER := Vector2(0.,.32)
var strikes := 0
var scorpion_moving := false
var run_direction := 1.
var search_wait := 0.
var stone_tremor := 0.
var refuge: Vector2i
var darts: Array[Dictionary] = []
var strike := Vector2(-1.,.6)
var kind: String
var origin: Vector2
var support: Vector2i
var phase := Phase.IDLE
var age := 0.
var hidden := false
var gone := false
var floor_depth := 0.
var stream_top := 0.
var stream_bottom := 0.

func _init(type: String, p: Vector2, roost := Colony.DEFAULT_ROOST) -> void:
	kind = type
	if type==Flea.NAME:
		flea = Flea.new(p)
	if type==Jelly.NAME:
		jelly = Jelly.new(p)
	if type==Bomber.NAME:
		bomber = Bomber.new(p)
	if type==Geode.NAME:
		geode = Geode.new(p)
	if type==Frog.NAME:
		frog = Frog.new(p)
	if type in Bloom.SIZES:
		bloom = Bloom.new(p,Bloom.SIZES[type])
	if type==Beetle.NAME:
		beetle = Beetle.new(p)
	if kind==Spore.NAME:
		spore = Spore.new(p)
	if kind==Armadillo.NAME:
		armadillo = Armadillo.new(p)
	if kind in Welder.TYPES:
		welder = Welder.new(kind,p)
	if kind==BAT:
		swarm = Colony.new(p,roost)
	if kind==RUMBLE:
		rumble = Rumble.new(p)
	if kind==MOTH:
		moth = Moth.new(p)
	if kind==SEED:
		seedling = Seed.new(p)
	if type==Worm.NAME:
		worm = Worm.new(p)
	hidden = type==SCORPION or worm!=null
	origin = p
	support = Vector2i(p.floor()) if type in [LIANA,RUMBLE] else Vector2i(p.floor())+Vector2i.UP

func target_center() -> Vector2:
	if jelly:
		return jelly.center
	if bomber:
		return bomber.center
	if flea:
		return flea.center
	if frog:
		return frog.center
	if bloom:
		return bloom.center
	if beetle:
		return beetle.center
	if worm:
		return worm.center
	if armadillo:
		return armadillo.center
	if welder:
		return Vector2(welder.x,origin.y-.5)
	if vent:
		return origin+vent.normal*.31
	if rumble:
		return rumble.center
	if moth:
		return moth.center
	return origin+Seed.CENTER if seedling else vine_head()

func warning() -> bool:
	return phase==Phase.WARNING and age>=0.

func warning_time() -> float:
	return CHASE_WARNING if kind==SCORPION and (strikes>0 or chase_on_exit) else DELAY[kind]

func progress() -> float:
	return clampf(age/warning_time(),0.,1.) if warning() and warning_time()>0. else 0.

func extension() -> float:
	if phase!=Phase.ACTIVE:
		return 0.
	return smoothstep(0.,.11,age)*(1.-smoothstep(.48,SPIKE_TIME,age))

func _enter(next: Phase) -> void:
	phase = next
	age = 0.

func step(s, dt: float) -> void:
	if jelly:
		jelly.step(self,s,dt)
		return
	if bomber:
		bomber.step(self,s,dt)
		return
	if flea:
		flea.step(self,s,dt)
		hidden = flea.depth==0. and s.world.solid(flea.center)
		return
	if geode:
		if not gone:
			geode.step(s,dt)
		return
	if frog:
		frog.step(self,s,dt)
		return
	if bloom:
		bloom.step(s,dt)
		return
	if beetle:
		beetle.step(self,s,dt)
		return
	if worm:
		if not gone:
			worm.step(self,s,dt)
		return
	if spore:
		spore.step(s,dt)
		return
	if armadillo:
		if not gone:
			armadillo.step(self,s,dt)
		return
	if welder:
		welder.step(s,dt)
		return
	if swarm:
		if not gone:
			swarm.step(s,dt)
		return
	if vent:
		vent.step(self,s,dt)
		return
	if rumble:
		rumble.step(self,s,dt)
		return
	if moth:
		moth.step(s,dt)
		return
	if seedling:
		if not gone:
			seedling.step(self,s,dt)
		return
	if kind==LIANA and phase==Phase.DYING:
		var before := age
		age += dt
		vine_length = vine_start*(1.-pow(minf(age/VINE_RETURN,1.),2.4))
		if before<HEAD_BURST and age>=HEAD_BURST:
			s.emit("vine_burst",death_tip)
		if age>=VINE_RETURN:
			_enter(Phase.IDLE)
		return
	if gone:
		if severed and not s.world.cells.has(support):
			hidden = true
		return
	age += dt
	if kind==LIANA:
		var previous_length := vine_length
		_step_vine(s,dt)
		if not gone and not hidden and phase in [Phase.ACTIVE,Phase.REST]:
			_vine_contact(s,previous_length,dt)
		return
	if kind==SCORPION:
		_scorpion(s,dt)
		return
	if kind==CACTUS:
		left_lip = s.world.cells.has(support+Vector2i.LEFT)
		right_lip = s.world.cells.has(support+Vector2i.RIGHT)
		_move_darts(s,dt)
	if kind==LAVA:
		_lava(s)
		return
	# Once caught, even a blast under the roots cannot interrupt the squeeze.
	if kind==AGAVE and s.gripping_agave==self:
		_agave(s,dt)
		if not s.gripping_agave and not s.world.cells.has(support):
			gone = true
			hidden = true
		return
	if not s.world.cells.has(support):
		gone = darts.is_empty()
		hidden = true
		return
	var base := origin+Vector2(0,.1)
	hidden = s.world.solid(base)
	if hidden or (kind==SPIKE and not s.world.wet(base)):
		_enter(Phase.IDLE)
		return
	if kind==AGAVE:
		_agave(s,dt)
	elif kind==CACTUS:
		_cactus(s)
	elif kind==FUNGUS:
		_fungus(s)
	elif kind==QUARTZ and phase==Phase.IDLE:
		if base.distance_to(s.pos)<2.8 and s.world.clear_path(base,s.pos):
			_start_wave(s,base)
	else:
		_spike(s,base)

# Start from the side the explorer approached. A missing support leaves
# a gap in the rhythm without preventing the other crystals from rising.
func _start_wave(s, base: Vector2) -> void:
	# A row is a connected group of crystals on roughly the same ledge.
	# Independent rows (including a single crystal) have independent timing.
	var row: Array = [self]
	var index := 0
	while index<row.size():
		var member = row[index]
		for h in s.hazards:
			if h.kind!=QUARTZ or h.gone or row.has(h):
				continue
			if absf(h.origin.y-member.origin.y)>.25 or absf(h.origin.x-member.origin.x)>2.0:
				continue
			if not s.world.cells.has(h.support) or s.world.solid(h.origin+Vector2(0,.1)):
				continue
			row.append(h)
		index += 1
	for h in row:
		if h.phase!=Phase.IDLE:
			return
	row.sort_custom(func(a,b): return a.origin.x<b.origin.x)
	var midpoint: float = (row.front().origin.x+row.back().origin.x)*.5
	var from_left: bool = s.pos.x<=midpoint
	for i in row.size():
		var h = row[i]
		h._enter(Phase.WARNING)
		h.age = -STAGGER*(i if from_left else row.size()-1-i)
	s.emit("quartz",base)

# Distances below the vent, shared by collision and the visible stream.
func _lava(s) -> void:
	var mouth := origin-Vector2(0,.01)
	var depth: float = .01+s.world.reach(mouth,Vector2.UP,mouth.y-s.world.BOTTOM)
	hidden = depth<=.01
	var nearby: bool = absf(s.pos.x-origin.x)<9. and s.pos.y<origin.y+2. and s.pos.y>origin.y-maxf(depth,4.)-2.
	var reopened := depth>floor_depth+.1
	floor_depth = depth
	stream_top = 0.
	stream_bottom = 0.
	if hidden or not nearby:
		_enter(Phase.IDLE)
		return
	var pause := 7.8 if s.world.planet=="Vulcania" else COOL
	if phase==Phase.IDLE or (reopened and phase!=Phase.REST) or (phase==Phase.REST and age>=pause):
		_enter(Phase.WARNING)
		s.emit("lava_warn",origin)
	if warning() and age>=DELAY[LAVA]:
		_enter(Phase.ACTIVE)
		s.emit("lava_flow",origin)
	if phase!=Phase.ACTIVE:
		return
	stream_bottom = minf(depth,12.*age*age)
	stream_top = minf(depth,12.*pow(maxf(0.,age-POUR),2.))
	if stream_top>=depth:
		_enter(Phase.REST)
		return
	var below: float = origin.y-s.pos.y
	if absf(s.pos.x-origin.x)<HALF_STREAM+s.HALF.x and below+s.HALF.y>stream_top and below-s.HALF.y<stream_bottom:
		s._hurt(s.hearts,Vector2.ZERO,"Ti ha travolto la cascata di lava",true)

func _fungus(s) -> void:
	var cap := origin+Vector2(0,.55)
	for gas in s.gas_bursts:
		if gas.color==2 and gas.covers(s.world,cap):
			_enter(Phase.REST)
			return
	match phase:
		Phase.IDLE:
			if cap.distance_to(s.pos)<.86 and s.world.clear_path(cap,s.pos):
				_enter(Phase.WARNING)
				s.emit("swell",cap)
		Phase.WARNING:
			if age<DELAY[kind]:
				return
			_enter(Phase.REST)
			s.emit("spores",cap)
			if not s.squad.has("sporello") and not s.washing and cap.distance_to(s.pos)<=SPORE_RADIUS and s.world.clear_path(cap,s.pos):
				s.contaminate(1,.48,"spores")
		Phase.REST:
			if age>=3.:
				_enter(Phase.IDLE)

func _spike(s, base: Vector2) -> void:
	match phase:
		Phase.IDLE:
			if base.distance_to(s.pos)<2.45 and s.world.clear_path(base,s.pos):
				_enter(Phase.WARNING)
				s.emit("chime",base)
		Phase.WARNING:
			if age>=DELAY[kind]:
				_enter(Phase.ACTIVE)
				s.emit("pierce",base)
		Phase.ACTIVE:
			if age>=SPIKE_TIME:
				_enter(Phase.REST)
				return
			var height := extension()*.96
			if height>.12 and absf(s.pos.x-base.x)<.29+s.HALF.x and s.pos.y-s.HALF.y<origin.y+height and s.world.clear_path(base,s.pos):
				if kind==QUARTZ:
					s._hurt(1.,Vector2(0,5.),"Ti ha colpito un cristallo baionetta")
				else:
					s._hurt(.5,Vector2(0,5.),"Hai toccato gli spuntoni sul fondale")
		Phase.REST:
			if age>=1.8:
				_enter(Phase.IDLE)

func stem_lift() -> float:
	if phase==Phase.ACTIVE:
		return smoothstep(0.,.19,age)
	if phase==Phase.REST:
		return 1.-smoothstep(.035,STEM_RETURN,age)
	return 0.

func struggle() -> Vector2:
	if phase!=Phase.ACTIVE:
		return Vector2.ZERO
	var strength := smoothstep(.055,.14,age)*(1.-smoothstep(.39,GRIP_TIME,age))
	return Vector2(.093*sin(76.*age)+.033*sin(113.*age),.062*absf(sin(53.*age)))*strength

func _agave(s,dt: float) -> void:
	var bait := origin+BAIT
	var delta: Vector2 = (s.pos-bait).abs()
	if phase==Phase.IDLE:
		var reach: Vector2 = s.HALF+s.GEM_HALF
		if not s.gripping_agave and delta.x<=reach.x and delta.y<=reach.y and s.world.clear_path(s.pos,bait):
			spit_side = signf(s.pos.x-origin.x) if absf(s.pos.x-origin.x)>.01 else -s.facing
			draining = s.invulnerable<=0.
			first_drain = false
			if draining:
				s.invulnerable = GRIP_TIME+.03
			s.gripping_agave = self
			s.emit("agave_draw",bait)
			s.vel = Vector2.ZERO
			s.climbing = false
			s.boost = 0.
			s.winding = 0.
			s.thrust = false
			_enter(Phase.ACTIVE)
	elif phase==Phase.ACTIVE:
		if age-dt<.12 and age>=.12:
			s.emit("agave_snap",origin+BAIT)
		for beat in [.09,.21,.33]:
			if age-dt<beat and age>=beat:
				s.emit("agave_rustle",origin)
		var center := origin+Vector2(0.,s.HALF.y)
		var offset: Vector2 = s.pos.move_toward(center,8.*dt)-s.pos
		s.pos = s.world.slide(s.pos,Vector2(offset.x,0.),s.HALF)
		s.pos = s.world.slide(s.pos,Vector2(0.,offset.y),s.HALF)
		if draining and not first_drain and age+1e-8>=GRIP_TIME*.5:
			first_drain = true
			s.lose_hearts(.25,"Risucchio dell’Agave infame")
		if age+1e-8>=GRIP_TIME:
			s.gripping_agave = null
			_enter(Phase.REST)
			var kick := Vector2(11.*spit_side,7.)
			if s.world.blocked(s.pos+Vector2(.25*spit_side,0.),s.HALF):
				kick.x = 0.
			if s.world.blocked(s.pos+Vector2(0.,.25),s.HALF):
				kick.y = 0.
			if draining and s.hearts>0.:
				s.lose_hearts(.25,"Risucchio dell’Agave infame")
				s.invulnerable = 1.8
			s.apply_knockback(kick)
			s.emit("stir",origin)
	elif phase==Phase.REST and age>=STEM_RETURN and (delta.x>1.1 or delta.y>1.4):
		_enter(Phase.IDLE)

func reveal_tail(s) -> void:
	jumped = false
	tried_lip = false
	drop_x = INF
	shaft = Vector2.INF
	route_retry = 0.
	aim_point = s.pos
	stone_tremor = 0.
	hidden = false
	_enter(Phase.WARNING)
	if strikes==0 and not countering:
		nest_burst = false
		chase_on_exit = origin.distance_to(s.pos)>2.
		s.emit("burrow_soil",origin)
	s.emit("rattle",origin)
	s.album.record("scorpiondino",s.world.planet)

func rock_motion() -> float:
	if phase==Phase.BURROW or emerging():
		var duration := BURROW_TIME if phase==Phase.BURROW else TAIL_SEARCH
		return .11*sin(TAU*6.*age)*sin(PI*minf(1.,age/duration))
	return 0.

func snap() -> float:
	if phase!=Phase.ACTIVE:
		return 0.
	return smoothstep(0.,.095,age)*(1.-smoothstep(.17,.45,age))

func emerging() -> bool:
	return warning() and strikes==0 and not countering

func hit_shell(direction: Vector2) -> void:
	recoil = .16
	if countering or phase in [Phase.ROLL,Phase.DYING,Phase.BURROW] or (emerging() and not nest_burst):
		return
	death_tip = stinger_offset()
	death_shell = body_offset()
	jump_time = -1.
	hop_time = -1.
	scorpion_moving = false
	roll_speed = 7.5*direction.x
	roll_angle = 0.
	unroll_time = 0.
	_enter(Phase.ROLL)

func _roll(s,dt: float) -> void:
	var remaining := dt
	while remaining>0.:
		var step := minf(remaining,.02)
		remaining -= step
		var previous := origin.x
		var speed := move_toward(roll_speed,0.,15.*step)
		var dx := (roll_speed+speed)*.5*step
		origin = s.world.slide(origin+CENTER,Vector2(dx,0.),JUMP_HALF)-CENTER
		var travel := origin.x-previous
		roll_angle -= travel/CENTER.y
		roll_speed = speed if absf(travel-dx)<.0001 else 0.
		if not grounded(s.world):
			_fall(s.world,step)
		else:
			fall_speed = 0.
	if roll_speed==0. and grounded(s.world) and age>=.25:
		unroll_time += dt
		if unroll_time>=ROLL_OPEN:
			countering = true
			chase_on_exit = true
			reveal_tail(s)

func curl() -> float:
	if phase==Phase.ROLL:
		return smoothstep(0.,.11,age)*(1.-smoothstep(0.,ROLL_OPEN,unroll_time))
	return smoothstep(0.,.39,age) if phase==Phase.DYING else 0.

func kill_scorpion() -> void:
	death_tip = stinger_offset()
	death_shell = body_offset()
	jump_time = -1.
	hop_time = -1.
	fall_speed = 0.
	scorpion_moving = false
	_enter(Phase.DYING)

func body_offset() -> Vector2:
	if phase==Phase.ROLL:
		return death_shell.lerp(Vector2(0.,.24),smoothstep(0.,.11,age)).lerp(Vector2(0.,.28),smoothstep(0.,ROLL_OPEN,unroll_time))
	if phase==Phase.DYING:
		return death_shell.lerp(Vector2(0.,.24),curl())
	var rise := 1.
	if emerging():
		rise = smoothstep(.19,TAIL_SEARCH,age)
	elif phase==Phase.FLEE and strikes==0:
		rise = smoothstep(0.,.18,age)
	var dive := .49*smoothstep(0.,.25,age) if phase==Phase.BURROW else 0.
	return Vector2(rock_motion()+recoil*sin(130.*recoil)*.55+.12*strike.x*snap(),.28-.72*(1.-rise)-.74*dive)

func stinger_offset() -> Vector2:
	if phase==Phase.ROLL:
		return death_tip.lerp(Vector2(-facing*.08,.32),smoothstep(0.,.11,age)).lerp(Vector2(.2*facing,.95),smoothstep(0.,ROLL_OPEN,unroll_time))
	if phase==Phase.DYING:
		return death_tip.lerp(Vector2(-facing*.08,.32),curl())
	if phase==Phase.ACTIVE:
		return strike_from.lerp(strike,snap())
	if phase==Phase.BURROW:
		return Vector2(.2*facing,.95)+Vector2(rock_motion(),-.4*smoothstep(.04,.31,age)+.055*sin(30.*age))
	var tip := Vector2(.2*facing,.95)+Vector2(.115*sin(8.*tail_clock),.065*sin(11.*tail_clock))
	if emerging() and age<TAIL_SEARCH:
		var u := age/TAIL_SEARCH
		var sweep := sin(TAU*(1.6*u+.45*u*u))
		var blind := Vector2(.72*sweep,.44+.86*smoothstep(0.,.21,u)-.45*sweep*sweep)
		return blind.lerp(tip,smoothstep(.82,1.,u))
	return tip

func grounded(world) -> bool:
	return world.blocked(origin+CENTER-Vector2(0.,.012),JUMP_HALF)

# Brace on a surviving lip only when the nest breaks. Otherwise fall.
func _brace(world) -> void:
	if tried_lip or grounded(world):
		return
	tried_lip = true
	for side in [facing,-facing]:
		var edge := origin+Vector2(.92*side,0.)
		if world.solid(edge-Vector2(0.,.06)) and not world.blocked(edge+CENTER,JUMP_HALF):
			jump_start = origin
			jump_end = edge
			hop_time = 0.
			return

func _hop(world,dt: float) -> void:
	hop_time = minf(HOP_DURATION,hop_time+dt)
	var u := hop_time/HOP_DURATION
	var next := jump_start.lerp(jump_end,smoothstep(0.,1.,u))
	next.y += .22*sin(PI*u)
	if world.blocked(next+CENTER,JUMP_HALF):
		hop_time = -1.
		return
	if phase==Phase.ACTIVE:
		# Keep the strike anchored to the point chosen before takeoff.
		strike += origin-next
	origin = next
	if hop_time>=HOP_DURATION:
		hop_time = -1.

# Elio can already be running along the lower gallery. Aim at the
# mouth of the shaft instead of stopping at the usual striking distance.
func _follow_down(s,dt: float) -> bool:
	var feet: float = s.pos.y-s.HALF.y
	if feet>origin.y-.65:
		drop_x = INF
		return false
	var bottom := maxf(feet+.32,float(s.world.BOTTOM)+.32)
	if is_finite(drop_x) and not s.world.clear_path(Vector2(drop_x,origin.y+.32),Vector2(drop_x,bottom)):
		drop_x = INF
	if not is_finite(drop_x):
		var best := INF
		for x in range(floori(origin.x)-7,floori(origin.x)+8):
			var mouth := Vector2(x+.5,origin.y+.32)
			var cost := absf(mouth.x-origin.x)+absf(mouth.x-s.pos.x)
			if cost>=best or not s.world.clear_path(origin+CENTER,mouth):
				continue
			if not s.world.clear_path(mouth,Vector2(mouth.x,bottom)):
				continue
			var reachable := true
			for col in range(mini(floori(origin.x),x)+1,maxi(floori(origin.x),x)):
				if not s.world.solid(Vector2(col+.5,origin.y-.1)):
					reachable = false
					break
			if reachable:
				best = cost
				drop_x = mouth.x
	if not is_finite(drop_x):
		return false
	var before := origin.x
	var dx := drop_x-before
	run_direction = signf(dx)
	_scurry(s,minf(dt,absf(dx)/SCORPION_SPEED),SCORPION_SPEED)
	if not grounded(s.world):
		drop_x = INF
		scorpion_moving = false
	elif is_equal_approx(before,origin.x):
		drop_x = INF
		return false
	aim_point = s.pos
	age -= dt
	return true

func _cross_gap(s,delta: float,escaping := false) -> bool:
	if absf(delta)<1.8 or (not escaping and (jumped or absf(s.pos.y-s.HALF.y-origin.y)>.6)):
		return false
	var direction := signf(delta)
	var edge := origin+Vector2(direction*.65,-.1)
	if s.world.solid(edge):
		return false
	for i in range(1,5):
		var end := Vector2(floorf(edge.x)+.5+i*direction,origin.y)
		if absf(end.x-origin.x-delta)>=absf(delta) or not s.world.solid(end-Vector2(0.,.1)):
			continue
		for sample in range(1,25):
			if s.world.blocked(_jump_point(origin,end,sample/24.)+CENTER,JUMP_HALF):
				return false
		jump_start = origin
		jump_end = end
		jump_time = 0.
		jumped = true
		return true
	return false

func _fall(world,dt: float) -> void:
	var remaining := dt
	while remaining>0.:
		var step := minf(remaining,.025)
		fall_speed = minf(12.,fall_speed+22.*step)
		origin = world.slide(origin+CENTER,Vector2(0.,-fall_speed*step),JUMP_HALF)-CENTER
		if grounded(world):
			origin.y = roundf(origin.y)
			fall_speed = 0.
			break
		remaining -= step

# Rise vertically past the lip before turning onto the upper floor.
func _jump_point(start: Vector2, end: Vector2, u: float) -> Vector2:
	if is_equal_approx(start.y,end.y):
		return start.lerp(end,u)+Vector2(0.,3.2*u*(1.-u))
	var high := end.y+.63
	var y := high-(high-start.y)*pow(1.-minf(1.,u/.7),2.)-.63*pow(maxf(0.,(u-.7)/.3),2.)
	return Vector2(lerpf(start.x,end.x,smoothstep(.55,1.,u)),y)

func _find_shaft(s, escape_height := 0) -> void:
	shaft = Vector2.INF
	route_retry = .25
	var top := roundi(origin.y)+escape_height if escape_height>0 else roundi(s.pos.y-s.HALF.y)
	if top<=origin.y or top-origin.y>4.1:
		return
	var best := INF
	for x in range(floori(origin.x)-7,floori(origin.x)+8):
		var launch := Vector2(x+.5,origin.y)
		if not s.world.solid(launch-Vector2(0.,.1)) or s.world.blocked(launch+CENTER,JUMP_HALF):
			continue
		if not s.world.clear_path(launch+CENTER,Vector2(launch.x,top+.95)):
			continue
		var accessible := true
		for col in range(mini(x,floori(origin.x)),maxi(x,floori(origin.x))+1):
			if not s.world.solid(Vector2(col+.5,origin.y-.1)) or s.world.blocked(Vector2(col+.5,origin.y)+CENTER,JUMP_HALF):
				accessible = false
				break
		if not accessible:
			continue
		for side in [-1,1]:
			var end := Vector2(launch.x+side,top)
			var cost := origin.distance_to(launch)
			if escape_height==0:
				cost += end.distance_to(s.pos)*2.
			if cost>=best or not s.world.solid(end-Vector2(0.,.1)):
				continue
			var clear := true
			for i in range(1,25):
				if s.world.blocked(_jump_point(launch,end,i/24.)+CENTER,JUMP_HALF):
					clear = false
					break
			if clear and escape_height>0:
				clear = false
				for col in range(s.world.LEFT,s.world.RIGHT):
					var candidate := Vector2i(col,top-1)
					if _safe_stone(s,candidate,end):
						refuge = candidate
						clear = true
						break
			if clear:
				best = cost
				shaft = launch
				landing = end

func _jump(dt: float,world) -> void:
	jump_time = minf(JUMP_DURATION,jump_time+dt)
	var next := _jump_point(jump_start,jump_end,jump_time/JUMP_DURATION)
	if world.blocked(next+CENTER,JUMP_HALF):
		jump_time = -1.
		route_retry = 0.
		return
	origin = next
	if jump_time>=JUMP_DURATION:
		jump_time = -1.
		route_retry = 0.

func _scorpion(s,dt: float) -> void:
	recoil = maxf(0.,recoil-dt)
	tail_clock += dt
	if phase==Phase.ROLL:
		_roll(s,dt)
		return
	if phase==Phase.DYING:
		if not s.world.blocked(origin+CENTER-Vector2(0.,.012),JUMP_HALF):
			var previous_y := origin.y
			_fall(s.world,dt)
			death_roll -= facing*(previous_y-origin.y)*1.6
			death_ground_time = 0.
			return
		death_ground_time += dt
		if age>=DEATH_TIME and death_ground_time>=.15:
			gone = true
			var center := origin+Vector2(0.,.36)
			s.gas_bursts.append(GasBurst.new(center,GasBurst.SCORPION,.85))
			s.emit("scorpion_pop",center)
		return
	if phase!=Phase.ACTIVE and (not warning() or age<warning_time()-.3):
		var dx: float = s.pos.x-origin.x
		if absf(dx)>.12:
			facing = signf(dx)
	if jump_time>=0.:
		_jump(dt,s.world)
		age -= dt
		return
	if emerging():
		var bursting := not nest_burst and age>=TAIL_SEARCH
		if bursting:
			nest_burst = true
			if s.world.cells.get(support)==s.world.STONE:
				s.shatter(Vector2(support)+Vector2(.5,.5),.1)
			s.emit("burrow_break",origin)
		if not s.world.cells.has(support):
			_brace(s.world)
			# Push off the crumbling nest if both adjacent tiles are empty.
			if bursting and hop_time<0. and not grounded(s.world):
				if _cross_gap(s,s.pos.x-origin.x):
					return
	if hop_time>=0.:
		_hop(s.world,dt)
		if phase not in [Phase.WARNING,Phase.ACTIVE]:
			age -= dt
			return
	if hop_time<0. and not hidden and not grounded(s.world):
		_fall(s.world,dt)
		scorpion_moving = false
		if phase in [Phase.FLEE,Phase.BURROW,Phase.SEARCH,Phase.CLIMB]:
			_enter(Phase.REST)
		if phase!=Phase.ACTIVE:
			age -= dt
			return
	if phase==Phase.REST:
		seek_stone(s)
		return
	var start_x := origin.x
	_scorpion_step(s,dt)
	var last_step := floori(stride/PI)
	stride += (origin.x-start_x)*TAU/1.05
	if scorpion_moving and floori(stride/PI)!=last_step and s.world.solid(origin-Vector2(0.,.06)):
		s.emit("stir",origin+Vector2(0.,.15))

# Each short dash brakes before the next push. Integrate the speed
# over the frame so the distance stays consistent at different frame rates.
func _dash_time(dt: float) -> float:
	const RATE := TAU/.32
	return dt+.92*(cos((age-dt)*RATE)-cos(age*RATE))/RATE

func _scorpion_step(s,dt: float) -> void:
	stone_tremor = maxf(0.,stone_tremor-dt)
	scorpion_moving = false
	if warning() and (countering or strikes>0 or (chase_on_exit and age>=TAIL_SEARCH and hop_time<0.)):
		# Commit to the target before the sting so Elio can dodge.
		var chase_end := CHASE_WARNING-.3
		if age-dt<chase_end:
			if _follow_down(s,dt):
				return
			route_retry -= dt
			if not jumped and s.pos.y-s.HALF.y>origin.y+.8 and age<1.:
				if route_retry<=0.:
					_find_shaft(s)
				if shaft.is_finite():
					var dx := shaft.x-origin.x
					run_direction = signf(dx)
					_scurry(s,minf(dt,absf(dx)/SCORPION_SPEED),SCORPION_SPEED)
					if absf(shaft.x-origin.x)<.015:
						jump_start = origin
						jump_end = landing
						jump_time = 0.
						jumped = true
						shaft = Vector2.INF
						scorpion_moving = false
					aim_point = s.pos
					return
			else:
				shaft = Vector2.INF
				route_retry = 0.
			var delta: float = s.pos.x-origin.x
			aim_point = s.pos
			if _cross_gap(s,delta):
				return
			run_direction = signf(delta)
			var travel := maxf(0.,absf(delta)-.85)
			if absf(delta)<1.8 and not s.world.solid(origin+Vector2(run_direction*.45,-.05)):
				travel = 0.
			var chase_dt := minf(dt,chase_end-(age-dt))
			_scurry(s,minf(_dash_time(chase_dt),travel/SCORPION_SPEED),SCORPION_SPEED)
	if phase==Phase.IDLE:
		var distance_to_hero := origin.distance_to(s.pos)
		var on_top: bool = s.grounded and absf(s.pos.x-origin.x)<.5 and absf(s.pos.y-s.HALF.y-origin.y)<.06
		standing_time = standing_time+dt if on_top and (standing_time>=1. or absf(s.vel.x)<.15) else 0.
		if standing_time>=1. and standing_time-dt<1.:
			stone_tremor = STONE_TREMOR
			s.emit("rattle_loud",origin)
			remind_refuge = false
		if distance_to_hero>3.5:
			proximity_ready = true
		elif proximity_ready and distance_to_hero<=2.5 and s.world.clear_path(origin+Vector2(0.,.25),s.pos):
			proximity_ready = false
			stone_tremor = STONE_TREMOR
			s.emit("rattle_near",origin)
		if not s.world.cells.has(support):
			seek_stone(s)
		elif standing_time>=2.:
			reveal_tail(s)
		elif not on_top and remind_refuge and age>2. and origin.distance_to(s.pos)<3.:
			stone_tremor = STONE_TREMOR
			s.emit("rattle_loud",origin)
			remind_refuge = false
	elif warning() and age>=warning_time():
		strike_from = stinger_offset()
		_enter(Phase.ACTIVE)
		strikes += 1
		var tip := origin+strike_from
		var target: Vector2 = s.pos if strikes==1 and not chase_on_exit else aim_point
		var direction := tip.direction_to(target)
		var distance := minf(2.,tip.distance_to(target))
		strike = strike_from+direction*s.world.reach(tip,direction,distance)
		s.emit("pierce",origin+strike)
		if tip.distance_to(s.pos)<=2. and s.world.clear_path(tip,s.pos) and Geometry2D.get_closest_point_to_segment(s.pos,tip,origin+strike).distance_to(s.pos)<.5:
			s._hurt(.75,Vector2.ZERO,"Puntura di Scorpiondino")
	elif warning() and floori(age*5.)!=floori((age-dt)*5.):
		s.emit("rattle",origin)
	elif phase==Phase.ACTIVE and age>=.45:
		countering = false
		if strikes<ATTACKS_BEFORE_FLIGHT and origin.distance_to(s.pos)<6.7:
			run_direction = 1. if s.pos.x<=origin.x else -1.
			reveal_tail(s)
		else:
			seek_stone(s)
	elif phase==Phase.CLIMB:
		if origin.is_equal_approx(landing):
			_enter(Phase.FLEE)
			return
		if age>2. or not _safe_stone(s,refuge,landing) or not s.world.clear_path(shaft+CENTER,Vector2(shaft.x,landing.y+.95)):
			seek_stone(s)
			return
		var distance := shaft.x-origin.x
		run_direction = signf(distance)
		_scurry(s,minf(dt,absf(distance)/SCORPION_RUN),SCORPION_RUN)
		if absf(shaft.x-origin.x)<.015:
			jump_start = origin
			jump_end = landing
			jump_time = 0.
			scorpion_moving = false
	elif phase==Phase.FLEE:
		if not _safe_stone(s,refuge):
			seek_stone(s)
			return
		var goal := Vector2(refuge)+Vector2(.5,1.)
		var dx := goal.x-origin.x
		if _cross_gap(s,dx,true):
			return
		var previous := origin
		var travel := SCORPION_RUN*_dash_time(dt)
		origin = origin.move_toward(goal,travel)
		scorpion_moving = origin!=previous
		if origin==goal:
			_enter(Phase.BURROW)
			s.emit("stir",origin+Vector2(0.,.15))
			age = maxf(0.,dt-previous.distance_to(goal)/SCORPION_RUN)
			_burrow(s)
	elif phase==Phase.SEARCH:
		search_wait -= dt
		if search_wait<=0.:
			seek_stone(s)
			return
		if age>=1.5:
			if origin.distance_to(s.pos)<6.7 and s.world.clear_path(origin+CENTER,s.pos):
				# One counterattack, then retry the escape even on a miss.
				strikes = maxi(strikes,ATTACKS_BEFORE_FLIGHT)
				reveal_tail(s)
			return
		var probe := origin+Vector2(run_direction*.55,0.)
		if not s.world.solid(probe-Vector2(0.,.1)) or s.world.blocked(probe+CENTER,JUMP_HALF):
			run_direction *= -1.
		_scurry(s,dt,SCORPION_RUN)
	elif phase==Phase.BURROW:
		_burrow(s)

func _burrow(s) -> void:
	if not _safe_stone(s,refuge):
		seek_stone(s)
	elif age>=BURROW_TIME:
		support = refuge
		hidden = true
		tried_lip = false
		strikes = 0
		_enter(Phase.IDLE)
		stone_tremor = STONE_TREMOR
		proximity_ready = false
		standing_time = 0.
		remind_refuge = true
		s.emit("burrow_puff",origin)
		scorpion_moving = false

func _scurry(s,dt: float,speed: float) -> void:
	var center := CENTER
	var half := JUMP_HALF
	var previous := origin
	var remaining := dt
	while remaining>0. and grounded(s.world):
		var step := minf(remaining,.05)
		var delta := Vector2(run_direction*speed*step,0.)
		var next: Vector2 = s.world.slide(origin+center,delta,half)-center
		if absf(next.x-origin.x)<absf(delta.x)*.5:
			break
		origin = next
		remaining -= step
	scorpion_moving = origin.distance_squared_to(previous)>.00001

func _safe_stone(s,c: Vector2i, start: Vector2 = origin) -> bool:
	if c==support or s.world.cells.get(c)!=s.world.STONE or s.world.wear.has(c) or s.world.required_hits(c,s.world.Tool.RAY,1)!=2:
		return false
	for other in s.hazards:
		if other!=self and not other.gone and (other.support==c or (other.phase in [Phase.FLEE,Phase.BURROW,Phase.CLIMB] and other.refuge==c)):
			return false
	# A sprint may cross several gaps, each with a solid landing.
	var gap := 0
	for x in range(mini(floori(start.x),c.x),maxi(floori(start.x),c.x)+1):
		if s.world.cells.has(Vector2i(x,c.y)):
			gap = 0
		else:
			gap += 1
			if gap>4:
				return false
			if s.world.cells.has(Vector2i(x,c.y+2)):
				return false
	var feet := Vector2(0,.15)
	var goal := Vector2(c)+Vector2(.5,1.)
	return absf(start.y-goal.y)<.07 and not s.world.solid(goal+feet) and s.world.clear_path(start+feet,goal+feet) and s.world.clear_path(start+Vector2(0.,.65),goal+Vector2(0.,.65))

func seek_stone(s) -> void:
	stone_tremor = 0.
	if hidden:
		_brace(s.world)
		hidden = false
		s.album.record("scorpiondino",s.world.planet)
	# Prefer a visible run away from Elio. Only occupy existing intact rock.
	var away := 1 if s.pos.x<=origin.x else -1
	for distance in [1,2,3,4,5,6,0]+range(7,s.world.RIGHT-s.world.LEFT):
		for side in [away,-away]:
			var cell := Vector2i(floori(origin.x),roundi(origin.y))+Vector2i(distance*side,-1)
			if _safe_stone(s,cell):
				refuge = cell
				_enter(Phase.FLEE)
				return
	# A lower gallery may have no burrows. Check the exit and the
	# destination together before committing to a jump.
	for height in range(1,5):
		_find_shaft(s,height)
		if shaft.is_finite():
			_enter(Phase.CLIMB)
			return
	if phase!=Phase.SEARCH:
		run_direction = float(away)
		_enter(Phase.SEARCH)
	search_wait = .4 if age<1.5 else 1.

# Spread neighbouring pods across the recovery window, keeping one volley.
func pod_stagger(index: int) -> float:
	return float(index*5%SPINES)/(SPINES-1)

func pod_rise(index: int) -> float:
	if phase!=Phase.REST:
		return 1.
	var stagger := pod_stagger(index)
	return smoothstep(.23+.53*stagger,PODS_UP-.55*(1.-stagger),age)

func spine_growth(index: int) -> float:
	if phase!=Phase.REST:
		return 1.
	var stagger := float(SPINE_RANK[index])/(SPINES-1)
	var start := SPINES_START+1.45*stagger
	var finish := REGROW-1.75*(1.-stagger)+.22*sin(3.*TAU*stagger)
	return smoothstep(start,finish,age)

func _cactus(s) -> void:
	var center := origin+CACTUS_CENTER
	if phase==Phase.IDLE and center.distance_to(s.pos)<4.5 and s.world.clear_path(center,s.pos):
		_enter(Phase.WARNING)
		s.emit("inflate",center)
	elif warning() and age>=DELAY[kind]:
		_enter(Phase.REST)
		s.emit("spine_burst",center)
		for i in SPINES:
			darts.append({"p":center,"dir":Vector2.from_angle(TAU*i/SPINES),"life":1.1})
	elif phase==Phase.REST and age>=REGROW:
		_enter(Phase.IDLE)

func _move_darts(s,dt: float) -> void:
	for i in range(darts.size()-1,-1,-1):
		var dart := darts[i]
		var start: Vector2 = dart.p
		var distance := 8.*dt
		var travel: float = s.world.reach(start,dart.dir,distance)
		dart.p = start+dart.dir*travel
		dart.life -= dt
		var nearest := Geometry2D.get_closest_point_to_segment(s.pos,start,dart.p)
		var gap: Vector2 = (nearest-s.pos).abs()
		if gap.x<=s.HALF.x+.045 and gap.y<=s.HALF.y+.045 and s.world.clear_path(s.pos,nearest):
			s._hurt(.5,dart.dir*2.,"Aculeo dello Sputaspine")
			darts.remove_at(i)
		elif travel<distance or dart.life<=0.:
			darts.remove_at(i)

const HEAD_BURST := .115
const VINE_RETURN := .26
const VINE_DIVE := .16
const VINE_STUN := 1.
var rewinding := false
var pushed_up := false
var pushed_down := false
var bite_connected := false
const JAW_RADIUS := .43
const BUD_LENGTH := .67
var vine_length := BUD_LENGTH
var vine_start := 0.
var vine_target := 0.
var bitten := false
var severed := false

func sever_vine() -> void:
	if not vine_stunned():
		return
	gone = true
	severed = true
	vine_start = vine_length
	death_tip = vine_head()
	_enter(Phase.DYING)

func vine_head() -> Vector2:
	return origin-Vector2(0,vine_length)

func vine_hold() -> float:
	return .16 if bitten else VINE_STUN

func vine_stunned() -> bool:
	return phase==Phase.REST and not bitten and age<VINE_STUN

func _step_vine(s,dt: float) -> void:
	if not s.world.cells.has(support):
		gone = true
		return
	var top := origin-Vector2(0,.01)
	var gap: float = .01+s.world.reach(top,Vector2.UP,top.y-s.world.BOTTOM)
	floor_depth = gap
	hidden = gap<1.1
	if hidden:
		_enter(Phase.IDLE)
		return
	var limit := gap-.5
	var idle := minf(limit,BUD_LENGTH)
	vine_length = minf(vine_length,limit)
	var dx: float = s.pos.x-origin.x
	match phase:
		Phase.IDLE:
			vine_length = move_toward(vine_length,idle,4.*dt)
			if absf(dx)<1.1 and absf(vine_length-idle)<.05 and s.pos.y<=vine_head().y+s.HALF.y and s.world.clear_path(vine_head(),s.pos):
				vine_start = vine_length
				bitten = false
				_enter(Phase.WARNING)
		Phase.WARNING:
			# Unroll in tall shafts during the warning. Only the final two metres bite.
			vine_length = minf(limit,lerpf(vine_start,maxf(.53,limit-2.),smoothstep(.12,DELAY[LIANA],age)))
			if age>=DELAY[LIANA]:
				vine_start = vine_length
				vine_target = minf(limit,vine_start+2.)
				rewinding = false
				pushed_up = false
				pushed_down = false
				bite_connected = false
				s.emit("vine_attack",vine_head())
				_enter(Phase.ACTIVE)
		Phase.ACTIVE:
			vine_length = minf(limit,lerpf(vine_start,vine_target,pow(minf(1.,age/VINE_DIVE),2.35)))
			if not bitten and absf(dx)<JAW_RADIUS+s.HALF.x and absf(s.pos.y-vine_head().y)<.44+s.HALF.y and s.world.clear_path(vine_head(),s.pos):
				bitten = true
				bite_connected = s.invulnerable<=0. and s.hearts>0.
				s._hurt(.5,Vector2(0.,1.),LIANA)
			if age>=VINE_DIVE:
				vine_target = vine_length
				if not bitten:
					s.emit("vine_impact",vine_head()-Vector2(0,.43))
				_enter(Phase.REST)
		Phase.REST:
			var hold := vine_hold()
			if age<hold:
				var bounce := sin(PI*minf(1.,age/.115))
				vine_length = minf(limit,vine_target-.095*bounce)
				return
			if not rewinding:
				rewinding = true
				s.emit("vine_rewind",vine_head())
			var u := clampf((age-hold)/VINE_RETURN,0.,1.)
			vine_length = minf(limit,lerpf(vine_target,idle,pow(u,2.4)))
			if u>=1.:
				_enter(Phase.IDLE)

# Only the pilot collides with the vine. Keep the beam and other actors free.
func _vine_contact(s,previous_length: float,dt: float) -> void:
	var depth: float = origin.y-s.pos.y
	if depth < -s.HALF.y or depth > maxf(previous_length,vine_length)+.44+s.HALF.y:
		return
	var jaw: bool = depth>=minf(previous_length,vine_length)-.44-s.HALF.y
	var clearance: float = s.HALF.x+(JAW_RADIUS if jaw else .10)
	var dx: float = s.pos.x-origin.x
	var rising := rewinding
	var diving := phase==Phase.ACTIVE or (phase==Phase.REST and age==0.)
	var shove := jaw and ((rising and not pushed_up) or (diving and not pushed_down))
	if absf(dx)>clearance+(.005 if shove else 0.):
		return
	var side := signf(dx)
	if is_zero_approx(side):
		side = -1. if s.vel.x>0. else 1.
	var supported: bool = s.world.blocked(s.pos-Vector2(0,.04),s.HALF)
	for direction: float in [side,-side]:
		var target := Vector2(origin.x+direction*clearance,s.pos.y)
		if s.world.blocked(target,s.HALF):
			continue
		if supported and not s.world.blocked(target-Vector2(0,.04),s.HALF):
			continue
		# Resolve a central strike over several physics ticks, not a teleport.
		var delta := Vector2(clampf(target.x-s.pos.x,-11.*dt,11.*dt),0)
		s.pos = s.world.slide(s.pos,delta,s.HALF)
		s.boost = 0.
		if direction*s.vel.x<0.:
			s.vel.x = 0.
		if shove:
			if diving and bite_connected:
				s.start_vine_kick(direction,origin.x+dx,supported)
			var beyond := target+Vector2(direction*.22,0)
			if not s.world.blocked(beyond,s.HALF) and (not supported or s.world.blocked(beyond-Vector2(0,.04),s.HALF)):
				s.vel.x = direction*4.2
			s.climbing = false
			if rising:
				pushed_up = true
			else:
				pushed_down = true
		return
