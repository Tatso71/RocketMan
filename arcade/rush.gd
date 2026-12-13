extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const HERO_SCALE := 0.75
const CLIMB_SPEED := 2.55
const HALF := Vector2(0.375,0.87)*HERO_SCALE
const TIP := 1.15*HERO_SCALE
const GAS_TINT := [Color.TRANSPARENT,Color("a7ff34"),Color("ff46c6")]
const GOAL := 50
const MAGAZINE := 4
const BUBBLE_RADIUS := 3.18
const ARC_RANGE := 6.7
const PULSE := 0.172
const NAMES := {"luccivola":"Luccivola","mossback":"Mossback","echofin":"Echofin"}
const GIFTS := {"luccivola":"Raccolta più ampia","mossback":"Bombe maxi","echofin":"Jetpack turbo"}
const GEM_HALF := Vector2(.146,.175)
const HOVER := .105
const BOB := .047
const START := Vector2(-0.65,-4.0+HALF.y)
var world := Burrow.new()
var rng := RandomNumberGenerator.new()
var pos := START
var vel := Vector2.ZERO
var buddy := START + Vector2(-2.2,0.44)
var facing := 1.0
var aim := Vector2.RIGHT
var grounded := true
var climbing := false
var swimming := false
var acid := 0
var washing := false
var stain := 0.0
var chemical := 0
var cloud_id := 0
var thrust := false
var fuel := 1.0
var squash := 0.0
var invulnerable := 0.0
var time := 0.0
var hearts := 3
var bombs := MAGAZINE
var recharge := 0.0
var bomb_wait := 0.0
var gems := 0
var score := 0
var combo := 0
var best := 0
var combo_time := 0.0
var charge := 0.0
var pulse_wait := 0.0
var endpoint := Vector2.ZERO
var fork := Vector2.ZERO
var fork_time := 0.0
var coyote := 0.1
var buffer := 0.0
var boost := 0.0
var boost_wait := 0.0
var boost_dir := Vector2.RIGHT
var ended := false
var won := false
var enemies: Array[Dictionary] = []
var friends: Array[Dictionary] = []
var joined := {}
var placed: Array[Vector2] = []
var chain_wait := -1.0
var loot: Array[Dictionary] = []
var events: Array[Dictionary] = []
var changed: Array[Vector2i] = []
var dug := 0
var robots := 0

func _init() -> void:
	rng.seed = 1971
	friend("luccivola",Vector2(-0.2,-6.68))
	friend("mossback",Vector2(4.0,0.57))
	friend("echofin",Vector2(16.5,-21.65))
	for nest: Vector2 in [Vector2(-4,-8.44),Vector2(9,-3.43),Vector2(12,0.56),Vector2(-14,0.56),Vector2(18,-9.44),Vector2(-15,-14.44),Vector2(-4,-14.44),Vector2(7,-15.44),Vector2(24,-16.44),Vector2(-3,-20.44),Vector2(11,-22.44),Vector2(17,-22.44),Vector2(-17,-27.44),Vector2(3,-28.44),Vector2(-38,-40.44),Vector2(0,-45.44),Vector2(27,-28.44)]:
		bot("crab",nest)
	for nest: Vector2 in [Vector2(6.7,-2.36),Vector2(8,-7.2),Vector2(-15.5,-6.34),Vector2(7,2.1),Vector2(19,-7),Vector2(10,-14.2),Vector2(-18.5,-13.3),Vector2(15,-19.2),Vector2(-11,-19),Vector2(21,-27),Vector2(-15,-32.4),Vector2(4,-36.4),Vector2(32,-40.0)]:
		bot("flybot",nest)
	for i in 4:
		var p := Vector2(-5.58+i*0.75,-2.8+0.36*sin(i*1.1))
		loot.append({"p":p,"v":Vector2.ZERO,"age":0.0,"value":1})
	for c: Vector2 in [Vector2(8.9,-1.96),Vector2(-4,-7.3),Vector2(-13,1.3),Vector2(11,1.5),Vector2(19,-8),Vector2(6.7,-14),Vector2(11,-21),Vector2(-6,-18),Vector2(-25.5,-24),Vector2(19.5,-40.6),Vector2(0,-45)]:
		for i in 5:
			loot.append({"p":c+Vector2(i*0.78-1.6,sin(i*0.76)*0.46),"v":Vector2.ZERO,"age":0.0,"value":1})

func friend(kind: String, p: Vector2) -> void:
	friends.append({"kind":kind,"p":p,"home":p,"phase":rng.randf()*TAU})

func bot(kind: String, p: Vector2) -> void:
	enemies.append({"kind":kind,"p":p,"home":p,"dir":-1.0,"v":Vector2.ZERO,"phase":rng.randf_range(0,TAU),"awake":false})

func emit(kind: String, p: Vector2, value: Variant = 0) -> void:
	events.append({"kind":kind,"p":p,"value":value})

func tick(dt: float, move: Vector2, target: Vector2, jump: bool, hold_jump: bool, fire: bool, bomb: bool, dash: bool, pop := false, cursor := Vector2.INF, build := false) -> void:
	if ended:
		return
	time += dt
	world.liquid.step(dt)
	update_immersion()
	if build and not swimming:
		var count := world.toggle_ladder(pos)
		if count < 0:
			climbing = false
		emit("ladder",pos,count)
	if swimming:
		fire = false
		dash = false
	combo_time = maxf(0,combo_time-dt)
	if combo_time <= 0:
		combo = 0
	invulnerable = maxf(0,invulnerable-dt)
	squash = move_toward(squash, 0,dt*5.6)
	bomb_wait = maxf(0,bomb_wait-dt)
	boost_wait = maxf(0,boost_wait-dt)
	if bombs + placed.size() < MAGAZINE:
		recharge += dt
		if recharge >= 3.7:
			bombs += 1
			recharge = 0.0
	pulse_wait = maxf(0,pulse_wait-dt)
	fork_time = maxf(0,fork_time-dt)
	charge = maxf(0,charge-dt*9.0)
	if boost <= 0 and (fire or charge <= 0 or bomb or dash):
		if absf(move.x)>0.1:
			facing = signf(move.x)
		if target.length() > 0.1 and (not swimming or bomb):
			aim = target.normalized()
			if absf(aim.x) > 0.14:
				facing = signf(aim.x)
		else:
			aim = Vector2(facing,0)
		if dash and boost_wait <= 0:
			climbing = false
			boost_dir = aim
			boost = 0.155
			boost_wait = 0.95
			charge = 0.0
			emit("dash",pos)
		elif fire:
			charge = 1.0
			lightning()
	if bomb and bomb_wait <= 0 and chain_wait<0:
		place_bomb(cursor)
	if pop and not placed.is_empty() and chain_wait<0:
		chain_wait = 0
	if boost > 0:
		boost = maxf(0,boost-dt)
		shatter(pos+boost_dir*0.5,1.1,boost_dir)
		smash(pos+boost_dir*0.8,1.33)
		vel = boost_dir * 19
		if boost == 0:
			vel *= 0.4
		thrust = false
	else:
		motion(dt,move,jump,hold_jump)
	var prev := pos
	pos = world.slide(pos,Vector2(vel.x*dt,0),HALF)
	if absf(pos.x-prev.x) < absf(vel.x*dt)-0.0001:
		vel.x = 0
	pos = world.slide(pos,Vector2(0,vel.y*dt),HALF)
	update_immersion()
	update_suit(dt)
	var landed := not swimming and (world.blocked(pos-Vector2(0,0.015),HALF) or at_ladder_top()) and vel.y <= 0
	if landed:
		if not grounded and vel.y < -4:
			squash = 0.95
			emit("land",pos - Vector2(0,HALF.y))
		vel.y = 0
		fuel = 1
		coyote = 0.10
	elif (vel.y>0 or swimming) and absf(pos.y-prev.y) < absf(vel.y*dt)-0.0001:
		vel.y = 0
	if swimming and not bomb and absf(vel.x)>.4:
		facing = signf(vel.x)
	grounded = landed
	var trail := pos + Vector2(-facing*1.65,0.46+0.16*sin(time*4))
	if world.solid(trail):
		# Follow in single file through shafts, clear of the helmet.
		trail = pos+Vector2(0,-1.47 if vel.y>=0. else 1.47)
		if world.solid(trail):
			trail = pos*2.-trail
	buddy = buddy.lerp(trail,1-exp(-dt*5.8))
	update_bombs(dt)
	update_loot(dt)
	update_friends(dt)
	update_enemies(dt)
	if hearts <= 0 or (joined.size() == friends.size() and gems >= GOAL):
		ended = true
		won = hearts > 0
		emit("win" if won else "out",pos)

func update_immersion() -> void:
	var submerged := world.wet(pos)
	if submerged and not swimming:
		emit("splash",pos)
		vel = vel.limit_length(4.0)
	swimming = submerged
	if swimming:
		charge = 0.0
		fork_time = 0.0
		boost = 0.0
		thrust = false
		climbing = false
		grounded = false
		buffer = 0.0
		coyote = 0.0

func update_suit(dt: float) -> void:
	cloud_id = world.cloud(pos)
	acid = maxi(0,maxi(world.liquid.sample(pos),world.liquid.sample(pos-Vector2(0,HALF.y-.035))))
	washing = acid==0 and world.shower(pos)
	if washing and stain > 0.0:
		stain = maxf(0.0,stain-dt*1.35)
		if stain == 0.0:
			chemical = 0
			emit("clean",pos)
	elif acid>0 or cloud_id>0:
		var exposure := acid if acid>0 else cloud_id
		if chemical != exposure:
			emit("stained",pos)
		chemical = exposure
		stain = minf(1.0,stain+dt*(1.25 if acid>0 else .68))

func has_ladder() -> bool:
	var cell := Vector2i(pos.floor())
	var foot := Vector2i((pos-Vector2(0,HALF.y+.04)).floor())
	return world.rung(cell) or world.rung(foot)

func at_ladder_top() -> bool:
	# The top rung supports the first step sideways across the open shaft.
	return absf(pos.y-HALF.y)<.001 and world.rung(Vector2i(floori(pos.x),-1))

func motion(dt: float, move: Vector2, jump: bool, hold_jump: bool) -> void:
	if swimming:
		# Glide, tread water when idle, and let either up or jump swim out.
		var direction := Vector2(move.x,1 if hold_jump else move.y)
		vel = vel.move_toward(direction.limit_length(1)*4.65,dt*22)
		# Tread just below the waterline until the player chooses to surface.
		if not hold_jump and vel.y>0 and not world.wet(pos+Vector2(0,vel.y*dt+.045)):
			vel.y = 0.
		return
	vel.x = move_toward(vel.x, move.x*6.8, (52.0 if grounded else 34.0)*dt)
	buffer = 0.12 if jump else maxf(0,buffer-dt)
	coyote = maxf(0,coyote-dt)
	var on_ladder := has_ladder()
	if not on_ladder or absf(move.x)>.25 or hold_jump or jump:
		climbing = false
	elif absf(move.y)>.2:
		climbing = true
	thrust = false
	if buffer > 0 and (coyote>0 or on_ladder):
		coyote = 0
		buffer = 0
		vel.y = 10.3
		squash = -0.92
		emit("jump",pos)
	elif climbing:
		var shift := floorf(pos.x)+.5-pos.x
		pos = world.slide(pos,Vector2(clampf(shift,-dt*5,dt*5),0),HALF)
		vel.x = 0.0
		vel.y = move.y*CLIMB_SPEED
		if pos.y+vel.y*dt>HALF.y:
			vel.y = (HALF.y-pos.y)/dt
	elif at_ladder_top() and move.y>=-.2 and absf(vel.y)<.01:
		vel.y = 0.0
	elif hold_jump and not grounded and fuel > 0:
		thrust = true
		fuel = maxf(0,fuel - dt * (1.0+0.65*stain) / (3.15 if joined.has("echofin") else 2.25))
		vel.y = move_toward(vel.y,8.5,dt*30)
	else:
		vel.y = maxf(-17,vel.y-27*dt)

# Three samples catch the lip of a shaft as well as a point directly ahead.
func lightning() -> void:
	var dist := world.reach(pos,aim,ARC_RANGE)
	var extent := (HALF.x if absf(aim.y)>.8 else HALF.y)-0.02
	if absf(aim.y)<.12 or absf(aim.y)>.98:
		for side in [-1,1]:
			var offset := aim.orthogonal()*extent*float(side)
			dist = minf(dist,world.reach(pos+offset,aim,ARC_RANGE))
	var victim := {}
	for e: Dictionary in enemies:
		var diff: Vector2 = e.p-pos
		var along := diff.dot(aim)
		if along >= -0.10 and along <= dist and absf(diff.cross(aim)) < 0.79 and world.clear_path(pos,e.p):
			dist = maxf(along,0)
			victim = e
	endpoint = pos+aim*dist if victim.is_empty() else victim.p
	if pulse_wait>0:
		return
	pulse_wait = PULSE
	emit("zap",endpoint)
	if not victim.is_empty():
		destroy(victim)
		for next: Dictionary in enemies:
			if endpoint.distance_to(next.p)<3.15 and world.clear_path(endpoint,next.p):
				fork = next.p
				fork_time = 0.105
				destroy(next)
				break
	elif dist < ARC_RANGE:
		var before := dug
		shatter(endpoint,2.1 if combo>=5 else 1.26,aim)
		if before < dug:
			emit("impact",endpoint)
			squash = 0.26

func shatter(p: Vector2, radius: float, dir := Vector2.ZERO) -> void:
	var blocks := world.carve(p,radius,dir)
	if blocks.is_empty():
		return
	chain(blocks.size()*5)
	dug += blocks.size()
	for cell: Vector2i in blocks:
		changed.append(cell)
		var center := Vector2(cell)+Vector2(0.5,0.5)
		var kind: int = blocks[cell]
		emit("chips",center,kind)
		if kind == Burrow.CYAN or kind == Burrow.GOLD:
			drop(center, 3 if kind == Burrow.CYAN else 5, kind==Burrow.GOLD)

func chain(points: int) -> void:
	combo = mini(combo+1,99)
	best = maxi(best,combo)
	combo_time = 2.25
	score += points*combo

func drop(p: Vector2, amount: int, golden := false) -> void:
	# Scatter from the break, independently of the hero's position.
	for i in amount:
		var spread := lerpf(-1.,1.,(i+.5)/amount)
		var v := Vector2(spread*3.9,rng.randf_range(5.1,7.7)-absf(spread))
		loot.append({"p":p,"v":v,"age":0.0,"value":2 if golden else 1,"launch":.38+.035*i,
			"phase":p.x*1.37+3.*p.y+i*1.82})

func destroy(e: Dictionary) -> void:
	robots += 1
	enemies.erase(e)
	chain(75)
	drop(e.p,4)
	emit("bot", e.p, e.get("index",-1))

func smash(p: Vector2, radius: float) -> void:
	for e: Dictionary in enemies.duplicate():
		if p.distance_to(e.p) < radius:
			destroy(e)

# The field holds at most four star bubbles. They stick to their cells
# until the player's command, even when the supporting rock is gone.
func place_bomb(cursor: Vector2) -> void:
	if bombs <= 0:
		emit("empty",pos)
		return
	var spot := pos+aim*.93
	if cursor.is_finite():
		spot = cursor
	var delta := (spot-pos).limit_length(5.5)
	var dir := delta.normalized()
	var d := world.reach(pos,dir,delta.length())
	var target := (pos+dir*d).floor()+Vector2.ONE*.5
	while d>0 and (world.solid(target) or not world.clear_path(pos,target)):
		d = maxf(0,d-.20)
		target = (pos+dir*d).floor()+Vector2.ONE*.5
	if placed.has(target) or world.blocked(target,Vector2(.18,.18)):
		emit("occupied",target)
		return
	bombs -= 1
	bomb_wait = 0.14
	placed.append(target)
	emit("place",target)

func update_bombs(dt: float) -> void:
	if chain_wait < 0 or placed.is_empty():
		return
	if chain_wait > dt:
		chain_wait -= dt
		return
	var p: Vector2 = placed.pop_front()
	var radius := BUBBLE_RADIUS + (0.8 if joined.has("mossback") else 0.0)
	shatter(p,radius)
	smash(p,radius+0.5)
	emit("burst",p,radius)
	chain_wait = -1.0 if placed.is_empty() else 0.105

func update_loot(dt: float) -> void:
	var reach := HALF+GEM_HALF
	if joined.has("luccivola"):
		reach += Vector2(.18,.12)
	for i in range(loot.size()-1,-1,-1):
		var piece := loot[i]
		piece.age += dt
		if piece.has("launch"):
			_fall_or_hover(piece,dt)
			if piece.age<.12:
				continue
		var delta: Vector2 = (piece.p-pos).abs()
		if delta.x>reach.x or delta.y>reach.y or not world.clear_path(pos,piece.p):
			continue
		gems += piece.value
		score += 10*piece.value*maxi(1,combo)
		emit("collect",piece.p)
		loot.remove_at(i)

func _fall_or_hover(piece: Dictionary, dt: float) -> void:
	var p: Vector2 = piece.p
	var v: Vector2 = piece.v
	var half := GEM_HALF*(1.2 if piece.value>1 else 1.)
	if piece.has("floor_y"):
		var floor_y: float = piece.floor_y
		if _supported(p.x,floor_y,half.x):
			var progress := minf(1.,(time-piece.landed_at)/piece.settle_time)
			var drift := smoothstep(0.,1.,progress)
			var hover := HOVER+BOB*sin(time*3.7+piece.phase)
			piece.p.x = lerpf(piece.landing_x,piece.rest_x,drift)
			piece.p.y = floor_y+half.y+hover*drift+.085*sin(PI*progress)
			return
		piece.erase("floor_y")
	v.y = maxf(-17.,v.y-dt*18.)
	if world.blocked(p+Vector2(v.x*dt,0),half):
		v.x *= -.56
	else:
		p.x += v.x*dt
	if not world.blocked(p+Vector2(0,v.y*dt),half):
		p.y += v.y*dt
	elif v.y>0.:
		v.y *= -.38
	else:
		var floor_y := floorf(p.y)
		p.y = floor_y+half.y
		if v.y < -4.8:
			v.y *= -.27
			v.x *= .46
		else:
			v = Vector2.ZERO
			piece.landed_at = time
			piece.landing_x = p.x
			piece.rest_x = _open_spot(p,half,floor_y)
			piece.settle_time = .16+absf(piece.rest_x-p.x)*.18
			piece.floor_y = floor_y
	piece.p = p
	piece.v = v

func _supported(x: float, y: float, half_width: float) -> bool:
	return world.blocked(Vector2(x,y-.01),Vector2(half_width,.01))

# Let the last bounce separate diamonds landing together on a ledge.
# Stop the search at a wall or a gap, even if a clear spot lies beyond it.
func _open_spot(p: Vector2, half: Vector2, floor_y: float) -> float:
	var nearby: Array[float] = []
	for other: Dictionary in loot:
		if other.get("floor_y",INF)==floor_y and absf(other.rest_x-p.x)<2.1:
			nearby.append(other.rest_x)
	var best := p.x
	var clearance := 0.
	for side in [-1,1]:
		for i in 17:
			var x: float = p.x+side*i*.10
			if not _supported(x,floor_y,half.x) or world.blocked(Vector2(x,p.y),half):
				break
			var space := .38
			for occupied in nearby:
				space = minf(space,absf(x-occupied))
			if space>clearance or (space==clearance and absf(x-p.x)<absf(best-p.x)):
				best = x
				clearance = space
			if space>=.38:
				break
	return best

func update_friends(dt: float) -> void:
	for f: Dictionary in friends:
		if joined.has(f.kind):
			var index: int = joined[f.kind]
			var offset := Vector2(-facing*(2.5+index*0.84),0.45+0.4*sin(time*3+index))
			f.p = f.p.lerp(pos+offset,1-exp(-dt*4.5))
			continue
		var u: float = time*2.7+f.phase
		var offset_y := 0.26*sin(u) if f.kind != "mossback" else maxf(0.0,sin(u*1.8))*0.18
		f.p = f.home+Vector2(0.44*sin(u*0.61),offset_y)
		if pos.distance_to(f.p)<1.55 and world.clear_path(pos,f.p):
			joined[f.kind] = joined.size()
			hearts = mini(hearts+1,3)
			bombs = MAGAZINE-placed.size()
			recharge = 0
			chain(250)
			emit("friend",f.p,f.kind)

func update_enemies(dt: float) -> void:
	for e: Dictionary in enemies.duplicate():
		var p: Vector2 = e.p
		if pos.distance_to(p)>15:
			continue
		var diff := pos-p
		var chase := diff.length()<6.7 and world.clear_path(p,pos)
		e.awake = chase
		var v: Vector2 = e.v
		if e.kind=="crab":
			var foot := Vector2(0.4,0.53)
			if chase and absf(diff.x)>0.06:
				e.dir = signf(diff.x)
			var step := Vector2(e.dir*dt*(2.35 if chase else 1.22),0)
			var edge := not world.solid(p+Vector2(e.dir*0.54,-0.65))
			if world.blocked(p+step,foot) or (edge and not chase):
				e.dir *= -1
			else:
				p += step
			v.y = maxf(-12,v.y-24*dt)
			p = world.slide(p,Vector2(0,v.y*dt),foot)
			if world.blocked(p-Vector2(0,0.02),foot):
				v.y = 0
		else:
			var u: float = time*2.1+e.phase
			var goal: Vector2 = pos if chase else e.home+Vector2(0.9*sin(u*0.8),0.36*cos(u))
			v = v.move_toward((goal-p).limit_length(1)* (2.9 if chase else 1.8),dt*8)
			p = world.slide(p,Vector2(v.x*dt,0),Vector2(0.39,0.38))
			p = world.slide(p,Vector2(0,v.y*dt),Vector2(0.39,0.38))
			if absf(v.x)>0.01:
				e.dir = signf(v.x)
		e.v = v
		e.p = p
		diff = pos-p
		if absf(diff.x)<HALF.x+0.46 and absf(diff.y)<HALF.y+0.34 and world.clear_path(p,pos):
			if not swimming and (boost>0 or (diff.y>0.58 and vel.y < -2)):
				destroy(e)
				vel.y = 10.8
				squash = -0.7
			elif invulnerable <= 0:
				climbing = false
				hearts -= 1
				invulnerable = 1.8
				vel = Vector2(8 if diff.x>=0 else -8,7)
				combo = 0
				emit("hurt",pos)
