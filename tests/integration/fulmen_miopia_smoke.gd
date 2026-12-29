extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Plant = Rush.Hazard.Spore
const Design = preload("res://arcade/editor/map_design.gd")
const Trial = preload("res://tools/fulmen_miopia_trial.gd")
const DT := 1./60.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s := Rush.new("Fulmen",71,71,false,true,false,Trial.chamber())
	assert(s.hazards.size()==4)
	# The lower flower's tip pokes 5 cm above the floor beside the gem ledge.
	var lower: Plant = s.hazards[3].spore
	assert(lower.center==Vector2(18.5,-20.5))
	for rise in [0.,.04,.2,.6,1.,.6,.2,.04,0.]:
		s.pos = Vector2(17.-s.HALF.x-.001,-18.+s.HALF.y+.001+rise)
		lower.step(s,DT)
		assert(lower.age<0.)
	var plant: Plant = s.hazards[0].spore
	s.pos = Vector2(2.5,-19.34)
	plant.step(s,DT)
	assert(plant.age<0.)
	# The bare tip can brush the helmet safely.
	s.pos = plant.roots[2][-1]-Vector2(0,s.HALF.y-.02)
	plant.step(s,DT)
	assert(plant.age<0.)
	# Cover the last bead, then dig it out.
	var tip := plant.roots[2][plant.beads[2][-1]]
	var cell := Vector2i(tip.floor())
	s.pos = tip-Vector2(0,s.HALF.y-.02)
	s.world.cells[cell] = Rush.Burrow.STONE
	plant.step(s,DT)
	assert(plant.age<0.)
	s.world.cells.erase(cell)
	plant.step(s,DT)
	assert(plant.age==0. and plant.source==2 and s.album.found.has("miopia"))
	var last := plant.bead_offsets[2]+plant.beads[2].size()-1
	assert(plant.touched_mask==(1 << last))
	var pair := Plant.new(plant.center)
	var saved_pos: Vector2 = s.pos
	s.pos = Vector2(5.28,-20.+s.HALF.y+.001)
	s.events.clear()
	pair.step(s,DT)
	assert(pair.touched_mask==(3 << (pair.bead_offsets[2]+1)))
	s.pos = Vector2(2.5,-19.34)
	var last_pop := -100
	for i in 445:
		var before := s.events.size()
		pair.step(s,DT)
		if s.events.size()>before and s.events.back().kind=="miopia_bloom":
			assert((i-last_pop)*DT>=.06)
			last_pop = i
		if i==100:
			assert(pair.reach_at(Vector2(0,1))>pair.reach_at(Vector2(0,-1)))
	var sounds := []
	for e in s.events:
		if e.kind.begins_with("miopia_"):
			sounds.append(e.kind)
	assert(sounds.slice(0,2)==["miopia_touch","miopia_spit"])
	assert(sounds.count("miopia_bloom")>=2 and sounds.count("miopia_bloom")==sounds.size()-2)
	s.pos = saved_pos
	# Crossing an unlit sensor again cannot restart the wind-up or the cloud.
	var repeat := Plant.new(plant.center)
	repeat.step(s,DT)
	assert(repeat.age==0.)
	for phase in [.35,Plant.WARNING+.25,Plant.WARNING+Plant.GAS_TIME+.4]:
		repeat.age = phase
		repeat.step(s,DT)
		assert(is_equal_approx(repeat.age,phase+DT))
	repeat.age = Plant.WARNING+Plant.GAS_TIME+Plant.RECOVERY
	for i in 60:
		repeat.step(s,DT)
		assert(repeat.age>=Plant.WARNING+Plant.GAS_TIME+Plant.RECOVERY)
	var on_bead: Vector2 = s.pos
	s.pos = Vector2(2.5,-19.34)
	repeat.step(s,DT)
	assert(repeat.age<0.)
	s.pos = on_bead
	for i in 100:
		repeat.step(s,DT)
		assert(repeat.age<0.)
	assert(repeat.bounce[repeat.bead_offsets[2]]==1.)
	assert(repeat.bounce[repeat.bead_offsets[2]+repeat.beads[2].size()-1]==0.)
	s.pos = Vector2(2.5,-19.34)
	for i in 25:
		repeat.step(s,DT)
	assert(repeat.wave_time<0.)
	s.pos = on_bead
	repeat.step(s,DT)
	assert(repeat.age==0.)
	s.pos = plant.center
	for i in 40:
		plant.step(s,DT)
	assert(s.hearts==3. and s.fog_layers.is_empty())
	for i in 100:
		plant.step(s,DT)
	assert(s.hearts==2.75 and s.fog_layers==[5.])
	# A solid wall shields Elio even at point blank range.
	var second := Plant.new(plant.center)
	second.age = 1.4
	s.world.cells[Vector2i(5,-19)] = Rush.Burrow.STONE
	s.pos = Vector2(5.5,-19.75)
	second.step(s,DT)
	assert(s.hearts==2.75)
	s.world.cells.erase(Vector2i(5,-19))
	s.step_miopia(1.)
	second.step(s,DT)
	assert(s.hearts==2.5 and s.fog_layers==[4.,5.])
	for i in 2:
		s.step_miopia(1.)
		var more := Plant.new(plant.center)
		more.age = 1.4
		more.step(s,DT)
	assert(s.hearts==2. and s.fog_layers==[2.,3.,4.])
	assert(s.miopia_strength()==3.)
	s.step_miopia(2.)
	assert(s.miopia_strength()==2.)
	s.step_miopia(1.)
	assert(s.miopia_strength()==1.)
	s.pos = Vector2(2.5,-19.34)
	for i in 301:
		s.tick(DT,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(s.fog_layers.is_empty() and plant.age<0.)
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	await process_frame
	editor._load_planet(Design.WORLDS.find("Fulmen"))
	editor._restore({})
	editor._select_section(4)
	editor.tool = editor.MIOPIA
	var c := Vector2i(4,-18)
	editor._paint(c,true)
	editor._finish_stroke()
	var directory := "user://miopia-check-"+str(Time.get_ticks_usec())
	var result := Design.save(editor.world,Design.build_patch(editor.base,editor.world),directory)
	assert(result==OK)
	var patch := Design.read(editor.world,directory)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Design.path_for(editor.world,directory)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	var trial := Rush.new("Fulmen",71,71,false,true,false,patch)
	var at := Vector2(c)+Vector2(.5,.5)
	var match_plant := trial.hazards.filter(func(h):return h.spore and h.origin==at)
	assert(match_plant.size()==1)
	assert(match_plant[0].spore.roots==Plant.new(at).roots)
	editor.tool = editor.NO_HAZARD
	editor._paint(c,true)
	editor._finish_stroke()
	assert(not editor.world.hazard_positions.has(Plant.NAME))
	editor._undo()
	assert(editor.world.hazard_positions[Plant.NAME].has(at))
	editor._load_planet(Design.WORLDS.find("Ferrum"))
	assert(not editor._section_entries().any(func(row):return row[0]==editor.MIOPIA))
	editor.queue_free()
	await process_frame
	print("Miopia Blu OK")
	quit()
