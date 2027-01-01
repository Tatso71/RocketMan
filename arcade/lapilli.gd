extends RefCounted

const Mine = preload("res://arcade/vulcania_mine.gd")
const Liquid = preload("res://arcade/liquid_catalog.gd")
const COUNT := 16
const HALF := Vector2(.13,.13)
const CENTER := Vector2(.5,.5)

var positions := PackedVector2Array()
var angles := PackedFloat32Array()
var paths: Array[Curve2D] = []
var perch: Vector2i
var age := 0.
var duration := 0.
var pause := .9
var ready_at := 0.
var visited_lava := false

const ITEM := "earth_shard"
const NAME := Mine.LAPILLI
var home: Vector2
const OPEN := 1.55
const WARNING := .6
const PASS := .86
const RETURN := .68
const RAIDERS := 6
var guarding := false
var raid := -1.
var next_raid := 0.
var side := 1.
var target := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var ranks := PackedInt32Array()
var delays := PackedFloat32Array()
var bends := PackedFloat32Array()
var speeds := PackedFloat32Array()

# The original nest coordinate identifies the shard even when it is carried away.
static func fits(world,at: Vector2) -> bool:
	return not world.blocked(at+Vector2(0,.35),Vector2(1.48,.9))

func shard_at(p: Vector2) -> Dictionary:
	return {"kind":ITEM,"nest":home,"p":p,"v":Vector2.ZERO,"phase":0.,"age":0.}

func reveal() -> float:
	if not guarding:
		return 1.
	if raid<0.:
		return 0.
	return smoothstep(.16,WARNING,raid)*(1.-smoothstep(WARNING+OPEN,WARNING+OPEN+RETURN,raid))

# Hold each random choice for a whole manoeuvre, including its return.
func _shuffle_flight() -> void:
	for i in COUNT:
		var j := rng.randi_range(0,i)
		ranks[i] = ranks[j]
		ranks[j] = i
		delays[i] = rng.randf()
		bends[i] = rng.randf_range(-1.,1.)
		speeds[i] = rng.randf()

func _rank(i: int) -> int:
	return ranks[i]

func flash(i: int) -> float:
	if chase==Chase.HUNT and stunned[i]<=0.:
		return smoothstep(0.,WARNING,grab)*.65
	if raid<0. or _rank(i)>=RAIDERS:
		return 0.
	return smoothstep(0.,WARNING,raid)*(1.-smoothstep(WARNING,WARNING+.38,raid))

enum Chase { OFF, HUNT, CARRY, DROPPED, HOME }
var chase := Chase.OFF
var anger := 0.
var grab := 0.
var grace := 0.
var cargo := {}
var stunned := PackedFloat32Array()
var velocity := PackedVector2Array()
var routes := {}
var destination := Vector2i.MAX
var refresh := 0.

func release() -> void:
	guarding = false
	cargo = {}
	_shuffle_flight()
	raid = -1.
	chase = Chase.HUNT
	grab = 0.
	grace = 1.15

func _drop() -> void:
	chase = Chase.DROPPED
	grace = 3.
	grab = 0.

func ray(s,reach: float) -> int:
	if chase not in [Chase.HUNT,Chase.CARRY]:
		return -1
	var hit := -1
	for i in positions.size():
		var delta: Vector2 = positions[i]-s.pos
		var d := delta.dot(s.aim)
		if stunned[i]<=0. and d>=0. and d<reach and absf(delta.cross(s.aim))<.32 and s.world.clear_path(s.pos,positions[i]):
			hit = i
			reach = d
	return hit

func scatter(s,p: Vector2,radius: float,bomb: bool) -> void:
	if chase not in [Chase.HUNT,Chase.CARRY]:
		return
	var hits: Array[int] = []
	for i in positions.size():
		if positions[i].distance_to(p)<=radius and s.world.clear_path(p,positions[i]):
			if bomb:
				hits.assign(range(COUNT))
				break
			if stunned[i]<=0.:
				hits.append(i)
	if hits.is_empty():
		return
	if not bomb:
		hits.sort_custom(func(a,b): return positions[a].distance_squared_to(p)<positions[b].distance_squared_to(p))
		hits.resize(mini(4,hits.size()))
	for i in hits:
		stunned[i] = 3. if bomb else 1.6
		velocity[i] = Vector2.from_angle(i*2.4+rng.randf_range(-.4,.4))*8.
	grab = 0.
	grace = maxf(grace,3. if bomb else .45)
	if chase==Chase.CARRY and (bomb or p.distance_to(cargo.p)<1.1):
		_drop()

# One reverse search for all sixteen fliers, also through one-cell ladder shafts.
func _navigate(w,goal: Vector2,dt: float) -> void:
	refresh -= dt
	var cell := Vector2i(goal.floor())
	if destination==cell and refresh>0.:
		return
	refresh = .45
	destination = cell
	routes.clear()
	var queue: Array[Vector2i] = [cell]
	routes[cell] = cell
	var head := 0
	while head<queue.size():
		var c := queue[head]
		head += 1
		for offset: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var n := c+offset
			if routes.has(n) or n.y<w.BOTTOM or w.blocked(Vector2(n)+CENTER,HALF):
				continue
			routes[n] = c
			queue.append(n)

func _waypoint(w,p: Vector2,goal: Vector2) -> Vector2:
	var here := Vector2i(p.floor())
	if here==destination:
		return goal
	if not routes.has(here):
		return p
	var next: Vector2i = routes[here]
	var a := Vector2(next)+CENTER
	if not w.clear_path(p,a):
		return Vector2(here)+CENTER
	if next!=destination and w.clear_path(p,Vector2(routes[next])+CENTER):
		return Vector2(routes[next])+CENTER
	return a

func _pursue(s,dt: float) -> void:
	grace = maxf(0.,grace-dt)
	if chase==Chase.HUNT and not s.carried_shards.has(home):
		chase = Chase.HOME
		grab = 0.
	var goal := Vector2(perch)+CENTER
	if chase==Chase.HUNT:
		goal = s.thief.ingredient_position(s,ITEM)
	elif chase==Chase.CARRY:
		_navigate(s.world,home,dt)
		var carry: Vector2 = cargo.p
		var to := _waypoint(s.world,carry,home)
		cargo.p = carry.move_toward(to,dt*(1.55+.24*sin(s.time*4.)))
		if cargo.p.distance_to(home)<.06:
			cargo.p = home
			cargo = {}
			guarding = true
			chase = Chase.OFF
			next_raid = s.time+1.
			return
		goal = cargo.p
	elif chase==Chase.DROPPED:
		goal = cargo.p
	if chase!=Chase.CARRY:
		_navigate(s.world,goal,dt)
	var contact := false
	var nearby := 0
	var settled := 0
	for i in COUNT:
		var p := positions[i]
		var orbit := _orbit(i,s.time)
		var speed := 4.8+.85*speeds[i]
		var dest := goal+orbit
		if chase in [Chase.HUNT,Chase.DROPPED]:
			var spread := 2.6 if chase==Chase.HUNT else 3.4
			dest = goal+orbit*lerpf(spread,.7,smoothstep(0.,WARNING,grab))
		if s.world.blocked(dest,HALF):
			dest = goal
		if not s.world.clear_path(p,dest):
			dest = _waypoint(s.world,p,home if chase==Chase.CARRY else goal)
		if stunned[i]>0.:
			stunned[i] = maxf(0.,stunned[i]-dt)
			velocity[i] *= exp(-4.*dt)
			velocity[i] += orbit*dt*5.
		else:
			var steer := ((dest-p)*6.).limit_length(speed)
			velocity[i] = velocity[i].move_toward(steer,dt*22.)
			if p.distance_to(goal)<1.15 and s.world.clear_path(p,goal):
				nearby += 1
				contact = contact or p.distance_to(goal)<.48
			if p.distance_to(goal)<.4:
				settled += 1
		var q: Vector2 = s.world.slide(p,Vector2(velocity[i].x*dt,0),HALF)
		q = s.world.slide(q,Vector2(0,velocity[i].y*dt),HALF)
		_move(i,q,dt)
	if chase==Chase.HOME and settled==COUNT:
		chase = Chase.OFF
		pause = .25
	elif chase in [Chase.HUNT,Chase.DROPPED]:
		if grace>0. or nearby<4 or s.climbing or s.captor or s.world.blocked(goal,HALF):
			grab = 0.
			return
		grab += dt
		if grab<WARNING or not contact:
			return
		if chase==Chase.HUNT:
			s.carried_shards.erase(home)
			s.pending_ingredients[ITEM] -= 1
			if s.pending_ingredients[ITEM]==0:
				s.pending_ingredients.erase(ITEM)
				s.ingredient_flights.erase(ITEM)
			cargo = shard_at(goal)
			s.loot.append(cargo)
		chase = Chase.CARRY
		grab = 0.

func _move(i: int,p: Vector2,dt: float) -> void:
	var delta := p-positions[i]
	if delta.length_squared()>.000001:
		angles[i] = lerp_angle(angles[i],delta.angle(),1.-exp(-dt*13.))
	positions[i] = p

func _defend(s,dt: float) -> void:
	if raid>=0.:
		raid += dt
		if raid>WARNING+OPEN+RETURN:
			raid = -1.
			next_raid = s.time+1.35
	elif s.time>=next_raid and s.pos.distance_to(home)<5. and s.world.clear_path(home,s.pos):
		target = s.pos
		side = signf(target.x-home.x) if target.x!=home.x else 1.
		_shuffle_flight()
		raid = 0.

func _patrol(i: int,t: float) -> Vector2:
	var swirl := _orbit(i,t)
	var nest := home+Vector2(0,.1)+swirl*Vector2(1.48,1.14)
	if raid<0.:
		return nest
	var rank := _rank(i)
	var wing := side if rank<RAIDERS or rank%2==0 else -side
	var gate := home+Vector2(wing*1.35,.49)+swirl*1.32
	var opening := smoothstep(.025+.20*delays[i],WARNING-.08*speeds[i],raid)
	var closing := smoothstep(WARNING+OPEN+.17*speeds[i],WARNING+OPEN+RETURN,raid)
	var p := nest.lerp(gate,opening*(1.-closing))
	if rank>=RAIDERS:
		return p
	# Lock the aim at detection. A jump or a change of direction dodges the pass.
	var v := clampf((raid-WARNING-.24*delays[i])/(PASS-.20+.16*speeds[i]),0.,1.)
	var strike := sin(PI*v)
	var arc := .32*bends[i]*sin(TAU*v)*strike
	return p.lerp(target+Vector2(0,.19*bends[i]),strike*strike)+Vector2(0,arc)

func _init(at: Vector2,seed_value: int) -> void:
	home = at
	rng.seed = seed_value ^ hash(home)
	stunned.resize(COUNT)
	velocity.resize(COUNT)
	ranks.resize(COUNT)
	delays.resize(COUNT)
	bends.resize(COUNT)
	speeds.resize(COUNT)
	perch = Vector2i(home.floor())
	guarding = true
	for i in COUNT:
		positions.append(_patrol(i,0.))
		var heading := _orbit(i,.01)-_orbit(i,0.)
		angles.append(heading.angle())

func _anchor(span: Vector4) -> Vector2i:
	return Vector2i(floori(span.x+span.z*.5),int(span.y)+2)

func _orbit(i: int,t: float) -> Vector2:
	var phase := i*2.4+t*(2.14+.43*sin(i*3.71))+.31*sin(2.6*t+i)
	if i%4==1:
		phase = -phase
	var radius := .23+.062*sin(3.1*t+i*1.72)+.055*cos(i*2.37)
	return Vector2.from_angle(phase)*radius

# Round the turns inside open cells. The second current favours unused passages.
func _curve(cells: Array[Vector2i]) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = .05
	curve.add_point(Vector2(cells[0])+CENTER)
	for n in range(1,cells.size()-1):
		var p := Vector2(cells[n])+CENTER
		var incoming := Vector2(cells[n]-cells[n-1])
		var outgoing := Vector2(cells[n+1]-cells[n])
		if incoming!=outgoing:
			curve.add_point(p-incoming*.43,Vector2.ZERO,incoming*.24)
			curve.add_point(p+outgoing*.43,-outgoing*.24)
	curve.add_point(Vector2(cells[-1])+CENTER)
	return curve

func _depart(s) -> void:
	var w = s.world
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(perch-Vector2i(16,6),Vector2i(33,13))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			var c := Vector2i(x,y)
			if w.blocked(Vector2(c)+CENTER,HALF):
				grid.set_point_solid(c)
	var targets := {}
	for plate in Mine.spans(w):
		var c := _anchor(plate)
		var phase := fposmod(s.time+plate.w,Mine.PERIOD)
		var score := 4. if phase>=Mine.HOT-1.6 and phase<Mine.COOL else 0.
		targets[c] = score-Vector2(perch).distance_to(c)
	if not visited_lava:
		for c: Vector2i in w.liquid.water:
			if w.liquid.kinds[c]==Liquid.LAVA and w.liquid.water[c]>.2 and not w.liquid.water.has(c+Vector2i.DOWN):
				targets[c+Vector2i.DOWN] = 18.-Vector2(perch).distance_to(c)
	var best := -INF
	var route: Array[Vector2i] = []
	for c: Vector2i in targets:
		if c==perch or not grid.is_in_boundsv(c) or targets[c]<=best:
			continue
		var trial := grid.get_id_path(perch,c)
		if trial.size()>1 and trial.size()<=21:
			route = trial
			best = targets[c]
	if route.is_empty():
		pause = 1.
		return
	for c in route:
		grid.set_point_weight_scale(c,4.)
	var alternate := grid.get_id_path(perch,route[-1])
	_shuffle_flight()
	paths = [_curve(route),_curve(alternate if alternate.size()<=route.size()+3 else route)]
	perch = route[-1]
	visited_lava = w.liquid.kinds.get(perch+Vector2i.UP)==Liquid.LAVA
	duration = maxf(paths[0].get_baked_length(),paths[1].get_baked_length())/3.6
	age = 0.

func step(s,dt: float) -> void:
	if positions.is_empty():
		return
	anger = move_toward(anger,1. if chase in [Chase.HUNT,Chase.CARRY,Chase.DROPPED] else 0.,dt*3.)
	if chase!=Chase.OFF:
		_pursue(s,dt)
		return
	if guarding:
		_defend(s,dt)
	elif paths.is_empty():
		pause -= dt
		if pause<=0.:
			_depart(s)
	age += dt
	for i in COUNT:
		var p := Vector2(perch)+CENTER+_orbit(i,s.time)
		if guarding:
			p = _patrol(i,s.time)
		elif not paths.is_empty():
			var curve := paths[i%2]
			var u := clampf((age-.67*delays[i])/(duration*(1.-.13*speeds[i])),0.,1.)
			var d := curve.get_baked_length()*smoothstep(0.,1.,u)
			var tangent := (curve.sample_baked(d+.06)-curve.sample_baked(d-.06)).normalized()
			var spread := tangent.orthogonal()*(.14*sin(6.*s.time+i*2.4)+.11*bends[i])
			var flock := smoothstep(0.,.24,u)*(1.-smoothstep(.76,1.,u))
			p = curve.sample_baked(d)+_orbit(i,s.time).lerp(spread,flock)
		# A newly placed block or a low ceiling can cut a dive short.
		if s.world.blocked(p,HALF) or not s.world.clear_path(positions[i],p):
			continue
		_move(i,p,dt)
		if s.time>=ready_at and s.invulnerable<=0. and not s.captor and s.hearts>0.:
			var gap: Vector2 = (s.pos-p).abs()-s.HALF
			if gap.max(Vector2.ZERO).length_squared()<.0144:
				s._hurt(.25,Vector2.ZERO,"Lapilli disgustosi")
				ready_at = s.time+1.8
	if not paths.is_empty() and age>=duration+.7:
		paths.clear()
		pause = .95
