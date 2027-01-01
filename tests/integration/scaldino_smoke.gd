extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Jelly = Rush.Hazard.Jelly

func _initialize():
	run.call_deferred()

func run():
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var h = s.hazards.filter(func(a):return a.jelly)[0]
	var b:Jelly = h.jelly
	s.pos = Vector2(-1.5,-5.+s.HALF.y)
	for i in 240:
		s.time += 1./60.
		h.step(s,1./60.)
		if i<42:
			assert(s.hearts==3.)
		assert(not s.world.blocked(b.center,Jelly.HALF))
	assert(s.hearts==2. and b.state==Jelly.State.REST)
	b.center = Vector2(-3.45,-4.5)
	b.velocity = Vector2.ZERO
	b.state = Jelly.State.HOT
	b.age = 0.
	b.next_burn = 0.
	s.world.cells[Vector2i(-3,-5)] = s.world.STONE
	for i in 30:
		h.step(s,1./60.)
	assert(s.hearts==2. and b.next_burn==0.)
	s.world.cells.erase(Vector2i(-3,-5))
	s.aim = Vector2.LEFT
	s.smash(b.center,.9,true)
	assert(b.hp==3)
	for expected in [2,1,0]:
		s.pulse_wait = 0.
		s.lightning()
		assert(b.hp==expected)
	assert(h.gone)
	b.hit(h,s)
	assert(s.loot.filter(func(item):return item.kind==Jelly.ITEM).size()==1)
	for i in 150:
		s.time += 1./60.
		s.update_loot(1./60.)
	s.pos = s.loot.filter(func(item):return item.kind==Jelly.ITEM)[0].p
	s.update_loot(1./60.)
	assert(s.pending_ingredients.get(Jelly.ITEM)==1)
	var e = load("res://arcade/editor/map_editor.tscn").instantiate()
	e.index = Design.WORLDS.find("Vulcania")
	e.draft_directory = "user://scaldino-test-"+str(Time.get_ticks_usec())
	e.published_directory = e.draft_directory
	root.add_child(e)
	e._select_section(4)
	assert(e._section_entries().has([e.JELLY,Jelly.NAME]))
	e.tool = e.JELLY
	e._paint(Vector2i(19,2),true)
	e._save()
	e._load_planet(e.index)
	assert(e.world.hazard_positions[Jelly.NAME].has(Vector2(19.5,2.5)))
	e.tool = e.NO_HAZARD
	e._paint(Vector2i(19,2),true)
	assert(not e.world.hazard_positions[Jelly.NAME].has(Vector2(19.5,2.5)))
	e._load_planet(Design.WORLDS.find("Duna"))
	assert(not e._section_entries().has([e.JELLY,Jelly.NAME]))
	print("Scaldino OK")
	quit()
