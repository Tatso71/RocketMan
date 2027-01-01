extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Geode = Rush.Hazard.Geode
const DT := 1./60.

func _initialize():
	run.call_deferred()

func tick(s,dir := 0.):
	s.tick(DT,Vector2(dir,0),Vector2.RIGHT,false,false,false,false,false)

func _test_wind():
	var view = preload("res://arcade/cast/falso_geode.gd").new()
	var g := Geode.new(Vector2.ZERO)
	assert(view.shell.position.z<0. and view.basin.position.z<0.)
	assert(view.wind.position.z>view.gravel.position.z and view.gravel.position.z>0.)
	for side in [-1.,1.]:
		g.side = side
		g.gravel_reach = Vector2(1.4,0.) if side<0. else Vector2(0.,1.4)
		g.enter(Geode.State.PULL)
		g.age = Geode.PULL_TIME*.6
		view.sync(g,0.)
		assert(view.wind.visible and view.swallow==0.)
		assert(view.draft.get_shader_parameter("curl")==0.)
		assert(view.gravel.visible)
		assert(view.gravel.multimesh.visible_instance_count>0)
		var i := 0 if side<0. else 1
		var start: Vector3 = view.gravel.flight(i,1.4,.05).origin
		var end: Vector3 = view.gravel.flight(i,1.4,.99).origin
		assert(start.x*side>.7 and absf(start.x)<=1.4 and start.y<.1)
		assert(absf(end.x)<.1 and absf(end.y-.63)<.01)
		g.enter(Geode.State.SNAP_SHUT)
		g.age = Geode.SNAP*.5
		view.sync(g,0.)
		assert(view.wind.visible and view.swallow>0. and view.swallow<1.)
		assert(view.lid.position.z<0. and view.basin.position.z<0.)
		assert(view.draft.get_shader_parameter("curl")>0.)
		g.enter(Geode.State.HOLD)
		view.sync(g,0.)
		assert(not view.wind.visible and not view.gravel.visible and view.swallow==1.)
		g.enter(Geode.State.REOPEN)
		g.age = Geode.REOPEN*.8
		view.sync(g,0.)
		assert(view.lid.position.z<0. and view.basin.position.z<0.)
		g.enter(Geode.State.SPIT)
		view.sync(g,0.)
		assert(not view.gravel.visible)
		assert(view.wind.visible and view.draft.get_shader_parameter("launch_side")==side)
		g.age = Geode.SPIT
		view.sync(g,0.)
		assert(not view.wind.visible and view.swallow==0.)
	view.free()

func _test_gravel_floor():
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var g: Geode = s.hazards.filter(func(a): return a.geode!=null)[0].geode
	var cell := Vector2i(g.origin.floor())
	for dir in [-1,1]:
		assert(g._floor_reach(s.world,dir)==2.4)
		s.world.cells[cell+Vector2i(dir,0)] = s.world.STONE
		assert(g._floor_reach(s.world,dir)==0.)
		s.world.cells.erase(cell+Vector2i(dir,0))
		s.world.cells.erase(cell+Vector2i(2*dir,-1))
		assert(g._floor_reach(s.world,dir)==1.4)
		s.world.cells.erase(cell+Vector2i(dir,-1))
		assert(g._floor_reach(s.world,dir)==0.)

func _test_approach():
	for direction in [-1.,1.]:
		for action in ["run","walk","jump","retreat","jetpack","dash","climb","early_jump","early_flight"]:
			var s := Rush.new("Vulcania",1,2,false,false,false,{})
			var g: Geode = s.hazards.filter(func(a): return a.geode!=null)[0].geode
			var speed := .4 if action=="walk" else 1.
			s.pos = g.origin+Vector2(-direction*1.9,s.HALF.y)
			s.vel.x = direction*6.8*speed
			s.invulnerable = 0.
			var early: bool = action in ["early_jump","early_flight"]
			var pulled := false
			var flew := false
			for frame in 68:
				var previous := absf(s.pos.x-g.origin.x)
				var steer := Vector2(direction*speed,0.)
				if pulled and action=="retreat":
					steer.x *= -1.
				if pulled and action=="climb":
					steer = Vector2.UP
				var jump: bool = (early and frame==3) or (pulled and action in ["jump","jetpack"])
				var jet: bool = (action=="early_flight" and frame>=3) or (pulled and action=="jetpack")
				s.tick(DT,steer,Vector2(direction,0),jump,jet,false,false,pulled and action=="dash")
				flew = flew or s.thrust
				pulled = pulled or g.state==Geode.State.PULL
				if pulled:
					assert(s.captor==g and not s.thrust and not s.climbing and s.boost==0.)
					assert(s.buffer==0. and absf(s.pos.x-g.origin.x)<=previous+.0001)
			if early:
				assert(not pulled and not s.captor and (s.pos.x-g.origin.x)*direction>0.)
				assert(flew==(action=="early_flight"))
			else:
				assert(pulled and g.state==Geode.State.HOLD and is_equal_approx(s.pos.x,g.origin.x))
				assert(s.fuel==1.)

func _test_interruptions():
	for reason in ["blocked","obstacle","removed","gone","timeout","warp","death","respawn","cancel","arrival","reopen"]:
		var s := Rush.new("Vulcania",1,2,false,false,false,{})
		var h = s.hazards.filter(func(a): return a.geode!=null)[0]
		var g: Geode = h.geode
		s.pos = g.origin+Vector2(-1.2,s.HALF.y)
		s.invulnerable = 0.
		var ceiling := Vector2i(g.origin.floor())+Vector2i.DOWN
		if reason=="blocked":
			s.world.cells[ceiling] = s.world.STONE
			tick(s)
			assert(not s.captor and g.state==Geode.State.CLOSED)
			continue
		s.belt.recall = .05
		tick(s)
		assert(s.captor==g and s.belt.recall==0.)
		var hp := s.hearts
		if reason=="obstacle":
			s.world.cells[ceiling] = s.world.STONE
			for i in ceili(Geode.PULL_TIME/DT):
				tick(s)
			assert(not s.world.blocked(s.pos,s.HALF))
		elif reason=="removed":
			s.hazards.erase(h)
		elif reason=="gone":
			for i in ceili(Geode.PULL_TIME/DT):
				tick(s)
			assert(g.state==Geode.State.SNAP_SHUT)
			h.gone = true
		else:
			for i in ceili(Geode.PULL_TIME/DT)+ceili(Geode.SNAP/DT):
				tick(s)
			assert(g.state==Geode.State.HOLD)
			match reason:
				"timeout":
					for i in ceili((g.deadline-s.time)/DT)+2:
						if not s.captor:
							break
						g.age = 0. # Simulate a jammed animation.
						tick(s)
					assert(s.time>=g.deadline and not s.captor)
				"warp": s.pos = s.START
				"cancel": s.captor = null
				"arrival":
					s.belt.arriving = true
					tick(s)
					assert(not s.captor)
					s.belt.arriving = false
				"reopen":
					for i in roundi(Geode.LIMIT/DT):
						tick(s)
					assert(g.state==Geode.State.REOPEN)
					s.hazards.erase(h)
				"death":
					s.lose_hearts(s.hearts,"test")
					tick(s)
					assert(s.ended and not s.captor)
					s.respawn()
				"respawn":
					s.ended = true
					s.respawn()
		tick(s)
		assert(not s.captor and s.hearts==hp)
		assert(g.state==(Geode.State.CLOSED if reason in ["death","respawn"] else Geode.State.REST))
		if reason in ["death","respawn","warp"]:
			assert(s.pos.distance_to(s.START)<.01)
		s.tick(DT,Vector2.RIGHT,Vector2.RIGHT,true,false,false,false,false)
		assert(s.vel.y>0. and s.vel.x>0. and not s.captor)

func _test_ship_exit():
	for scenario in ["first","respawn","spit","jump"]:
		var s := Rush.new("Vulcania",1,2,false,false,false,{})
		var g: Geode = s.hazards.filter(func(a): return a.geode!=null)[0].geode
		if scenario!="first":
			if scenario=="spit":
				s.pos = g.origin+Vector2(0.,s.HALF.y)
				s.hearts = 1.
				for i in 180:
					tick(s)
				assert(s.ended and g.state==Geode.State.SPIT)
			else:
				s.ended = true
			s.respawn()
			assert(s.invulnerable==2.)
		for i in 105:
			s.tick(DT,Vector2.RIGHT,Vector2.RIGHT,scenario=="jump" and i==66,false,false,false,false)
			if s.captor:
				break
		if scenario=="jump":
			assert(not s.captor and s.pos.x>g.origin.x+1.36)
		else:
			assert(s.captor==g and g.state==Geode.State.PULL and s.pos.x<g.origin.x,scenario)

func _test_controls():
	var game := preload("res://arcade/vulcania_sandbox.tscn").instantiate()
	game.map_preview = true
	game.map_patch = {}
	root.add_child(game)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.audio.muted = true
	game._finish_passage()
	game.pause_run(false)
	game.hud.started = true
	var s: Rush = game.s
	var g: Geode = s.hazards.filter(func(a): return a.geode!=null)[0].geode
	s.belt.discover("heal")
	s.belt.slots[0] = "heal"
	s.hearts = 2.
	for attempt in 2:
		s.pos = g.origin+Vector2(-1.,s.HALF.y)
		s.vel = Vector2.ZERO
		s.invulnerable = 0.
		game.controls()
		assert(g.state==Geode.State.PULL and s.captor==g)
		var before := s.time
		game.pause_run(true)
		game._process(5.)
		assert(s.time==before and s.captor==g)
		game.pause_run(false)
		for i in ceili(Geode.GRIP_TIME/DT)+4:
			game.queued = {"select":Rush.NORMAL,"belt":0,"jump":true,"fire":true,"dash":true,"ladder":true}
			game.controls()
			assert(game.queued.is_empty() and s.mode==Rush.RAY and s.belt.slots[0]=="heal")
			if not s.captor:
				break
		assert(g.state==Geode.State.SPIT and not s.captor and s.hearts==1.-attempt)
		if attempt==0:
			s.pos = g.origin+Vector2(-1.9,s.HALF.y)
			s.vel = Vector2.ZERO
			for i in 90:
				game.controls()
			assert(g.state==Geode.State.CLOSED)
			s.pos = g.origin+Vector2(-1.,s.HALF.y)
			game.controls()
			assert(s.grounded and s.invulnerable>0. and not s.captor)
		else:
			assert(s.ended)
			game.select(0)
			game.advance_passage(2.)
			game.pause_run(false)
			game.render_run(DT)
			assert(not s.ended and game.hero.visible and game.hero.scale.is_equal_approx(Vector3.ONE*Rush.HERO_SCALE))
			game.queued = {"select":Rush.NORMAL,"jump":true}
			game.controls()
			assert(s.mode==Rush.NORMAL and s.vel.y>0. and not s.captor)
			s.hearts = 2.
			game._use_slot(0)
			game.controls()
			assert(s.hearts==s.MAX_HEARTS and s.belt.slots[0]=="")
	game.audio.stop_all()
	game.free()

func _mouse(pressed: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = Vector2(940,320)
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _test_mouse_after_spit():
	for scenario in ["retry","escape","held_pause","reopen"]:
		var game := preload("res://arcade/vulcania_sandbox.tscn").instantiate()
		game.map_preview = true
		game.map_patch = {}
		root.add_child(game)
		game.set_process(false)
		game.audio.muted = true
		game._finish_passage()
		game.pause_run(false)
		game.hud.started = true
		var s: Rush = game.s
		var g: Geode = s.hazards.filter(func(a): return a.geode!=null)[0].geode
		s.pos = g.origin+Vector2(-1.,s.HALF.y)
		s.vel = Vector2.ZERO
		s.invulnerable = 0.
		game.controls()
		assert(s.captor==g)
		_mouse(true)
		if scenario=="held_pause":
			game.pause_run(true)
			game.pause_run(false)
		else:
			_mouse(false)
		for frame in 190:
			if g.state==Geode.State.HOLD:
				assert(game.hud.robbie_speaking())
				assert(" ".join(game.hud.robbie_message())=="Usa i tasti dx e sx per liberarti!")
			elif s.captor:
				assert(game.hud.robbie_message().is_empty())
			if scenario=="escape" and g.state==Geode.State.HOLD:
				g.struggle(1. if frame%2 else -1.,DT)
			if scenario=="reopen" and g.state==Geode.State.REOPEN and g.age==0.:
				_mouse(true)
				_mouse(false)
			game.controls()
			assert(s.charge==0. and s.pulse_wait==0.)
			if not s.captor:
				break
		assert(g.state==Geode.State.SPIT)
		assert(s.hearts==s.MAX_HEARTS-(0 if scenario=="escape" else 1))
		for shot in 3:
			s.events.clear()
			if shot>0 or scenario in ["retry","escape"]:
				_mouse(true)
				_mouse(false)
			game.controls()
			if scenario=="held_pause" and shot==0:
				_mouse(false)
			assert(s.events.any(func(e): return e.kind=="zap") and s.pulse_wait>0.,scenario)
			assert(s.endpoint.distance_to(s.pos)>.5)
			game.render_run(DT)
			if shot>0:
				assert(game.hero.visible and game.hero.arm.visible and game.arc_light.visible)
			for frame in 14:
				game.controls()
		game.audio.stop_all()
		game.free()

func _test_struggle():
	for amplitude in [1.,.7]:
		var g := Geode.new(Vector2.ZERO)
		for i in 14:
			for frame in 8:
				g.struggle(amplitude if i%2==0 else -amplitude,DT)
			assert((g.effort==1.)==(i==13))
	var slow := Geode.new(Vector2.ZERO)
	for i in 120:
		slow.struggle(-1. if i%24<12 else 1.,DT)
	assert(slow.effort>0. and slow.effort<1.)

func run():
	_test_struggle()
	_test_wind()
	_test_gravel_floor()
	_test_approach()
	_test_interruptions()
	_test_ship_exit()
	_test_controls()
	_test_mouse_after_spit()
	for escape in [false,true]:
		var s := Rush.new("Vulcania",1,2,false,false,false,{})
		var h = s.hazards.filter(func(a): return a.geode!=null)[0]
		var g: Geode = h.geode
		assert(s.world.rooted(h.support))
		s.pos = h.origin+Vector2(-.22,s.HALF.y)
		s.invulnerable = 0.
		var hp := s.hearts
		for i in ceili(Geode.PULL_TIME/DT)+ceili(Geode.SNAP/DT)+1:
			tick(s)
		assert(s.captor==g and g.state==Geode.State.HOLD)
		var opening_frames := 0
		for i in 130:
			var steer := Vector2.LEFT if escape and i%16<8 else Vector2.RIGHT
			s.tick(DT,steer,Vector2.UP,true,true,true,true,true,true,true)
			assert(s.buffer==0. and s.boost==0. and not s.thrust and s.charge==0. and s.mode==Rush.RAY)
			if g.state==Geode.State.REOPEN:
				opening_frames += 1
				assert(s.captor==g and s.vel==Vector2.ZERO and s.hearts==hp)
				assert((g.effort==1.)==escape)
			if i==5:
				assert(g.effort>0.)
			if not escape and i==32:
				assert(g.effort==0.)
			if s.captor==null:
				break
		assert(opening_frames==roundi(Geode.REOPEN/DT))
		assert(g.state==Geode.State.SPIT and not s.captor and s.vel.x<0. and s.vel.y>0.)
		assert(s.hearts==(hp if escape else hp-1.))
		assert(s.invulnerable==1.8)
		assert(not h.gone)
		s.tick(DT,Vector2.LEFT,Vector2.LEFT,false,true,false,false,false)
		assert(s.thrust and s.fuel<1.)
		s.tick(DT,Vector2.LEFT,Vector2.LEFT,false,false,false,false,true)
		assert(s.boost>0.)
		var blinked := false
		for i in 108:
			tick(s)
			blinked = blinked or s.damage_blink()
		assert(blinked!=escape)
		s._hurt(.5,Vector2.ZERO,"test")
		blinked = false
		for i in 12:
			tick(s)
			blinked = blinked or s.damage_blink()
		assert(blinked)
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
