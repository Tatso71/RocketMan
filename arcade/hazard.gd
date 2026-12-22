extends RefCounted
## Native hazards and environmental lava vents share fixed encounter sites. Electric fungi have a separate circuit system. Heights use the same metre grid as the excavated cells.
const FUNGUS := "Fungo a soffietto"
const SPIKE := "Spuntoni di fondale"
const QUARTZ := "Spuntoni di quarzo" # Shared map and sprite key.
const QUARTZ_NAME := "Cristallo baionetta"
const LAVA := "Cascata di lava"
const HALF_STREAM := .42
const POUR := 2.4
const COOL := 2.6
const STAGGER := .26
const ENCOUNTERS := {
	"Viridia":{},
	"Ocra":{QUARTZ:[Vector2(17.5,-4),Vector2(18.5,-4),Vector2(19.5,-4)],LAVA:[Vector2(-35.5,-28)]},
	"Nox":{FUNGUS:[Vector2(17.5,-15)]},
	"Abisso":{SPIKE:[Vector2(-12.5,-19),Vector2(-11.5,-19)]},
}
const DELAY := {FUNGUS:.7,SPIKE:1.,QUARTZ:.85,LAVA:1.35}
const SPORE_RADIUS := 1.3
const SPIKE_TIME := .75
enum Phase { IDLE, WARNING, ACTIVE, REST }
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

func _init(type: String, p: Vector2) -> void:
	kind = type
	origin = p
	support = Vector2i(p.floor())+Vector2i.UP

func warning() -> bool:
	return phase==Phase.WARNING and age>=0.

func progress() -> float:
	return clampf(age/DELAY[kind],0.,1.) if warning() else 0.

func extension() -> float:
	if phase!=Phase.ACTIVE:
		return 0.
	return smoothstep(0.,.11,age)*(1.-smoothstep(.48,SPIKE_TIME,age))

func _enter(next: Phase) -> void:
	phase = next
	age = 0.

func step(s, dt: float) -> void:
	if gone:
		return
	age += dt
	if kind==LAVA:
		_lava(s)
		return
	if not s.world.cells.has(support):
		gone = true
		return
	var base := origin+Vector2(0,.1)
	hidden = s.world.solid(base)
	if hidden or (kind==SPIKE and not s.world.wet(base)):
		_enter(Phase.IDLE)
		return
	if kind==FUNGUS:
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
	if phase==Phase.IDLE or (reopened and phase!=Phase.REST) or (phase==Phase.REST and age>=COOL):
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
