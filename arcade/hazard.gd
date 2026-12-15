extends RefCounted
## Fixed cave encounters. Heights use the same metre grid as the excavated cells.
const Burrow = preload("res://arcade/burrow.gd")
const SLAB := "Lastra sospesa"
const FUNGUS := "Fungo a soffietto"
const SPIKE := "Spuntoni di fondale"
const ENCOUNTERS := {
	"Ocra":[SLAB,[Vector2(-14.5,-2)]],
	"Viridia":[FUNGUS,[Vector2(17.5,-15)]],
	"Nox":[SPIKE,[Vector2(-12.5,-19),Vector2(-11.5,-19)]],
}
const DELAY := {SLAB:.9,FUNGUS:.7,SPIKE:1.}
const SPORE_RADIUS := 1.3
const SLAB_HEIGHT := .36
const SPIKE_TIME := .75
enum Phase { IDLE, WARNING, ACTIVE, REST }
var kind: String
var origin: Vector2
var support: Vector2i
var phase := Phase.IDLE
var age := 0.
var hidden := false
var gone := false
var floor_y := 0.
var drop := 0.
var hit_player := false

func _init(type: String, p: Vector2) -> void:
	kind = type
	origin = p
	support = Vector2i(p.floor())
	if type!=SLAB:
		support.y -= 1

func warning() -> bool:
	return phase==Phase.WARNING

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
	if kind==SLAB:
		_slab(s,dt)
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
	else:
		_spike(s,base)

func _slab(s, dt: float) -> void:
	var top := origin-Vector2(0,drop+.01)
	if s.world.solid(top):
		gone = true
		return
	if phase==Phase.IDLE:
		if s.world.cells.has(support):
			return
		_enter(Phase.WARNING)
		s.emit("rumble",origin)
	# The landing spot can move during the warning or even mid-fall.
	floor_y = top.y-s.world.reach(top,Vector2.UP,top.y-Burrow.BOTTOM)
	if warning() and age<DELAY[SLAB]:
		return
	if warning():
		_enter(Phase.ACTIVE)
	var last_y := origin.y-drop
	drop += 24.*(age+.5*dt)*dt
	var bottom := maxf(floor_y,origin.y-drop-SLAB_HEIGHT)
	if not hit_player and absf(s.pos.x-origin.x)<.47+s.HALF.x and s.pos.y+s.HALF.y>bottom and s.pos.y-s.HALF.y<last_y:
		if s.world.clear_path(top,s.pos):
			s._hurt(.5,Vector2(3.*signf(s.pos.x-origin.x),-3.),"Ti è caduta addosso una lastra di roccia")
			hit_player = true
	if bottom<=floor_y:
		gone = true
		if s.pos.distance_to(Vector2(origin.x,bottom))<12.:
			s.emit("crumble",Vector2(origin.x,bottom))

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
				s._hurt(.5,Vector2(0,5.),"Hai toccato gli spuntoni sul fondale")
		Phase.REST:
			if age>=1.8:
				_enter(Phase.IDLE)
