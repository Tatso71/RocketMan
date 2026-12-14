extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const HERO_SCALE := 0.75
const CLIMB_SPEED := 2.55
const HALF := Vector2(0.375,0.87)*HERO_SCALE
const Blobs = preload("res://arcade/blobs.gd")
const PET_SCALE := .8
const MOSS_HALF := Vector2(.4,.41)*PET_SCALE
const ECHO_HALF := Vector2(.4,.52)*PET_SCALE
const TIP := 1.15*HERO_SCALE
const GAS_TINT := [Color.TRANSPARENT,Color("a7ff34"),Color("ff46c6")]
const GOAL := 50
const AIR_SECONDS := 12.
const AIR_WARNING := .3
const STUDY_COST := 5
const COSTS := [5,10,15]
const TOOLS := {"sonar":"Biosonar","magnet":"Magnete","ray":"Raggio","filter":"Filtro tuta","workshop":"Officina nave"}
const TOOL_ICONS := {"sonar":"biosonar","magnet":"arcade_magnet","ray":"arc_ray","filter":"suit_filter","workshop":"ship_workshop"}
const SCANS := ["Direzione","Distanza","Nome della specie","Tutte le creature"]
const MAGAZINE := 4
const BUBBLE_RADIUS := 3.18
const ARC_RANGE := 6.7
const PULSE := 0.172
const NAMES := {"sporello":"Sporello","luccivola":"Luccivola","mossback":"Mossback","echofin":"Echofin"}
const GIFTS := {"sporello":"Filtra gas e spore","luccivola":"Luce e richiamo gemme","mossback":"Bombe maxi","echofin":"Jetpack turbo"}
const GEM_HALF := Vector2(.146,.175)
const MAGNET_RADIUS := 1.55
const MAGNET_STEP := .6
const HOVER := .105
const BOB := .047
const START := Vector2(Burrow.SHAFT,HALF.y)
var world: Burrow
var rng := RandomNumberGenerator.new()
var pos := START
var vel := Vector2.ZERO
var buddy := START + Vector2(-1.65,.46)
var facing := 1.0
var aim := Vector2.RIGHT
var grounded := true
var climbing := false
var swimming := false
var oxygen := 1.
var submerged := false
var breath_wait := 0.
var known_gates := {}
var near_gate := -1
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
var lumen := 0
var studied := {}
var aboard := {}
var squad: Array[String] = []
var levels := {"sonar":1,"magnet":1,"ray":1,"filter":1,"workshop":1}
var rock_hint := ""
var rock_hint_time := 0.
var rock_hint_at := Vector2.ZERO
var score := 0
var charge := 0.0
var pulse_wait := 0.0
var endpoint := Vector2.ZERO
var pulse_aim := Vector2.RIGHT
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
var blobs := Blobs.new()
var popped := 0
var gem_counts := {"blue":0,"gold":0}

func _init(planet := "Ocra") -> void:
	for kind in Blobs.COLORS:
		gem_counts[kind] = 0
	world = Burrow.new(Burrow.SEEDS[planet],planet)
	rng.seed = 1971
	friend("luccivola",world.site.roost)
	friend("sporello" if planet=="Viridia" else "mossback",world.site.den+Vector2(0,MOSS_HALF.y))
	friend("echofin",world.pools[1].get_center())
	for nest in world.site.nests:
		spawn_blob(nest.kind,nest.p)
	for i in 4:
		var p := Vector2(-5.58+i*0.75,-2.8+0.36*sin(i*1.1))
		loot.append({"p":p,"v":Vector2.ZERO,"age":0.0,"value":1})
	for c: Vector2 in world.site.diamonds:
		for i in 5:
			loot.append({"p":c+Vector2(i*0.78-1.6,sin(i*0.76)*0.46),"v":Vector2.ZERO,"age":0.0,"value":1})

func friend(kind: String, p: Vector2) -> void:
	friends.append({"kind":kind,"p":p,"home":p,"phase":rng.randf()*TAU,"v":Vector2.ZERO,"dir":1.,
		"seen":false,"flee":0.})

func at_ship() -> bool:
	return absf(pos.x-Burrow.SHAFT)<1.35 and pos.y>=HALF.y-.02 and pos.y<1.6

func ability(kind: String) -> String:
	return GIFTS[kind] if studied.has(kind) else ""

func dock() -> bool:
	if not at_ship() or ended:
		return false
	for kind in joined:
		aboard[kind] = true
	return true

func transporting(kind: String) -> bool:
	return joined.has(kind) and not aboard.has(kind)

func toggle_companion(kind: String) -> bool:
	if ended or not at_ship() or not studied.has(kind):
		return false
	if squad.has(kind):
		squad.erase(kind)
	else:
		squad.append(kind)
	return true

func study(kind: String) -> bool:
	if not at_ship() or ended or not aboard.has(kind) or studied.has(kind) or lumen<STUDY_COST:
		return false
	lumen -= STUDY_COST
	studied[kind] = true
	emit("studied",pos,kind)
	return true

func price(tool: String) -> int:
	var level: int = levels[tool]
	return COSTS[level-1] if level<=COSTS.size() else 0

func upgrade(tool: String) -> bool:
	if not at_ship() or ended or not levels.has(tool):
		return false
	var cost := price(tool)
	if cost==0 or lumen<cost:
		return false
	lumen -= cost
	levels[tool] += 1
	emit("upgrade",pos,tool)
	return true

func refill_seconds() -> float:
	return 3.7-.45*(levels.workshop-1)

func continue_exploring() -> void:
	if won:
		ended = false

func signals() -> Array[Dictionary]:
	var show_lake := known_gates.is_empty() or lake_open()
	var found := friends.filter(func(f): return not joined.has(f.kind) and (f.kind!="echofin" or show_lake))
	found.sort_custom(func(a,b): return pos.distance_squared_to(a.p)<pos.distance_squared_to(b.p))
	if levels.sonar<4 and found.size()>1:
		found.resize(1)
	return found

func spawn_blob(kind: String, p: Vector2) -> void:
	enemies.append({"kind":kind,"p":p,"home":p,"dir":-1.0,"v":Vector2.ZERO,"phase":rng.randf_range(0,TAU),"wait":.2,"charge":0.})

func emit(kind: String, p: Vector2, value: Variant = 0) -> void:
	events.append({"kind":kind,"p":p,"value":value})

func tick(dt: float, move: Vector2, target: Vector2, jump: bool, hold_jump: bool, fire: bool, bomb: bool, dash: bool, pop := false, cursor := Vector2.INF, build := false) -> void:
	if ended:
		return
	time += dt
	rock_hint_time = maxf(0.,rock_hint_time-dt)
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
	invulnerable = maxf(0,invulnerable-dt)
	squash = move_toward(squash, 0,dt*5.6)
	bomb_wait = maxf(0,bomb_wait-dt)
	boost_wait = maxf(0,boost_wait-dt)
	if bombs + placed.size() < MAGAZINE:
		recharge += dt
		if recharge >= refill_seconds():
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
		shatter(pos+boost_dir*0.5,1.1,boost_dir,Burrow.Tool.DASH)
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
	if charge>0.:
		_clip_arc()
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
	update_suit(dt)
	_breathe(dt)
	update_enemies(dt)
	if hearts <= 0 or (not won and joined.size() == friends.size() and gems >= GOAL):
		ended = true
		won = hearts > 0
		emit("win" if won else "out",pos)

func update_immersion() -> void:
	var immersed := world.wet(pos)
	if immersed and not swimming:
		emit("splash",pos)
		vel = vel.limit_length(4.0)
	swimming = immersed
	if swimming:
		charge = 0.0
		fork_time = 0.0
		boost = 0.0
		thrust = false
		climbing = false
		grounded = false
		buffer = 0.0
		coyote = 0.0

# Sample the helmet once after movement, independently of swimming at waist depth.
func _breathe(dt: float) -> void:
	submerged = world.wet(pos+Vector2(0,.35))
	if not submerged:
		oxygen = minf(1.,oxygen+dt*.8)
		breath_wait = 0.
		return
	var before := oxygen
	oxygen = maxf(0.,oxygen-dt/AIR_SECONDS)
	if is_zero_approx(oxygen):
		oxygen = 0.
	if before>AIR_WARNING and oxygen<=AIR_WARNING:
		emit("low_air",pos)
	if oxygen<=0.:
		breath_wait -= dt
		if breath_wait<=0. and invulnerable<=0.:
			_hurt(vel)
			breath_wait = 3.

func suit_tint() -> Color:
	if stain<=0.:
		return Color.TRANSPARENT
	# A brief brush with gas should already read at gameplay size. Fade
	# back to gold during the last part of the rinse.
	var tint: Color = GAS_TINT[chemical]
	tint.a = lerpf(.8,1.,stain)
	if washing:
		tint.a *= smoothstep(0.,.4,stain)
	return tint

func update_suit(dt: float) -> void:
	cloud_id = 0 if squad.has("sporello") else world.cloud(pos)
	acid = maxi(0,maxi(world.liquid.sample(pos),world.liquid.sample(pos-Vector2(0,HALF.y-.035))))
	washing = acid==0 and world.shower(pos)
	var contact := blobs.exposure(world,pos,HALF,dt)
	var struck: bool = contact.get("kind")=="green"
	if contact.get("kind")=="violet":
		cloud_id = 2
	if washing:
		if stain<=0.:
			return
		stain = maxf(0.0,stain-dt*1.35)
		if stain == 0.0:
			chemical = 0
			emit("clean",pos)
	elif struck or acid>0 or cloud_id>0:
		if struck:
			emit("acid_hit",contact.p)
			_hurt(Vector2(contact.v.x*.86,4.6))
		var exposure := 1 if struck else (acid if acid>0 else cloud_id)
		if chemical != exposure:
			emit("stained",pos,stain==0.)
		chemical = exposure
		var dose := .48 if struck else dt*(1.25 if acid>0 else .68)
		stain = minf(1.0,stain+dose*(1.-.15*(levels.filter-1)))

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
		fuel = maxf(0,fuel - dt * (1.0+0.65*stain) / (3.15 if squad.has("echofin") else 2.25))
		# Clogging slows the climb but keeps full braking during a fall.
		var lift := 1.-.2*stain
		var acceleration := 30. if vel.y<0. else 30.*lift
		vel.y = move_toward(vel.y,8.5*lift,dt*acceleration)
	else:
		vel.y = maxf(-17,vel.y-27*dt)

# The astronaut can move behind a ledge during a pulse. Only shorten the
# arc between hits, even if the previous hit just opened a passage.
func _clip_arc() -> void:
	var delta := endpoint-pos
	if aim.dot(pulse_aim)<.98 or delta.dot(aim)<=0.:
		charge = 0.
		fork_time = 0.
		return
	var distance := delta.length()
	var clear := world.reach(pos,delta/distance,distance)
	if clear<distance-.0001:
		endpoint = pos+delta*(clear/distance)
		fork_time = 0.

# Three samples catch the lip of a shaft as well as a point directly ahead.
func lightning() -> void:
	if pulse_wait>0:
		return
	pulse_aim = aim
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
	pulse_wait = PULSE
	emit("zap",endpoint)
	if not victim.is_empty():
		destroy(victim)
		for next: Dictionary in enemies:
			if endpoint.distance_to(next.p)<3.15 and world.clear_path(endpoint,next.p) and world.clear_path(pos,next.p):
				fork = next.p
				fork_time = 0.105
				destroy(next)
				break
	elif dist < ARC_RANGE:
		var before := dug
		shatter(endpoint,1.26,aim,Burrow.Tool.RAY)
		if before < dug:
			emit("impact",endpoint)
			squash = 0.26

func shatter(p: Vector2, radius: float, dir := Vector2.ZERO, tool := Burrow.Tool.BOMB) -> void:
	var blocks := world.carve(p,radius,dir,tool,levels.ray,pos)
	if blocks.has(Vector2i(rock_hint_at.floor())):
		rock_hint_time = 0.
	if not world.resisted.is_empty():
		_rock_feedback(p,tool)
	if blocks.is_empty():
		return
	score += blocks.size()*5
	dug += blocks.size()
	for cell: Vector2i in blocks:
		changed.append(cell)
		var center := Vector2(cell)+Vector2(0.5,0.5)
		var kind: int = blocks[cell]
		emit("chips",center,kind)
		if kind == Burrow.CYAN or kind == Burrow.GOLD:
			drop(center, 3 if kind == Burrow.CYAN else 5, kind==Burrow.GOLD)

func _rock_feedback(p: Vector2, tool: Burrow.Tool) -> void:
	var closest := INF
	for c: Vector2i in world.resisted:
		var point := Vector2(c)+Vector2(.5,.5)
		var distance := point.distance_squared_to(p)
		if distance>=closest:
			continue
		closest = distance
		rock_hint_at = point
		var kind: int = world.resisted[c]
		var hits := world.required_hits(kind,tool,levels.ray)
		if hits>0:
			rock_hint = "Resistenza   %d/%d" % [hits-world.wear[c],hits]
		elif kind in [Burrow.ROOTS,Burrow.SPORES]:
			rock_hint = "Cortina di spore" if kind==Burrow.SPORES else "Radici vive"
		elif kind==Burrow.CORE:
			rock_hint = "Nucleo indistruttibile"
			if world.site.lake.grow(1).has_point(c) and not lake_open():
				# Hitting the roof or the bottom should also lead to an entrance.
				known_gates[0 if point.x<world.site.lake.get_center().x else 1] = true
				rock_hint = "Lago protetto  ·  Cerca il varco laterale"
		elif kind==Burrow.BRECCIA:
			rock_hint = "Breccia   ·   Usa una bomba"
		elif kind==Burrow.COMPACT:
			rock_hint = "Roccia compatta   ·   Raggio LV 2"
		else:
			rock_hint = "Pietra   ·   Usa il raggio"
	rock_hint_time = .8

func drop(p: Vector2, amount: int, golden := false) -> void:
	# Scatter from the break, independently of the hero's position.
	for i in amount:
		var spread := lerpf(-1.,1.,(i+.5)/amount)
		var v := Vector2(spread*3.9,rng.randf_range(5.1,7.7)-absf(spread))
		loot.append({"p":p,"v":v,"age":0.0,"value":2 if golden else 1,"launch":.38+.035*i,
			"phase":p.x*1.37+3.*p.y+i*1.82})

func destroy(e: Dictionary) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	popped += 1
	score += 75
	drop(e.p,1)
	loot.back().rare = e.kind
	emit("pop",e.p,e)

func smash(p: Vector2, radius: float) -> void:
	for e: Dictionary in enemies.duplicate():
		if p.distance_to(e.p) < radius and world.clear_path(p,e.p):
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
	var radius := BUBBLE_RADIUS + (0.8 if squad.has("mossback") else 0.0)
	shatter(p,radius,Vector2.ZERO,Burrow.Tool.BOMB)
	smash(p,radius+0.5)
	emit("burst",p,radius)
	chain_wait = -1.0 if placed.is_empty() else 0.105

static func gem_kind(piece: Dictionary) -> String:
	return piece.get("rare","gold" if piece.value>1 else "blue")

func update_loot(dt: float) -> void:
	var upgrades := maxi(0,levels.magnet-1)
	var radius := MAGNET_RADIUS+MAGNET_STEP*upgrades+(.18 if squad.has("luccivola") else 0.)
	var reach := HALF+GEM_HALF
	for i in range(loot.size()-1,-1,-1):
		var piece := loot[i]
		piece.age += dt
		var launched := piece.has("launch")
		if launched and piece.age<.15:
			_fall_or_hover(piece,dt)
			continue
		if not _pull_gem(piece,dt,radius,upgrades) and launched:
			_fall_or_hover(piece,dt)
		var delta: Vector2 = (piece.p-pos).abs()
		if delta.x>reach.x or delta.y>reach.y or not world.clear_path(pos,piece.p):
			continue
		# One physical diamond per pickup, even when it awards two Lumen.
		gem_counts[gem_kind(piece)] += 1
		gems += piece.value
		lumen += piece.value
		score += 10*piece.value
		if piece.has("rare"):
			emit("rare",piece.p,piece.rare)
		else:
			emit("collect",piece.p)
		loot.remove_at(i)

func _pull_gem(piece: Dictionary, dt: float, radius: float, upgrades: int) -> bool:
	var p: Vector2 = piece.p
	var pull: float = piece.get("pull",0.)
	# A little extra range once moving lets a running explorer pass the gem.
	var reach := radius+(.9 if pull>0. else 0.)
	if squad.has("luccivola") and piece.has("launch") and piece.age<.72:
		reach += 2.4
	if p.distance_squared_to(pos)<=reach*reach and world.clear_path(p,pos):
		pull = minf(12.+upgrades*2.,maxf(2.,pull)+dt*(46.+upgrades*12.))
		var next := p.move_toward(pos,pull*dt)
		if not world.blocked(next,GEM_HALF*(1.2 if piece.value>1 else 1.)):
			piece.erase("floor_y")
			piece.pull = pull
			piece.v = p.direction_to(pos)*pull
			piece.p = next
			return true
	if pull>0.:
		piece.erase("pull")
		piece.v = Vector2.ZERO
	return false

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

func _walk(actor: Dictionary, dx: float, half: Vector2, dt: float) -> void:
	var p: Vector2 = actor.p
	# Check the actual footprint before a step can carry the walker over a new hole.
	if dx!=0. and _supported(p.x,p.y-half.y,half.x):
		p = world.slide(p,Vector2(dx,0),half)
	var vy := maxf(-12.,actor.v.y-24.*dt)
	var down := Vector2(0,vy*dt)
	if world.blocked(p+down,half):
		# Surfaces are whole grid rows. Snap exactly to avoid a residual hover.
		p.y = floorf(p.y)+half.y
		vy = 0.
	else:
		p += down
	actor.v = Vector2((p.x-actor.p.x)/dt,vy)
	actor.p = p

func squad_offset(index: int) -> Vector2:
	return Vector2(-facing*(2.48+index*.93),.45+.4*sin(time*3+index))

func gate_hint() -> String:
	if world.planet=="Viridia":
		return "Spore dense  ·  Filtro 2 o " + ("Sporello" if studied.has("sporello") else "un amico che filtra") + "  ·  Torna alla nave"
	if near_gate>=0:
		var rock := (near_gate==0)==(world.planet=="Ocra")
		if rock and levels.ray>=2:
			return "Roccia compatta  ·  Tieni premuto per scavare"
		if rock and squad.has("luccivola"):
			return "Luccivola può aprire le radici dall’altro lato"
		if not rock and levels.ray>=2:
			return "Usa il raggio sulla roccia dall’altro lato"
	return "Raggio 2 sulla roccia o luce sulle radici  ·  Torna alla nave"

func can_open(material: int) -> bool:
	match material:
		Burrow.COMPACT: return levels.ray>=2
		Burrow.ROOTS: return squad.has("luccivola")
		Burrow.SPORES: return levels.filter>=2 or squad.has("sporello")
	return false

func lake_open() -> bool:
	for gate in world.gates:
		if not world.cells.has(gate) and not world.cells.has(gate+Vector2i.DOWN):
			return true
	return false

func gate_target() -> Vector2:
	var best := INF
	var target := Vector2.ZERO
	for i in world.gates.size():
		var gate := world.gates[i]
		var center := Vector2(gate)+Vector2(.5,1.)
		var material: int = world.cells.get(gate,world.cells.get(gate+Vector2i.DOWN,0))
		var distance := pos.distance_to(center)
		if not can_open(material):
			if not known_gates.has(i):
				continue
			distance += Burrow.RIGHT-Burrow.LEFT
		if distance<best:
			best = distance
			target = center
	return target

func _visit_gates() -> void:
	near_gate = -1
	for i in world.gates.size():
		var gate := world.gates[i]
		var point := Vector2(gate)+Vector2(.5,1.)
		if pos.distance_squared_to(point)>10.:
			continue
		var cell := gate if world.cells.has(gate) else gate+Vector2i.DOWN
		var kind: int = world.cells.get(cell,0)
		if not kind or not world.clear_path(pos,Vector2(cell)+Vector2(.5,.5),cell):
			continue
		known_gates[i] = true
		if kind==Burrow.COMPACT or not can_open(kind):
			near_gate = i
			continue
		changed.append_array(world.open_gate(gate))
		emit("unseal",point,kind)

func update_friends(dt: float) -> void:
	_visit_gates()
	var cargo := 0
	for f: Dictionary in friends:
		if joined.has(f.kind):
			var index := squad.find(f.kind)
			var offset: Vector2
			if index>=0:
				offset = squad_offset(index)
			elif transporting(f.kind):
				index = cargo
				cargo += 1
				offset = Vector2(-facing*(.83+.65*index),.92+.1*sin(time*4.+index))
			else:
				f.p = Vector2(Burrow.SHAFT,HALF.y)
				continue
			var target := pos+offset
			if world.solid(target):
				target = pos+Vector2(0.,(.95+.7*index)*(-1. if vel.y>0. else 1.))
			f.p = f.p.lerp(target,1.-exp(-dt*(4.5 if squad.has(f.kind) else 9.)))
			continue
		var delta: Vector2 = f.p-pos
		if not f.seen and delta.length()<6.5 and world.clear_path(pos,f.p):
			f.seen = true
			if f.kind=="luccivola" and delta.length()>1.4:
				f.dir = 1. if delta.x>=0. else -1.
				f.flee = 1.22
				emit("chase",f.p)
		var u: float = time*2.7+f.phase
		var x: float = f.home.x+.44*sin(u*.61)
		if f.kind=="luccivola":
			if f.flee>0.:
				var previous: Vector2 = f.p
				var step := Vector2(f.dir*4.35*dt,0)
				f.p = world.slide(f.p,step,Vector2(.38,.4))
				f.flee = maxf(0.,f.flee-dt) if absf(f.p.x-previous.x)>.001 else 0.
				f.home = f.p
			else:
				var hover := Vector2(x,f.home.y+.26*sin(u))
				if not world.blocked(hover,Vector2(.32,.33)):
					f.p = hover
		elif f.kind=="echofin" and world.wet(f.p):
			# Stay in the water that remains, even if it has drained into a lower room.
			var target := Vector2(x,f.home.y+.26*sin(u))
			var next: Vector2 = f.p.move_toward(target,dt*1.25)
			if world.wet(next) and not world.blocked(next,ECHO_HALF):
				f.p = next
			f.v = Vector2.ZERO
		else:
			_walk(f,clampf(x-f.p.x,-dt,dt),ECHO_HALF if f.kind=="echofin" else MOSS_HALF,dt)
			if absf(f.v.x)>.05:
				f.dir = signf(f.v.x)
		if f.seen and pos.distance_to(f.p)<1.35 and world.clear_path(pos,f.p):
			joined[f.kind] = joined.size()
			hearts = mini(hearts+1,3)
			bombs = MAGAZINE-placed.size()
			recharge = 0
			score += 250
			emit("friend",f.p,f.kind)

func update_enemies(dt: float) -> void:
	for e: Dictionary in enemies.duplicate():
		blobs.step(e,world,pos,time,dt)
		var diff: Vector2 = pos-e.p
		var reach: Vector2 = HALF+Blobs.HALF[e.kind]
		if absf(diff.x)<reach.x and absf(diff.y)<reach.y and world.clear_path(e.p,pos):
			if not swimming and (boost>0 or (diff.y>0.58 and vel.y < -2)):
				destroy(e)
				vel.y = 10.8
				squash = -0.7
			else:
				_hurt(Vector2(8 if diff.x>=0 else -8,7))

func _hurt(kick: Vector2) -> void:
	if invulnerable>0.:
		return
	climbing = false
	grounded = false
	boost = 0.
	hearts -= 1
	invulnerable = 1.8
	vel = kick
	emit("hurt",pos)
