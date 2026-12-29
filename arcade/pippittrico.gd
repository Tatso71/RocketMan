extends RefCounted
## One authored roost. The colony shares sight and attack timing, but each bat
## is an independent ray / blast target and owns a permanent ceiling slot.
const NAME := "Pippilettrico"
const ALBUM_ID := "pippittrico"
const SMALL := 5
const COUNT := 10
const DEFAULT_ROOST := {"count":COUNT,"wings":2}
const WING_ITEM := "bat_wing"
const HALF_WIDTH := 3
const HALF := Vector2(.15,.16)
const WING_CLEARANCE := Vector2(.54,.21)
const WAKE := 2.85
const SIGHT := 9.
const LOSE_TIME := 2.6
const WINDUP := .22
const FLASH := .28
const BITE_GAP := 1.05
const ENTRY_LEAD := .42
const FILE_GAP := .21
enum Mode { SLEEP, HUNT, RETURN }
enum Phase { HANG, DROP, FLY, AIM, DIVE, RECOIL, HOME }

# A crossing is only learned from a visible descent or ascent. Bats arriving
# at the same lip share a release time so narrow shafts are flown in file.
class Passage:
	var center: Vector2
	var direction: float
	var width: int
	var exit_y: float
	var available := 0.
	var next: Passage

class Bat:
	var home: Vector2
	var p: Vector2
	var velocity := Vector2.ZERO
	var phase := Phase.HANG
	var age := 0.
	var seed: float
	var flap: float
	var flash := 0.
	var goal: Vector2
	var route: Array[Vector2] = []
	var trail := PackedVector2Array()
	var passage: Passage
	var crossing := false
	var tuck := 0.
	var dead := false

	func change(next: Phase) -> void:
		phase = next
		age = 0.

var origin: Vector2
var bats: Array[Bat] = []
var mode := Mode.SLEEP
var alive: int
var wings_left: int
var lost := 0.
var last_seen: Vector2
var attack_wait := 0.
var striker: Bat
var observed_edge := Vector2i.ZERO
var last_passage: Passage

static func half_width(count: int) -> int:
	return 1 if count==SMALL else HALF_WIDTH

static func slot(index: int, count: int) -> Vector2:
	return Vector2((index-(count-1)*.5)*.59+.038*sin(4.1*index),-.395-.035*sin(2.3*index))

static func wing_limit(count: int) -> int:
	return 1 if count==SMALL else 2

func _init(at: Vector2, roost := DEFAULT_ROOST) -> void:
	origin = at
	alive = roost.count
	wings_left = roost.wings
	assert(alive in [SMALL,COUNT] and wings_left>=0 and wings_left<=wing_limit(alive))
	for i in alive:
		var b := Bat.new()
		b.home = at+slot(i,alive)
		b.p = b.home
		b.seed = i*2.4+at.x
		b.flap = b.seed
		bats.append(b)

func wake(s, source: Vector2) -> void:
	if mode==Mode.HUNT or alive==0:
		return
	mode = Mode.HUNT
	observed_edge = Vector2i.ZERO
	last_passage = null
	lost = 0.
	last_seen = source
	attack_wait = .58
	s.emit("bat_wake",source)
	for b in bats:
		if b.dead:
			continue
		if b.phase==Phase.HANG:
			# Outer perches can fit a folded bat but not its full wingspan.
			if s.world.blocked(b.p,WING_CLEARANCE):
				b.tuck = 1.
			b.change(Phase.DROP)
			b.age = -minf(.32,.048*source.distance_to(b.p))-.04*absf(sin(b.seed))
		else:
			b.change(Phase.FLY)
			b.route.clear()

func hit_ceiling(s, cell: Vector2i) -> void:
	if cell.y==int(origin.y) and absi(cell.x-floori(origin.x))<=half_width(bats.size())+1:
		wake(s,Vector2(cell)+Vector2(.5,0.))

func kill(h, s, b: Bat) -> void:
	if b.dead:
		return
	b.dead = true
	alive -= 1
	h.gone = alive==0
	if b==striker:
		striker = null
		attack_wait = .38
	s.emit("bat_pop",b.p)
	s.album.record(ALBUM_ID,s.world.planet)
	wake(s,b.p)

func blast(h, s, at: Vector2, radius: float, lethal: bool, bomb := false) -> void:
	for b in bats:
		if b.dead:
			continue
		var distance := b.p.distance_to(at)
		if distance<radius+1.6 and s.world.clear_path(at,b.p):
			if lethal and distance<radius:
				kill(h,s,b)
				if bomb and wings_left>0:
					s.drop(b.p,1,WING_ITEM)
					wings_left -= 1
			else:
				wake(s,at)

func _sees(s, distance: float) -> bool:
	for b in bats:
		if not b.dead and b.p.distance_squared_to(s.pos)<distance*distance and s.world.clear_path(b.p,s.pos):
			return true
	return false

func _watch_crossing(s) -> void:
	var dir := int(signf(s.vel.y))
	if dir==0:
		return
	var row := floori(s.pos.y+dir*ENTRY_LEAD)
	var edge := Vector2i(row,dir)
	if edge==observed_edge:
		return
	observed_edge = edge
	var x := floori(s.pos.x)
	if s.world.occupied(Vector2i(x,row+dir)):
		return
	var left := x
	var right := x+1
	while left>x-3 and not s.world.occupied(Vector2i(left-1,row)):
		left -= 1
	while right<x+4 and not s.world.occupied(Vector2i(right,row)):
		right += 1
	# Detect the edge of a floor, not the walls of the room or each
	# successive rung inside the same shaft.
	var lip := false
	for wall: int in [left-1,right]:
		if s.world.occupied(Vector2i(wall,row)) and not s.world.occupied(Vector2i(wall,row-dir)):
			lip = true
	if not lip:
		return
	# Only use lanes with room on both sides of the floor. A ledge on
	# the lower level can make the usable gap narrower than the opening.
	for side in [-1,1]:
		for i in range(x-1,left-1,-1):
			if s.world.occupied(Vector2i(i,row+side)):
				left = i+1
				break
		for i in range(x+1,right):
			if s.world.occupied(Vector2i(i,row+side)):
				right = i
				break
	var gate := Passage.new()
	gate.direction = dir
	gate.width = right-left
	gate.center = Vector2((left+right)*.5,row+.5)
	gate.exit_y = gate.center.y+dir*.92
	if gate.width==1:
		# Keep the wings folded until the last narrow row has cleared.
		for i in range(1,ceili(SIGHT)):
			var next := Vector2(gate.center.x,gate.center.y+dir*i)
			if s.world.blocked(next,HALF) or not _narrow(s.world,next):
				break
			gate.exit_y += dir
	# Keep the first opening for bats still waiting there when the leader
	# sees Elio take another ladder.
	if last_passage and last_passage.direction==dir:
		last_passage.next = gate
	last_passage = gate
	for b in bats:
		if b.dead or (b.p.y-gate.center.y)*dir>=0.:
			continue
		if b.passage and b.passage.direction==dir:
			continue
		if b==striker:
			striker = null
			b.change(Phase.FLY)
		b.crossing = false
		b.passage = gate

func _narrow(world, p: Vector2) -> bool:
	var c := Vector2i(p.floor())
	return world.occupied(c+Vector2i.LEFT) and world.occupied(c+Vector2i.RIGHT)

func step(s, dt: float) -> void:
	if mode==Mode.SLEEP:
		if origin.distance_squared_to(s.pos)>49. or not _sees(s,WAKE):
			return
		wake(s,s.pos)
	if mode==Mode.HUNT:
		if _sees(s,SIGHT):
			lost = 0.
			last_seen = s.pos
			_watch_crossing(s)
		else:
			lost += dt
		if lost>=LOSE_TIME:
			mode = Mode.RETURN
			last_passage = null
			striker = null
			for b in bats:
				if not b.dead:
					b.passage = null
					b.crossing = false
					b.change(Phase.HOME)
		elif not striker and lost==0.:
			attack_wait -= dt
			if attack_wait<=0. and s.bite_wait<=0. and s.invulnerable<=0.:
				_choose_striker(s)
	var hanging := 0
	for b in bats:
		if b.dead:
			continue
		b.age += dt
		if b.phase==Phase.HOME:
			var ahead := b.p+Vector2(0,signf(b.velocity.y)*.65)
			var fold := _narrow(s.world,b.p) or _narrow(s.world,ahead)
			b.tuck = move_toward(b.tuck,1. if fold else 0.,dt*8.)
		elif b.tuck>0. and not b.passage and not s.world.blocked(b.p,WING_CLEARANCE):
			b.tuck = move_toward(b.tuck,0.,dt*5.)
		b.flash = maxf(0.,b.flash-dt)
		b.flap += dt*(39.+5.*sin(b.seed)+3.*cos(s.time*6.+b.seed)+minf(b.velocity.length(),6.))
		match b.phase:
			Phase.HANG: hanging += 1
			Phase.HOME: _home(s.world,b,dt)
			Phase.DROP:
				if b.age<0.:
					continue
				if b.age<dt:
					s.emit("bat_dust",b.home)
				_move(s.world,b,Vector2(.68*sin(b.seed),-4.7),dt,23.)
				if b.age>.21:
					b.change(Phase.FLY)
			Phase.FLY: _flock(s,b,dt)
			Phase.AIM,Phase.DIVE,Phase.RECOIL: _strike(s,b,dt)
	if hanging==alive:
		mode = Mode.SLEEP

func _choose_striker(s) -> void:
	if _narrow(s.world,s.pos):
		return
	var nearest := 2.65
	for b in bats:
		if b.dead or b.phase!=Phase.FLY or b.passage or b.tuck>0.:
			continue
		var d := b.p.distance_to(s.pos)
		if d<nearest and s.world.clear_path(b.p,s.pos):
			nearest = d
			striker = b
	if striker:
		striker.change(Phase.AIM)
		striker.goal = striker.p+(striker.p-last_seen).normalized()*.29+Vector2(0,.15)
		s.emit("bat_dive",striker.p)

func _strike(s, b: Bat, dt: float) -> void:
	if b.phase==Phase.AIM:
		_move(s.world,b,(b.goal-b.p)*9.,dt,44.)
		if b.age>=WINDUP:
			b.change(Phase.DIVE)
		return
	if b.phase==Phase.RECOIL:
		_move(s.world,b,b.velocity*exp(-5.*dt),dt,42.)
		if b.age>.34:
			b.change(Phase.FLY)
		return
	var target := last_seen+Vector2(0,.16)
	_move(s.world,b,b.p.direction_to(target)*10.8,dt,66.)
	if b.p.distance_to(target)<.46 and s.world.clear_path(b.p,s.pos) and lost==0.:
		if s.invulnerable<=0. and s.bite_wait<=0. and s.hearts>0.:
			s.lose_hearts(.25,"Morso elettrico del "+NAME)
			s.bite_wait = BITE_GAP
			b.flash = FLASH
			s.emit("bat_bite",b.p)
	elif b.age<.43:
		return
	b.velocity = (b.p-target).normalized()*4.6+Vector2(0,2.1)
	b.change(Phase.RECOIL)
	striker = null
	attack_wait = .64

# Align before steering past the lip. Aiming straight at Elio here would
# drive the wing into the wall, especially if he hugged a side of the gap.
func _pass(s, b: Bat, dt: float) -> void:
	var gate := b.passage
	var dir := gate.direction
	var tight := gate.width==1
	var lane := gate.center.x+sin(b.seed)*maxf(0.,gate.width*.5-.69)
	var entry := Vector2(lane,gate.center.y-dir*.91)
	if not b.crossing:
		var distance := b.p.distance_to(entry)
		if tight and distance<.78 and s.time>=gate.available-.16:
			b.tuck = move_toward(b.tuck,1.,dt*8.)
		if distance<.23 and s.time>=gate.available and (not tight or b.tuck>=.99):
			b.crossing = true
			gate.available = s.time+(FILE_GAP if tight else .13/gate.width)
		else:
			var steer := (entry-b.p)*7.
			for other in bats:
				if other==b or other.dead or other.passage!=gate or other.crossing:
					continue
				var diff := b.p-other.p
				if diff.length_squared()<.36 and other.p.distance_squared_to(entry)<distance*distance:
					steer += diff.normalized()*(.6-diff.length())*9.
			_move(s.world,b,steer.limit_length(4.5),dt,30.)
			return
	var aim := Vector2(lane,gate.exit_y+dir*.24)
	_move(s.world,b,((aim-b.p)*8.).limit_length(4.8),dt,28.)
	if (b.p.y-gate.exit_y)*dir>=0.:
		b.crossing = false
		b.passage = gate.next

func _flock(s, b: Bat, dt: float) -> void:
	if b.passage:
		if not b.crossing and (last_seen.y-b.passage.center.y)*b.passage.direction< -(.5+ENTRY_LEAD+.1):
			b.passage = null # Elio turned back before entering.
		else:
			_pass(s,b,dt)
			return
	var a: float = b.seed+s.time*(1.85+.34*cos(b.seed))
	var radius := 1.38+.52*sin(b.seed*4.+s.time*3.1)
	var target := last_seen+Vector2(cos(a)*radius,.62+.71*sin(a*1.56)+.19*sin(4.7*a))
	if s.world.blocked(target,HALF):
		target = target.lerp(last_seen,.56)
	var steer := (target-b.p)*4.4
	for other in bats:
		if b==other or other.dead:
			continue
		var diff := b.p-other.p
		if diff.length_squared()<.53:
			steer += diff.normalized()*(.73-diff.length())*10.
	var speed := 3.6+.38*sin(b.seed)
	if lost>0.:
		speed *= .45
	_move(s.world,b,steer.limit_length(speed),dt,29.)

func _move(world, b: Bat, desired: Vector2, dt: float, acceleration: float) -> void:
	b.velocity = b.velocity.move_toward(desired,dt*acceleration)
	var before := b.p
	var half_size := HALF if b.phase==Phase.HOME else WING_CLEARANCE.lerp(HALF,smoothstep(0.,1.,b.tuck))
	b.p = world.slide(b.p,Vector2(b.velocity.x*dt,0),half_size)
	b.p = world.slide(b.p,Vector2(0,b.velocity.y*dt),half_size)
	b.velocity = (b.p-before)/dt
	if b.phase in [Phase.DIVE,Phase.HOME] and b.velocity.length_squared()>12.:
		b.trail.push_back(before)
		if b.trail.size()>8:
			b.trail.remove_at(0)
	elif not b.trail.is_empty():
		b.trail.remove_at(0)

# A chase can round a corner or enter a shaft. Search only on return, when
# the straight flight to the original perch would clip a wall.
func _route(world, b: Bat) -> void:
	var start := Vector2i(b.p.floor())
	var end := Vector2i(b.home.floor())
	var queue := [start]
	var previous := {start:start}
	var i := 0
	while i<queue.size() and not previous.has(end):
		var c: Vector2i = queue[i]
		i += 1
		for delta: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n := c+delta
			if previous.has(n) or n.y<world.BOTTOM or world.blocked(Vector2(n)+Vector2(.5,.5),HALF):
				continue
			previous[n] = c
			queue.append(n)
	if previous.has(end):
		while end!=start:
			b.route.append(Vector2(end)+Vector2(.5,.5))
			end = previous[end]

func _home(world, b: Bat, dt: float) -> void:
	var d := b.p.distance_to(b.home)
	if d<.04:
		b.p = b.home
		b.tuck = 0.
		b.velocity = Vector2.ZERO
		b.route.clear()
		b.trail.clear()
		b.change(Phase.HANG)
		return
	if not b.route.is_empty() and b.p.distance_to(b.route.back())<.18:
		b.route.pop_back()
	if b.route.is_empty() and (b.age<=dt or fmod(b.age,.5)<dt):
		if not world.clear_path(b.p,b.home) or (b.age>.4 and b.velocity.length()<.1):
			_route(world,b)
	var target: Vector2 = b.home if b.route.is_empty() else b.route.back()
	_move(world,b,((target-b.p)*8.).limit_length(5.6),dt,40.)
