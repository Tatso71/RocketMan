extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Beast = Rush.Hazard.Armadillo
const STEP := 1./60.
const PATCH := {"hazards":[[Beast.NAME,1.5,-20.]]}

func _initialize():
	for width in [1,2,3,4]:
		for direction in [-1.,1.]:
			check_gap(width,direction)
	var s := Rush.new("Fulmen",71,71,false,true,false,PATCH)
	var h := s.hazards[0]
	var b := h.armadillo
	var turns := 0
	var peak := 0.
	var longest := 0
	var last := b.facing
	for i in 1200:
		s.time += STEP
		h.step(s,STEP)
		longest = maxi(longest,b.wake.size())
		peak = maxf(peak,b.speed)
		assert(not s.world.blocked(b.center,Beast.HALF))
		if b.facing!=last:
			turns += 1
			last = b.facing
	assert(turns>=2)
	assert(longest>1 and longest<=11)
	assert(is_equal_approx(peak,12.))
	assert(s.events.any(func(e): return e.kind=="corazzap_gravel"))
	var dashes := s.events.filter(func(e): return e.kind=="corazzap_dash").size()
	assert(dashes>0 and dashes<=s.events.filter(func(e): return e.kind=="corazzap_gravel").size())
	var side := -1. if b.center.x>5. else 1.
	s.pos = b.center+Vector2(side*1.25,s.HALF.y-Beast.HALF.y)
	s.aim = Vector2.LEFT*side
	s.lightning()
	assert(s.events.any(func(e): return e.kind=="carapace"))
	s.smash(b.center,2.,true)
	assert(not h.gone)
	s.pos = b.center+Vector2(.44,.3)
	h.step(s,STEP)
	assert(s.hearts==2.5 and s.vel.x>0.)
	s.invulnerable = 0.
	h.step(s,STEP)
	assert(s.hearts==2.5)
	s._land_capsule({"mode":Rush.GAS,"p":b.center})
	h.step(s,STEP)
	assert(not h.gone)
	s.gas_bursts.clear()
	s.corazzap_gas = 1
	s._land_capsule({"mode":Rush.GAS+1,"p":b.center})
	h.step(s,STEP)
	assert(not h.gone)
	s._land_capsule({"mode":Rush.GAS,"p":b.center})
	h.step(s,STEP)
	assert(h.gone)
	h.step(s,STEP)
	assert(s.events.filter(func(e): return e.kind=="corazzap_pop").size()==1)
	assert(s.loot.filter(func(p): return p.kind==Beast.SCALE_ITEM).size()==1)
	s.pos = b.center
	for i in 45:
		s.update_loot(STEP)
	assert(s.pending_ingredients.get(Beast.SCALE_ITEM)==1)
	s.pos = Rush.START
	assert(s.dock() and s.stored_ingredients.get(Beast.SCALE_ITEM)==1)
	print("Corazzap OK")
	quit()

func check_gap(width: int, direction: float) -> void:
	var world := Rush.Burrow.new(71,"Fulmen")
	for x in range(-10,11):
		for y in range(-24,-16):
			world.cells.erase(Vector2i(x,y))
		world.cells[Vector2i(x,-24)] = world.STONE
		if x==0 or x*direction>width:
			world.cells[Vector2i(x,-21)] = world.STONE
	var b := Beast.new(Vector2(.5,-20.))
	b.facing = direction
	for i in 150:
		b._move(world,STEP)
		assert(not world.blocked(b.center,Beast.HALF))
		if b.center.y < -20.:
			assert(width>=3,"Fell into gap %d"%width)
			return
		if (b.center.x-.5)*direction>width+1. and b.falling==0.:
			assert(width<3,"Passed gap %d"%width)
			return
	assert(false,"Stuck at gap %d"%width)
