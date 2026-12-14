extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const COLORS := {"red":Color("ff3052"),"violet":Color("c057ff"),"green":Color("9cef26")}
const HALF := {"red":Vector2(.44,.53),"violet":Vector2(.39,.45),"green":Vector2(.48,.39)}
const MIST_RADIUS := .58
const BEAD_RADIUS := .15

var hazards: Array[Dictionary] = []

func step(e: Dictionary, world: Burrow, hero: Vector2, time: float, dt: float) -> void:
	var half: Vector2 = HALF[e.kind]
	var delta: Vector2 = hero-e.p
	var close := delta.length_squared()<15.*15.
	var flying: bool = e.kind=="violet"
	if not close and (flying or (e.v.y==0. and world.blocked(e.p-Vector2(0,.01),half))):
		return
	var chase := delta.length()<6.7 and world.clear_path(e.p,hero)
	e.wait = maxf(0.,e.wait-dt)
	if flying:
		var u: float = time*2.1+e.phase
		var goal: Vector2 = hero if chase else e.home+Vector2(.9*sin(u*.8),.36*cos(u))
		e.v = e.v.move_toward((goal-e.p).limit_length(1.)*(3.05 if chase else 1.8),dt*8.)
		if chase and e.wait<=0. and e.v.length()>1.5:
			hazards.append({"kind":"violet","p":e.p,"v":Vector2.ZERO,"life":1.15})
			e.wait = .28
	else:
		var on_floor: bool = e.v.y<=0. and world.blocked(e.p-Vector2(0,.01),half)
		if on_floor:
			_ground_move(e,world,delta,chase,half,dt)
		else:
			e.charge = 0.
		e.v.y = maxf(-12.,e.v.y-24.*dt)
	e.p = world.slide(e.p,Vector2(e.v.x*dt,0),half)
	var rise: float = e.v.y*dt
	var y: float = e.p.y
	e.p = world.slide(e.p,Vector2(0,rise),half)
	if absf(e.p.y-y)<absf(rise)-.0001:
		e.v.y = 0.
		if not flying and rise<0.:
			e.v.x = 0.

func _ground_move(e: Dictionary, world: Burrow, delta: Vector2, chase: bool, half: Vector2, dt: float) -> void:
	if chase and absf(delta.x)>.06:
		e.dir = signf(delta.x)
	var leap: bool = e.kind=="red"
	if chase and e.wait<=0.:
		e.v.x = 0.
		e.charge += dt/(.28 if leap else .48)
		if e.charge>=1.:
			if leap:
				e.v = Vector2(e.dir*clampf(absf(delta.x)*1.8,2.,5.6),6.8)
			else:
				hazards.append({"kind":"green","p":e.p,"v":delta.normalized()*5.6,"life":1.45})
			e.charge = 0.
			e.wait = 1.12 if leap else 2.2
		return
	e.charge = 0.
	var ahead: Vector2 = e.p+Vector2(e.dir*.08,0)
	if world.blocked(ahead,half) or not world.solid(e.p+Vector2(e.dir*(half.x+.09),-half.y-.08)):
		e.dir *= -1.
		e.v.x = 0.
	else:
		e.v.x = e.dir*(1.55 if leap else .78)

# Mist lingers behind the violet blob. An acid bead is spent on the first hit.
func exposure(world: Burrow, hero: Vector2, half: Vector2, dt: float) -> Dictionary:
	var contact := {}
	for i in range(hazards.size()-1,-1,-1):
		var h := hazards[i]
		h.life -= dt
		h.p += h.v*dt
		if h.life<=0. or world.solid(h.p) or world.shower(h.p):
			hazards.remove_at(i)
			continue
		var mist: bool = h.kind=="violet"
		var gap: float = hero.distance_to(h.p) if mist else ((hero-h.p).abs()-half).max(Vector2.ZERO).length()
		if gap >= (MIST_RADIUS if mist else BEAD_RADIUS) or not world.clear_path(h.p,hero):
			continue
		if not mist or contact.is_empty():
			contact = h
		if not mist:
			hazards.remove_at(i)
	return contact
