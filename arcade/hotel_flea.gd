extends RefCounted

const NAME := "Pulce degli alberghi"
const GEMS := ["","blue","green","red","violet","gold"]
const LABELS := ["Nere","Blu","Verdi","Rosse","Viola","Gialle"]
const COLORS := ["201530","1589ff","13db69","ff2639","b54aff","ffcf17"]
const HALF := Vector2(.16,.16)
const GAS_TIME := 1.65
const SHIFT := .32
const WARNING := .4
const RETALIATE := .75
const STAGGER := .65
const FREE_RADIUS := 6.
const RETURN_RADIUS := 10.
const CROWD_TIME := 2.
enum State { WALK, APPROACH, READY, BITE, FLY, REBOUND, RETURN, ROAM, FLUSH }
var state := State.WALK
var last_open: Vector2
var returning := false
var counter := false
var delay := 0.
var center: Vector2
var home: Vector2
var normal := Vector2.ZERO
var heading := Vector2.RIGHT
var color := 0
var depth := 0. # 0 on the back wall, 1 in Elio's plane.
var alert := 0.
var age := 0.
var wait := 0.
var reaction := 0.
var rearm := 0.
var roam_in := 0.
var travel_time := 0.
var from_depth := 0.
var bend := Vector2.ZERO
var stride := 0.
var turn := 0.
var gas_age := GAS_TIME
var cloud := Vector2.ZERO
var spent := false
var gas_next := false
var start := Vector2.ZERO
var target := Vector2.ZERO
var rng := RandomNumberGenerator.new()

func _init(p: Vector2) -> void:
	home = p
	center = p
	last_open = p
	rng.seed = hash(p)
	gas_next = rng.randf()<.5
	heading = Vector2.from_angle(rng.randf_range(-PI,PI))
	roam_in = rng.randf_range(.65,5.6)
	stride = rng.randf_range(0.,TAU)

func enter(next: State) -> void:
	state = next
	age = 0.

func settle(world) -> void:
	normal = Vector2.ZERO
	var nearest := .53
	for n: Vector2 in [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]:
		var d: float = world.reach(center,-n,nearest)
		if d>=nearest or world.blocked(center+n*(HALF.y-d),HALF):
			continue
		nearest = d
		normal = n
	if normal!=Vector2.ZERO:
		center += normal*(HALF.y-nearest)
		heading = normal.orthogonal()*(1. if heading.dot(normal.orthogonal())>=0. else -1.)
		depth = 1.
		enter(State.WALK)
	elif depth>0.:
		enter(State.RETURN)
	else:
		enter(State.WALK)

func hear(p: Vector2,radius: float) -> void:
	if center.distance_squared_to(p)>radius*radius:
		return
	# A noise gives one short chance to respond. Don't queue the entire colony.
	if rearm<=0. and state==State.WALK:
		rearm = rng.randf_range(3.5,5.)
		reaction = .86
		wait = rng.randf_range(.12,.58)
	alert = 3.

func plane_scale() -> float:
	return lerpf(.7,1.,depth)

func kill(h,s) -> void:
	if h.gone:
		return
	h.gone = true
	s.album.record("hotel_flea",s.world.planet)
	s.emit("flea_break",center,1.-depth)
	if color>0:
		s.drop(center,1,GEMS[color],true)

# Pick a destination independently of Elio. Aim into open space and curve
# gently towards another surface, or drift back to the rear wall.
func _take_off(world,away := Vector2.ZERO, occupied := {}) -> bool:
	roam_in = rng.randf_range(3.2,7.)
	var radius := center.distance_to(home)
	var pull := smoothstep(FREE_RADIUS,RETURN_RADIUS,radius)
	for attempt in 5:
		var dir := normal.rotated(rng.randf_range(-1.16,1.16)) if normal!=Vector2.ZERO else Vector2.from_angle(rng.randf_range(-PI,PI))
		if away!=Vector2.ZERO and attempt<4:
			dir = away.rotated(rng.randf_range(-1.35,1.35))
		elif away==Vector2.ZERO and pull>0. and rng.randf()<pull:
			dir = center.direction_to(home).rotated(rng.randf_range(-.85,.85))
		var distance: float = world.reach(center,dir,rng.randf_range(2.4,4.7))-HALF.x
		if distance<1.25 or world.blocked(center+dir*.42,HALF):
			continue
		var landing := center+dir*distance
		if occupied.has(Vector2i(landing.floor())):
			continue
		# A long flight can cross the soft boundary even when it starts well inside.
		var destination_radius := landing.distance_to(home)
		if away==Vector2.ZERO and destination_radius>maxf(FREE_RADIUS,radius):
			if rng.randf()<=smoothstep(FREE_RADIUS,RETURN_RADIUS,destination_radius):
				continue
		start = center
		from_depth = depth
		target = landing
		bend = dir.orthogonal()*rng.randf_range(-.42,.42)
		travel_time = .57+distance*.24
		heading = dir
		enter(State.ROAM)
		return true
	return false

# Sample the whole room together so a crowd sends just one walker away.
static func disperse(s, since: Dictionary) -> void:
	var cells := {}
	for h in s.hazards:
		if not h.flea or h.gone or h.flea.state!=State.WALK or h.flea.reaction>0.:
			continue
		var cell := Vector2i(h.flea.center.floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(h.flea)
	for cell in since.keys():
		if not cells.has(cell) or cells[cell].size()<3:
			since.erase(cell)
	for cell in cells:
		var group: Array = cells[cell]
		if group.size()<3:
			continue
		if not since.has(cell):
			since[cell] = s.time
		if s.time-since[cell]<CROWD_TIME:
			continue
		since[cell] = s.time
		var chosen = group[group[0].rng.randi_range(0,group.size()-1)]
		if not s.world.blocked(chosen.center,HALF) and chosen._take_off(s.world,Vector2.ZERO,cells):
			continue
		# A narrow passage may have no room to fly.
		chosen.heading *= -1.
		chosen.turn = 1.4

func _roam(world) -> void:
	var u := smoothstep(0.,travel_time,age)
	depth = lerpf(from_depth,1.,smoothstep(0.,SHIFT,age))
	var p := start.lerp(target,u)+bend*sin(PI*u)
	var before := center
	center = world.slide(center,p-center,HALF)
	if center.distance_squared_to(before)>.000001:
		heading = before.direction_to(center)
	if u>=1. or center.distance_to(p)>.01:
		settle(world)

func _walk(world,dt: float) -> void:
	turn -= dt
	if turn<=0.:
		turn = rng.randf_range(.65,2.1)
		var pull := smoothstep(FREE_RADIUS,RETURN_RADIUS,center.distance_to(home))
		if pull>0. and rng.randf()<pull:
			if depth==0.:
				heading = center.direction_to(home).rotated(rng.randf_range(-.65,.65))
			elif heading.dot(home-center)<0.:
				heading *= -1.
		elif depth==0.:
			heading = heading.rotated(rng.randf_range(-1.65,1.65))
		elif rng.randf()<.28:
			heading *= -1.
	var travel := dt*(.68+.26*sin(turn*4.))
	stride = fmod(stride+travel*28.,TAU)
	var next := center+heading*travel
	if depth==0.:
		_rear_walk(world,next)
		return
	if not crawl_surface(world,next):
		enter(State.RETURN)

# Shared by the hotel flea and the jumping spiders. False means the support vanished.
func crawl_surface(world,next: Vector2) -> bool:
	if not world.solid(center-normal*.18):
		return false
	if world.blocked(next,HALF):
		# Inside corner: change the supporting face.
		var old := normal
		normal = -heading
		heading = old
		center = world.slide(center,-normal*.08,HALF)
	elif not world.solid(next-normal*.18):
		# Wrap around a convex corner without cutting through the block.
		var around := next+heading*.16-normal*.17
		if not world.blocked(around,HALF) and world.solid(around-heading*.18):
			var old := normal
			normal = heading
			heading = -old
			center = around
		else:
			heading *= -1.
	else:
		center = next
	return true

# Only the rear wall continues behind the playable terrain. Keep a way back
# to the cave even when the rock extends all the way to the map boundary.
func _rear_walk(world,next: Vector2) -> void:
	if not world.blocked(center,HALF):
		last_open = center
		returning = false
	elif center.distance_to(last_open)>1.45:
		returning = true
	if returning:
		heading = center.direction_to(last_open)
		next = center.move_toward(last_open,center.distance_to(next))
	if next.x<world.LEFT+1.2 or next.x>world.RIGHT-1.2 or next.y<world.BOTTOM+.2 or next.y>world.CEILING-.2:
		heading *= -1.
	else:
		center = next

func uncover(s,can_attack: bool,offset: float) -> bool:
	var cell := Vector2i(center.floor())
	start = center
	target = Vector2(cell)+Vector2(.5,.5)
	normal = Vector2.ZERO
	returning = false
	reaction = 0.
	rearm = 4.
	heading = target.direction_to(s.pos)
	counter = can_attack and rng.randf()<RETALIATE
	delay = offset if counter else 0.
	alert = SHIFT+delay+WARNING if counter else 0.
	s.emit("flea_dust",center,heading)
	enter(State.FLUSH)
	return counter

func _flush(s) -> void:
	var u := smoothstep(0.,SHIFT,age)
	# Move clear of adjacent blocks before crossing into the playable plane.
	center = start.lerp(target,u)
	depth = smoothstep(.12,SHIFT,age)
	if age<SHIFT:
		return
	if counter and age<SHIFT+delay+WARNING:
		heading = center.direction_to(s.pos)
		return
	if counter and s.hearts>0. and center.distance_to(s.pos)<6. and s.world.clear_path(center,s.pos):
		_strike(s)
	elif not _take_off(s.world,s.pos.direction_to(center)):
		enter(State.RETURN)

func _strike(s) -> void:
	start = center
	target = s.pos
	heading = start.direction_to(target)
	enter(State.FLY if gas_next else State.BITE)
	gas_next = not gas_next

func gas_radius() -> float:
	return .78*smoothstep(0.,.39,gas_age)

func step(h,s,dt: float) -> void:
	if gas_age<GAS_TIME:
		gas_age += dt
		if not spent and s.hearts>0. and s.invulnerable<=0. and gas_age<GAS_TIME-.2 and cloud.distance_to(s.pos)<gas_radius() and s.world.clear_path(cloud,s.pos):
			spent = true
			s.lose_hearts(.125,NAME)
	if h.gone:
		return
	if s.grounded and absf(s.vel.x)>4.:
		hear(s.pos,2.4)
	age += dt
	alert = maxf(0.,alert-dt)
	reaction = maxf(0.,reaction-dt)
	rearm = maxf(0.,rearm-dt)
	wait = maxf(0.,wait-dt)
	match state:
		State.WALK:
			if depth==0. and s.world.blocked(center,HALF):
				reaction = 0.
				_walk(s.world,dt)
				return
			roam_in -= dt
			if reaction>0. and wait<=0. and s.time>=s.next_flea_attack and center.distance_to(s.pos)<4.2 and s.world.clear_path(center,s.pos):
				s.next_flea_attack = s.time+2.1
				reaction = 0.
				if depth==0.:
					heading = center.direction_to(s.pos)
				elif normal!=Vector2.ZERO and heading.dot(s.pos-center)<0.:
					heading *= -1.
				enter(State.APPROACH if depth<1. else State.READY)
			elif center.distance_to(home)>=RETURN_RADIUS and heading.dot(center-home)>=0.:
				turn = 0.
				if not _take_off(s.world):
					if depth>0.:
						enter(State.RETURN)
					else:
						_walk(s.world,dt)
			elif roam_in>0. or not _take_off(s.world):
				_walk(s.world,dt)
		State.FLUSH:
			_flush(s)
		State.ROAM:
			_roam(s.world)
		State.RETURN:
			depth = 1.-smoothstep(0.,SHIFT,age)
			if age>=SHIFT:
				normal = Vector2.ZERO
				enter(State.WALK)
		State.APPROACH:
			depth = smoothstep(0.,SHIFT,age)
			if age>=SHIFT:
				enter(State.READY)
		State.READY:
			if age>=.16:
				_strike(s)
		State.REBOUND:
			var u := minf(1.,age/.32)
			var p := start.lerp(target,1.-(1.-u)*(1.-u))+Vector2.DOWN*.32*sin(PI*u)
			center = s.world.slide(center,p-center,HALF)
			if u>=1. or center.distance_to(p)>.025:
				settle(s.world)
		State.BITE,State.FLY:
			var fly := state==State.FLY
			var u := minf(1.,age/(.88 if fly else .54))
			var progress := 1.-(1.-u)*(1.-u)
			var p := start.lerp(target,progress)
			var lift := normal if normal!=Vector2.ZERO else Vector2.DOWN
			# Arc away from the support, with a higher crest when leaving the floor.
			p += lift*sin(PI*progress)*(.75 if fly else .55)
			var before := center
			center = s.world.slide(center,p-center,HALF)
			if center.distance_to(before)>.001:
				heading = before.direction_to(center)
			if not fly and s.invulnerable<=0. and s.hearts>0. and Rect2(s.pos-s.HALF-HALF,(s.HALF+HALF)*2.).has_point(center) and s.world.clear_path(center,s.pos):
				s.lose_hearts(.25,NAME)
				wait = rng.randf_range(.8,1.3)
				var side := signf(start.x-target.x)
				start = center
				target = center+Vector2(side*1.1,-.38)
				enter(State.REBOUND)
				return
			if fly and (progress>=.94 or center.distance_to(p)>.025) and gas_age>=GAS_TIME:
				cloud = center
				gas_age = 0.
				spent = false
			if u>=1. or center.distance_to(p)>.025:
				wait = rng.randf_range(.6,1.1)
				settle(s.world)
