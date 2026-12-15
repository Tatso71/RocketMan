extends RefCounted
## A short impulse sampled at the moment of impact, before the terrain changes.
const Burrow = preload("res://arcade/burrow.gd")
const BURST := 8.6
const BOUNCE := 2.45
const SUCTION := -4.8

var world: Burrow
var origin: Vector2
var radius: float
var force: float

func _init(map: Burrow, at: Vector2, reach: float, strength: float) -> void:
	world = map
	origin = at
	radius = reach
	force = strength

func impulse(p: Vector2) -> Vector2:
	var delta := p-origin
	var distance := delta.length()
	if distance>=radius or not world.clear_path(origin,p):
		return Vector2.ZERO
	var axis := delta.normalized()
	var falloff := sqrt(1.-distance*distance/(radius*radius))
	if force<0.:
		# A short inward tug, weaker at the inlet so nearby pickups stay close.
		return Vector2(-axis.x,maxf(.32,.54-axis.y*.48))*minf(-force,5.*distance)*falloff
	var lift := .92 if force==BOUNCE else .68
	return Vector2(axis.x,lift+.50*axis.y)*force*falloff

func scatter(piece: Dictionary) -> void:
	var kick := impulse(piece.p)
	if kick.is_zero_approx():
		return
	# Release both the hovering anchor and the magnet for the initial arc.
	var carry: Vector2 = Vector2.ZERO if piece.has("pull") else piece.v*.35
	piece.erase("pull")
	piece.erase("floor_y")
	piece.v = (carry+Vector2(kick.x*.68,kick.y)).limit_length(9.)
	piece.phase = piece.get("phase",piece.p.x*1.37+piece.p.y*3.)
	piece.launch = .21 if force==BOUNCE else .38
	piece.age = 0.

func displace(actor: Dictionary, scale: float, grounded: bool) -> void:
	var kick := impulse(actor.p)*scale
	if kick.is_zero_approx():
		return
	if grounded:
		actor.v.y = minf(6.,maxf(0.,actor.v.y)+kick.y)
		kick.y = 0.
	var current: Vector2 = actor.get("push",Vector2.ZERO)
	actor.push = (current+kick).limit_length(6.)

# A separate velocity keeps steering and patrol targets intact. Swimmers stay
# in the pool. Collisions absorb the impulse along the blocked axis only.
static func drift(actor: Dictionary, map: Burrow, half: Vector2, dt: float, aquatic := false) -> void:
	var v: Vector2 = actor.push
	for axis in 2:
		var step := Vector2.ZERO
		step[axis] = v[axis]*dt
		var next := map.slide(actor.p,step,half)
		if aquatic and not map.wet(next):
			v[axis] = 0.
			continue
		if absf(next[axis]-actor.p[axis]-step[axis])>.0001:
			v[axis] *= -.22
		actor.p = next
	v *= exp(-5.4*dt)
	if v.length_squared()<.04:
		actor.erase("push")
	else:
		actor.push = v
