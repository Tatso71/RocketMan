extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const Mine = Map.Mine
const Advice = preload("res://arcade/robbie_advice.gd")
const Hud = preload("res://arcade/instruments.gd")
const Storm = Rush.Storm
const DT := 1./60.

func step(s, move := Vector2.ZERO, jump := false):
	s.tick(DT,move,Vector2.RIGHT,jump,jump,false,false,false)

func setup_run(x := -1.5, planet := "Fulmen"):
	var s := Rush.new(planet,71,71,false,true)
	s.pos = Vector2(x,-2.5)
	s.climbing = true
	s.grounded = false
	s.invulnerable = 0.
	s.time = Storm.HITS[0].x+Storm.DELAY+2.5/Storm.SPEED-DT*.5
	return s

func check_seams():
	var terrain := preload("res://arcade/rock/terrain.gd").new()
	root.add_child(terrain)
	var cells := {}
	for x in range(-8,9):
		for y in range(-6,0):
			cells[Vector2i(x,y)] = Rush.Burrow.DIRT
	for x in range(-8,9):
		cells[Vector2i(x,-4)] = Rush.Burrow.CORE
	terrain.setup(cells,"Fulmen")
	var seams = terrain._seams
	var t := Storm.HITS[0].x+Storm.DELAY+3./Storm.SPEED
	terrain.sync_storm(t)
	var key := Vector2i(0,-3)
	var slab_cell := Vector2i(0,-4)
	assert(terrain._regions[slab_cell].size==Vector2i(17,1))
	assert(seams._outlines[slab_cell].size()==8)
	assert(seams._rows[Vector2i(0,-4)].mesh.get_surface_count()==1)
	var original: ArrayMesh = seams._rows[key].mesh
	assert(original.get_surface_count()==1)
	terrain.sync_storm(t+DT)
	assert(seams._rows[key].mesh==original)
	var other: ArrayMesh = seams._trace(-3,534)
	assert(original.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=other.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var c := Vector2i(0,-3)
	var changed: Array[Vector2i] = [c]
	cells.erase(c)
	terrain.refresh(changed)
	terrain.sync_storm(t)
	assert(not seams._outlines.has(c) and seams._rows[key].mesh!=original)
	var dug: ArrayMesh = seams._rows[key].mesh
	terrain.connect_ladders({c:true})
	terrain.sync_storm(t)
	assert(seams._rows[key].mesh.surface_get_array_len(0)>dug.surface_get_array_len(0))
	terrain.free()

func check_camp():
	var s := Rush.new("Fulmen",71,71,false,true)
	var hud := Hud.new()
	hud.s = s
	var guide := hud.advice
	var tasks := hud.planet_tasks
	for x in range(Map.LEFT,Map.RIGHT):
		var cell := Vector2i(x,-1)
		if x==Mine.ENTRY.x:
			assert(s.world.rung(cell) and not s.world.cells.has(cell))
			continue
		assert(s.world.cells[cell]==Map.LANDING_PAD)
		for tool in [Map.Tool.RAY,Map.Tool.BOMB,Map.Tool.DASH]:
			assert(s.world.required_hits(cell,tool,5)==0)
	assert(s.world.pools.is_empty() and s.world.falls.is_empty())
	for foot: Vector2i in Mine.FEET:
		for y in range(foot.y,foot.y+Mine.height(foot)):
			var rung := Vector2i(foot.x,y)
			assert(s.world.rung(rung) and not s.world.cells.has(rung))
		assert(s.world.cells.has(foot+Vector2i.UP))
		assert(not s.world.cells.has(foot+Vector2i.DOWN*Mine.height(foot)))
	for gem in s.loot:
		assert(not s.world.solid(gem.p))
	assert(s.loot.any(func(gem):return gem.kind=="violet" and gem.p==Mine.VIOLET))
	assert(s.world.gadget_positions.jetpack==Mine.JETPACK and Mine.BUNKER.has_point(Vector2i(Mine.JETPACK.floor())))
	for y in range(Mine.BUNKER.position.y,Mine.BUNKER.end.y):
		for x in range(Mine.BUNKER.position.x,Mine.BUNKER.end.x):
			var cell := Vector2i(x,y)
			if Mine.BUNKER.grow(-1).has_point(cell):
				assert(not s.world.cells.has(cell))
			elif cell.x==Mine.HATCH.x and cell.y==Mine.BUNKER.end.y-1:
				assert(s.world.rung(cell))
			else:
				assert(s.world.cells[cell]==Map.LANDING_PAD and s.world.steel.has(s.world.steel_origin(cell)))
				assert(s.world.required_hits(cell,Map.Tool.BOMB,5)==0)
	assert(not s.world.cells.has(Mine.FIRST_SUIT))
	assert(s.world.cells[Mine.FIRST_SUIT+Vector2i.UP]==Map.LANDING_PAD)
	var ladders := s.world.ladders.duplicate()
	for y in range(Mine.ENTRY.y,0):
		ladders.erase(Vector2i(Mine.ENTRY.x,y))
	for hit in Storm.HITS:
		var waves := Storm.fronts(hit.x+Storm.DELAY+1.6/Storm.SPEED)
		var pulse := Storm.ladder_pulse(waves,s.world.ladders,Mine.ENTRY)
		assert(pulse>0. and pulse<1.)
		assert(Storm.ladder_pulse(waves,ladders,Mine.ENTRY)==0.)
	var strike: float = Storm.HITS[0].x
	for t in [strike+.12,strike+Storm.DELAY-.01,strike+Storm.DELAY+4.1/Storm.SPEED]:
		assert(Storm.ladder_pulse(Storm.fronts(t),s.world.ladders,Mine.ENTRY)==0.)
	var bright := Storm.ladder_pulse(Storm.fronts(strike+Storm.DELAY+.25),s.world.ladders,Mine.ENTRY)
	var dim := Storm.ladder_pulse(Storm.fronts(strike+Storm.DELAY+.35),s.world.ladders,Mine.ENTRY)
	assert(bright>dim and dim>0.)
	# Wait by the ship until the first current has passed the ladder.
	for i in 150:
		step(s)
		guide.update(s,DT)
		hud.update_task_feedback(DT)
		assert((guide.topic=="fulmen")==(s.time>=Storm.HITS[0].x+Storm.FLASH_END))
		assert(tasks.expanded("descent",s.time)==(guide.topic=="fulmen"))
	assert(tasks.order==["diamonds","descent"] and tasks.entries.descent.phase==0)
	assert(hud._planet_task_list().back().lines[0]=="Scendi la scala")
	assert("diamante viola" in " ".join(guide.lines(s,false)))
	hud.toggle_task("descent")
	assert(tasks.expanded("descent",s.time+8.) and not tasks.expanded("diamonds",s.time+8.))
	assert(not s.jetpack_available)
	for i in 60:
		if s.pos.x>=-1.65:
			break
		step(s,Vector2.RIGHT)
	for i in 95:
		step(s,Vector2.UP)
	assert(not s.jetpack_available and s.pos.y< -3.)
	guide.update(s,DT)
	hud.update_task_feedback(DT)
	assert(s.fulmen_descended and s.hearts==3. and guide.topic!="fulmen")
	assert(s.gem_counts.violet==0 and tasks.entries.descent.phase==1)
	for i in 36:
		step(s,Vector2.LEFT)
	assert(s.gem_counts.violet==1 and not s.jetpack_available)
	s.time += 6.
	hud.update_task_feedback(DT)
	assert(tasks.order==["diamonds"])
	hud.free()
	# The one way out must also work if Elio missed the pack on his left.
	s = Rush.new("Fulmen",71,71,false,true)
	s.pos = Vector2(-1.5,-4.+Rush.HALF.y)
	s.time = 2.5
	s.world.carve(Vector2(-1.5,-.5),1.6)
	for i in 100:
		step(s,Vector2.DOWN)
	assert(s.at_ladder_top() and not s.jetpack_available and s.hearts==3.)
	# Waiting through more strikes or rebuilding the HUD must not repeat the line.
	s = Rush.new("Fulmen",71,71,false,true)
	guide = Advice.new()
	s.time = 1.1
	guide.update(s,Advice.READ_TIMES.fulmen)
	s.time = Storm.PERIOD+1.1
	guide = Advice.new()
	guide.update(s,DT)
	assert(s.fulmen_briefed and guide.topic!="fulmen")

func check_guide():
	const Pilot = preload("res://arcade/tutorial_pilot.gd")
	var s := Rush.new("Fulmen",71,71,false,true)
	var pilot := Pilot.new()
	for i in 200:
		step(s)
		pilot.guide_descent(s,DT)
		assert(not s.world.blocked(s.buddy,Pilot.Half))
	assert(s.tutorial_guiding and pilot.ready and pilot.order==Pilot.DESCEND)
	assert(s.descent_window()>0.)
	var now := s.time
	for time in [1.6,2.4,7.3,16.8,17.4,19.35]:
		s.time = time
		assert(s.descent_window()<0.)
	s.time = now
	s.pos = Vector2(-1.5,-4.+Rush.HALF.y)
	step(s)
	pilot.guide_descent(s,DT)
	assert(s.fulmen_descended and not s.tutorial_guiding and not pilot.ready)

func check_bunker():
	var s := Rush.new("Fulmen",71,71,false,true)
	var hud := Hud.new()
	hud.s = s
	var guide := hud.advice
	s.fulmen_descended = true
	s.time = 10.
	s.pos = Vector2(Mine.HATCH)+Vector2(.5,4.+Rush.HALF.y)
	guide.update(s,DT)
	assert(not s.sees_jetpack() and guide.topic.is_empty() and is_inf(s.jetpack_reminder_at))
	s.pos.y -= 4.
	guide.update(s,DT)
	hud.update_task_feedback(DT)
	assert(guide.topic=="jetpack_found" and hud.planet_tasks.order==["diamonds"])
	assert(" ".join(guide.lines(s,false))=="Un jetpack! Sembra ancora in ottimo stato!")
	guide.update(s,Advice.READ_TIME)
	s.pos = Rush.START
	guide.update(s,DT)
	assert(guide.topic.is_empty())
	for i in 2:
		s.time += Advice.JETPACK_INTERVAL
		guide.update(s,DT)
		assert(guide.topic=="jetpack_reminder")
		guide.update(s,Advice.READ_TIME)
		guide.update(s,DT)
		assert(guide.topic.is_empty())
	var wave := Vector3(45.,-1.,-1.)
	assert(Storm.ladder_pulse(wave,s.world.ladders,Mine.HATCH)>0.)
	assert(Storm.ladder_pulse(wave,s.world.ladders,Mine.ENTRY)==0.)
	assert(Storm.ladder_pulse(Vector3(2.,-1.,-1.),s.world.ladders,Mine.HATCH)==0.)
	s.pos = Mine.JETPACK
	s.pending_ingredients[Rush.INGREDIENTS.keys()[0]] = 2
	assert(s.cargo_used()==s.levels.cargo)
	step(s)
	assert(s.jetpack_available and s.cargo_used()==1 and s.belt.count()==0)
	s.time += Advice.JETPACK_INTERVAL
	guide.update(s,DT)
	hud.update_task_feedback(DT)
	assert(not guide.topic.begins_with("jetpack") and hud.planet_tasks.order==["diamonds"])
	hud.free()

class StormAudio extends "res://arcade/earcons.gd":
	var heard := []
	func _weather(key: String, _db: float) -> void:
		heard.append(key)

func check_audio():
	var audio := StormAudio.new()
	audio.planet = "Fulmen"
	root.add_child(audio)
	assert(audio.music.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(audio.weather.size()==3 and not audio.weather.has("flash"))
	for voice in audio.weather.values():
		assert(voice.stream is AudioStreamWAV and voice.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
	audio.thunder_left = 3.25
	for i in roundi(Storm.PERIOD/DT):
		audio.sync_storm(i*DT,(i+1)*DT,0.,0.)
		if i==180:
			assert(not audio.heard.has("thunder"))
		if i==210:
			assert(audio.heard.count("thunder")==1 and audio.thunder_left>8. and audio.thunder_left<16.)
	assert(not audio.heard.has("flash") and audio.heard.count("thunder")==2)
	assert(not audio.heard.has("current"))
	audio.heard.clear()
	var t: float = Storm.PERIOD+Storm.HITS[0].x+Storm.DELAY+3./Storm.SPEED
	audio.sync_storm(t-DT*.5,t+DT*.5,-3.,-3.)
	audio.sync_storm(t+DT*.5,t+DT*1.5,-3.,-3.)
	assert(audio.heard==["current"])
	audio.free()

func _initialize():
	run_checks.call_deferred()

func run_checks():
	check_audio()
	check_camp()
	check_guide()
	check_bunker()
	check_seams()
	for hit in Storm.HITS:
		for depth in [.5,3.,22.,47.]:
			var t: float = hit.x+Storm.DELAY+depth/Storm.SPEED+DT*.5
			assert(Storm.crosses(t,DT,-depth,-depth))
			assert(not Storm.crosses(t+DT,DT,-depth,-depth))
	var s = setup_run()
	step(s)
	assert(s.hearts==2.5 and not s.climbing)
	assert(s.events.any(func(e): return e.get("sound")=="ladder_shock"))
	for i in 10:
		step(s,Vector2.DOWN)
	assert(not s.climbing and s.pos.y< -2.5)
	s = setup_run()
	step(s,Vector2.ZERO,true)
	assert(s.hearts==3. and not s.climbing)
	assert(not s.events.any(func(e): return e.get("sound")=="ladder_shock"))
	step(s,Vector2.DOWN)
	assert(s.hearts==3. and s.climbing)
	s = setup_run(7.5)
	assert(s.world.extend_ladder(s.pos,4)>0)
	step(s,Vector2.DOWN)
	assert(s.hearts==2.5 and not s.climbing)
	s = setup_run()
	s.climbing = false
	step(s)
	assert(s.hearts==3.)
	s = setup_run(-1.5,"Ferrum")
	s.world.ladders[Vector2i(-2,-3)] = true
	step(s)
	assert(s.hearts==3. and s.climbing)
	print("Fulmen storm OK")
	quit()
