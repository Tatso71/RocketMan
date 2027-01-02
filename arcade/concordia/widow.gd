extends RefCounted

enum Phase { PATROL, CROUCH, LEAP, WRAP, RETURN, FEED, REST, DEAD, EVADE, PUSH, FOLLOW_UP }
const HP := 4
const WINDUP := .22
const PUSH_TIME := .06
const RECOIL_TIME := .08
const GATHER := WINDUP-PUSH_TIME
var next_jump := Phase.LEAP
var push_crouch := 0.
var extension := 0.
var release_stretch := 0.
var takeoff: Array[Vector2] = []
const SIZE := .76
const OFFSET := .76*SIZE
const FLIGHT := .185
const LEAP_SPEED := 18.5
const FOLLOW_RANGE := 1.45
const FOLLOW_TIME := .34
const SIGHT := 10.
const CHASE := 5.85
const POUNCE := 8.
const GRIP_GAP := .96
var pounce_side := 0.
var alert := false
var sway := 0.
var arc := 0.
var ceiling_escape := false
var escape_progress := 0.
var escape_until := 0.
var charge_feet: Array[Vector2] = []

func abdomen(t: float) -> Vector2:
	return Vector2(-.34*facing+.105*sway,.337-.042*sin(t*3.)*(1.-curl)-.18*crouch+.063*sway*facing)*SIZE
const BODY := Vector2(.51,.43)*SIZE
var phase := Phase.PATROL
var age := 0.
var hp := HP
var hit_time := -10.
var home: Vector2
var pos: Vector2
var start: Vector2
var target: Vector2
var facing := -1.
var speed := 0.
var angle := 0.
var launch_angle := 0.
var route := Rect2()
var on_route := false
var progress := 0.
var thread := [true,true]
var flight := FLIGHT
var roof: float
var wrap := 0.
# Shared visual pose for Elio and the silk, independent of movement and escape input.
var grip_offset := Vector2.ZERO
var grip_roll := 0.
var squeeze := 0.
var caught: Vector2
var lean := 0.
var hoist := 0.
var anchor_reach := 0.
var tension := 0.
var tow_side := 1.
var bite_at := 0.
var brood: Array[Vector2] = []
const PORTS := [0,3,5,7,9]
const HEART := "spider_heart"
const FEAST_END := 5.6
const RETREAT := 1.15
var lost_children := 0
var impact := Vector2.ZERO
var curl := 0.
var charred := 0.
const SHELL_HEIGHT := .38
var shell_scale := 1.
var fall_speed := 0.
var death_angle := 0.
var death_lift := 0.
var death_feet: Array[Vector2] = []
var feast_done := false
var retreat_from: Array[Vector2] = []
var retreat_age := 0.
var landing := 0.
var feet: Array[Vector2] = []
var lift_from: Array[Vector2] = []
var land_at: Array[Vector2] = []
var stride := 1.
var group := 0
var step_time := .2
var tilt := 0.
var lift := 0.
var air := 0.
var sweep := 0.
var grasp := 0.
var bite := 0.
var crouch := 0.
var floor_y: float

func _init(area: Rect2i) -> void:
	floor_y = area.position.y
	roof = area.end.y
	home = Vector2(area.position)+Vector2(1.5,OFFSET)
	pos = home
	for i in 8:
		feet.append(Vector2(home.x+spread(i),floor_y))
	lift_from = feet.duplicate()
	land_at = feet.duplicate()

func spread(i: int) -> float:
	return [-1.17,-.53,.39,1.08,-1.02,-.31,.57,1.26][i]*SIZE*.8

func enter(next: Phase) -> void:
	if next==Phase.CROUCH:
		charge_feet = feet.duplicate()
		stride = 1.
	if phase in [Phase.LEAP,Phase.EVADE]:
		landing = .14
		lift_from = feet.duplicate()
	phase = next
	age = 0.
	start = pos
	speed = 0.

func free_player(s) -> void:
	wrap = 0.
	grip_offset = Vector2.ZERO
	grip_roll = 0.
	squeeze = 0.
	lean = 0.
	hoist = 0.
	anchor_reach = 0.
	tension = 0.
	for j in brood.size():
		if age<=.12*j:
			brood[j] = Vector2.INF
	retreat_from = brood.duplicate()
	retreat_age = 0.
	s.snare.held = false
	s.snare.tug = 0.
	s.snare.effort = 0.
	s.snare = null
	s.web_grace = s.time+2.
	s.vel = Vector2.ZERO
	if hp>0:
		enter(Phase.REST)

func hurt(s,damage: int,direction := Vector2.ZERO) -> void:
	if hp<=0:
		return
	impact = direction.normalized() if direction!=Vector2.ZERO else s.pos.direction_to(pos)
	hit_time = s.time
	hp = maxi(0,hp-damage)
	if hp==0:
		if s.snare and s.snare.mother==self:
			free_player(s)
		death_angle = angle
		death_lift = lift
		death_feet = feet.duplicate()
		on_route = false
		brood.clear()
		enter(Phase.DEAD)
	elif phase!=Phase.EVADE and s.time>=escape_until:
		if s.snare and s.snare.mother==self:
			free_player(s)
		evade(s)

func body_offset(t: float) -> Vector2:
	var elapsed := t-hit_time
	var kick := smoothstep(0.,.042,elapsed)*(1.-smoothstep(.042,.19,elapsed))
	var shake := smoothstep(0.,.08,age)*(1.-smoothstep(.48,1.05,age)) if hp==0 else 0.
	return Vector2(0,lift).rotated(angle)+impact*.21*kick+Vector2(sin(age*92.),cos(age*71.))*.038*shake

func kill_child(s,j: int) -> void:
	if not brood[j].is_finite():
		return
	if hp==0:
		s.drop(brood[j],1,HEART)
	lost_children |= 1<<j
	brood[j] = Vector2.INF

func child_scale(j: int) -> float:
	return smoothstep(.72+.13*j,.94+.13*j,age)*(1.-smoothstep(FEAST_END+.76,FEAST_END+RETREAT,age))

func _death(w,net,dt: float) -> void:
	# The shell can fall again when the floor beneath it is mined.
	var base := pos-Vector2(0,.29)
	if not w.solid(base-Vector2(0,.002)) and pos.y>w.BOTTOM:
		fall_speed = minf(16.,fall_speed+26.*dt)
		var remaining := fall_speed*dt
		while remaining>0.:
			var dy := minf(remaining,.2)
			if w.solid(base-Vector2(0,dy)):
				pos.y = floorf(base.y-dy)+1.29
				fall_speed = 0.
				break
			pos.y -= dy
			base.y -= dy
			remaining -= dy
	elif feast_done:
		return
	curl = smoothstep(0.,.42,age)
	charred = smoothstep(.16,4.7,age)
	angle = lerp_angle(death_angle,0.,curl)
	lift = lerpf(death_lift,-.065,curl)
	tilt = -.18*curl
	sweep = 0.
	grasp = 0.
	crouch = curl
	air = 0.
	bite = 0.
	for j in 8:
		var side := signf(spread(j))
		var tuck := smoothstep(.018*(j%4),.38+.025*(j%4),age)
		var toe := Vector2(side*(.10+.085*(j%4)), -.17+.045*(j%3))
		toe.y += .065*sin(age*52.+j*2.)*(1.-smoothstep(.48,1.12,age))
		feet[j] = pos+(death_feet[j]-start).lerp(toe,tuck)
	if age>=FEAST_END+RETREAT:
		brood.clear()
		feast_done = true
		return
	if age<.72:
		return
	# Each surviving spiderling eats its share only after reaching the shell.
	if fall_speed==0. and age-dt<FEAST_END:
		for j in PORTS.size():
			if lost_children & (1<<j):
				continue
			var arrival := 2.1+j*.16
			var bite_delta := smoothstep(arrival,FEAST_END,age)-smoothstep(arrival,FEAST_END,age-dt)
			shell_scale = maxf(SHELL_HEIGHT,shell_scale-bite_delta*(1.-SHELL_HEIGHT)/PORTS.size())
	if brood.is_empty():
		brood.resize(PORTS.size())
	for j in PORTS.size():
		if lost_children & (1<<j) or child_scale(j)<.1:
			brood[j] = Vector2.INF
			continue
		var from: Vector2 = net.rays[PORTS[j]]
		var phase := j*TAU/PORTS.size()+.3
		var chew := .046*sin(age*23.+j*3.)
		var food := pos+Vector2(cos(phase)*.48,sin(phase)*.28+.15)*(1.+chew*2.)
		food.y = maxf(base.y+.135,lerpf(base.y,food.y,shell_scale))
		var arrive := smoothstep(.72+j*.13,2.1+j*.16,age)
		var leave := smoothstep(FEAST_END+j*.045,FEAST_END+RETREAT,age)
		var u := arrive*(1.-leave)
		brood[j] = from.lerp(food,u)+from.direction_to(food).orthogonal()*(.13*sin(PI*u)*sin(age*12.+j))

func flight_progress() -> float:
	var u := minf(1.,age/flight)
	# Blend the push velocity into the faster airborne motion.
	return u*(1.-.67*pow(1.-u,3.))

func jump_point(a: Vector2,b: Vector2,height: float,u: float) -> Vector2:
	return a.lerp(b,1.-pow(1.-u,2.))+Vector2(0,height*sin(PI*u))

func clear_jump(w,end: Vector2,height: float) -> bool:
	var steps := ceili((pos.distance_to(end)+2.*height)*9.)+1
	for n in range(1,steps+1):
		if not safe(w,jump_point(pos,end,height,float(n)/steps),BODY):
			return false
	return true

func evade(s) -> void:
	var w = s.world
	var away := signf(pos.x-s.pos.x)
	if away==0.:
		away = -signf(facing)
	# Join the ceiling portion of the same patrol, not an arbitrary roof tile.
	var was_on_route := on_route
	var previous := progress
	trace(w)
	progress = previous
	on_route = was_on_route
	var span := route.size-Vector2.ONE*OFFSET*2.
	escape_progress = span.x*1.5+span.y-away*minf(.32,span.x*.2)
	var perch := surface(escape_progress)
	ceiling_escape = perch.y-pos.y>1.25 and pos.distance_to(perch)<5.4 and clear_jump(w,perch,0.)
	var destination := perch if ceiling_escape else Vector2.INF
	var height := 0.
	if not ceiling_escape:
		for j in range(10,0,-1):
			var end := Vector2(pos.x+away*j*.45,home.y)
			if absf(end.x-home.x)>SIGHT or not path_free(w,end,home,BODY):
				continue
			var arch := clampf(roof-maxf(pos.y,end.y)-.8,0.,1.18)
			if clear_jump(w,end,arch):
				destination = end
				height = arch
				break
	if not destination.is_finite():
		# A confined spider can still recoil vertically in place.
		if not on_route and clear_jump(w,Vector2(pos.x,home.y),.32):
			destination = Vector2(pos.x,home.y)
			height = .32
		else:
			if phase==Phase.CROUCH:
				enter(Phase.REST)
			return
	target = destination
	arc = height
	flight = clampf(pos.distance_to(target)/10.,.32,.52)
	escape_until = s.time+flight+.18
	if phase in [Phase.LEAP,Phase.EVADE]:
		# A midair hit redirects the flight without inventing a foothold.
		launch_angle = angle
		enter(Phase.EVADE)
		landing = 0.
		extension = 0.
		release_stretch = 0.
		takeoff = feet.duplicate()
	else:
		push_off(Phase.EVADE)

func push_off(jump_phase: Phase) -> void:
	next_jump = jump_phase
	launch_angle = angle
	push_crouch = crouch
	takeoff = feet.duplicate()
	landing = 0.
	enter(Phase.PUSH)


func safe(w,p: Vector2,half: Vector2) -> bool:
	if w.blocked(p,half) or w.liquid.touches_lava(p,half):
		return false
	for fall: Rect2 in w.falls:
		if fall.intersects(Rect2(p-half,half*2.)):
			return false
	return true

func path_free(w,a: Vector2,b: Vector2,half: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)*4.))
	for n in range(steps+1):
		var p := a.lerp(b,float(n)/steps)
		if not safe(w,p,half) or not w.solid(Vector2(p.x,floor_y-.06)):
			return false
	return true

func walk(w,dt: float,goal: float,pace: float) -> bool:
	var dx := goal-pos.x
	var wanted := signf(dx)*minf(pace,sqrt(absf(dx)*14.))
	speed = move_toward(speed,wanted,dt*36.)
	var next := pos+Vector2(speed*dt,0)
	if not safe(w,next,BODY) or not w.solid(Vector2(next.x+signf(speed)*.48,floor_y-.05)):
		speed = 0.
		return false
	pos = next
	return true

# Use contiguous rock walls within reach. In open corridors spin a pair of
# vertical lines just inside the nest. A step never crosses a gap in the roof.
func trace(w) -> void:
	var edges := [home.x-1.3,home.x+1.3]
	for i in 2:
		var side := 2*i-1
		thread[i] = true
		for j in range(2,6):
			var x: float = home.x+side*j
			var wall := true
			var clear := true
			for y in range(int(floor_y),int(roof)):
				if w.solid(Vector2(x,y+.5)):
					clear = false
				else:
					wall = false
			if wall:
				edges[i] = x-side*.5
				thread[i] = false
			if not clear or not w.solid(Vector2(x,roof+.05)) or not w.solid(Vector2(x,floor_y-.05)):
				break
	route = Rect2(edges[0],floor_y,edges[1]-edges[0],roof-floor_y)
	progress = pos.x-route.position.x-OFFSET
	on_route = true

# Local +X follows the perimeter counterclockwise, the spider travels backwards
# along that coordinate. The tips wrap onto the next face before the torso turns.
func surface(d: float) -> Vector2:
	var span := route.size-Vector2.ONE*OFFSET*2.
	d = fposmod(d,2.*(span.x+span.y))
	var origin := route.position+Vector2.ONE*OFFSET
	if d<span.x:
		return origin+Vector2(d,0.)
	d -= span.x
	if d<span.y:
		return origin+Vector2(span.x,d)
	d -= span.y
	if d<span.x:
		return origin+Vector2(span.x-d,span.y)
	return origin+Vector2(0.,span.y-(d-span.x))

func tangent(d: float) -> float:
	return (surface(d+.36)-surface(d-.36)).angle()

func patrol(w,dt: float) -> void:
	if not on_route:
		if absf(pos.x-home.x)>.52:
			walk(w,dt,home.x,3.55)
			return
		trace(w)
	var pulse := .5+.5*cos(age*7.6+home.x)
	var turn := absf(angle_difference(tangent(progress),tangent(progress-.45)))
	var pace := (5.45 if alert else 4.35)*(1.-smoothstep(.72,.99,pulse))*(1.-.49*smoothstep(.15,1.3,turn))
	speed = move_toward(speed,-pace,dt*36.)
	var d := progress+speed*dt
	var next := (surface(d-.22)+surface(d+.22))*.5
	if not safe(w,next,BODY):
		speed = 0.
		return
	progress = d
	pos = next
	angle = tangent(d)
	for i in 2:
		var x := route.position.x-.04 if i==0 else route.end.x+.04
		if not thread[i] and not w.solid(Vector2(x,pos.y)):
			thread[i] = true

func contact(w,offset: float) -> Vector2:
	if on_route:
		# Shorten the stride around a corner where the tips travel further
		# than the centre of the body.
		var turn := absf(angle_difference(angle,tangent(progress+offset)))
		var d := progress+offset*(1.-.38*smoothstep(.1,1.5,turn))
		var point := surface(d)
		var outward := Vector2(0,-1).rotated(tangent(d))
		return point+outward*OFFSET/maxf(absf(outward.x),absf(outward.y))
	var x := pos.x+offset
	# Probe inward at ledges instead of planting a foot in the air.
	for j in 10:
		var foot := Vector2(lerpf(x,pos.x,j/9.),floor_y)
		if w.solid(foot-Vector2(0,.05)) and not w.solid(foot+Vector2(0,.08)):
			return foot
	return Vector2(pos.x,floor_y)

func gait(w,dt: float) -> void:
	# In stance each foot is stored in world space. Only the swinging quartet moves.
	if landing>0.:
		landing = maxf(0.,landing-dt*(3. if phase==Phase.FOLLOW_UP else 1.))
		for i in 8:
			var u := smoothstep(0.,.11+.01*(i%4),.14-landing)
			feet[i] = lift_from[i].lerp(contact(w,spread(i)),u)
		return
	if stride>=1.:
		var drift := 0.
		for i in 8:
			drift = maxf(drift,feet[i].distance_to(contact(w,spread(i))))
		if drift<.14 and absf(speed)<.1:
			return
		group = 1-group
		stride = 0.
		step_time = lerpf(.122,.061,smoothstep(0.,5.4,absf(speed)))
		for i in 8:
			if (i+i/4)%2==group:
				lift_from[i] = feet[i]
				land_at[i] = contact(w,spread(i)+speed*step_time*1.35)
	stride = minf(1.,stride+dt/step_time)
	for i in 8:
		if (i+i/4)%2!=group:
			continue
		var u := smoothstep(.034*(i%4),.895+.034*(i%4),stride)
		var dist := lift_from[i].distance_to(land_at[i])
		feet[i] = lift_from[i].lerp(land_at[i],u)+Vector2(0,sin(u*PI)*minf(.14,dist*.45)).rotated(angle)

# Swing relative to the attack direction, including when diving from a wall.
# The rear legs trail longer and brace beneath the abdomen at touchdown.
func attack_pose(u: float) -> void:
	sweep = smoothstep(0.,.23,u)*(1.-smoothstep(.37,.68,u))
	grasp = smoothstep(.30,.57,u)
	bite = smoothstep(.55,.74,u)
	for i in 8:
		var x := spread(i)*facing
		var front := x>0.
		var pair := 0 if i<4 else 1
		var fan := absf(x)
		var behind := Vector2(-.37-.54*fan-(.0 if front else .22),-.12-.4*fan-.09*pair)
		var reach := Vector2(.60+.54*fan,.07-.49*fan+.15*pair) if front else Vector2(x*.83,-OFFSET)
		var delay := .035*pair if front else .15+.04*pair
		var swing := smoothstep(.30+delay,.56+delay,u)
		var local := behind.lerp(reach,swing)
		local.y -= .17*sin(PI*swing)
		local.x *= facing
		var toe := pos+local.rotated(angle)
		if not front:
			# Reach down during descent, within leg span even on a high catch.
			toe.y -= .39*smoothstep(.52,.79,u)
		toe.y = maxf(floor_y,toe.y)
		var released := pos+(takeoff[i]-start).rotated(angle-launch_angle)
		feet[i] = released.lerp(toe,smoothstep(.02*pair,.22+.02*pair,u))
	stride = 1.

func wrap_pose() -> void:
	var grip := smoothstep(0.,.115,age)*(1.-smoothstep(.26,.39,age))
	var tremor := smoothstep(0.,.045,age)*(1.-smoothstep(.28,.37,age))
	var sway_x := tow_side*sin(TAU*(age-.025)/.23)
	var shake := sin(83.*age)+.46*sin(129.*age+.72)
	grip_offset.x = .132*grip*sway_x+.028*tremor*shake
	grip_offset.y = grip*(.275+.027*cos(43.*age))+.018*tremor*sin(96.*age)
	grip_roll = .16*grip*sway_x+.037*tremor*shake
	squeeze = grip

# Lock the claws onto the aim point. The body lands on the approach side,
# or on a clear flank for a vertical dive.
func plan_grip(w,aim: Vector2,elevated: bool,dy: float) -> bool:
	var dx := pos.x-aim.x
	var side := signf(dx) if absf(dx)>.15 else -signf(facing)
	for candidate: float in [side,-side]:
		var end := aim+Vector2(candidate*GRIP_GAP,0)
		if not path_free(w,end,aim,BODY):
			continue
		var clearance := lerpf(.55,1.24,smoothstep(1.5,POUNCE,absf(dx)))
		var height := clampf(dy-.13,clearance,1.4) if not elevated else 0.
		while height>.01 and not clear_jump(w,end,height):
			height = maxf(0.,height-.15)
		if clear_jump(w,end,height):
			target = aim
			pounce_side = candidate
			arc = height
			return true
	return false

func catch(s,net) -> void:
	if phase!=Phase.LEAP:
		lift_from = feet.duplicate()
	stride = 1.
	enter(Phase.WRAP)
	net.held = true
	net.effort = 0.
	net.last = 0
	net.tug = 0.
	s.snare = net
	caught = s.pos
	s.emit("elio_yelp",caught)
	tow_side = pounce_side
	landing = 0.
	for i in 8:
		land_at[i] = contact(s.world,spread(i)+caught.x+tow_side*GRIP_GAP-pos.x)
	s.vel = Vector2.ZERO
	s.boost = 0.
	s.winding = 0.
	s.charge = 0.
	s.climbing = false
	s.belt.cancel_recall(s)

func can_return(s,x: float) -> bool:
	var y: float = floor_y+s.HALF.y+.01
	return path_free(s.world,Vector2(x,y),Vector2(home.x,y),s.HALF)

func can_grab(s) -> bool:
	if not alert or s.captor or s.gripping_agave or not safe(s.world,s.pos,s.HALF):
		return false
	if s.grounded and pos.y>home.y+.42:
		return false
	var claw := pos+Vector2(facing*.79,.04).rotated(angle)
	return (pos.x-s.pos.x)*pounce_side>=.81 and claw.distance_to(s.pos)<.62 and can_return(s,s.pos.x)

func can_follow(s) -> bool:
	var gap := absf(pos.x-s.pos.x)-GRIP_GAP
	return alert and gap<=FOLLOW_RANGE and absf(s.pos.y-home.y)<.58 and can_return(s,s.pos.x)

func visible(s) -> bool:
	if s.snare or s.time<s.web_grace or s.hearts<=0 or s.belt.cloak>0.:
		return false
	return pos.distance_squared_to(s.pos)<=SIGHT*SIGHT and absf(s.pos.x-home.x)<=SIGHT and s.world.clear_path(pos,s.pos)

func step(s,net,dt: float,axis: float) -> void:
	age += dt
	var w = s.world
	if phase==Phase.DEAD:
		_death(w,net,dt)
		return
	var held: bool = s.snare==net
	if held:
		if not net.held:
			free_player(s)
			return
		net.struggle(axis,dt)
		if not net.held or hp<=0 or not can_return(s,s.pos.x):
			free_player(s)
			return
	if not held and not brood.is_empty():
		retreat_age += dt
		for j in brood.size():
			if brood[j].is_finite():
				brood[j] = retreat_from[j].lerp(net.rays[PORTS[j]],smoothstep(0.,1.1,retreat_age))
		if retreat_age>=1.1:
			brood.clear()
	var diff: Vector2 = s.pos-pos
	var aim := Vector2(s.pos.x,home.y)
	alert = visible(s)
	var look := signf(facing)
	# Keep the fractional frame at both boundaries. Extension accelerates
	# through release, and the same tick advances the first part of the arc.
	if phase==Phase.CROUCH and age>=GATHER:
		var carry := age-GATHER
		flight = maxf(FLIGHT,pos.distance_to(target)/LEAP_SPEED)
		push_off(Phase.LEAP)
		age = carry
	if phase==Phase.PUSH:
		var duration := PUSH_TIME if next_jump==Phase.LEAP else RECOIL_TIME
		var u := minf(1.,age/duration)
		crouch = push_crouch*(1.-u*u)
		extension = u*u*u
		if age>=duration:
			var carry := age-duration
			on_route = false
			release_stretch = extension
			enter(next_jump)
			age = carry
	match phase:
		Phase.PATROL:
			var elevated := on_route and (absf(angle)>.01 or pos.y>home.y+.02)
			var close := absf(diff.x)<=POUNCE and absf(s.pos.y-home.y)<1.9
			if alert and (not elevated or close and path_free(w,pos,aim,BODY)):
				if not elevated:
					on_route = false
					angle = 0.
					look = signf(diff.x) if absf(diff.x)>.15 else signf(facing)
				if close and (elevated or absf(facing-look)<.25) and can_return(s,aim.x) and plan_grip(w,aim,elevated,s.pos.y-home.y):
					enter(Phase.CROUCH)
				elif not elevated:
					walk(w,dt,s.pos.x,CHASE)
				else:
					patrol(w,dt)
			else:
				patrol(w,dt)
				look = -1. if on_route else signf(home.x-pos.x)
		Phase.EVADE:
			var u := flight_progress()
			var next := jump_point(start,target,arc,u)
			if safe(w,next,BODY):
				pos = next
				var end_angle := PI if ceiling_escape else 0.
				angle = lerp_angle(launch_angle,end_angle,smoothstep(.04,.91,u))
				if u>=1.:
					on_route = ceiling_escape
					if on_route:
						progress = escape_progress
					angle = end_angle
					enter(Phase.REST)
			else:
				evade(s)
		Phase.LEAP:
			var u := flight_progress()
			var next := jump_point(start,target+Vector2(pounce_side*GRIP_GAP,0),arc,u)
			# Brake horizontally when Elio runs towards the descending claws.
			if u>.5 and alert and (start.x-s.pos.x)*pounce_side>=GRIP_GAP and absf(s.pos.y-home.y)<.58:
				var limit: float = s.pos.x+pounce_side*GRIP_GAP
				if (next.x-limit)*pounce_side<0.:
					next.x = limit
			if not safe(w,next,BODY):
				pos = start
				angle = launch_angle
				on_route = absf(angle)>.01
				enter(Phase.REST)
			else:
				pos = next
				# Flip at release, never while the feet still grip the surface.
				# The locked attack vector also works directly below a ceiling.
				var direction := target-start
				if pounce_side!=0.:
					look = -pounce_side
				elif absf(direction.x)>.01:
					look = signf(direction.x)
				facing = look
				var pitch := atan2(direction.y,absf(direction.x))*facing
				angle = pitch*(1.-smoothstep(.38,.82,u))
				if u>=.68 and can_grab(s):
					attack_pose(u)
					catch(s,net)
				elif u>=1.:
					attack_pose(u)
					enter(Phase.FOLLOW_UP if can_follow(s) else Phase.REST)
		Phase.FOLLOW_UP:
			if age>FOLLOW_TIME or not can_follow(s):
				enter(Phase.REST)
			else:
				if absf(diff.x)>.05:
					pounce_side = -signf(diff.x)
				look = -pounce_side
				facing = look
				var goal := aim.x+pounce_side*GRIP_GAP
				var dx := goal-pos.x
				speed = move_toward(speed,signf(dx)*minf(6.5,sqrt(absf(dx)*110.)),dt*82.)
				var next := pos+Vector2(clampf(speed*dt,-absf(dx),absf(dx)),0.)
				if not path_free(w,pos,next,BODY):
					enter(Phase.REST)
				else:
					pos = next
					if absf(pos.x-goal)<.10 and can_grab(s):
						catch(s,net)
		Phase.WRAP:
			look = -tow_side
			var brace := Vector2(caught.x+tow_side*GRIP_GAP,home.y)
			# Carry the dive's velocity into the crouch instead of stopping midair.
			var settle := clampf(age/(.075+.065*absf(start.y-home.y)),0.,1.)
			var next := start.lerp(brace,1.-pow(1.-settle,3.))
			if safe(w,next,BODY):
				pos = next
			angle = lerp_angle(angle,0.,1.-exp(-dt*30.))
			wrap_pose()
			wrap = smoothstep(0.,.36,age)
			if age>.39:
				enter(Phase.RETURN)
		Phase.RETURN:
			# She steps back first. Each pull takes up slack before the cocoon slides.
			var distance := absf(net.hub.x-caught.x)
			var pulls := maxi(1,roundi(distance/1.35))
			var duration := maxf(.38,distance/3.25)
			var beat := minf(1.,age/duration)*pulls
			var part := fmod(beat,1.)
			var lead := (floorf(beat)+.45*part+.55*smoothstep(0.,.83,part))/pulls
			var trail := (floorf(beat)+smoothstep(.13,1.,part))/pulls
			var pull := minf(1.,distance)*(lead-trail)*pulls
			tension = clampf(pull*3.,0.,1.)
			var lift_age := age-duration
			anchor_reach = smoothstep(-.17,.0,lift_age)
			hoist = smoothstep(.12,.77,lift_age)
			lean = tow_side*(.31*pull+.19*smoothstep(0.,.18,age)*(1.-smoothstep(-.05,.24,lift_age)))
			var low: float = floor_y+s.HALF.y+.038
			var carry := Vector2(lerpf(caught.x,net.hub.x,trail),lerpf(caught.y,low,smoothstep(0.,.26,age))+.014*tension)
			carry = carry.lerp(net.hub,hoist)
			var next := start.lerp(Vector2(net.hub.x+tow_side*GRIP_GAP,home.y),lead if (net.hub.x-caught.x)*tow_side>=0. else trail)
			if not safe(w,carry,s.HALF) or not safe(w,next,BODY):
				free_player(s)
				return
			speed = (next.x-pos.x)/maxf(.0001,dt)
			pos = next
			s.pos = carry
			if hoist>=1.:
				enter(Phase.FEED)
				bite_at = 1.5
				for j in PORTS.size():
					brood.append(Vector2.INF if lost_children & (1<<j) else net.rays[PORTS[j]])
		Phase.FEED:
			look = signf(net.hub.x-pos.x)
			s.pos = net.hub+Vector2(0,.045*sin(age*4.))
			for j in brood.size():
				if not brood[j].is_finite():
					continue
				var a: Vector2 = net.rays[PORTS[j]]
				var u := smoothstep(.12*j,1.5+.18*j,age)
				brood[j] = a.lerp(s.pos+Vector2.from_angle(j*TAU/5.+.14*sin(age*6.+j))*.32,u)
			if age>=bite_at:
				bite_at += .7
				for child in brood:
					if child.distance_to(s.pos)<.4:
						s.lose_hearts(.25,"I piccoli di Mammafilo")
						break
		Phase.REST:
			if age>(.38 if alert else .82):
				enter(Phase.PATROL)
	if absf(look)>.1:
		facing = lerpf(facing,look,1.-exp(-dt*20.))
	var jump := sin(PI*flight_progress()) if phase in [Phase.LEAP,Phase.EVADE] else 0.
	air = lerpf(air,jump,1.-exp(-dt*38.))
	if phase!=Phase.PUSH:
		crouch = lerpf(crouch,smoothstep(0.,GATHER*.69,age) if phase==Phase.CROUCH else 0.,1.-exp(-dt*52.))
		extension = release_stretch*(1.-smoothstep(0.,.055 if phase==Phase.LEAP else .11,age)) if phase in [Phase.LEAP,Phase.EVADE] else 0.
	if phase==Phase.CROUCH:
		for i in 8:
			var tuck := smoothstep(.0125*(i%4),GATHER*.78,age)
			feet[i] = charge_feet[i].lerp(contact(w,spread(i)*.59),tuck)
	elif phase==Phase.PUSH:
		# World-space contacts stay fixed while the body extends along
		# the surface normal, including on walls and inverted ceilings.
		stride = 1.
	elif phase==Phase.LEAP:
		attack_pose(flight_progress())
	elif phase==Phase.WRAP:
		for i in 8:
			if spread(i)*tow_side>=0.:
				# Keep the rear supports planted while the claws lift Elio.
				feet[i] = land_at[i]
				feet[i].y = maxf(land_at[i].y,pos.y-OFFSET-.43)
				continue
			var high := absf(spread(i))>.45
			var grip := caught+grip_offset+Vector2(tow_side*(.25 if i<4 else .18),-.08 if high else -.34)
			var rest := lift_from[i].lerp(land_at[i],smoothstep(.115,.26,age))
			feet[i] = rest.lerp(grip,squeeze)
	elif phase!=Phase.EVADE:
		gait(w,dt)
	else:
		for i in 8:
			var folded := pos+Vector2(spread(i)*(1.-air*.28),-OFFSET+air*(.26+.06*(i%3))).rotated(angle)
			var delay := .012 if spread(i)*facing<0. else 0.
			var released := pos+(takeoff[i]-start).rotated(angle-launch_angle)
			feet[i] = released.lerp(folded,smoothstep(delay,.062+delay,age))
		stride = 1.
	if phase!=Phase.LEAP:
		sweep = 0.
		grasp = maxf(0.,grasp-dt*7.)
		bite = 1.-smoothstep(.03,.16,age) if phase==Phase.WRAP else maxf(0.,bite-dt*9.)
	var load := sin(stride*PI)*minf(1.,absf(speed))
	# The abdomen trails the alternating supports, even upside down.
	var roll := (group*2.-1.)*load
	sway = lerpf(sway,roll,1.-exp(-dt*23.))
	lift = SIZE*(-.085+.111*load-.30*crouch+.205*extension+.07*air+.02*sin(s.time*4.+home.x))
	tilt = roll*.072+air*.16-.18*crouch
