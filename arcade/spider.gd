extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const HALF := Vector2(.22,.22)
const UP := Vector2(0,1) # Arcade world Y increases upwards.
const WARNING := .35
const REST := 2.
const DAMAGE := .25
const SPEED := 5.2
const SEARCH_LENGTH := 24.
const GRAVITY := 22.

# Keep the fissure and its mesh index until the hatchling dies.
static func drop(parent: Dictionary) -> Dictionary:
	var egg := parent.duplicate()
	egg.erase("birth")
	egg.erase("push")
	egg.stage = "egg"
	egg.v = Vector2(.65*parent.dir,3.)
	egg.gem = ""
	egg.charge = 0.
	egg.grace = INF
	egg.normal = Vector2.ZERO
	egg.wait = 0.
	egg.stride = 0.
	egg.replan = 0.
	egg.has_route = false
	return egg

static func retreat(e: Dictionary, hero: Vector2) -> void:
	e.stage = "retreat"
	e.wait = REST
	e.charge = 0.
	e.normal = Vector2.ZERO
	var side := signf(e.p.x-hero.x)
	e.v = Vector2(6.5*(side if side else -e.dir),5.5)

# Move along exposed faces of the same voxel grid used by the drill.
# At an inner corner the next face opposes travel. At an outer corner
# the feet turn back towards the edge we just crossed.
static func crawl(e: Dictionary, world: Burrow, distance: float) -> void:
	var n: Vector2 = e.normal
	var tangent := n.orthogonal()*float(e.dir)
	var start: Vector2 = e.p
	var step := tangent*distance
	e.p = world.slide(start,step,HALF)
	e.stride += start.distance_to(e.p)*9.
	if world.blocked(e.p+tangent*.005,HALF):
		e.normal = -tangent
	elif not world.blocked(e.p-n*.012,HALF):
		var around: Vector2 = e.p-n*distance
		if not world.blocked(around,HALF) and world.blocked(around-tangent*(distance+.02),HALF):
			e.p = world.slide(around,-tangent*(distance+.02),HALF)
			e.normal = tangent
		else:
			e.normal = Vector2.ZERO

static func fly(e: Dictionary, world: Burrow, dt: float) -> void:
	e.v.y = maxf(-12.,e.v.y-GRAVITY*dt)
	for axis in [Vector2.RIGHT,UP]:
		var move: Vector2 = axis*e.v*dt
		if move.is_zero_approx():
			continue
		var goal: Vector2 = e.p+move
		e.p = world.slide(e.p,move,HALF)
		if not e.p.is_equal_approx(goal):
			e.normal = -move.normalized()
			e.v = Vector2.ZERO
			return

static func launch(origin: Vector2, target: Vector2) -> Vector2:
	var flight := clampf(origin.distance_to(target)/12.,.19,.39)
	return (target-origin)/flight+UP*(GRAVITY*flight*.5)

# A clear line alone can still send the spider into a lip or a low ceiling.
static func can_pounce(s, origin: Vector2, dt: float) -> bool:
	if origin.distance_squared_to(s.pos)>=4.6*4.6 or not s.world.clear_path(origin,s.pos):
		return false
	var probe := {"p":origin,"v":launch(origin,s.pos),"normal":Vector2.ZERO}
	var reach: Vector2 = s.HALF+HALF
	for i in ceili(.39/dt):
		fly(probe,s.world,dt)
		if probe.normal!=Vector2.ZERO:
			return false
		var gap: Vector2 = (probe.p-s.pos).abs()
		if gap.x<reach.x and gap.y<reach.y:
			return true
	return false

# A continuous wall has two directions. Advance both fronts equally, using
# the actual corner physics. The first valid launch point is the closest.
static func find_route(e: Dictionary, s, dt: float) -> bool:
	var fronts := []
	for side in [e.dir,-e.dir]:
		fronts.append({"p":e.p,"normal":e.normal,"dir":side,"stride":0.})
	var step_size := SPEED*dt
	for i in ceili(SEARCH_LENGTH/step_size):
		for probe in fronts:
			if probe.normal==Vector2.ZERO:
				continue
			crawl(probe,s.world,step_size)
			if probe.normal!=Vector2.ZERO and can_pounce(s,probe.p,dt):
				e.dir = probe.dir
				return true
	return false

static func step(e: Dictionary, s, dt: float) -> void:
	if dt<=0.:
		return
	var world: Burrow = s.world
	if e.stage=="egg":
		# A short arc. A side or ceiling clips only that velocity component.
		e.v.y = maxf(-12.,e.v.y-GRAVITY*dt)
		e.p = world.slide(e.p,Vector2(e.v.x*dt,0),HALF)
		var dy: float = e.v.y*dt
		var goal: Vector2 = e.p+UP*dy
		e.p = world.slide(e.p,UP*dy,HALF)
		if e.p.is_equal_approx(goal):
			return
		e.v.y = 0.
		if dy<0.:
			e.normal = UP
			e.v = Vector2.ZERO
			e.stage = "crawl"
			e.grace = .4
			s.emit("hatch",e.p)
		return
	e.grace = maxf(0.,e.grace-dt)
	e.wait = maxf(0.,e.wait-dt)
	if e.normal!=Vector2.ZERO and not world.blocked(e.p-e.normal*.012,HALF):
		e.normal = Vector2.ZERO
		e.charge = 0.
	if e.normal==Vector2.ZERO:
		e.replan = 0.
		fly(e,world,dt)
		if e.normal!=Vector2.ZERO and e.stage=="pounce":
			e.stage = "retreat"
			e.wait = REST
		return
	var diff: Vector2 = s.pos-e.p
	var distance := diff.length()
	if s.belt.cloak>0. or distance>12. or e.grace>0.:
		e.charge = 0.
		return
	# Keep the original aim during the warning so the player can dodge.
	var aiming: bool = e.charge>0. and distance<4.6 and world.clear_path(e.p,s.pos)
	if e.wait<=0. and (aiming or can_pounce(s,e.p,dt)):
		e.replan = 0.
		if e.charge==0.:
			e.target = s.pos
			s.emit("skitter",e.p)
		e.charge = minf(1.,e.charge+dt/WARNING)
		if e.charge>=1.:
			e.v = launch(e.p,e.target)
			e.normal = Vector2.ZERO
			e.stage = "pounce"
			e.charge = 0.
		return
	e.charge = 0.
	if e.wait>0.:
		if distance>=3.:
			return
		var along: float = diff.dot(e.normal.orthogonal())
		if absf(along)>.15:
			e.dir = -signf(along)
	else:
		e.replan -= dt
		if e.replan<=0.:
			e.has_route = find_route(e,s,dt)
			e.replan = .45
		if not e.has_route:
			return
	crawl(e,world,dt*SPEED)
