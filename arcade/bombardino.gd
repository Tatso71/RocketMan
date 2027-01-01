extends RefCounted

const ITEM := "lava_egg"
const NAME := "Bombardino"
const Mine = preload("res://arcade/vulcania_mine.gd")
const CHARGE := .45
const SALVO := 3
const GAP := .32
const PAUSE := 1.1
const RANGE := 7.6
const HALF := Vector2(.53,.43)
const RADIUS := .13
const GRAVITY := 19.
const FLIGHT := 1.15
const WALK_TIME := 1.24
enum Activity { WALK, DIG, FLY }
var next_activity := Activity.WALK
var idle_wait := 1.
var walking := false
var stride := 0.
var nap := 0.
var arc_height := 1.3
var previous_perches: Array[Vector2] = []
var rest := 4.
var airborne := false
var travel := 0.
var start: Vector2
var landing: Vector2
var digging := false
var buried := 0.
const CLOSE_TIME := .14
const DIG_TIME := .44
const HEAL_RANGE := 4.
var heal_target := 0

var center: Vector2
var side := 1. # Direction of the abdomen, opposite the head.
const MAX_HP := 6
const BLAST_TIME := .6
var blast_dir := 0.
var blast_lift := 0.
const HEAL_TIME := 2.
const HIT_TIME := .32
var hp := MAX_HP
var bar_left := 0.
var recovering := false
var recovery_used := false
var heal := 0.
var charge := 0.
var recoil := 0.
var cover := 0.
var cooldown := 0.
var flash := 0.
var fall := 0.
class Lapillus:
	var pos: Vector2
	var velocity: Vector2
	var age := 0.

var shots: Array[Lapillus] = []
var flying: bool:
	get: return not shots.is_empty()
var remaining := 0
var reload_time := 0.
var burst := Vector2.ZERO
var burst_age := 1.

# Each push leaves the shell a little deeper, with time to brace between strokes.
func depth() -> float:
	if not digging:
		return smoothstep(0.,1.,buried)
	return .27*smoothstep(.04,.28,buried)+.38*smoothstep(.36,.59,buried)+.35*smoothstep(.69,.98,buried)


func _init(at: Vector2) -> void:
	center = at+Vector2(0.,HALF.y)
	idle_wait = .85+fposmod(at.x*1.41+at.y,.95)

func hit(h,s,bomb := false,origin := Vector2.INF) -> void:
	if h.gone:
		return
	# Protect the closing plates immediately, including hits in the same tick.
	# Once fully buried only the rifle is deflected.
	if (digging and buried<1.) or (buried>=1. and not bomb):
		s.emit("carapace",center,0,"bombardino_hit")
		return
	hp = maxi(0,hp-(2 if bomb else 1))
	nap = 0.
	walking = false
	flash = HIT_TIME
	bar_left = 5.
	if bomb and hp>0:
		blast_dir = signf(center.x-origin.x) if origin.is_finite() else 0.
		if blast_dir==0.:
			blast_dir = -1. if s.pos.x>center.x else 1.
		blast_lift = 7.2
		fall = 0.
		airborne = true
		travel = 0.
		charge = 0.
		remaining = 0
		digging = false
		buried = 0.
		cover = 0.
		recovering = false
		heal = 0.
		s.emit("bombardino_wings",center)
	elif hp==1 and not recovery_used:
		digging = not airborne and fall==0.
		recovering = true
		recovery_used = true
		charge = 0.
		remaining = 0
	if hp>0:
		s.emit("carapace",center,0,"bombardino_hit")
		return
	_die(h,s)

func _die(h,s) -> void:
	hp = 0
	h.gone = true
	s.album.record("bombardino",s.world.planet)
	s.drop(center,1,ITEM)
	shots.clear()
	remaining = 0
	_break(s,center)

func _break(s,at: Vector2) -> void:
	burst_age = 0.
	burst = at
	s.emit("impact",at,0,"bombardino_break" if hp==0 else "bombardino_impact")

func _launch(s) -> void:
	# Solve the ballistic arc once. Running after the flash dodges it.
	var shot := center+Vector2(.35*side,.44)
	if s.world.blocked(shot,Vector2.ONE*RADIUS) or not s.world.clear_path(center,shot):
		_break(s,center)
		return
	var rock := Lapillus.new()
	rock.pos = shot
	var diff: Vector2 = s.pos-shot
	var duration := .62+.055*absf(diff.x)
	rock.velocity = diff/duration+Vector2(0.,GRAVITY*duration*.5)
	shots.append(rock)
	recoil = .32
	s.emit("stir",shot,SALVO-remaining,"bombardino_launch")

func _advance(s,rock: Lapillus,dt: float) -> bool:
	rock.age += dt
	# Substeps keep the leading edge from crossing a thin corner or the suit.
	var steps := maxi(1,ceili(rock.velocity.length()*dt/.08))
	var step := dt/steps
	for i in steps:
		var next := rock.pos+rock.velocity*step-Vector2(0.,GRAVITY*.5*step*step)
		rock.velocity.y -= GRAVITY*step
		if s.world.blocked(next,Vector2.ONE*RADIUS) or rock.age>2.:
			_break(s,rock.pos)
			return false
		rock.pos = next
		var distance: Vector2 = ((rock.pos-s.pos).abs()-s.HALF).max(Vector2.ZERO)
		if distance.length_squared()<=RADIUS*RADIUS and s.world.clear_path(rock.pos,s.pos):
			_break(s,rock.pos)
			s._hurt(.5,Vector2(signf(rock.velocity.x)*4.,4.),NAME)
			return false
	return true

func _arc(u: float) -> Vector2:
	var ease := smoothstep(.12,1.,u)
	return start.lerp(landing,ease)+Vector2(0.,arc_height*sin(PI*ease))

func _can_walk(world,p: Vector2) -> bool:
	var top := Vector2i(floori(p.x),roundi(p.y-HALF.y))
	return Mine.wave_floor(world,top) and not world.rung(top) and not world.blocked(p,HALF)

func _forage(h,s) -> void:
	idle_wait = s.rng.randf_range(1.3,3.)
	var action := next_activity
	next_activity = (next_activity+1)%Activity.size()
	match action:
		Activity.WALK:
			var first := -1 if s.rng.randf()<.5 else 1
			for dir in [first,-first]:
				var goal := center+Vector2(dir,0.)
				if absf(goal.x-h.origin.x)>4. or not _can_walk(s.world,goal):
					continue
				var clear := true
				for other in s.hazards:
					if other!=h and not other.gone and other.target_center().distance_to(goal)<1.2:
						clear = false
						break
				if clear:
					start = center
					landing = goal
					side = -dir
					walking = true
					stride = 0.
					return
		Activity.DIG:
			digging = true
			nap = s.rng.randf_range(1.,1.8)
		Activity.FLY:
			_take_off(h,s,true)

func _take_off(h,s,roaming := false) -> void:
	start = center
	var first := -1 if s.pos.x>center.x else 1
	var spans := [3,2,4]
	if roaming:
		first = -1 if s.rng.randf()<.5 else 1
		spans = [3,2] if s.rng.randf()<.65 else [2,3]
	else:
		rest = s.rng.randf_range(4.5,7.)
	var choices: Array[Vector2] = []
	var recent: Array[Vector2] = []
	for dir in [first,-first]:
		for span in spans:
			var goal := center+Vector2(dir*span,0.)
			if absf(goal.x-h.origin.x)>4. or not _can_walk(s.world,goal) or goal.distance_to(s.pos)<1.2:
				continue
			var clear := true
			for other in s.hazards:
				if other!=h and not other.gone and other.target_center().distance_to(goal)<1.25:
					clear = false
					break
			if clear:
				if roaming and previous_perches.has(goal):
					recent.append(goal)
				else:
					choices.append(goal)
	choices.append_array(recent)
	for goal in choices:
		landing = goal
		for height in ([1.3,.58] if roaming else [1.3]):
			arc_height = height
			var clear := true
			for i in range(1,25):
				if s.world.blocked(_arc(i/24.),HALF):
					clear = false
					break
			if clear:
				airborne = true
				s.emit("bombardino_wings",center)
				travel = 0.
				side = signf(center.x-landing.x)
				previous_perches.append(start)
				if previous_perches.size()>2:
					previous_perches.pop_front()
				return

func _sees_elio(s) -> bool:
	var diff: Vector2 = s.pos-center
	return not s.captor and not s.at_ship() and diff.length()<=RANGE and absf(diff.y)<=2. and s.world.clear_path(center,s.pos)

# Blast is independent of voluntary flight, even during a quake.
func _blast_step(s,dt: float) -> void:
	var landed := false
	var steps := maxi(1,ceili(dt/.01))
	var tick := dt/steps
	for i in steps:
		var next := minf(1.,travel+tick/BLAST_TIME)
		var dx := blast_dir*3.*(next-travel)*(2.-next-travel)
		var across := center+Vector2(dx,0.)
		if not s.world.blocked(across,HALF):
			center = across
		var vertical := center+Vector2(0.,(blast_lift-12.*tick)*tick)
		blast_lift -= 24.*tick
		travel = next
		if not s.world.blocked(vertical,HALF):
			center = vertical
		elif vertical.y>center.y:
			blast_lift = 0.
		else:
			center.y = ceilf(vertical.y-HALF.y)+HALF.y
			blast_lift = 0.
			landed = true
			break
		if travel>=1.:
			break
	if travel<1. and not landed:
		return
	blast_dir = 0.
	airborne = false
	fall = maxf(0.,-blast_lift)
	cooldown = maxf(cooldown,.2)

func step(h,s,dt: float) -> void:
	burst_age += dt
	if h.gone:
		return
	if s.world.liquid.touches_lava(center,HALF):
		_die(h,s)
		return
	_move_and_attack(h,s,dt)
	if not h.gone and s.world.liquid.touches_lava(center,HALF):
		_die(h,s)

func _move_and_attack(h,s,dt: float) -> void:
	bar_left = maxf(0.,bar_left-dt)
	flash = maxf(0.,flash-dt)
	recoil = maxf(0.,recoil-dt)
	cooldown = maxf(0.,cooldown-dt)
	var phase := fposmod(Mine.wave_time(s.time,s.world.event_interval),s.world.event_interval)
	var shelter := phase>=Mine.QUAKE and phase<Mine.END+Mine.STAGGER
	var until_quake := fposmod(Mine.QUAKE-phase,s.world.event_interval)
	if walking:
		stride = minf(1.,stride+dt/WALK_TIME*(3. if _sees_elio(s) else 1.))
		var step_pos := start.lerp(landing,smoothstep(0.,1.,stride))
		if shelter or not _can_walk(s.world,step_pos) or not _can_walk(s.world,landing):
			walking = false
		else:
			center = step_pos
			if stride<1.:
				return
			walking = false
	if airborne and blast_dir==0.:
		travel = minf(1.,travel+dt/FLIGHT)
		var next := _arc(travel)
		if shelter or s.world.blocked(next,HALF):
			airborne = false
		else:
			center = next
			if travel<1.:
				return
			airborne = false
			cooldown = maxf(cooldown,.18)
	if shelter and flying:
		_break(s,shots[0].pos)
		shots.clear()
	for i in range(shots.size()-1,-1,-1):
		if not _advance(s,shots[i],dt):
			shots.remove_at(i)
	if blast_dir!=0.:
		_blast_step(s,dt)
		return
	var feet := center-Vector2(0.,HALF.y)
	if not s.world.solid(feet-Vector2(0.,.01)):
		digging = false
		# Digging away the support interrupts the one recovery attempt.
		nap = 0.
		recovering = false
		heal = 0.
		buried = 0.
		cover = 0.
		fall = minf(12.,fall+24.*dt)
		var below := feet-Vector2(0.,fall*dt)
		if s.world.solid(below):
			below.y = ceilf(below.y)
		center.y = below.y+HALF.y
		charge = 0.
		remaining = 0
		if below.y<s.world.BOTTOM:
			h.gone = true
		return
	fall = 0.
	if hp==1 and not recovery_used:
		recovering = true
		recovery_used = true
	var diff: Vector2 = s.pos-center
	var sees_elio := _sees_elio(s)
	if nap>0.:
		if sees_elio or shelter:
			nap = 0.
		elif buried>=1.:
			nap = maxf(0.,nap-dt)
	_update_cover(s,feet,shelter,dt)
	if not shelter and cover<=0. and not flying and remaining==0 and charge<=0. and recoil<=0. and not sees_elio:
		idle_wait -= dt
		if idle_wait<=0. and until_quake>maxf(WALK_TIME,FLIGHT)+.2:
			_forage(h,s)
			return
	if not shelter and cover<=0. and sees_elio:
		rest -= dt
		if rest<=0. and not flying and remaining==0 and charge<=0. and recoil<=0. and until_quake>FLIGHT+.2:
			_take_off(h,s)
			if airborne:
				return
	if shelter or cover>0. or not sees_elio:
		if remaining>0:
			cooldown = PAUSE
		remaining = 0
		charge = 0.
		return
	if cooldown>0.:
		return
	if absf(diff.x)>.15:
		side = signf(diff.x)
	if remaining>0:
		reload_time -= dt
		if reload_time>0.:
			return
	else:
		if charge==0.:
			s.emit("bombardino_charge",center)
		charge += dt
		if charge<CHARGE-1e-7:
			return
		charge = 0.
		remaining = SALVO
	remaining -= 1
	_launch(s)
	reload_time = GAP
	if remaining==0:
		cooldown = PAUSE

func _update_cover(s,feet: Vector2,shelter: bool,dt: float) -> void:
	digging = shelter or recovering or nap>0.
	var before := buried
	if not digging:
		if buried>0.:
			buried = move_toward(buried,0.,dt/.46)
			if before>.7 and buried<=.7:
				for side in [-1.,1.]:
					s.emit("basalt_soil",feet+Vector2(side*.25,.03),Vector2(side*.62,1.))
		else:
			cover = move_toward(cover,0.,dt*4.)
		return
	cover = move_toward(cover,1.,dt/CLOSE_TIME)
	if cover<1.:
		return
	buried = move_toward(buried,1.,dt/DIG_TIME)
	for threshold in [.16,.48,.81]:
		if before<threshold and buried>=threshold:
			var dir := side if threshold==.48 else -side
			s.emit("basalt_soil",feet+Vector2(dir*.34,.04),Vector2(dir*.72,1.))
	if not recovering or buried<1.:
		return
	# Decide once on reaching cover. Running past later cannot change the plan.
	if heal_target==0:
		heal_target = 2 if center.distance_to(s.pos)<=HEAL_RANGE else MAX_HP
	heal += dt
	if heal>=HEAL_TIME:
		hp += 1
		bar_left = 5.
		heal = 0.
		if hp>=heal_target:
			recovering = false
			rest = maxf(rest,1.5)
