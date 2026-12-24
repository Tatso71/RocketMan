extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Seed = Rush.Hazard.Seed
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func _initialize() -> void:
	var s := Rush.new("Viridia",1,1)
	var h: Rush.Hazard = s.hazards.filter(func(item): return item.seedling!=null).front()
	var p := h.seedling
	var timing := Seed.new(h.origin)
	timing.pause_rng.seed = 7
	var pauses := 0
	for i in 120:
		var last := timing.hesitation
		timing.enter(Seed.State.LAND)
		if timing.hesitation>0.:
			pauses += 1
			check(last==0. and timing.hesitation>=.25 and timing.hesitation<=.4 and timing.exposed(),"Pausa vulnerabile e mai consecutiva")
	check(pauses>0 and pauses<60,"Alternanza delle ripartenze")
	check(p.opening()==0. and p.sink()==1.,"Guscio chiuso nella tana")
	var ship := s.pos
	var nest := h.origin
	s.pos = nest+Vector2(-3.2,s.HALF.y)
	s.aim = Vector2.RIGHT
	h.step(s,.01)
	check(p.state==Seed.State.HIDDEN,"Resta nascosto a 3,2 metri")
	s.pos.x = nest.x-2.32
	s.invulnerable = 0.
	var initial_hp := s.hearts
	h.step(s,.01)
	check(p.state==Seed.State.STRIKE and p.exposed(),"Salto già aperto dalla tana")
	check(s.events.any(func(e): return e.kind=="pod_emerge"),"Pietrisco in uscita")
	for i in 30:
		h.step(s,.01)
	check(p.flash>0.,"Scarica al primo salto")
	check(s.hearts==initial_hp-.5,"Prima scarica a segno al limite della tana")
	s.pos = nest+Vector2(-3.2,s.HALF.y)
	s.invulnerable = 0.
	s.vine_kick_left = 0.
	h.origin = nest
	p.enter(Seed.State.ROLL)
	s.lightning()
	check(p.state==Seed.State.REBOUND and not h.gone,"Rotolata protetta")
	for i in 25:
		h.step(s,.01)
	check(h.origin.x>nest.x+.9 and p.state==Seed.State.ROLL,"Rimbalzo e ripartenza")
	for i in 50:
		h.step(s,.01)
	check(p.state==Seed.State.STRIKE and not p.exposed() and h.origin.y>0.,"Decollo a sfera")
	for i in 12:
		h.step(s,.01)
	check(p.exposed() and h.origin.y>0.,"Apertura in volo")
	s.world.cells[Vector2i(5,0)] = s.world.DIRT
	s.pos.x = 4.5
	for i in 220:
		h.step(s,.01)
	check(p.state==Seed.State.HIDDEN and h.origin==nest,"Rientro alla tana")
	check(p.opening()==0. and p.sink()==1.,"Zampe nascoste dopo il rientro")
	check(s.events.filter(func(e): return e.kind=="pod_dig").size()==1,"Un solo suono di scavo")
	check(s.events.filter(func(e): return e.kind=="pod_gravel").size()==2,"Altri due spruzzi durante lo scavo")
	s.world.cells.erase(Vector2i(5,0))
	s.pos.x = nest.x-2.
	var hp := s.hearts
	for i in 40:
		h.step(s,.01)
	check(s.hearts==hp-.5,"Scarica ravvicinata")
	s.pulse_wait = 0.
	s.aim = s.pos.direction_to(h.origin+Seed.CENTER)
	s.lightning()
	check(h.gone,"Colpo a guscio aperto")
	for cue in ["pod_roll","pod_bounce","pod_leap","pod_shock","pod_crack"]:
		check(s.events.any(func(e): return e.kind==cue),"Audio "+cue)
	s.pos = ship
	for i in 150:
		s.time += .01
		s.update_loot(.01)
	for item in s.loot:
		if item.kind=="pod_shell":
			check(absf(item.p.y-.5)<.055,"Guscio a mezza altezza")
			item.p = s.pos
	s.update_loot(.001)
	check(s.pending_ingredients.get("pod_shell")==2,"Recupero gusci")
	s.pos = ship
	check(s.dock() and s.stored_ingredients.get("pod_shell")==2,"Deposito gusci")
	for dx in [-.8,.8,2.]:
		var attacker := Rush.Hazard.new(Rush.Hazard.SEED,nest)
		attacker.seedling.leap(attacker,s.world,0.)
		s.pos = nest+Vector2(dx,s.HALF.y)
		s.invulnerable = 0.
		s.vine_kick_left = 0.
		hp = s.hearts
		for i in 29:
			attacker.step(s,.01)
		check(attacker.seedling.flash>0.,"Lampi anche a vuoto")
		check(s.events.back().kind=="pod_shock","Scarica udibile anche a vuoto")
		if absf(dx)<1.:
			check(s.hearts==hp-.5 and s.vine_kick_left>0.,"Danno radiale e spinta")
			check(is_equal_approx(s.vine_kick_end,s.pos.x+signf(dx)*2.15),"Direzione della spinta")
		else:
			check(s.hearts==hp and s.vine_kick_left==0.,"Fuori raggio")
	var guard := Rush.Hazard.new(Rush.Hazard.SEED,nest)
	guard.seedling.leap(guard,s.world,-.2)
	s.pos = Vector2(9.5,2.1)
	s.world.cells[Vector2i(9,1)] = s.world.DIRT
	s.invulnerable = 0.
	hp = s.hearts
	for i in 22:
		guard.step(s,.01)
	check(s.hearts==hp and guard.seedling.flash==0.,"Scarica bloccata")
	s.world.cells.erase(Vector2i(9,1))
	s.world.cells.erase(Vector2i(9,-1))
	guard.step(s,.3)
	guard.step(s,.01)
	check(guard.seedling.home!=nest,"Tana scavata")
	var gap := Rush.new("Viridia",1,1)
	var pod := Rush.Hazard.new(Rush.Hazard.SEED,Vector2(-10.92,-28))
	gap.pos = Vector2(-13.2,-28.+gap.HALF.y)
	for x in [-13,-12]:
		gap.world.cells.erase(Vector2i(x,-29))
	var echo := false
	for i in 480:
		pod.step(gap,1./60.)
		if pod.seedling.flash==0. and pod.seedling.ripple>0.:
			echo = true
	check(echo and pod.seedling.ripple==0.,"I cerchi sopravvivono ai lampi e svaniscono")
	check(gap.events.filter(func(e): return e.kind=="pod_shock").size()==1,"Un solo tentativo al varco")
	check(pod.seedling.state==Seed.State.HIDDEN and pod.origin==Vector2(-10.92,-28),"Rientro con Elio visibile")
	gap.world.cells[Vector2i(-13,-29)] = gap.world.DIRT
	pod.step(gap,.01)
	check(pod.seedling.state==Seed.State.STRIKE,"Nuovo inseguimento con appoggio ripristinato")
	s = Rush.new("Viridia",1,1)
	var retry := Rush.Hazard.new(Rush.Hazard.SEED,nest)
	retry.seedling.failed_edge = nest+Vector2(3.,0.)
	retry.seedling.failed_distance = 2.
	retry.seedling.enter(Seed.State.HIDDEN)
	s.pos = nest+Vector2(0.,s.HALF.y)
	retry.step(s,.1)
	check(retry.seedling.state==Seed.State.HIDDEN,"Completa lo scavo prima di riemergere")
	for i in 50:
		retry.step(s,.01)
	check(retry.seedling.state==Seed.State.STRIKE,"Agguato sopra la tana dopo un salto fallito altrove")
	print("Saltabaccello ", "KO" if failed else "OK")
	quit(int(failed))
