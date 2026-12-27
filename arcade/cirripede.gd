extends RefCounted

const NORMALS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const NAME := "Cirripede"
const SHAPES := ["Tridente","Laterale","Ventaglio"]
const LATERAL := [0.,.21,.04]
const WARNING := .85
var normal: Vector2
var variant: int
var duration: float
var pause: float
var delay: float
var clock := 0.
var charred := false
var tail := 1.
var tail_length := 0.
var power := 0.
var heat := 0.
var reach := .6
var mouth: Vector2

# Each occupied air cell stores [face, shape, jet seconds, idle seconds, initial delay].
func _init(data: Array, base: Vector2):
	normal=Vector2(NORMALS[data[0]])
	variant=data[1]
	duration=data[2]
	pause=data[3]
	delay=data[4]
	mouth=base+nozzle().rotated(normal.angle())

func nozzle() -> Vector2:
	return Vector2(.56,LATERAL[variant])

func step(h,s,dt: float) -> void:
	if h.gone:
		return
	if not s.world.occupied(h.support):
		h.gone=true
		return
	if charred:
		return
	if s.cirripede_gas>0:
		for gas in s.gas_bursts:
			if gas.color==s.cirripede_gas and gas.covers(s.world,h.target_center()):
				charred=true
				power=0.
				heat=0.
				return
	var previous:=clock
	clock+=dt
	# The first warning starts after the authored delay. Later warnings
	# occupy the tail of the pause so the cycle remains duration + pause.
	var elapsed:=clock-delay-WARNING
	var t:=elapsed if elapsed<0. else fposmod(elapsed,duration+pause)
	if t>=0. and t<duration and previous<clock-t:
		s.emit("vent_gravel",mouth,normal)
	var ramp:=minf(.105,duration*.3)
	power=smoothstep(0.,ramp,t) if t<duration else 0.
	# Residual steam travels independently of the next warning and cannot hurt.
	tail=clampf((t-duration)/.4,0.,1.) if t>=duration else 1.
	if tail<1.:
		tail_length=s.world.reach(mouth,normal,3.75)
	if t<0.:
		heat=smoothstep(-WARNING,0.,t)
	elif t<duration:
		heat=1.-smoothstep(0.,ramp,t)
	else:
		heat=smoothstep(duration+pause-minf(pause,WARNING),duration+pause,t)
	if heat==0. and power==0.:
		return
	reach=s.world.reach(mouth,normal,.63+3.12*power)
	if power<=.3:
		return
	var delta:Vector2=s.pos-mouth
	var along:=delta.dot(normal)
	var half:Vector2=s.HALF
	if along>=-half.dot(normal.abs()) and along<reach*.87+half.dot(normal.abs()) and absf(delta.cross(normal))<half.dot(normal.orthogonal().abs())+.12+.06*maxf(0.,along):
		s._hurt(.5,normal*7.+Vector2(0,3.)*absf(normal.x),"Vapore di Fagliafauci")

func hit(h,s) -> void:
	if h.gone:
		return
	if not charred:
		s.emit("carapace",h.target_center())
		return
	h.gone=true
	s.emit("chips",h.target_center(),s.Burrow.STONE)
	s.drop(h.target_center(),s.rng.randi_range(1,3),"iron_ash")
