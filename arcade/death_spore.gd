extends RefCounted

const NAME := "Spora di morte"
const SMALL := NAME+" ×10"
const MEDIUM := NAME+" ×15"
const LARGE := NAME+" ×20"
const SIZES := {SMALL:10,MEDIUM:15,LARGE:20}
const SEED_SIZE := .37
const DAMAGE := .125
const Storm = preload("res://arcade/duna_storm.gd")
var base: Vector2
var center: Vector2
var radius: float
var count: int
var rooted := true
var dead := false
var death_age := 0.
const WILT_TIME := 1.12
const POP_TIME := .32
var shake := 0.
var shake_direction := 1.
const SHAKE_TIME := 1.65
const REGROW := 20.
class Seed:
	var p: Vector2
	var v: Vector2
	var phase: float
	var age := 0.

var points := PackedVector2Array()
var timers := PackedFloat64Array()
var airborne: Array[Seed] = []
var rng := RandomNumberGenerator.new()
var bloom_rng := RandomNumberGenerator.new()
var contacts: Array = []
var windy := false

static func height(n: int) -> float:
	return 1.12+.043*n

static func tip(n: int, i: int) -> Vector2:
	var ring := 10 if i<10 else n-10
	var angle := TAU*(i%10)/ring+.12+(.31 if i>=10 else 0.)+.055*sin(i*1.72)
	return Vector2.from_angle(angle)*height(n)*(.345 if i<10 else .218)*(1.+.054*cos(i*3.1))

static func fits(world,p: Vector2,n: int) -> bool:
	var size := height(n)
	if not world.solid(p-Vector2(0,.05)) or world.blocked(p+Vector2(0,size*.5),Vector2(.42*size,size*.5)):
		return false
	for kind in SIZES:
		for other: Vector2 in world.hazard_positions.get(kind,[]):
			if absf(other.y-p.y)<.1 and absf(other.x-p.x)<.42*(size+height(SIZES[kind])):
				return false
	return true

func _init(p: Vector2,n: int) -> void:
	base = p
	count = n
	rng.seed = hash(p)
	bloom_rng.seed = hash(p)+1
	center = base+Vector2(0,height(n)*.5625)
	radius = height(n)*.41
	timers.resize(n)
	for i in count:
		points.append(center+tip(n,i))

func ready() -> bool:
	return rooted and not dead and timers.has(0.)

func bloom_scale(i: int) -> float:
	var t := 1.-clampf(timers[i]/POP_TIME,0.,1.)
	if t<.52:
		return 1.36*smoothstep(0.,.52,t)
	if t<.82:
		return lerpf(1.36,.91,smoothstep(.52,.82,t))
	return lerpf(.91,1.,smoothstep(.82,1.,t))

func tilt() -> float:
	var t := SHAKE_TIME-shake
	return shake_direction*.53*sin(t*16.)*exp(-2.2*t)*smoothstep(0.,.32,shake)

func tip_position(i: int) -> Vector2:
	return base+(points[i]-base).rotated(tilt())

func gem_colors(n: int) -> Array[String]:
	var colors: Array[String] = []
	for i in range(n >> 2):
		colors.append_array(["blue","blue","red","violet"])
	var remainder := n%4
	if remainder>0:
		colors.append("blue")
	if remainder==2:
		colors.append("red" if rng.randf()<.5 else "violet")
	elif remainder==3:
		colors.append_array(["red","violet"])
	return colors

func bomb(s, origin: Vector2, reach: float, chemical: int) -> void:
	if dead or not rooted or not s.world.clear_path(origin,center):
		return
	var direction := origin.direction_to(center)
	if chemical>0 and chemical==s.death_spore_gas:
		if origin.distance_to(center)>reach:
			return
		var colors := gem_colors(timers.count(0.))
		for i in count:
			if timers[i]<=0.:
				var p := tip_position(i)
				s.drop(p,1,colors.pop_at(rng.randi_range(0,colors.size()-1)),true)
				s.loot[-1].v.x = (p.x-center.x)*3.2+rng.randf_range(-.7,.7)
		dead = true
		shake = 0.
		contacts.clear()
		s.album.record("death_spore",s.world.planet)
	elif origin.distance_to(center)<reach+radius:
		release(direction,true)
		shake_direction = -1. if direction.x>=0. else 1.
		shake = SHAKE_TIME

func release(direction: Vector2, all_seeds := false) -> void:
	if not ready():
		return
	var available := PackedInt32Array()
	for i in count:
		if timers[i]<=0.:
			available.append(i)
	var amount := available.size() if all_seeds else mini(available.size(),rng.randi_range(2,5))
	# Keep successive hits staggered even if they land in the same frame.
	var next := REGROW+bloom_rng.randf_range(0.,.065)
	for remaining in timers:
		next = maxf(next,remaining+.05)
	for j in amount:
		var pick := rng.randi_range(0,available.size()-1)
		var i := available[pick]
		available.remove_at(pick)
		# Random tip order, separated even after a full blast.
		timers[i] = next
		next += bloom_rng.randf_range(.045,.065)
		var seed := Seed.new()
		seed.p = tip_position(i)
		seed.phase = rng.randf()*TAU
		seed.v = center.direction_to(seed.p)*rng.randf_range(.32,.68)+direction*rng.randf_range(.38,.92)
		airborne.append(seed)

func _wind(s, p: Vector2, extent: float) -> Vector2:
	var strength := Storm.force(s.time,s.world.event_interval)
	if strength<=0. or not s.sandstorm:
		return Vector2.ZERO
	if p.y>=0.:
		return Vector2.RIGHT*strength
	var crown := Rect2(p-Vector2.ONE*extent,Vector2.ONE*extent*2.)
	for jet in s.sandstorm.jets:
		if not jet.area.intersects(crown):
			continue
		for i in ceili(jet.width+jet.offset):
			var strip: Rect2 = jet.strip(i,Storm.front(s.time,s.world.event_interval))
			if strip.has_area() and strip.intersects(crown):
				return Vector2(jet.axis)*strength
	return Vector2.ZERO

func _touches(s, p: Vector2, extent: float) -> bool:
	return center.distance_to(p)<radius+extent and s.world.clear_path(p,center)

func _contact(now: Array, actor, p: Vector2) -> void:
	now.append(actor)
	for previous in contacts:
		if is_same(previous,actor):
			return
	release(p.direction_to(center))

func _disturb(s) -> void:
	var now := []
	for e in s.enemies:
		if _touches(s,e.p,.32):
			_contact(now,e,e.p)
	for friend in s.friends:
		if _touches(s,friend.p,.26):
			_contact(now,friend,friend.p)
	for h in s.hazards:
		if h.gone or h.hidden:
			continue
		if h.worm and h.worm.phase==h.Worm.Phase.EXPOSED:
			for segment in h.worm.exposed:
				if _touches(s,segment,.32):
					_contact(now,h,segment)
					break
		elif h.frog or h.beetle or (h.worm and h.worm.phase in [h.Worm.Phase.SURFACE,h.Worm.Phase.DIVE]):
			var p: Vector2 = h.target_center()
			if _touches(s,p,.43):
				_contact(now,h,p)
	contacts = now

func _neutralized(s, p: Vector2) -> bool:
	if s.death_spore_gas>0:
		for cloud in s.gas_bursts:
			if cloud.color==s.death_spore_gas and cloud.covers(s.world,p):
				return true
	return false

func step(s, dt: float) -> void:
	if dead:
		death_age = minf(WILT_TIME,death_age+dt)
	if dead and rooted and not s.world.solid(base-Vector2(0,.05)):
		rooted = false
		contacts.clear()
	var gust := Storm.force(s.time,s.world.event_interval)>0. and s.sandstorm!=null
	if rooted and not dead:
		shake = maxf(0.,shake-dt)
		for i in count:
			timers[i] = maxf(0.,timers[i]-dt)
		var wind := _wind(s,center,radius) if gust else Vector2.ZERO
		if not windy and wind.length()>.06:
			release(wind.normalized())
		windy = wind.length()>.06
		_disturb(s)
	var player := Rect2(s.pos-s.HALF,s.HALF*2.).grow(.05)
	for i in range(airborne.size()-1,-1,-1):
		var seed := airborne[i]
		var previous := seed.p
		seed.age += dt
		var wind := _wind(s,seed.p,.05) if gust else Vector2.ZERO
		var burst := 1.+2.2*exp(-5.*seed.age)
		var drift := Vector2(sin(seed.age*1.8+seed.phase),sin(seed.age*2.55+seed.phase))*.29
		var motion := (seed.v*burst+drift+wind*2.)*dt
		for axis in 2:
			var next := seed.p
			next[axis] += motion[axis]
			if s.world.blocked(next,Vector2(.05,.05)):
				seed.v[axis] = -signf(motion[axis])*maxf(.16,absf(seed.v[axis]))
			else:
				seed.p = next
		# Gas takes priority over damage, including seeds released inside a cloud.
		if _neutralized(s,seed.p) or _neutralized(s,previous):
			airborne.remove_at(i)
			continue
		if s.hearts>0. and player.has_point(seed.p) and s.world.clear_path(seed.p,s.pos):
			airborne.remove_at(i)
			if s.invulnerable<=0.:
				s.album.record("death_spore",s.world.planet)
				s.lose_hearts(DAMAGE,NAME)
