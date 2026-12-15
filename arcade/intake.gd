extends RefCounted
## The intake works on the moving gas parcels, through the same clear rays as
## the explorer. A short pulse can only transfer gas actually inside its cone.
const Burrow = preload("res://arcade/burrow.gd")
const REACH := [2.,2.35,2.7,3.05]
const ARC := [40.,44.,48.,52.]
const EDGE_RATE := 30.
const NEAR_RATE := 55.
const PULSE := .10
const WARNING := .52

var held := false
var collecting := false
var sealed := false
var blocked := false
var color := 0
var fill := 0
var target := Vector2.ZERO
var pressure := 0.
var _budget := 0.
var _pulse := 0.

func stop() -> void:
	held = false
	sealed = false
	collecting = false
	blocked = false
	color = 0
	_budget = 0.
	_pulse = 0.

func exposure() -> int:
	return color if collecting and pressure>=1. else 0

static func in_cone(offset: Vector2, axis: Vector2, reach: float, spread: float) -> bool:
	var along := offset.dot(axis)
	return along>0. and offset.length_squared()<=reach*reach and absf(offset.cross(axis))<=along*spread

func step(s, dt: float, firing: bool) -> void:
	# The vapour around the intake needs time to disperse even when the
	# trigger is tapped rapidly or the explorer swaps tools.
	pressure = maxf(0.,pressure-dt*.72)
	if not firing:
		stop()
		return
	held = true
	collecting = false
	blocked = false
	if sealed:
		return
	var world: Burrow = s.world
	var reach: float = s.vacuum_reach()
	var spread: float = tan(s.vacuum_angle()*.5)
	var origin: Vector2 = s.pos
	var axis: Vector2 = s.aim
	var closest := INF
	var candidates := PackedInt32Array()
	var index := -1
	var focus := Vector2.ZERO
	for i in world.pockets.size():
		var pocket := world.pockets[i]
		if pocket.points.is_empty() or not pocket.area.grow(reach).has_point(origin):
			continue
		var selected := PackedInt32Array()
		var nearest := INF
		var center := Vector2.ZERO
		for j in pocket.points.size():
			var p := pocket.points[j]
			var delta := p-origin
			if not in_cone(delta,axis,reach,spread) or not world.clear_path(origin,p):
				continue
			nearest = minf(nearest,delta.length_squared())
			selected.append(j)
			center += p
		if nearest<closest:
			closest = nearest
			focus = center/selected.size()
			candidates = selected
			index = i
	if index<0:
		_budget = 0.
		_pulse = 0.
		return
	var kind: int = world.site.gas_kinds[index]
	if kind!=color:
		_budget = 0.
		_pulse = 0.
	color = kind
	target = focus
	var vial: Dictionary = s.partial_vial(color)
	fill = vial.get("amount",0)
	if not s.can_carry_gas(color):
		blocked = true
		return
	collecting = true
	var proximity := 1.-smoothstep(.85,reach,origin.distance_to(focus))
	pressure = minf(1.,pressure+dt*(1.56+.56*proximity))
	_budget += dt*lerpf(EDGE_RATE,NEAR_RATE,proximity)
	_pulse += dt
	if _pulse+.00001<PULSE:
		return
	_pulse -= PULSE
	# Discard unused capacity when a wisp escapes the cone.
	var amount := mini(mini(floori(_budget),candidates.size()),s.FULL_VIAL-fill)
	_budget -= floorf(_budget)
	if amount<=0:
		return
	if vial.is_empty():
		vial = {"color":color,"amount":0}
		s.gas_cargo.append(vial)
	world.pockets[index].take(candidates.slice(0,amount),origin,true)
	vial.previous = fill
	vial.filled_at = s.time
	fill += amount
	vial.amount = fill
	if fill==s.FULL_VIAL:
		sealed = true
		collecting = false
		s.emit("sample",s.pos,color)
