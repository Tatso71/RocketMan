extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const BELLY := Vector2(0,-.13)
const HALF := Vector2(.42,.42)
const LEVELS := ["Nox"]
const RANGE := 6.
const BLINK_WARNING := .45
const BLINK_COOLDOWN := 5.
const ARRIVAL := .3
const HEAL_DELAY := .85
const HEAL_TIME := 1.15
const DIRS := [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]

# The cargo dictionary itself changes hands. A friend stays in the roster
# for its model, but cannot follow, be captured or be banked while stolen.
var cargo := {}
var at := Vector2.ZERO
var dropped := false
var slot := -1
var delay := 4.
var route: Array[Vector2] = []
var rethink := 0.
var active := false

func eligible(s) -> bool:
	if s.at_ship() or s.belt.cloak>0.:
		return false
	if s.cargo_used()>0 or s.world.planet in LEVELS:
		return true
	for f in s.friends:
		if not s.joined.has(f.kind) and s.pos.distance_to(f.p)<=RANGE and s.world.clear_path(s.pos,f.p):
			return true
	return false

func gas_position(s, i: int) -> Vector2:
	var n: int = s.joined.size()-s.aboard.size()+i
	return s.pos+s.sway+Vector2(-s.facing*(.99+.79*(n%5)),1.+.95*floorf(n/5.)+.06*sin(4.*s.time+i))

func _take(s, e: Dictionary) -> void:
	var nearest := INF
	var item := {}
	var index := -1
	var target: Vector2 = s.pos
	for i in s.gas_cargo.size():
		var p := gas_position(s,i)
		if e.p.distance_to(p)<nearest and not s.world.solid(p):
			nearest = e.p.distance_to(p)
			index = i
			target = p
	for f in s.friends:
		if s.transporting(f.kind) and e.p.distance_to(f.p)<nearest and not s.world.solid(f.p):
			nearest = e.p.distance_to(f.p)
			item = f
			target = f.p
	e.target = target
	if e.arrival>0. or nearest>.72 or not s.world.clear_path(e.p,target):
		return
	if item.is_empty():
		cargo = s.gas_cargo.pop_at(index)
	else:
		cargo = item
		s.joined.erase(item.kind)
		item.stolen = true
		item.erase("push")
	_position_cargo(e.p+BELLY)
	rethink = 0.
	s.emit("theft",at)

func release(s, e: Dictionary) -> void:
	e.charge = 0.
	active = false
	delay = 22.
	route.clear()
	if not cargo.is_empty():
		dropped = true
		_position_cargo(e.p)
		s.emit("freed",at)

func recover(s) -> void:
	if not dropped or s.pos.distance_to(at)>1.05 or not s.world.clear_path(s.pos,at):
		return
	if s.cargo_used()>=s.levels.cargo:
		s._full_hint()
		return
	if cargo.has("kind"):
		cargo.erase("stolen")
		s.joined[cargo.kind] = s.joined.size()
	else:
		s.gas_cargo.append(cargo)
	cargo = {}
	dropped = false
	s.emit("recovered",at)

func lose(s) -> void:
	if cargo.has("kind"):
		cargo.erase("stolen")
		s.joined[cargo.kind] = s.joined.size()
	cargo = {}
	dropped = false
	route.clear()
	rethink = 0.

func hit(e: Dictionary) -> bool:
	# Keep already regenerated health when the next hit interrupts healing.
	e.wounds = remaining_damage(e)+1.
	e.heal = 0.
	e.grace = .16
	return e.wounds>=3.

func _open(world: Burrow, p: Vector2) -> bool:
	return not world.blocked(p,HALF) and not world.wet(p) and not world.shower(p)

# Bounded breadth-first search. Score the whole reachable pocket, including
# bends behind cover. Prefer routes with exits over deep dead ends.
func plan(world: Burrow, start: Vector2, target: Vector2, fleeing: bool) -> void:
	route.clear()
	var origin := Vector2i(start.floor())
	var queue: Array[Vector2i] = [origin]
	var parent := {origin:origin}
	var depth := {origin:0}
	var best := origin
	var score := -INF
	var cursor := 0
	while cursor<queue.size() and cursor<300:
		var cell := queue[cursor]
		cursor += 1
		var point := Vector2(cell)+Vector2(.5,.5)
		if not fleeing and cell==Vector2i(target.floor()):
			best = cell
			break
		var exits := 0
		for dir: Vector2i in DIRS:
			var next := cell+dir
			var p := point+Vector2(dir)
			if not _open(world,p) or (fleeing and p.y>maxf(2.5,start.y)):
				continue
			# Leave room for the astronaut's helmet or feet.
			if world.blocked(p+Vector2(0,.16),Vector2(.29,.65)) and world.blocked(p-Vector2(0,.16),Vector2(.29,.65)):
				continue
			exits += 1
			if not parent.has(next) and depth[cell]<12:
				parent[next] = cell
				depth[next] = depth[cell]+1
				queue.append(next)
		var d := point.distance_to(target)
		var value := -d
		if fleeing:
			value = minf(9.,d)-.12*depth[cell]+.38*exits
			if not world.clear_path(point,target):
				value += 2.
			if exits<2:
				value -= 3.
		if value>score:
			score = value
			best = cell
	while best!=origin:
		route.push_front(Vector2(best)+Vector2(.5,.5))
		best = parent[best]
	var centre := Vector2(origin)+Vector2(.5,.5)
	if not route.is_empty() and not start.is_equal_approx(centre) and _open(world,centre):
		var turn: Vector2 = route[0]-centre
		if absf(turn.cross(start-centre))>.05:
			route.push_front(centre)

# The warning travels with the player but stays on the announced side.
func _blink(s, e: Dictionary, dt: float) -> bool:
	if e.wait>0. or e.target==s.pos:
		return false
	if e.charge==0.:
		if e.p.distance_to(e.target)<2.4 or e.p.distance_to(s.pos)>9.:
			return false
		e.blink_offset = Vector2(-1.85*s.facing,.85)
	var dest: Vector2 = s.pos+e.blink_offset
	if (e.blink_offset.x*s.facing>=0. or not _open(s.world,dest)
		or not s.world.clear_path(s.pos,dest)
		or s.enemies.any(func(other): return other.index!=e.index and other.p.distance_to(dest)<.9)):
		e.charge = 0.
		e.wait = .6
		return false
	e.charge += dt/BLINK_WARNING
	if e.charge>=1.:
		e.p = dest
		e.erase("push")
		e.charge = 0.
		e.wait = BLINK_COOLDOWN
		e.arrival = ARRIVAL
		s.emit("blink_pop",dest)
		route.clear()
		rethink = 0.
	return true

func step(s, e: Dictionary, dt: float) -> void:
	e.grace = maxf(0.,e.grace-dt)
	if e.wounds>0.:
		e.heal += dt
		if e.heal>=HEAL_DELAY+HEAL_TIME:
			e.wounds = 0.
	e.wait = maxf(0.,e.wait-dt)
	e.arrival = maxf(0.,e.arrival-dt)
	var fleeing := not cargo.is_empty()
	if not fleeing and s.pos.distance_to(e.p)>16.:
		s.enemies.erase(e)
		s.emit("vanish",e.p,e)
		release(s,e)
		return
	if not fleeing and s.belt.cloak<=0. and not s.at_ship():
		_take(s,e)
		fleeing = not cargo.is_empty()
	elif not fleeing:
		e.charge = 0.
		return
	if not fleeing and _blink(s,e,dt):
		return
	e.charge = 0.
	if not fleeing and s.cargo_used()==0 and e.p.distance_to(s.pos)<2.5:
		return
	var target: Vector2 = s.pos if fleeing else e.target
	rethink -= dt
	if rethink<=0.:
		plan(s.world,e.p,target,fleeing)
		rethink = .32
	var goal: Vector2 = e.p
	if not route.is_empty():
		goal = route[0]
	elif not fleeing and e.p.distance_to(target)<1.5:
		goal = target
	var next: Vector2 = e.p.move_toward(goal,dt*(4.8 if fleeing else 4.6))
	if _open(s.world,next):
		e.p = next
		if not route.is_empty() and e.p.is_equal_approx(goal):
			route.pop_front()
	else:
		rethink = 0.
	if fleeing:
		_position_cargo(e.p+BELLY)

func _position_cargo(point: Vector2) -> void:
	at = point
	if cargo.has("kind"):
		cargo.p = at

func remaining_damage(e: Dictionary) -> float:
	return e.wounds*(1.-clampf((e.heal-HEAL_DELAY)/HEAL_TIME,0.,1.))

func health(e: Dictionary) -> float:
	return 1.-remaining_damage(e)/3.
