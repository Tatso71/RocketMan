extends SceneTree
const Rush = preload("res://arcade/rush.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var swarm := s.lapilli[Vector2(5.,-4.4)]
	assert(swarm.guarding and swarm.reveal()==0.)
	for p in swarm.positions:
		assert(p.distance_to(swarm.home)<.65)
	var model := preload("res://arcade/cast/lapilli.gd").new(swarm)
	var priorities := {}
	for body in model.bodies:
		priorities[body.material_override.render_priority] = true
	assert(priorities.size()==swarm.COUNT)
	model.free()
	s.pos = Vector2(.7,-4.32)
	s.invulnerable = 0.
	for i in 175:
		s.time += 1./60.
		swarm.step(s,1./60.)
		if i==0:
			var order := swarm.ranks.duplicate()
			order.sort()
			assert(order==PackedInt32Array(range(swarm.COUNT)) and order!=swarm.ranks)
		if i in [40,65,112]:
			assert(swarm.reveal()==1.)
			for p in swarm.positions:
				assert(absf(p.x-swarm.home.x)>.85)
		if i==30:
			assert(swarm.raid>0. and s.hearts==3.)
		for p in swarm.positions:
			assert(not s.world.blocked(p,swarm.HALF))
	assert(s.hearts==2.75 and swarm.reveal()==0.)
	s.pos = swarm.home
	s.pending_ingredients["lava_egg"] = 1
	s.update_loot(.02)
	assert(swarm.guarding)
	s.pending_ingredients.clear()
	s.update_loot(.02)
	assert(s.pending_ingredients.get(swarm.ITEM)==1 and not swarm.guarding)
	s.pos = Vector2(-1.5,-4.32)
	s.ingredient_flights[swarm.ITEM] = {"p":Vector2(.6,-4.3)}
	s.climbing = true
	_advance(s,200)
	assert(swarm.anger==1. and swarm.grab==0. and swarm.chase==swarm.Chase.HUNT)
	s.aim = s.pos.direction_to(swarm.positions[0])
	s.lightning()
	assert(swarm.stunned.count(0.) in range(12,16))
	s.climbing = false
	_advance(s,76)
	assert(swarm.chase==swarm.Chase.CARRY and not s.pending_ingredients.has(swarm.ITEM))
	s.smash(swarm.positions[0],1.,true)
	assert(swarm.chase==swarm.Chase.DROPPED and swarm.stunned.count(3.)==swarm.COUNT)
	s.pos = swarm.cargo.p
	s.update_loot(.02)
	assert(s.pending_ingredients.get(swarm.ITEM)==1 and swarm.chase==swarm.Chase.HUNT)
	s.ingredient_flights[swarm.ITEM] = {"p":Vector2(.6,-4.3)}
	s.pos = Vector2(-1.5,-4.32)
	_advance(s,520)
	assert(swarm.guarding and s.loot.filter(func(g): return g.kind==swarm.ITEM).size()==1)
	s.pos = swarm.home
	s.update_loot(.02)
	s.ingredient_flights[swarm.ITEM] = {"p":Vector2(-3.5,1.3)}
	s.climbing = true
	_advance(s,340)
	assert(swarm.positions[0].y>0.)
	s.pos = s.START
	assert(s.dock() and s.stored_ingredients[swarm.ITEM]==1)
	assert(s.lapilli.is_empty())
	s.pos = swarm.home
	s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(s.lapilli.is_empty() and not s.loot.any(func(g): return g.kind==swarm.ITEM))
	_editor_and_delivery()
	print("Lapilli OK")
	quit()

func _editor_and_delivery() -> void:
	const Design = preload("res://arcade/editor/map_design.gd")
	const Swarm = Rush.Lapilli
	var e = load("res://arcade/editor/map_editor.tscn").instantiate()
	e.index = Design.WORLDS.find("Vulcania")
	e.draft_directory = "user://lapilli-test-"+str(Time.get_ticks_usec())
	e.published_directory = e.draft_directory
	root.add_child(e)
	e._select_section(4)
	assert(e._section_entries().has([e.LAPILLI,Swarm.NAME]))
	var cell := Vector2i(19,2)
	var added := Vector2(cell)+Vector2(.5,.6)
	e.tool = e.LAPILLI
	e._paint(cell,true)
	e._paint(cell,true)
	assert(e.world.hazard_positions[Swarm.NAME].size()==2)
	e._save()
	e._load_planet(e.index)
	assert(e.world.hazard_positions[Swarm.NAME].has(added))
	var patch := Design.build_patch(e.base,e.world)
	var s := Rush.new("Vulcania",1,2,false,false,false,patch)
	assert(s.lapilli.size()==2)
	e.tool = e.NO_HAZARD
	e._paint(cell,true)
	assert(e.world.hazard_positions[Swarm.NAME].size()==1)
	e._load_planet(Design.WORLDS.find("Duna"))
	assert(not e._section_entries().has([e.LAPILLI,Swarm.NAME]))
	e.queue_free()
	var original := Vector2(5.,-4.4)
	s.pos = s.START
	assert(s.dock() and s.lapilli.size()==2)
	for nest in [original,added]:
		s.pos = nest
		s.update_loot(.02)
	assert(s.pending_ingredients[Swarm.ITEM]==2 and s.carried_shards.size()==2)
	s.ingredient_flights[Swarm.ITEM] = {"p":original+Vector2.LEFT*.8}
	s.pos = s.START
	_advance(s,116)
	assert(s.pending_ingredients.get(Swarm.ITEM)==1 and s.carried_shards==[added])
	assert(s.lapilli[original].chase==Swarm.Chase.CARRY)
	assert(s.dock() and s.stored_ingredients[Swarm.ITEM]==1)
	assert(s.lapilli.size()==1 and s.lapilli.has(original))
	_advance(s,180)
	assert(s.lapilli[original].guarding)
	var left := s.loot.filter(func(g): return g.kind==Swarm.ITEM)
	assert(left.size()==1 and left[0].nest==original and left[0].p==original)

func _advance(s: Rush,n: int) -> void:
	for i in n:
		s.time += 1./60.
		for swarm in s.lapilli.values():
			swarm.step(s,1./60.)
			for p in swarm.positions:
				assert(not s.world.blocked(p,swarm.HALF))
