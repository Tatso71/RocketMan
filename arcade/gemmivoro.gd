extends RefCounted

const NAME := "Gemmivoro"
const Gems = preload("res://arcade/gem_economy.gd")
const HALF := Vector2(.46,.43)
const MOTHER := "mother_gem"
const ACID_LIFE := preload("res://arcade/soffialia.gd").LIFE
const ACID_RADIUS := 1.65
const CAPACITY := 10
const MOUNT := .43
const STUN_TIME := 1.05
const FLIP_START := STUN_TIME-.20
enum State { WALK, COLLECT, OPEN, DIVE, FALL, STUN, FLEE }
var flight_time := 0.
var seeking := false
var acid_age := ACID_LIFE
var acid_tick := 0.
var state := State.WALK
var center: Vector2
var facing := -1.
var age := 0.
var stride := 0.
var velocity := Vector2.ZERO
var cooldown := 0.
var bites_left := 0
var lockout := 0.
var flash := 0.
var cargo: Array[String] = ["blue","blue","blue"]
var pickup: Vector2
var launch: Vector2
var goal: Vector2
var stunned := false
var scanned := 0.
var target: Dictionary = {}

func _init(feet: Vector2) -> void:
	center = feet+Vector2(0,HALF.y)

func enter(next: State) -> void:
	state = next
	age = 0.
	velocity = Vector2.ZERO
	target = {}

func airborne() -> bool:
	return state in [State.DIVE,State.FLEE] or (state==State.OPEN and age>.15)

func _eligible(g: Dictionary) -> bool:
	return Gems.TIERS.has(g.kind) and not g.has("pull") and (not g.has("launch") or g.has("floor_y"))

func _nearest(s) -> Dictionary:
	var best := INF if seeking else 6.
	var found := {}
	for g: Dictionary in s.loot:
		if not _eligible(g):
			continue
		var delta: Vector2 = g.p-center
		if absf(delta.y)>.62 or absf(delta.x)>=best or not s.world.clear_path(center,g.p):
			continue
		var reachable := true
		for x in range(floori(minf(center.x,g.p.x)),floori(maxf(center.x,g.p.x))+1):
			if not s.world.occupied(Vector2i(x,floori(center.y)-1)):
				reachable = false
				break
		if reachable:
			found = g
			best = absf(delta.x)
	return found

# Three gems are the starting load. Losing the last three makes it desperate.
func _by_load(empty: float, initial: float, full: float) -> float:
	var count := cargo.size()
	if count<=3:
		return lerpf(empty,initial,count/3.)
	return lerpf(initial,full,(count-3.)/(CAPACITY-3.))

func attack_pause() -> float:
	return _by_load(.5,.9,1.6)

func attack_range() -> float:
	return _by_load(8.,6.,3.)

func sequence_length() -> int:
	if cargo.size()>=7:
		return 1
	return 2 if cargo.size()>=4 else 3

func _prepare_bite(delta: Vector2) -> void:
	if absf(delta.x)>.05:
		facing = signf(delta.x)
	if bites_left==0:
		bites_left = sequence_length()
	launch = center
	enter(State.OPEN)

func _walk(s,dt: float) -> void:
	var delta: Vector2 = s.pos-center
	var in_range: bool = s.hearts>0. and absf(delta.x)<=attack_range() and absf(delta.y)<1.9 and s.world.clear_path(center,s.pos)
	if bites_left>0 and not in_range:
		_escape(s)
		return
	if in_range and cooldown<=0.:
		_prepare_bite(delta)
		return
	if bites_left>0:
		return
	if cargo.size()<CAPACITY and lockout<=0.:
		scanned -= dt
		if scanned<=0.:
			scanned = .14
			target = _nearest(s)
			if target.is_empty():
				seeking = false
		if not target.is_empty():
			var dx: float = target.p.x-center.x
			if absf(dx)>.06:
				facing = signf(dx)
			if absf(dx)<.89:
				# Claim only the exact pickup, never an equal-looking neighbour.
				for i in s.loot.size():
					if is_same(s.loot[i],target) and _eligible(target) and s.world.clear_path(center,target.p):
						pickup = target.p
						cargo.append(target.kind)
						seeking = false
						s.loot.remove_at(i)
						enter(State.COLLECT)
						return
				target = {}
	var speed := (1.45 if target.is_empty() else 2.45)*smoothstep(0.,.26,age)
	var dx := facing*speed*dt
	var next := center+Vector2(dx,0)
	if s.world.blocked(next,HALF) or not s.world.solid(next+Vector2(facing*.36,-HALF.y-.05)):
		facing *= -1.
		age = 0.
		target = {}
	else:
		center = next
		stride += absf(dx)*9.

func wing_open() -> float:
	match state:
		State.OPEN: return smoothstep(0.,.26,age)
		State.DIVE: return 1.
		State.FLEE: return smoothstep(0.,.13,age)*(1.-smoothstep(flight_time+.17,flight_time+.37,age))
		State.FALL: return 1.-smoothstep(0.,.25,age)
	return 0.

func _escape(s) -> void:
	bites_left = 0
	enter(State.FLEE)
	launch = center
	goal = center
	var away := 1 if center.x>=s.pos.x else -1
	# Try a high pass first, then skim under low ceilings. Only land on solid ground.
	var best := absf(center.x-s.pos.x)
	for direction in [away,-away]:
		for height in [1.08,.54,.11]:
			var start: Vector2 = s.world.slide(center,Vector2(0,height),HALF)
			var x := floori(center.x)+.5
			while absf(x-center.x)<=4. and not s.world.blocked(Vector2(x,start.y),HALF):
				var landing := Vector2(x,center.y)
				var distance := absf(x-s.pos.x)
				if distance>best and not s.world.blocked(landing,HALF) and s.world.solid(landing-Vector2(0,HALF.y+.04)):
					goal = Vector2(x,start.y)
					best = distance
				x += direction
		if best>absf(center.x-s.pos.x)+2. and signf(goal.x-center.x)==away:
			break
	if goal.x!=center.x:
		facing = signf(goal.x-center.x)
	flight_time = .18+absf(goal.x-center.x)/9.

func _fly(s) -> void:
	var next := Vector2(lerpf(launch.x,goal.x,smoothstep(.17,.17+flight_time,age)),goal.y)
	next.y = lerpf(launch.y,goal.y,smoothstep(0.,.17,age)-smoothstep(.17+flight_time,.37+flight_time,age))
	center = s.world.slide(center,next-center,HALF)
	if age>=flight_time+.37 or center.distance_to(next)>.01:
		cooldown = 0.
		scanned = 0.
		seeking = true
		enter(State.WALK)

func hit(h,s) -> void:
	if h.gone or flash>0.:
		return
	s.album.record("gemmivoro",s.world.planet)
	flash = .14
	var flying := airborne() or state==State.FALL
	if cargo.is_empty() and not flying:
		h.gone = true
		bites_left = 0
		acid_age = 0.
		s.drop(center,1,MOTHER)
		s.emit("beetle_break",center)
		return
	if stunned and state==State.FALL:
		return
	var count := cargo.size() if flying else 1
	for i in count:
		s.drop(center,1,cargo.pop_back(),true)
		# Spread across a bounded fan even with a full load.
		var spread := 0. if count==1 else 2.*i/(count-1.)-1.
		s.loot[-1].v = Vector2(3.8*spread-facing*1.1,5.6+(i%3)*.55)
		s.loot[-1].pickup_delay = .24
	lockout = 2.
	s.emit("carapace",center)
	if flying:
		bites_left = 0
		stunned = true
		enter(State.FALL)
		velocity = Vector2(-facing*2.6,2.7)
	elif bites_left==0 and s.hearts>0. and s.world.clear_path(center,s.pos):
		# A grounded shot provokes a volley even from beyond patrol range.
		# Further hits cannot restart the wind-up or cancel pending bites.
		_prepare_bite(s.pos-center)

func acid_radius() -> float:
	return ACID_RADIUS*(1.-pow(1.-minf(1.,acid_age/.44),3.))

func _acid(s,dt: float) -> void:
	if acid_age>=ACID_LIFE:
		return
	if acid_age<.08 and acid_age+dt>=.08:
		s.emit("beetle_acid",center)
	acid_age += dt
	acid_tick = maxf(0.,acid_tick-dt)
	if acid_age<ACID_LIFE and acid_tick<=0. and s.hearts>0. and s.invulnerable<=0. \
			and center.distance_to(s.pos)<=acid_radius() and s.world.clear_path(center,s.pos):
		s.lose_hearts(1.,NAME)
		acid_tick = 1.

func step(h,s,dt: float) -> void:
	if h.gone:
		_acid(s,dt)
		return
	age += dt
	flash = maxf(0.,flash-dt)
	cooldown = maxf(0.,cooldown-dt)
	lockout = maxf(0.,lockout-dt)
	var world = s.world
	if state in [State.WALK,State.COLLECT,State.STUN] and not world.blocked(center-Vector2(0,.01),HALF):
		bites_left = 0
		enter(State.FALL)
	match state:
		State.WALK:
			_walk(s,dt)
		State.COLLECT:
			if age>=MOUNT:
				s.emit("carapace",center)
				enter(State.WALK)
				scanned = 0.
		State.OPEN:
			var rise := smoothstep(.15,.55,age)
			center = world.slide(center,Vector2(0,maxf(0.,launch.y+1.12*rise-center.y)),HALF)
			if age>=.55:
				launch = center
				goal = s.pos+Vector2(facing*.66,0)
				if absf(goal.x-center.x)>.1:
					facing = signf(goal.x-center.x)
				enter(State.DIVE)
		State.DIVE:
			var next := launch.lerp(goal,smoothstep(0.,.46,age))
			center = world.slide(center,next-center,HALF)
			var delta: Vector2 = s.pos-center
			if absf(delta.x)<.84 and absf(delta.y)<.96 and world.clear_path(center,s.pos):
				s._hurt(1.,Vector2(facing*4.5,2.6),NAME)
				# Allow the next telegraph during the last part of Elio's immunity.
				cooldown = maxf(0.,s.invulnerable-.45)
				enter(State.FALL)
				velocity = Vector2(-facing*2.,1.4)
			elif age>=.46 or center.distance_to(next)>.02:
				enter(State.FALL)
		State.FALL:
			velocity.y = maxf(-14.,velocity.y-19.*dt)
			center = world.slide(center,Vector2(velocity.x*dt,0),HALF)
			var dy := velocity.y*dt
			center = world.slide(center,Vector2(0,dy),HALF)
			if dy<0. and world.blocked(center-Vector2(0,.005),HALF):
				if bites_left>0:
					bites_left -= 1
					if bites_left==0:
						_escape(s)
						return
				cooldown = maxf(cooldown,attack_pause())
				enter(State.STUN if stunned else State.WALK)
		State.STUN:
			if age>=STUN_TIME:
				stunned = false
				_escape(s)
		State.FLEE:
			_fly(s)

func roll() -> float:
	if stunned:
		if state==State.FALL:
			return PI*smoothstep(0.,.26,age)
		var rock := .13*sin(34.*age)*exp(-9.*age)+.048*sin(51.*age)
		return lerpf(PI+rock,TAU,smoothstep(FLIP_START,STUN_TIME,age))
	if state==State.DIVE:
		return -.31*sin(PI*age/.46)
	return 0.

func gem_position(index: int) -> Vector2:
	# Centre each incomplete tier, filling the lowest tier first.
	var row := 0
	var first := 0
	while index>=first+4-row:
		first += 4-row
		row += 1
	var slots := mini(4-row,cargo.size()-first)
	var x := ((slots-1)*.5-(index-first))*(.31 if cargo.size()<=3 else .25)
	var offset := Vector2(x,.51+.205*row-.33*x*x)
	var socket := center+Vector2(offset.x*facing,offset.y).rotated(facing*roll())
	if state==State.COLLECT and index==cargo.size()-1:
		var t := smoothstep(0.,MOUNT,age)
		return pickup.lerp(socket,t)+Vector2(0,.49*sin(t*PI))
	return socket
