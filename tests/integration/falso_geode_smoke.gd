extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Geode = Rush.Hazard.Geode
const DT := 1./60.

func _initialize():
	run.call_deferred()

func tick(s,dir := 0.):
	s.tick(DT,Vector2(dir,0),Vector2.RIGHT,false,false,false,false,false)

func run():
	for direction in [-1.,1.]:
		for dodge in [false,true]:
			var run_state := Rush.new("Vulcania",1,2,false,false,false,{})
			var trap: Geode = run_state.hazards.filter(func(a): return a.geode!=null)[0].geode
			run_state.pos = trap.origin+Vector2(-direction*1.9,run_state.HALF.y)
			run_state.vel.x = direction*6.8
			run_state.invulnerable = 0.
			for frame in 40:
				var jump: bool = dodge and frame==10
				run_state.tick(DT,Vector2(direction,0),Vector2.RIGHT,jump,dodge and frame>=10,false,false,false)
			assert((run_state.captor==trap)==(not dodge))
	for escape in [false,true]:
		var s := Rush.new("Vulcania",1,2,false,false,false,{})
		var h = s.hazards.filter(func(a): return a.geode!=null)[0]
		var g: Geode = h.geode
		assert(s.world.rooted(h.support))
		s.pos = h.origin+Vector2(-.22,s.HALF.y)
		s.invulnerable = 0.
		var hp := s.hearts
		for i in ceili(Geode.WARNING/DT)+ceili(Geode.SNAP/DT)+1:
			tick(s)
		assert(s.captor==g and g.state==Geode.State.HOLD)
		for i in 130:
			tick(s,-1. if escape and i%24<12 else 1.)
			if i==5:
				assert(g.effort>0.)
			if not escape and i==32:
				assert(g.effort==0.)
			if s.captor==null:
				break
		assert(not s.captor and s.vel.x<0. and s.vel.y>0.)
		assert(s.hearts==(hp if escape else hp-1.))
		assert(not h.gone)
	var e = load("res://arcade/editor/map_editor.tscn").instantiate()
	e.index = Design.WORLDS.find("Vulcania")
	e.draft_directory = "user://geode-test-"+str(Time.get_ticks_usec())
	e.published_directory = e.draft_directory
	root.add_child(e)
	e._select_section(4)
	assert(e._section_entries().has([e.GEODE,Geode.NAME]))
	e.tool = e.GEODE
	e._paint(Vector2i(19,0),true)
	e._select_section(e.PLANTS_SECTION)
	assert(e._section_entries().size()==e.Wetland.GEODES.size()+e.Wetland.CRYSTALS.size()+1)
	e.plant_size.value = 50
	for i in 9:
		e.tool = e.REEDS+i
		e._paint(Vector2i(21+i,0),true,Vector2(21.25+i,.2))
	e._select_section(e.GRASS_SECTION)
	e.tool = e.GRASS
	e._paint(Vector2i(21,0),true,Vector2(21.25,.1))
	var patch = JSON.parse_string(JSON.stringify(Design.build_patch(e.base,e.world)))
	e._restore(patch)
	assert(e.world.hazard_positions[Geode.NAME].has(Vector2(19.5,0)))
	assert(e.world.marsh_grass.has(Vector2(21.25,0)))
	for i in 9:
		var at := Vector2(21.25+i,0)
		assert(e.world.plant_scales[at]==.5 and e.world.wetland[at]==e.Wetland.GEODES[i])
	e._select_section(e.PLANTS_SECTION)
	var crystals = e.world.wetland.values().filter(func(kind): return kind in e.Wetland.CRYSTALS)
	print("Vulcania formations ",crystals.size())
	assert(crystals.size()==23)
	var crystal := Vector2(.5,0)
	var rock := Vector2(.85,0)
	assert(e.world.wetland[crystal] in e.Wetland.CRYSTALS)
	e.tool = e.ERASE_CRYSTAL
	e._paint(Vector2i.ZERO,true,crystal+Vector2(0,.2))
	e._finish_stroke()
	assert(not e.world.wetland.has(crystal) and e.world.wetland.has(rock))
	e._undo()
	assert(e.world.wetland.has(crystal))
	e._redo()
	e._save()
	e._load_planet(e.index)
	assert(not e.world.wetland.has(crystal) and e.world.wetland.has(rock))
	print("Falso Geode OK")
	quit()
