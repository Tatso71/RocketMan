extends RefCounted

const NAME := "Verme antipatico"
const TOOTH := "worm_tooth"
const HP := 5
const HEARING := 10
const MAX_HEARING := 40
var hearing := HEARING
const WARN := .40
const LUNGE := .24
const BITE := .40
const RETREAT := BITE+.30
var dive_time := 0.
var dive_start: Vector2
var dive_shape: Vector3
var escape_steps := 0
var escape_origin: Vector2i
enum Phase { HUNT, WINDUP, SURFACE, DIVE, FLEE, REST, EXPOSED }
var phase := Phase.HUNT
var base: Vector2
var center: Vector2
var facing := -1.
var speed := 0.
var age := 0.
var lift := 0.
var reach := 0.
var strike := 0.
var gape := 0.
var bend := 0.
var bend_goal := 0.
var bend_progress := 0.
var gravel_left := 0.
var flash := 0.
var health := HP
var bar_left := 0.
var bumps := {}

var offsets := {}
const DIRS := [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]
const PRESSURE := [.12,.09,.065,.04,.02]
var trail: Array[Vector2i] = []
var normal := Vector2(0,1)
var next_cell: Vector2i
var progress := 0.
var retry := 0.
var extension := .85

func _init(p: Vector2) -> void:
	base = p
	center = p
	trail.append(Vector2i(p.floor())+Vector2i.UP)
	next_cell = trail[0]

static func can_burrow(w, cell: Vector2i) -> bool:
	return w.cells.has(cell) and w.cells[cell] not in [w.CORE,w.LANDING_PAD,w.ROOTS,w.SPORES] and not w.rooted(cell)

func _exit(w, cell: Vector2i, player: Vector2) -> Vector2:
	var delta := player-(Vector2(cell)+Vector2.ONE*.5)
	if delta.length_squared()>6.5:
		return Vector2.ZERO
	for d: Vector2i in DIRS:
		var n := Vector2(d)
		var dist := delta.dot(n)-.5
		if dist<.1 or dist>1.55 or absf(delta.cross(n))>1.45:
			continue
		if w.occupied(cell+d) or w.occupied(cell+d*2):
			continue
		if w.clear_path(Vector2(cell)+Vector2.ONE*.5+n*.52,player):
			return n
	return Vector2.ZERO

# Breadth first, carrying only the first step. Replan at each junction.
func _plan(w, player: Vector2) -> void:
	var start := trail[0]
	var queue: Array[Vector2i] = [start]
	var first := {start:start}
	var index := 0
	while index<queue.size():
		var cell := queue[index]
		index += 1
		var exit := _exit(w,cell,player)
		if exit!=Vector2.ZERO:
			next_cell = first[cell]
			if cell==start:
				normal = exit
				bend_goal = 0.
				bend_progress = 0.
				bend = 0.
				base = Vector2(start)+Vector2.ONE*.5+normal*.5
				phase = Phase.WINDUP
				age = 0.
				speed = 0.
			return
		for d: Vector2i in DIRS:
			var c := cell+d
			if not first.has(c) and can_burrow(w,c):
				queue.append(c)
				first[c] = c if cell==start else first[cell]
	retry = .13
	speed = 0.

func _arrive(c: Vector2i) -> void:
	trail.push_front(c)
	if trail.size()>PRESSURE.size():
		trail.pop_back()
	next_cell = c
	progress = 0.
	base = Vector2(c)+Vector2(.5,1.)

func _wave(w) -> void:
	var t := lerpf(progress,smoothstep(0.,1.,progress),.45)
	for i in trail.size():
		var c := trail[i]
		var strength := lerpf(PRESSURE[i],PRESSURE[i+1] if i+1<PRESSURE.size() else 0.,t)
		if i==0 and phase==Phase.WINDUP:
			strength += .012*sin(age*58.)
		bumps[c] = maxf(bumps.get(c,0.),strength)
	if progress>0.:
		bumps[next_cell] = maxf(bumps.get(next_cell,0.),t*PRESSURE[0])
	for c: Vector2i in bumps:
		var n := Vector2.ZERO
		for d: Vector2i in DIRS:
			if not w.occupied(c+d):
				n = Vector2(d)
				break
		if c==trail[0] and phase==Phase.WINDUP:
			n = normal
		offsets[c] = n

func _retreat(h,s,wounded: bool) -> void:
	h.hidden = true
	phase = Phase.DIVE
	age = 0.
	dive_time = .13 if wounded else .19
	dive_start = center
	dive_shape = Vector3(lift,gape,reach)
	escape_steps = 4 if wounded else 3
	escape_origin = trail[0]
	s.emit("worm_gravel",base+normal*.1,normal)

func _dive() -> void:
	var t := smoothstep(0.,dive_time,age)
	center = dive_start.lerp(base-normal*.61,t)
	lift = dive_shape.x*(1.-t)
	gape = dive_shape.y*(1.-smoothstep(0.,dive_time*.6,age))
	reach = dive_shape.z*(1.-t)
	if (center-base).dot(normal)<=0.:
		bar_left = 0.
	if age>=dive_time:
		phase = Phase.FLEE
		age = 0.
		speed = 5.
		gravel_left = 0.

# Pick the farthest connected stone within the remaining escape budget.
# Recheck each step in case Elio cuts off the route.
func _escape(w, player: Vector2) -> void:
	var start := trail[0]
	var queue: Array[Vector2i] = [start]
	var first := {start:start}
	var depth := {start:0}
	var best := -INF
	var index := 0
	while index<queue.size():
		var cell := queue[index]
		index += 1
		if depth[cell]>=escape_steps:
			continue
		for d: Vector2i in DIRS:
			var c := cell+d
			if first.has(c) or not can_burrow(w,c):
				continue
			queue.append(c)
			first[c] = c if start==cell else first[cell]
			depth[c] = depth[cell]+1
			var distance := Vector2(c-escape_origin).length_squared()
			var score := 3.*distance+(Vector2(c)+Vector2.ONE*.5).distance_to(player)
			if score>best:
				best = score
				next_cell = first[c]
	if next_cell==start:
		phase = Phase.REST
		age = 0.
		speed = 0.

func _hunt(s,dt: float) -> void:
	var start := trail[0]
	var p := Vector2(start)+Vector2.ONE*.5
	if next_cell==start and phase==Phase.FLEE:
		_escape(s.world,s.pos)
		if phase==Phase.REST:
			return
	elif next_cell==start:
		retry -= dt
		if retry>0. or p.distance_squared_to(s.pos)>hearing*hearing:
			speed = 0.
			return
		_plan(s.world,s.pos)
		if phase==Phase.WINDUP:
			s.emit("worm_warn",base+normal*.12,normal)
		elif next_cell==start:
			return
	if phase in [Phase.HUNT,Phase.FLEE]:
		# Vary the pursuit rhythm independently of the bite animation.
		var pulse := .5+.34*sin(s.time*10.)+.16*sin(s.time*17.3)
		var target := 6.+3.*smoothstep(.15,.85,pulse)
		if trail.size()>1 and start-trail[1]!=next_cell-start:
			target = lerpf(6.,target,smoothstep(0.,.65,progress))
		if phase==Phase.FLEE:
			target = 9.5
		speed = move_toward(speed,target,dt*56.)
		progress = minf(1.,progress+speed*dt)
		var dir := Vector2(next_cell-start)
		var at := p+dir*progress
		base = at+Vector2(0,.5)
		gravel_left -= speed*dt
		if gravel_left<=0.:
			var edge := Vector2.ZERO
			for d: Vector2i in DIRS:
				if not s.world.occupied(Vector2i(at.floor())+d):
					edge = Vector2(d)
					break
			s.emit("worm_gravel",at+edge*.61+dir*.26,edge)
			gravel_left += .38
		if progress>=1.:
			_arrive(next_cell)
			if phase==Phase.FLEE:
				escape_steps -= 1
				if escape_steps<=0:
					phase = Phase.HUNT
	_wave(s.world)

func _hide(h) -> void:
	bar_left = 0.
	h.hidden = true
	phase = Phase.REST
	age = 0.
	speed = 0.
	lift = 0.
	gape = 0.
	reach = 0.
	bumps.clear()
	offsets.clear()

# The blast is resolved before carving. Newly uncovered segments only become
# laser targets after the rock has actually been removed.
var exposed: Array[Vector2] = []
const BELLY := .36
const JOINT := .78
var jaw_space := 1.
var fall_speed := 0.
var grounded := false
var impact := 0.
var crawl_dir := 1.
var crawl_speed := 0.
var refuge: Vector2i
var burrowing := false
var entry_pose: Array[Vector2] = []
var wounded := false
var recoil := 0.

func uncover(h,_w,removed: Dictionary) -> void:
	if h.gone or phase==Phase.EXPOSED or removed.is_empty():
		return
	var path := trail.duplicate()
	if progress>.05 and next_cell!=trail[0]:
		path.push_front(next_cell)
		path.resize(mini(path.size(),PRESSURE.size()))
	exposed.clear()
	# Pull the entire animal through the breached part, even for a tail hit.
	for c: Vector2i in path:
		if removed.has(c):
			var at := Vector2(c)+Vector2.ONE*.5
			if not exposed.has(at) and (exposed.is_empty() or exposed[-1].distance_to(at)<=1.01):
				exposed.append(at)
	if exposed.is_empty():
		return
	while exposed.size()<PRESSURE.size():
		exposed.append(exposed[-1])
	center = exposed[0]
	phase = Phase.EXPOSED
	h.hidden = false
	age = 0.
	speed = 0.
	crawl_speed = 0.
	crawl_dir = facing
	if exposed.size()>1 and exposed[0].x!=exposed[1].x:
		crawl_dir = signf(exposed[0].x-exposed[1].x)
	fall_speed = 0.
	grounded = false
	impact = 0.
	burrowing = false
	wounded = false
	recoil = 0.
	bumps.clear()
	offsets.clear()

# A branching cluster may have five rocks but no room for a continuous body.
static func fits_body(w,cell: Vector2i,path: Array[Vector2i] = []) -> bool:
	if path.has(cell) or not can_burrow(w,cell):
		return false
	if path.size()+1==PRESSURE.size():
		return true
	path.append(cell)
	for d: Vector2i in DIRS:
		if fits_body(w,cell+d,path):
			path.pop_back()
			return true
	path.pop_back()
	return false

# Pick a direction along the floor, never a shortcut across open air.
func _ground_route(w,cell: Vector2i) -> Vector2i:
	for d: Vector2i in [Vector2i.UP,Vector2i(int(crawl_dir),0),Vector2i(-int(crawl_dir),0)]:
		if fits_body(w,cell+d):
			return d
	var best := INF
	var direction := 0.
	for dx: int in [int(crawl_dir),-int(crawl_dir)]:
		for i in range(1,w.RIGHT-w.LEFT):
			var c := cell+Vector2i(dx*i,0)
			if c.x<w.LEFT or c.x>=w.RIGHT or i>=best:
				break
			if fits_body(w,c) or (not w.occupied(c) and (not w.occupied(c+Vector2i.UP) or fits_body(w,c+Vector2i.UP))):
				direction = dx
				best = i
				break
			if w.occupied(c):
				break
	if direction==0.:
		crawl_speed = 0.
		return Vector2i.ZERO
	return Vector2i(int(direction),0)

const FOLLOW_DELAY := .078
const STRETCH := .26
var landing_pose: Array[Vector2] = []
var landing_time := 0.
var stretch_origin := Vector2.ZERO
var spacing := JOINT
var turning := false

# Choose a continuous strip of floor. The head takes the lead, each joint
# settling into the same strip a little later. Keep the chain off ledges.
func _land(w,at: Vector2,turn := 0) -> void:
	landing_time = 0.
	turning = turn!=0
	landing_pose.assign(exposed)
	landing_pose[0] = at
	var left := minf(at.x,floorf(at.x)+.39)
	var right := maxf(at.x,floorf(at.x)+.61)
	for dx: int in [-1,1]:
		for i in range(1,exposed.size()+1):
			var probe := Vector2i(at.floor())+Vector2i(i*dx,0)
			if w.occupied(probe) or not w.occupied(probe+Vector2i.UP):
				break
			if dx<0:
				left = probe.x+.45
			else:
				right = probe.x+.55
	var tail: Vector2 = exposed.back()
	if turn!=0:
		crawl_dir = turn
	elif absf(at.x-tail.x)>.25:
		# Already partly stretched: do not drag the head across its own tail.
		crawl_dir = signf(at.x-tail.x)
	else:
		var route := _ground_route(w,Vector2i(at.floor()))
		if route.x!=0:
			crawl_dir = route.x
		elif absf(right+left-2.*at.x)>.2:
			crawl_dir = signf(right+left-2.*at.x)
	spacing = minf(JOINT,(right-left)/maxi(1,exposed.size()-1))
	var span := spacing*(exposed.size()-1)
	var lead := at.x+minf(1.45,span*.55)*crawl_dir
	stretch_origin = Vector2(clampf(lead,left+span,right) if crawl_dir>0. else clampf(lead,left,right-span),at.y)

func _stretch(w,dt: float) -> void:
	landing_time += dt
	for i in exposed.size():
		var target := stretch_origin-Vector2(crawl_dir*spacing*i,0.)
		var t := smoothstep(0.,STRETCH,landing_time-i*FOLLOW_DELAY)
		var point := landing_pose[i].lerp(target,t)
		if i>0 and point.distance_to(exposed[i-1])>1.:
			point = exposed[i-1]+exposed[i-1].direction_to(point)
		if not w.solid(point) and w.occupied(Vector2i(target.floor())+Vector2i.UP):
			exposed[i] = point

func _follow_body(w,dt: float) -> void:
	for i in range(1,exposed.size()):
		var prev := exposed[i-1]
		var at := exposed[i]
		var drop := minf(12.*dt, maxf(.9,fall_speed)*dt)
		var below: float = w.reach(at,Vector2.UP,BELLY+drop)
		at.y -= clampf(below-BELLY,0.,drop)
		if at.distance_to(prev)>JOINT:
			var pulled := prev+prev.direction_to(at)*JOINT
			if not w.solid(pulled) and w.clear_path(at,pulled):
				at = pulled
			else:
				var slide := Vector2(move_toward(at.x,prev.x,dt*6.),at.y)
				if not w.solid(slide):
					at = slide
		exposed[i] = at

func _enter_refuge(h,cell: Vector2i) -> void:
	refuge = cell
	entry_pose.assign(exposed)
	burrowing = true
	h.hidden = true
	age = 0.

func _exposed_step(h,s,dt: float) -> void:
	var w = s.world
	impact = maxf(0.,impact-dt)
	recoil = maxf(0.,recoil-dt)
	var at := exposed[0]
	if not burrowing and recoil<=0.:
		h.hidden = false
	if burrowing:
		if not fits_body(w,refuge):
			exposed.assign(entry_pose)
			center = exposed[0]
			burrowing = false
			age = .95
			h.hidden = false
			return
		var target := Vector2(refuge)+Vector2.ONE*.5
		for i in exposed.size():
			var elapsed := age-i*FOLLOW_DELAY
			var dest := target if i==0 else exposed[i-1]
			var pull := smoothstep(0.,.13,elapsed)
			exposed[i] = exposed[i].move_toward(dest,dt*10.*pull)
		if w.solid(exposed[0]):
			bar_left = 0.
		if exposed.back().distance_to(target)<.02:
			exposed.clear()
			trail.clear()
			_arrive(refuge)
			escape_origin = refuge
			escape_steps = 3
			phase = Phase.FLEE
			age = 0.
		return
	# Sweep down before any sideways motion, including after a second blast.
	fall_speed = minf(16.,fall_speed+24.*dt)
	var drop := fall_speed*dt
	var distance: float = w.reach(at,Vector2.UP,BELLY+drop+.001)
	if distance>BELLY+drop:
		at.y -= drop
		grounded = false
		crawl_speed = 0.
	else:
		at.y += BELLY-distance
		if not grounded:
			_land(w,at)
			impact = .16
			s.emit("worm_gravel",at-Vector2(0,.27),Vector2(0,1))
		grounded = true
		fall_speed = 0.
		if landing_time<STRETCH+(exposed.size()-1)*FOLLOW_DELAY:
			_stretch(w,dt)
			center = exposed[0]
			# A turn can cross a tunnel entrance before the tail catches up.
			var below := Vector2i(center.floor())+Vector2i.UP
			if turning and fits_body(w,below):
				_enter_refuge(h,below)
			jaw_space = w.reach(center,Vector2(crawl_dir,0.),1.)
			return
		landing_time += dt
		if impact<=0. and landing_time>=STRETCH+(exposed.size()-1)*FOLLOW_DELAY+.14 and (age>=.95 or wounded):
			var cell := Vector2i(at.floor())
			var d := _ground_route(w,cell)
			if d!=Vector2i.ZERO and fits_body(w,cell+d):
				exposed[0] = at
				_enter_refuge(h,cell+d)
			elif d.x!=0 and d.x!=crawl_dir:
				# Keep the joints on the floor while changing direction.
				crawl_speed = 0.
				_land(w,at,d.x)
			elif d.x!=0:
				crawl_speed = move_toward(crawl_speed,4.2,dt*18.)
				at.x += d.x*crawl_speed*dt
	exposed[0] = at
	jaw_space = w.reach(at,Vector2(crawl_dir,0.),1.)
	center = at
	_follow_body(w,dt)

func hit(h,s,damage := 1) -> void:
	if h.hidden or h.gone:
		return
	health = maxi(0,health-damage)
	bar_left = 5.
	flash = .13
	s.album.record("verme",s.world.planet)
	if health<=0:
		h.gone = true
		s.emit("worm_break",center)
		# Release outside the burrow even if the jaws are over a shaft.
		s.drop(center if phase==Phase.EXPOSED else base+normal*.55,1,TOOTH)
		_hide(h)
	else:
		s.emit("carapace",center)
		if phase==Phase.EXPOSED:
			wounded = true
			recoil = .15
			h.hidden = true
		else:
			_retreat(h,s,true)

func _track(player: Vector2,half: Vector2) -> void:
	var lateral := (player-base).cross(normal)
	extension = (player-base).dot(normal)
	# A wall strike can clip the helmet even when Elio's waist is lower.
	# Use the same lateral reach as the bite, with a small hysteresis.
	var straight_limit := half.dot(normal.orthogonal().abs())+.39
	if absf(lateral)<=straight_limit-.10:
		bend_goal = 0.
	elif absf(lateral)>=straight_limit:
		bend_goal = signf(lateral)
	strike = clampf(absf(lateral)-.27,.09,1.34)

func _bend(dt: float) -> void:
	bend_progress = move_toward(bend_progress,bend_goal,dt*14.)
	bend = smoothstep(0.,1.,absf(bend_progress))
	if bend_progress!=0.:
		facing = signf(bend_progress)

func bar_position() -> Vector2:
	if phase==Phase.EXPOSED:
		return exposed[0]+Vector2(0,.71)
	if phase in [Phase.SURFACE,Phase.DIVE]:
		return center+Vector2(0,-.71 if normal.y<0. else .71)
	return center

func step(h,s,dt: float) -> void:
	bumps.clear()
	offsets.clear()
	flash = maxf(0.,flash-dt)
	bar_left = maxf(0.,bar_left-dt)
	age += dt
	var w = s.world
	if phase==Phase.EXPOSED:
		_exposed_step(h,s,dt)
		return
	var cell := trail[0]
	if not can_burrow(w,cell):
		_hide(h)
		for d: Vector2i in DIRS:
			if can_burrow(w,cell+d):
				trail.clear()
				_arrive(cell+d)
				return
		h.gone = true
		return
	for i in range(1,trail.size()):
		if not can_burrow(w,trail[i]):
			trail.resize(i)
			break
	if not can_burrow(w,next_cell):
		next_cell = cell
		progress = 0.
	if phase in [Phase.WINDUP,Phase.SURFACE] and w.reach(base+normal*.01,normal,1.98)<1.98:
		_hide(h)
		return
	if phase==Phase.DIVE:
		_dive()
		return
	if phase==Phase.SURFACE:
		_surface(h,s,dt)
		return
	if s.sandstorm.phase(s.time,s.sandstorm.period)>=s.sandstorm.WARNING:
		_hide(h)
		return
	if phase==Phase.REST:
		if age<.30:
			return
		phase = Phase.HUNT
	if phase==Phase.WINDUP:
		# Follow a fleeing player while still buried. Commit once the warning is halfway through.
		if age<WARN*.5 and (s.pos-base).length_squared()>2.35*2.35:
			phase = Phase.HUNT
			_hunt(s,dt)
			return
		_track(s.pos,s.HALF)
		_bend(dt)
		_wave(w)
		if age>=WARN:
			phase = Phase.SURFACE
			age = 0.
			s.emit("worm_rise",base+normal*.14,normal)
			_surface(h,s,0.)
		return
	_hunt(s,dt)

func _surface(h,s,dt: float) -> void:
	# Track through emergence. Once the jaws launch, leave a last dodge window.
	if age-dt<LUNGE:
		_track(s.pos,s.HALF)
	_bend(dt)
	lift = 1.-pow(1.-clampf(age/.21,0.,1.),3.)
	gape = (.12+.88*smoothstep(.02,LUNGE,age))*(1.-smoothstep(.33,BITE,age))
	var lunge := smoothstep(LUNGE,.38,age)*(1.-smoothstep(.44,.80,age))
	var straight := .41+(clampf(extension-.29,.49,1.26)-.41)*lunge-.09*gape
	var curved := clampf(extension,.85,1.38)+.18*gape-.19*lunge+.032*sin(10.*age)
	var height := lerpf(-.61,lerpf(straight,curved,bend),lift)
	var side := Vector2(normal.y,-normal.x)*facing
	var neck := base+normal*height
	reach = lerpf(.09,strike,lunge)*lift*bend
	if height>0. and reach>0.:
		reach = minf(reach,maxf(0.,s.world.reach(neck,side,2.)-.58))
	center = neck+side*reach
	var dir := side if bend>.5 else normal
	h.hidden = height<.05
	if age-dt<BITE and age>=BITE:
		s.emit("worm_bite",center)
		var jaw := center+dir*.28
		var gap: Vector2 = (s.pos-jaw).abs()-s.HALF
		var missed: bool = gap.dot(dir.abs())>.49 or gap.dot(dir.orthogonal().abs())>.39 or not s.world.clear_path(center,s.pos)
		if not missed:
			s.album.record("verme",s.world.planet)
			s._hurt(.5,dir*4.+(Vector2(0,2.) if bend<.5 and normal.x!=0. else normal*3.*bend),NAME)
	if age>=RETREAT:
		_retreat(h,s,false)
