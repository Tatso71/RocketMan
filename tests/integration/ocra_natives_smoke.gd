extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const H = Rush.Hazard
const Design = preload("res://arcade/editor/map_design.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func expedition() -> Rush:
	var s := Rush.new("Ocra",1,2,false,false,true)
	s.enemies.clear()
	return s

func find(s: Rush, kind: String) -> H:
	for h in s.hazards:
		if h.kind==kind:
			return h
	return null

func _initialize() -> void:
	call_deferred("run")

# Conservative count through the first four galleries. Exclude bombs, enemy
# drops, coloured gems, occupied cells and all rewards below the fourth floor.
func check_blue_supply(s: Rush) -> void:
	var w := s.world
	var seen := {}
	for h in s.hazards:
		seen[h.support] = true
		seen[Vector2i(h.origin.floor())] = true
	var pending: Array[Vector2i] = [Vector2i(Rush.START.floor())]
	var blue := 0
	var free := {}
	for p in w.site.diamonds:
		free[Vector2i(p.floor())] = true
	while not pending.is_empty():
		var c: Vector2i = pending.pop_back()
		if seen.has(c) or c.y>0 or c.y< -23 or c.x<w.LEFT or c.x>=w.RIGHT:
			continue
		seen[c] = true
		if w.cells.has(c):
			if w.required_hits(c,w.Tool.RAY,1)==0:
				continue
			if w.cells[c]==w.CYAN:
				blue += Rush.Gems.TIERS.blue.pieces
		elif free.has(c):
			blue += 1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			pending.append(c+d)
	print("Ocra · blu raggiungibili fino a 23 m con il raggio base: ",blue)
	check(blue>=Rush.Expedition.GOAL,"Blu sufficienti prima delle sacche profonde")

func check_roll() -> void:
	for mode in ["right","left","wall","drop"]:
		var s := expedition()
		var h := find(s,H.SCORPION)
		var side := -1 if mode=="left" else 1
		h.origin = Vector2(10.5,0.)
		h.hidden = false
		h.strikes = 1
		for x in range(5,16):
			for y in range(-3,4):
				var cell := Vector2i(x,y)
				if y==(-3 if mode=="drop" and x>10 else -1) or (mode=="wall" and x==11):
					s.world.cells[cell] = s.world.STONE
				else:
					s.world.cells.erase(cell)
		s.pos = h.origin+Vector2(-1.3*side,s.HALF.y)
		h.reveal_tail(s)
		s.aim = s.pos.direction_to(h.origin+h.body_offset())
		s.lightning()
		check(h.phase==H.Phase.ROLL,"Shell impact starts roll "+mode)
		for frame in 12:
			h.step(s,1./60.)
		check(h.curl()>.99 and (h.origin.x-10.5)*side>0.,"Curls and rolls away "+mode)
		if mode=="wall":
			check(h.origin.x<=10.621,"Stops at wall")
		for frame in 60:
			if frame%5==0:
				h.hit_shell(s.aim)
			h.step(s,1./60.)
			if h.warning():
				break
		check(h.warning() and h.grounded(s.world) and h.strikes==1,"Resumes warning on ground "+mode)
		check(h.origin.y==(-2. if mode=="drop" else 0.),"Follows terrain "+mode)
		for frame in 150:
			if frame%8==0:
				h.hit_shell(s.aim)
			h.step(s,1./60.)
			if h.strikes==2:
				break
		check(h.strikes==2 and s.hearts<3.,"Counterattack connects "+mode)

func check_agave_approach() -> void:
	for side in [-1,1]:
		for vertical in [-1,1]:
			for equipped in [false,true]:
				var s := expedition()
				var plant := find(s,H.AGAVE)
				s.belt.slots[0] = "jetpack" if equipped else ""
				s.pos = plant.origin+Vector2(-side*.91,s.HALF.y)
				s.vel = Vector2.ZERO
				var aim := Vector2(.16*side,vertical).normalized()
				var caught := -1
				var snaps := 0
				var label := "Agave side %d, aim %d, jetpack %s" % [side,vertical,equipped]
				for frame in 65:
					s.events.clear()
					s.tick(1./60.,Vector2(side,0),aim,false,false,false,false,false)
					snaps += s.events.filter(func(e): return e.kind=="agave_snap").size()
					if s.gripping_agave and caught<0:
						caught = frame
					if not s.gripping_agave and caught>=0:
						check(frame-caught==30 and s.hearts==2.5 and snaps==1,label)
						break
				check(caught>0 and not s.gripping_agave,label+" releases")

func check_vein_edge() -> void:
	var scene := expedition()
	var vein := Vector2i(-17,-24)
	var ledge := vein+Vector2i.LEFT
	scene.world.cells[ledge] = Rush.Burrow.CORE
	scene.world.cells[vein] = Rush.Burrow.CYAN
	scene.pos = Vector2(vein)+Vector2(-.72,1.+Rush.HALF.y)
	scene.aim = scene.pos.direction_to(Vector2(vein)+Vector2(.5,.42))
	scene.lightning()
	check(scene.world.cells.has(vein),"Il bordo indistruttibile blocca il tiro coperto")
	scene.pulse_wait = 0.
	scene.aim = scene.pos.direction_to(Vector2(vein)+Vector2(.7,.42))
	scene.lightning()
	check(not scene.world.cells.has(vein) and scene.world.cells.has(ledge),"Il tiro sulla faccia esposta libera la vena accanto all'agave")

func run() -> void:
	check_vein_edge()
	check_agave_approach()
	check_roll()
	var s := expedition()
	for kind in H.OCRA:
		var positions: Array = s.world.hazard_positions.get(kind,[])
		check(positions.size()>=2 and positions.any(func(p): return p.y<=-10),kind+" in profondità")
		for at in positions:
			check(not s.world.solid(at+Vector2(0,.5)) and s.world.solid(at-Vector2(0,.5)),kind+" su terreno valido")
	check_blue_supply(s)
	for x in [-12,-2]:
		var surface := expedition()
		var rock := Vector2i(x,-1)
		surface.pos = Vector2(x+.5,surface.HALF.y)
		var nest := H.new(H.SCORPION,Vector2(x+.5,0.))
		surface.vel.x = 4.
		nest.step(surface,.3)
		check(nest.stone_tremor>0. and nest.hidden,"Il primo avviso fa tremare la roccia")
		surface.vel.x = 0.
		nest.step(surface,.9)
		check(nest.stone_tremor==0.,"Running and a short pause leave the stone still")
		nest.step(surface,.12)
		check(nest.stone_tremor>0. and nest.hidden,"One second standing triggers a tremor")
		nest.step(surface,.65)
		check(nest.stone_tremor==0.,"No repeated tremors while stationary")
		check(nest.hidden and surface.events.filter(func(e):return e.kind=="rattle_near").size()==1,"One proximity warning without revealing the tail")
		surface.pos.x += 4.
		nest.step(surface,.1)
		surface.pos.x -= 4.
		nest.step(surface,.1)
		check(nest.stone_tremor>0. and surface.events.filter(func(e):return e.kind=="rattle_near").size()==2,"Warning resets after leaving")
		nest.step(surface,.95)
		check(surface.events.any(func(e):return e.kind=="rattle_loud"),"Standing triggers loud rattle")
		nest.step(surface,1.)
		check(nest.warning() and not nest.hidden,"Lingering exposes the tail")
		surface.aim = Vector2.UP
		surface.lightning()
		check(surface.rock_hint_time==0.,"No resistance popup over the tail")
		check(surface.hazards.any(func(h):return h.support==rock and h.warning()),"Surface nest reacts on first hit")
		var attacker: H
		for candidate in surface.hazards:
			if candidate.support==rock:
				attacker = candidate
		surface.pos = Rush.START
		var leaps := 0
		for frame in 300:
			var jumping := attacker.jump_time>=0.
			attacker.step(surface,1./60.)
			if not jumping and attacker.jump_time>=0.:
				leaps += 1
			if surface.hearts<3.:
				break
		check(surface.hearts<3. and leaps==1,"Crosses the broken nest and attacks on the platform "+str(x))
		for frame in 540:
			attacker.step(surface,1./60.)
			if attacker.hidden:
				break
		check(attacker.hidden and attacker.support!=rock,"Escapes across shaft into a spare rock")
	for side in [-1,1]:
		var under := expedition()
		var hunter := find(under,H.SCORPION)
		under.world.cells.erase(Vector2i(-7+side*5,-1))
		hunter.origin = Vector2(-6.5+side,-4.)
		hunter.strikes = 1
		hunter.reveal_tail(under)
		for frame in 300:
			hunter.step(under,1./60.)
			check(not under.world.blocked(hunter.origin+H.CENTER,H.JUMP_HALF),"Clear of landing pad")
			if under.hearts<3.:
				break
		check(under.hearts<3. and hunter.origin.y>=0.,"Reaches the player on the ship platform")
	for side in [-1,1]:
		var chase := expedition()
		var pursuer := find(chase,H.SCORPION)
		pursuer.origin = Vector2(-6.5,0.)
		pursuer.strikes = 1
		pursuer.reveal_tail(chase)
		var opening: float = -6.5+4.*side
		chase.pos = Vector2(opening,-1.2)
		var descended := false
		for frame in 270:
			if frame==18:
				chase.pos = Vector2(opening-side*2.6,-4.+chase.HALF.y)
			pursuer.step(chase,1./60.)
			check(not chase.world.blocked(pursuer.origin+H.CENTER,H.JUMP_HALF),"Clear of shaft walls")
			if pursuer.origin.y<-.1 and pursuer.origin.y> -3.9:
				descended = true
				check(absf(pursuer.origin.x-opening)<.13,"Drops through the same narrow opening")
			if chase.hearts<3.:
				break
		check(descended and chase.hearts<3. and pursuer.strikes==2,"Follows and attacks again below the ship")
	var distant := expedition()
	var ambusher: H = distant.hazards.filter(func(h):return h.kind==H.SCORPION and h.origin.y==0. and h.origin.x>Rush.START.x)[0]
	var nest_x := ambusher.origin.x
	distant.pos = Rush.START
	ambusher.reveal_tail(distant)
	for frame in 60:
		ambusher.step(distant,1./60.)
	check(ambusher.origin.distance_to(distant.pos)<absf(nest_x-distant.pos.x) and ambusher.strikes==0,"Distant target pursued before first strike")
	check(distant.events.filter(func(e):return e.kind=="burrow_break").size()==1,"No duplicate burst during leap")
	var trapped := expedition()
	var runner := find(trapped,H.SCORPION)
	runner.origin = Vector2(-4.5,-4.)
	runner.hidden = false
	runner.strikes = 3
	trapped.pos = Vector2(-13.5,trapped.HALF.y)
	for x in [-12,-2]:
		trapped.world.cells.erase(Vector2i(x,-1))
	for x in [-12,-11,-3,-2]:
		trapped.world.cells[Vector2i(x,-1)] = trapped.world.CORE
	runner.seek_stone(trapped)
	for frame in 150:
		runner.step(trapped,1./60.)
	var waiting := runner.origin
	for frame in 120:
		runner.step(trapped,1./60.)
	check(runner.phase==H.Phase.SEARCH and runner.origin==waiting and not runner.hidden,"Stops running in a sealed chamber")
	trapped.pos = runner.origin+Vector2(-1.,trapped.HALF.y)
	runner.step(trapped,1./60.)
	check(runner.warning(),"Trapped scorpion resumes the chase on sight")
	for frame in 92:
		runner.step(trapped,1./60.)
	check(trapped.hearts==2.25 and runner.strikes==4,"One counterattack before checking the shaft again")
	for x in [-12,-11,-3,-2]:
		trapped.world.cells.erase(Vector2i(x,-1))
	for frame in 480:
		runner.step(trapped,1./60.)
		if runner.hidden:
			break
	check(runner.hidden and runner.origin.y==0.,"Escapes the gallery below the ship to a surface stone")
	var pair := expedition()
	pair.hazards.clear()
	pair.pos = Rush.START
	pair.world.cells[Vector2i(-7,-1)] = pair.world.STONE
	for side in [-1,1]:
		var rival := H.new(H.SCORPION,pair.pos+Vector2(side*1.1,-pair.HALF.y))
		pair.hazards.append(rival)
		rival.strikes = 3
		rival.reveal_tail(pair)
		rival.step(pair,1.51)
	check(pair.hearts==2.25 and pair.hazards.all(func(h):return h.strikes==4),"Simultaneous stings share damage immunity")
	for rival in pair.hazards:
		rival.step(pair,.46)
	check(pair.hazards[0].refuge!=pair.hazards[1].refuge and pair.hazards.all(func(h):return h.phase==H.Phase.FLEE),"Independent escape targets")
	var narrow := expedition()
	var crawler := find(narrow,H.SCORPION)
	crawler.origin = Vector2(-10.5,0.)
	crawler.hidden = false
	crawler.reveal_tail(narrow)
	for frame in 45:
		crawler.step(narrow,1./60.)
	check(crawler.origin.y==-4. and crawler.grounded(narrow.world),"Falls through the one-block shaft beside the pad")
	var falling := expedition()
	var ball := find(falling,H.SCORPION)
	ball.origin = Vector2(-10.5,4.)
	ball.hidden = false
	ball.jump_time = .3
	ball.kill_scorpion()
	for frame in 46:
		ball.step(falling,1./60.)
	check(not ball.gone and falling.gas_bursts.is_empty() and ball.origin.y<0.,"Dead scorpion falls through open shaft before bursting")
	for frame in 60:
		ball.step(falling,1./60.)
	check(ball.gone and falling.gas_bursts.size()==1 and ball.grounded(falling.world),"Scorpion gas released on the floor")
	var a := find(s,H.AGAVE)
	var total := s.loot.size()
	s.pos = a.origin+Vector2(-1.,s.HALF.y)
	a.step(s,.1)
	check(s.hearts==3. and a.phase==H.Phase.IDLE,"Safe beside the bait")
	s.pos = a.origin+H.BAIT
	a.step(s,.1)
	check(s.hearts==3. and s.gripping_agave==a and s.loot.size()==total and s.blue_available==0,"Bait holds without awarding gems")
	check(s.events.filter(func(e):return e.kind=="agave_draw").size()==1,"Suction starts on capture")
	var snaps := 0
	for frame in 20:
		s.tick(1./60.,Vector2.RIGHT,Vector2.RIGHT,true,true,true,false,false)
		snaps += s.events.filter(func(e):return e.kind=="agave_snap").size()
		s.events.clear()
	check(a.stem_lift()==1.,"Lure rises above the closed leaves")
	check(snaps==1 and a.struggle().length()>.01,"Snap once and struggle during capture")
	check(s.gripping_agave==a and s.hearts==2.75 and absf(s.pos.x-a.origin.x)<.05,"Wrapped despite movement and jetpack")
	for frame in 10:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(not s.gripping_agave and s.hearts==2.5 and absf(s.vel.x)>5.,"Second quarter at ejection")
	check(a.stem_lift()==1.,"Lure remains up at ejection")
	a.step(s,.19)
	check(a.stem_lift()>0. and a.stem_lift()<1.,"Stem retracts gradually")
	a.step(s,.2)
	check(a.stem_lift()==0. and a.phase==H.Phase.REST,"Lowered lure stays disarmed until clear")
	s.invulnerable = 0.
	a.step(s,2.)
	a.step(s,2.)
	check(s.hearts==2.5,"Single bite while standing on lure")
	s.pos.x += 1.5
	a.step(s,.1)
	check(a.phase==H.Phase.IDLE,"Rearms after leaving")
	s.pos = a.origin+H.BAIT
	a.step(s,.01)
	s.shatter(Vector2(a.support)+Vector2(.5,.5),.2)
	a.step(s,.01)
	check(not a.gone and s.gripping_agave==a,"Blast cannot free the player")
	a.step(s,.49)
	check(not a.gone and not s.gripping_agave and s.hearts==2.,"Roots survive the blast during the grip")
	for immune in [false,true]:
		var interrupted := expedition()
		var plant := find(interrupted,H.AGAVE)
		interrupted.pos = plant.origin+H.BAIT
		interrupted.invulnerable = 1. if immune else 0.
		plant.step(interrupted,.01)
		plant.step(interrupted,.25)
		interrupted.world.cells.erase(plant.support)
		plant.step(interrupted,.3)
		check(not interrupted.gripping_agave and interrupted.hearts==(3. if immune else 2.5),"Uninterruptible grip respects existing immunity")
	for wall in [false,true]:
		var probe := expedition()
		var trap := find(probe,H.AGAVE)
		probe.pos = trap.origin+Vector2(.16,probe.HALF.y)
		if wall:
			probe.world.cells[trap.support+Vector2i(1,1)] = probe.world.STONE
		trap.step(probe,.01)
		trap.step(probe,H.GRIP_TIME)
		check(probe.vel.x==0. if wall else probe.vel.x>0.,"Spits back to the right only when clear")
		check(not probe.gripping_agave and probe.hearts==2.5,"Releases in tight spaces")
	for mode in ["wait","dig","shoot","escape","upgrade"]:
		s = expedition()
		var h := find(s,H.SCORPION)
		s.pos = h.origin+Vector2(-.82,s.HALF.y)
		s.aim = s.pos.direction_to(h.origin)
		check(h.hidden and s.world.cells[h.support]==s.world.STONE,"Concealed in hard stone")
		if mode=="upgrade":
			s.levels.ray = 2
		s.lightning()
		if mode=="upgrade":
			check(h.phase==H.Phase.FLEE and s.hearts==3.,"Level II breaks the nest safely")
			for i in 240:
				h.step(s,1./60.)
			check(h.hidden and s.hearts==3.,"Level II forces relocation without an attack")
			continue
		check(h.warning() and s.events.any(func(e): return e.kind=="rattle"),"Exposed tail and rattle")
		h.step(s,.3)
		if mode in ["dig","shoot"]:
			s.pulse_wait = 0.
			if mode=="shoot":
				s.aim = s.pos.direction_to(h.origin+h.stinger_offset())
			s.lightning()
		if mode=="escape":
			s.pos.x -= 3.
		h.step(s,.69)
		if mode=="dig":
			check(s.world.solid(h.origin-Vector2(0.,.1)),"Shell centred over the surviving ledge")
		check(s.hearts==3.,"No early hit "+mode)
		h.step(s,.02)
		check(s.hearts==(2.25 if mode in ["dig","wait"] else 3.),"One-second attack "+mode)
	s = expedition()
	for mode in ["move","blocked","kill","redirect","fall","armor","edge"]:
		s = expedition()
		var h := find(s,H.SCORPION)
		var old := h.support
		s.pos = h.origin+Vector2(-.82,s.HALF.y)
		s.aim = s.pos.direction_to(h.origin)
		s.lightning()
		var before_hop := h.origin
		h.step(s,.05)
		var first_tip := h.stinger_offset()
		h.step(s,.1)
		check(first_tip.distance_to(h.stinger_offset())>.8 and s.world.cells.has(old),"Blind sweep over the cracked nest")
		h.step(s,.19)
		h.step(s,.011)
		check(s.events.filter(func(e):return e.kind=="burrow_break").size()==1,"Single rock burst")
		check(h.origin.distance_to(before_hop)<.05 and h.hop_time>=0.,"Breaking the nest starts a hop without teleporting")
		for frame in 67:
			var prior := h.origin
			s.invulnerable = maxf(0.,s.invulnerable-1./60.)
			h.step(s,1./60.)
			check(prior.distance_to(h.origin)<.12,"Continuous hop to the ledge")
		check(h.grounded(s.world) and h.origin.distance_to(before_hop)>.8,"Lands on adjacent ground")
		check(h.warning() and h.strikes==1,"Second warning")
		for attack in [2,3]:
			for frame in 119:
				s.invulnerable = maxf(0.,s.invulnerable-1./60.)
				h.step(s,1./60.)
			check(h.strikes==attack and s.hearts==3.-.75*attack,"Hits stationary player after recovery")
		check(h.phase==H.Phase.FLEE,"Runs for intact stone")
		if mode!="fall":
			h.step(s,.12)
		var first := h.refuge
		if mode=="armor":
			s.pulse_wait = 0.
			s.aim = s.pos.direction_to(h.origin+h.body_offset())
			s.lightning()
			check(not h.gone and h.recoil>0. and s.events.any(func(e): return e.kind=="carapace"),"Armor deflects the ray")
			h.step(s,.18)
			check(h.recoil==0. and not h.gone,"Recoil ends without killing the scorpion")
			continue
		if mode=="edge":
			s.pulse_wait = 0.
			var delta := h.origin+h.stinger_offset()-s.pos
			s.aim = delta.normalized().rotated(asin(.29/delta.length()))
			s.lightning()
			check(h.phase==H.Phase.DYING,"Il bordo luminoso del pungiglione è vulnerabile")
			continue
		if mode=="kill":
			s.pulse_wait = 0.
			s.aim = s.pos.direction_to(h.origin+h.stinger_offset())
			s.lightning()
			check(h.phase==H.Phase.DYING and not h.gone,"Hit starts death animation")
			h.step(s,.4)
			check(h.curl()>.95 and s.gas_bursts.is_empty(),"Curls before the gas release")
			h.step(s,.34)
			h.step(s,1.)
			check(h.gone and s.gas_bursts.size()==1,"A single cloud survives the scorpion")
			s.update_bombs(12.)
			check(s.gas_bursts.size()==1,"Scorpion gas persists after bomb gas expires")
			if not s.gas_bursts.is_empty():
				s.pos = s.gas_bursts[0].center
				s.update_suit(.1)
				check(s.chemical==Rush.GasBurst.SCORPION and s.stain>0.,"Scorpion cloud stains the suit")
			continue
		if mode=="blocked":
			for x in range(s.world.LEFT,s.world.RIGHT):
				s.world.cells[Vector2i(x,old.y)] = s.world.CORE
		elif mode=="redirect":
			s.world.cells[first] = s.world.DIRT
			s.world.cells[first+Vector2i(2,0)] = s.world.STONE
		elif mode=="fall":
			for offset in [-.5,0.,.5]:
				s.world.cells.erase(Vector2i(floori(h.origin.x+offset),old.y))
			var landed := false
			for i in 45:
				h.step(s,1./60.)
				if h.origin.y<old.y+.1 and h.grounded(s.world):
					landed = true
			check(landed and not h.hidden,"Drops to the floor when a pit opens during flight")
			continue
		var before := s.world.cells.duplicate()
		var searching := false
		var trembled := false
		for i in 180:
			h.step(s,1./60.)
			if h.phase==H.Phase.SEARCH and h.scorpion_moving:
				searching = true
			if h.stone_tremor>0.:
				trembled = true
				check(h.hidden and h.support!=old,"Only the occupied refuge trembles")
		check(before==s.world.cells,"No terrain created or mined during escape")
		if mode=="blocked":
			check(searching and not h.gone and not h.hidden,"Searches in the open")
			s.world.cells[Vector2i(floori(h.origin.x)+1,old.y)] = s.world.STONE
			for i in 360:
				h.step(s,1./60.)
			check(h.hidden,"Finds a newly available stone")
			continue
		check(h.hidden and h.support!=old and h.strikes==0,"Concealed in new stone")
		check(trembled and s.events.any(func(e): return e.kind=="burrow_puff"),"New refuge trembles briefly, then settles")
		check(mode!="redirect" or h.support!=first,"Avoids destroyed refuge")
		s.pos = h.origin+Vector2(-.82,s.HALF.y)
		s.aim = s.pos.direction_to(h.origin)
		s.pulse_wait = 0.
		s.lightning()
		check(h.warning(),"New stone reacts to the first shot")
	s = expedition()
	var c := find(s,H.CACTUS)
	s.pos = c.origin+Vector2(-2.,s.HALF.y)
	c.step(s,.01)
	check(c.warning(),"Cactus starts vibrating")
	c.step(s,H.DELAY[c.kind])
	check(c.darts.size()==H.SPINES,"Radial volley")
	check(s.events.filter(func(e):return e.kind=="spine_burst").size()==1,"Single sound and puff at release")
	check(c.spine_growth(0)==0.,"Bare after firing")
	for i in 30:
		c.step(s,1./60.)
	check(s.hearts==2.5,"Exposed player takes one hit")
	s.invulnerable = 0.
	s.pos = c.origin+H.CACTUS_CENTER
	for i in 24:
		c.step(s,1./60.)
	check(c.pod_rise(0)>c.pod_rise(7) and c.spine_growth(0)==0.,"Pods emerge independently without spines")
	for i in 54:
		c.step(s,1./60.)
	for i in H.SPINES:
		check(c.pod_rise(i)==1. and c.spine_growth(i)==0.,"All pods exposed before any spine grows")
	var starts := {}
	var durations := {}
	var first := {}
	for frame in 197:
		c.step(s,1./60.)
		for i in H.SPINES:
			var growth := c.spine_growth(i)
			if growth>0. and not first.has(i):
				first[i] = frame
				starts[frame] = true
			if growth==1. and first.get(i,-1)>=0:
				var duration: int = frame-first[i]
				check(duration>60,"Each spine grows for more than a second")
				durations[duration] = true
				first[i] = -1
		if frame==180:
			check(c.phase==H.Phase.REST and c.spine_growth(10)<1.,"Wait for the last spine")
	check(starts.size()==H.SPINES and durations.size()>1,"Independent start times and growth speeds")
	for i in H.SPINES:
		check(c.spine_growth(i)==1.,"All spines restored")
	check(c.warning() and s.hearts==2.5 and c.darts.is_empty(),"Harmless regrowth and full warning before next volley")
	s = expedition()
	c = find(s,H.CACTUS)
	s.pos = c.origin+Vector2(-2.,s.HALF.y)
	c.step(s,.01)
	s.world.cells[Vector2i(c.origin.floor())+Vector2i.LEFT] = s.world.DIRT
	c.step(s,1.)
	for i in 50:
		c.step(s,1./60.)
	check(s.hearts==3.,"Cover stops spines")
	s.world.cells.erase(c.support+Vector2i.LEFT)
	s.world.cells[c.support+Vector2i.RIGHT] = s.world.STONE
	c.step(s,.01)
	check(not c.left_lip and c.right_lip,"Rubble follows the surviving floor")
	for species in [H.AGAVE,H.CACTUS]:
		var scene := expedition()
		var native := find(scene,species)
		for depth in 2:
			var cell := native.support+Vector2i(0,-depth)
			check(scene.world.rooted(cell),"Living roots "+species+" "+str(cell)+" "+str(scene.world.cells.get(cell)))
			if not scene.world.cells.has(cell):
				continue
			var center := Vector2(cell)+Vector2(.5,.5)
			for tool in [scene.world.Tool.RAY,scene.world.Tool.DASH,scene.world.Tool.BOMB]:
				check(scene.world.required_hits(cell,tool,3)==0,"Rooted rock resists all tools")
			scene.shatter(center,.2)
			check(scene.world.cells.has(cell) and not scene.world.wear.has(cell),"No damage to living roots")
		check(not scene.world.rooted(native.support+Vector2i(0,-2)),"Roots stop at two blocks")
		native.gone = true
		for depth in 2:
			var cell := native.support+Vector2i(0,-depth)
			scene.shatter(Vector2(cell)+Vector2(.5,.5),.2)
			check(not scene.world.cells.has(cell),"Dead roots release "+str(cell))
	var patch := Design.read(s.world)
	check(s.world.site.diamonds.size()==patch.diamonds.size(),"Tutti i blu liberi della mappa sono fuori dalla roccia")
	for other in ["Nox","Ferrum","Viridia"]:
		var other_game := Rush.new(other,1,2,false,false,false,{"hazards":patch.hazards})
		check(other_game.hazards.is_empty(),"No Ocra hazards on "+other)
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	await process_frame
	editor._restore({"terrain":patch.terrain})
	editor._select_section(4)
	for row in patch.hazards:
		var id = editor.ENCOUNTER_TOOLS.find_key(row[0])
		check(editor._section_entries().any(func(entry):return entry[0]==id),"Available brush "+row[0])
		editor.tool = id
		var cell := Vector2i(floori(row[1]),int(row[2]))
		if row[0]==H.SCORPION:
			cell += Vector2i.UP
		editor._paint(cell,true)
		editor._finish_stroke()
		check(editor.world.hazard_positions.has(row[0]),str(row[0])+": "+editor.status.text)
	var restored := Rush.new("Ocra",1,2,false,false,true,Design.build_patch(editor.base,editor.world))
	check(restored.world.hazard_positions==s.world.hazard_positions,"All brushes round-trip")
	editor.tool = editor.NO_HAZARD
	editor._paint(Vector2i(-10,-11),true)
	editor._finish_stroke()
	check(editor.world.hazard_positions[H.SCORPION].size()==2,"Remove one burrow in editor")
	editor._undo()
	check(editor.world.hazard_positions[H.SCORPION].size()==3,"Restore burrow with undo")
	editor.queue_free()
	await process_frame
	print("OCRA NATIVES: %d failures"%failures)
	quit(int(failures>0))
