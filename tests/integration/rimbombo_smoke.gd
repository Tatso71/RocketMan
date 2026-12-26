extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Hazard = preload("res://arcade/hazard.gd")
const HOME := Vector2i(-5,-5)
const OTHER := Vector2i(-3,-5)

func _initialize() -> void:
	for mode in ["sleep","stun","move","far","pit","shot","excavated","cover","occupied"]:
		check(mode)
	print("Rimbombo OK")
	quit()

func check(mode: String) -> void:
	var s := Rush.new("Ferrum",71,71,false,true)
	for cell in [HOME,OTHER]:
		s.world.cells.erase(cell)
		s.world.cells[cell+Vector2i.UP] = s.Burrow.STONE
	var h := Hazard.new(Hazard.RUMBLE,Vector2(HOME)+Vector2(.5,.5))
	var r := h.rumble
	s.hazards.append(h)
	s.world.living_rocks[HOME] = true
	s.pos = Vector2(-6.5,-4.+s.HALF.y)
	assert(s.world.blocked(h.origin,Vector2(.1,.1)))
	if mode=="sleep":
		assert(r.plates==0)
		s.time = 3.
		h.step(s,1./60.)
		assert(s.events.back().kind=="rumble_breath")
		s.pos.x = -4.5
		s.aim = Vector2(0,-1)
		s.lightning()
		assert(not h.gone and s.world.solid(h.origin) and r.plates==1)
		assert(r.pings.size()==1)
		for i in 60:
			h.step(s,1./60.)
		r.noise(s,s.pos)
		for i in 175:
			h.step(s,1./60.)
		assert(r.plates==2 and r.pings.is_empty())
		for i in 12:
			h.step(s,1./60.)
		assert(r.plates==1)
		for i in 72:
			h.step(s,1./60.)
		r.hit(h,s)
		assert(s.events.filter(func(e): return e.kind=="rumble_release").size()==2)
		assert(r.plates==0 and not h.gone)
		return
	s.aim = Vector2.LEFT
	for i in 3:
		s.pulse_wait = 0.
		s.lightning()
		assert(r.plates==i+1)
		assert(s.events.any(func(e): return e.kind=="rumble_alert" and e.value==i+1))
		r.hit(h,s)
		assert(not h.gone)
	if mode=="far":
		s.pos.x = -1.9
	if mode=="cover":
		s.pos.x = -7.5
		s.world.cells[Vector2i(-7,-4)] = s.Burrow.STONE
	var health := s.hearts
	for i in 95:
		h.step(s,1./60.)
		if i==54 and mode in ["shot","excavated"]:
			assert(r.state==r.State.SCREAM)
			s.aim = s.pos.direction_to(r.center)
			s.pulse_wait = 0.
			s.lightning()
			assert(s.events.back().kind=="rumble_armor" and r.state==r.State.SCREAM)
			if mode=="excavated":
				for x in range(-7,-1):
					s.world.cells.erase(Vector2i(x,-5))
					s.world.cells[Vector2i(x,-6)] = s.Burrow.STONE
	assert(r.state==r.State.STUN and r.plates==0)
	assert(s.events.back().kind=="rumble_stun")
	for cue in ["rumble_leap","rumble_cry","rumble_stun"]:
		assert(s.events.filter(func(e): return e.kind==cue).size()==1)
	assert(not s.world.solid(Vector2(HOME)+Vector2(.5,.5)))
	assert(s.hearts==health-(0. if mode=="cover" else 1.))
	if mode=="excavated":
		for i in 240:
			h.step(s,1./60.)
		assert(r.state==r.State.HIDDEN and r.plates==0 and r.surface_rest)
		assert(not s.world.solid(r.center))
		for i in 3:
			s.aim = s.pos.direction_to(r.center)
			s.pulse_wait = 0.
			s.lightning()
		assert(r.state==r.State.WARN)
		for i in 65:
			h.step(s,1./60.)
		assert(r.state==r.State.STUN)
		return
	if mode=="pit":
		var old := r.center
		var cell := Vector2i(floori(old.x),-5)
		s.world.cells.erase(cell)
		s.world.cells.erase(cell+Vector2i.UP)
		s.world.cells[cell+Vector2i.UP*2] = s.Burrow.STONE
		for i in 120:
			h.step(s,1./60.)
		assert(r.center.y<old.y-1.9 and r._grounded(s))
		assert(h.origin==r.center)
		return
	if mode=="stun":
		s.aim = Vector2.RIGHT
		s.pulse_wait = 0.
		s.lightning()
		assert(s.events.back().kind=="rumble_death")
		assert(h.gone and s.loot[-1].kind=="scream_drop")
		s.pos = h.origin
		for i in 100:
			s.time += 1./60.
			s.update_loot(1./60.)
		assert(s.pending_ingredients.get("scream_drop")==1)
		return
	if mode=="occupied":
		s.pos = Vector2(OTHER)+Vector2(.5,.65)
	for i in 20:
		h.step(s,1./60.)
	assert(r.state==r.State.RUN)
	for i in 200:
		h.step(s,1./60.)
	assert(r.state==r.State.HIDDEN and r.plates==0)
	assert(r.home==(HOME if mode=="occupied" else OTHER))
	assert(s.world.living_rocks.size()==1)
	assert(s.events.any(func(e): return e.kind=="rumble_step"))
	assert(s.events.any(func(e): return e.kind=="rumble_burrow"))
