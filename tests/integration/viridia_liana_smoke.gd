extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Hazard = preload("res://arcade/hazard.gd")

func _initialize() -> void:
	var s := Rush.new("Viridia",1,2)
	var h := s.hazards.filter(func(item): return item.kind==Hazard.LIANA).front() as Hazard
	s.pos = Vector2(-11.12,-4.+s.HALF.y)
	for i in 60:
		h.step(s,.01)
	assert(h.phase==Hazard.Phase.IDLE and not h.hidden)
	var design = preload("res://arcade/editor/map_design.gd")
	var base := Rush.new("Viridia",1,2)
	var cell := Vector2i(-17,-2)
	assert(s.world.buds.has(cell) and s.world.bud_visible(cell))
	s.world.buds.erase(cell)
	var patch: Dictionary = design.build_patch(base.world,s.world)
	design.apply(base.world,patch)
	assert(base.world.buds==s.world.buds and not base.world.buds.has(cell))
	var safe := s.pos
	var hp := s.hearts
	s.pos.x = h.origin.x
	for i in 73:
		h.step(s,.01)
	assert(h.bitten and s.hearts==hp-.5 and not h.vine_stunned())
	assert(s.pos.x>h.origin.x+.7 and not s.world.blocked(s.pos,s.HALF))
	s.pos = safe
	for i in 170:
		h.step(s,.01)
	s.pos.x = h.origin.x
	h.step(s,.01)
	assert(h.warning())
	s.pos = safe
	for i in 110:
		h.step(s,.01)
	assert(h.vine_stunned() and is_equal_approx(h.vine_head().y,-3.5))
	# Walking into the lowered jaw must not cross it or cost a heart.
	var after_hit := s.hearts
	for i in 20:
		s.pos.x -= .068
		h.step(s,.01)
		assert(s.pos.x>=h.origin.x+Hazard.JAW_RADIUS+s.HALF.x-.001)
	s.vel = Vector2.ZERO
	for i in 35:
		h.step(s,.01)
	assert(h.pushed_up and s.vel.x>0. and s.hearts==after_hit)
	s.pos = safe
	s.world.cells.erase(Vector2i(-13,-5))
	for i in 210:
		h.step(s,.01)
	assert(not h.vine_stunned() and h.vine_length==Hazard.BUD_LENGTH)
	s.pos.x = h.origin.x
	h.step(s,.01)
	s.pos = safe
	for i in 110:
		h.step(s,.01)
	assert(h.vine_stunned() and is_equal_approx(h.vine_head().y,-4.5))
	s.world.cells[Vector2i(-13,-5)] = s.world.DIRT
	for i in 170:
		h.step(s,.01)
	s.pos.x = h.origin.x
	h.step(s,.01)
	s.pos = safe
	for i in 110:
		h.step(s,.01)
	s.aim = Vector2.LEFT
	s.lightning()
	assert(h.gone and h.phase==Hazard.Phase.DYING)
	s.pos.x = h.origin.x
	for i in 400:
		h.step(s,.01)
	assert(h.gone and not h.vine_stunned() and h.vine_length==0.)
	assert(s.events.filter(func(e): return e.kind=="vine_burst").size()==1)
	assert(s.events.filter(func(e): return e.kind=="vine_attack").size()==4)
	assert(s.events.filter(func(e): return e.kind=="vine_rewind").size()==4)
	for obstacle in ["clear","wall","pit"]:
		var run := Rush.new("Viridia",1,2)
		run.pos = Vector2(-12.5,-4.+run.HALF.y)
		if obstacle=="wall":
			run.world.cells[Vector2i(-11,-4)] = run.world.DIRT
		elif obstacle=="pit":
			run.world.cells.erase(Vector2i(-11,-5))
		for i in 62:
			run.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
			assert(not run.world.blocked(run.pos,run.HALF))
		assert(run.hearts==hp-.5 and run.grounded)
		if obstacle=="clear":
			assert(is_equal_approx(run.pos.x,-10.35))
		else:
			assert(run.pos.x< -10.7)
	print("Liana OK")
	quit()
