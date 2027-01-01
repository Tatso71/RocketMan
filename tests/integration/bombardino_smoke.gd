extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const B = Rush.Hazard.Bomber
const DT := 1./60.

func _initialize():
	run.call_deferred()

func advance(s,h,n):
	for i in n:
		h.step(s,DT)
		s.time += DT

func _test_idle():
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var h = s.hazards.filter(func(a): return a.bomber!=null)[0]
	var b:B = h.bomber
	s.pos = Vector2(-7.,s.HALF.y)
	var origin := b.center
	b.idle_wait = 0.
	advance(s,h,40)
	assert(b.walking and b.center!=origin and b.charge==0.)
	advance(s,h,40)
	var perch := b.center
	assert(not b.walking and absf(perch.x-origin.x)==1.)
	b.idle_wait = 0.
	advance(s,h,80)
	assert(b.buried==1. and not b.recovery_used)
	advance(s,h,160)
	assert(b.buried==0. and b.cover==0.)
	b.idle_wait = 0.
	advance(s,h,35)
	assert(b.airborne and b.center.y>perch.y+.7)
	advance(s,h,40)
	assert(not b.airborne and b.center.distance_to(perch) in [2.,3.])
	assert(absf(b.center.x-origin.x)<=4. and is_equal_approx(b.center.y,perch.y))
	s.pos = Vector2(-6.5,s.HALF.y)
	b.idle_wait = 0.
	b.next_activity = B.Activity.DIG
	advance(s,h,80)
	s.pos = b.center+Vector2(3.,0.)
	advance(s,h,52)
	assert(b.cover==0. and b.charge>0. and not b.flying)
	s.pos = Vector2(-7.,s.HALF.y)
	b.next_activity = B.Activity.FLY
	b.idle_wait = 0.
	s.time = B.Mine.warmup(s.world.event_interval)+B.Mine.QUAKE-.4
	advance(s,h,35)
	assert(not b.airborne and b.cover>0. and not b.recovery_used)

func _test_salvo():
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var h = s.hazards.filter(func(a): return a.bomber!=null)[0]
	var b:B = h.bomber
	s.pos = b.center+Vector2(5.,0.)
	advance(s,h,27)
	var first := b.shots[0].velocity.x
	s.pos.x -= 2.
	advance(s,h,20)
	assert(b.shots.size()==2 and b.shots[0].velocity.x==first and b.shots[1].velocity.x<first)
	for i in B.MAX_HP-1:
		b.hit(h,s)
	advance(s,h,22)
	assert(b.remaining==0 and b.recovering and b.shots.size()<=2)
	assert(s.events.filter(func(e):return e.get("sound")=="bombardino_launch").size()==2)
	var audio = preload("res://arcade/earcons.gd").new()
	audio.planet="Vulcania"
	root.add_child(audio)
	for key in audio.BOMBER_DB:
		assert(audio.bank[key].get_length()>.1)
		audio.bombardino(key,3.,1)
	audio.queue_free()

func _test_lava():
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var h = s.hazards.filter(func(a): return a.bomber!=null)[0]
	var b:B = h.bomber
	b.center = Vector2(-16.5,-2.5)
	b.remaining = 2
	s.events.clear()
	advance(s,h,1)
	assert(not h.gone)
	advance(s,h,30)
	assert(h.gone and b.hp==0 and b.remaining==0 and b.shots.is_empty())
	assert(s.events.filter(func(e): return e.get("sound")=="bombardino_break").size()==1)
	var eggs = s.loot.filter(func(piece): return piece.kind==B.ITEM)
	assert(eggs.size()==1)
	for i in 150:
		s.time += DT
		s.update_loot(DT)
	assert(absf(eggs[0].p.y+2.7)<.06)
	s.world.carve(Vector2(-13.5,-4.5),.1)
	for i in 600:
		s.time += DT
		s.world.liquid.step(DT)
		s.update_loot(DT)
	assert(absf(eggs[0].p.y+4.5)<.06)

func run():
	_test_lava()
	_test_salvo()
	_test_idle()
	for scenario in ["recover","full","interrupt","protected","flight","buried_bomb","blast_recovery","impact","dodge","rock","quake","bomb","gun","dig"]:
		var s := Rush.new("Vulcania",1,2,false,false,false,{})
		var insects = s.hazards.filter(func(h): return h.bomber!=null)
		assert(insects.size()==2)
		var h = insects[0]
		var b:B = h.bomber
		assert(b.hp==6)
		s.pos = Vector2(-12.,s.HALF.y)
		if scenario in ["recover","full","interrupt","protected"]:
			if scenario=="full":
				s.pos.x = -9.
			b.hit(h,s)
			assert(b.hp==5 and b.bar_left>0. and b.flash>0. and not b.recovering)
			for expected in [4,3,2]:
				b.hit(h,s)
				assert(b.hp==expected and not b.recovering)
			b.hit(h,s)
			advance(s,h,24)
			assert(b.recovering and b.buried>0. and b.buried<1.)
			if scenario=="protected":
				b.hit(h,s)
				s.smash(b.center,.9,true)
				assert(not h.gone and b.hp==1)
				advance(s,h,11)
				assert(b.buried==1.)
				s.smash(b.center,.9,true)
				assert(h.gone)
				continue
			advance(s,h,72)
			assert(b.buried==1. and b.heal>0. and b.hp==1 and not b.flying)
			if scenario=="interrupt":
				s.world.cells.erase(Vector2i(-16,-1))
				advance(s,h,150)
				assert(not b.recovering and b.heal==0. and b.hp==1)
				continue
			if scenario=="full":
				s.pos.x = -13.
				advance(s,h,120)
				assert(b.hp==2 and b.buried==1. and b.recovering)
				for expected in [3,4,5]:
					advance(s,h,120)
					assert(b.hp==expected and b.recovering and b.bar_left>0.)
				advance(s,h,155)
				assert(b.hp==6 and b.buried==0. and not b.recovering)
				continue
			advance(s,h,145)
			assert(b.hp==2 and b.buried==0. and b.bar_left>0.)
			b.hit(h,s)
			advance(s,h,315)
			assert(b.hp==1 and not b.recovering and b.bar_left==0.)
			continue
		if scenario=="blast_recovery":
			for i in 3:
				b.hit(h,s)
			s.smash(b.center-Vector2(.5,0),.9,true)
			assert(b.hp==1 and b.airborne and not b.digging)
			advance(s,h,90)
			assert(b.buried==1. and b.recovering)
			s.smash(b.center,.9,true)
			assert(h.gone)
			continue
		if scenario=="buried_bomb":
			s.time = B.Mine.warmup(s.world.event_interval)+B.Mine.QUAKE+.1
			advance(s,h,75)
			assert(b.buried==1.)
			s.smash(b.center,.9,true)
			assert(not h.gone and b.hp==4 and b.buried==0. and b.airborne)
			advance(s,h,12)
			assert(b.center.y>1.)
			continue
		if scenario=="flight":
			b.rest = 0.
			advance(s,h,32)
			assert(b.airborne and b.center.y>1. and not b.flying)
			advance(s,h,43)
			assert(not b.airborne and is_equal_approx(b.center.y,B.HALF.y))
			assert(absf(b.center.x-h.origin.x)>=2.)
			continue
		if scenario=="bomb":
			var origin := b.center
			s.smash(origin-Vector2(.5,0),.9,true)
			assert(b.hp==4 and b.airborne and not h.gone)
			advance(s,h,42)
			assert(b.center.x>origin.x+2. and not b.airborne)
			s.smash(b.center+Vector2(.5,0),.9,true)
			assert(b.hp==2 and b.airborne)
			advance(s,h,42)
			assert(b.center.distance_to(origin)<.1)
			s.smash(b.center,.9,true)
			assert(h.gone)
			b.hit(h,s,true)
			var eggs = s.loot.filter(func(piece): return piece.kind==B.ITEM)
			assert(eggs.size()==1)
			for i in 150:
				s.time += DT
				s.update_loot(DT)
			assert(eggs[0].has("floor_y"))
			s.pos = eggs[0].p
			s.update_loot(DT)
			assert(s.pending_ingredients.get(B.ITEM)==1)
			continue
		if scenario=="gun":
			s.pos.x = -13.9
			s.aim = Vector2.LEFT
			for expected in [5,4,3,2,1,1]:
				s.pulse_wait = 0.
				s.lightning()
				assert(b.hp==expected)
			assert(not h.gone and b.digging)
			advance(s,h,4)
			b.hit(h,s,true)
			assert(not h.gone and b.cover>0. and b.buried==0.)
			continue
		if scenario=="dig":
			s.world.cells.erase(Vector2i(-16,-1))
			advance(s,h,10)
			assert(b.center.y<B.HALF.y)
			continue
		advance(s,h,26)
		assert(not b.flying)
		advance(s,h,1)
		assert(b.flying)
		match scenario:
			"dodge": s.pos.x = -5.
			"rock": s.world.cells[Vector2i(-14,2)] = s.world.STONE
			"quake": s.time = B.Mine.warmup(s.world.event_interval)+B.Mine.QUAKE+.1
		if scenario=="impact":
			advance(s,h,40)
			assert(b.shots.size()==3 and b.remaining==0)
			assert(b.shots[0].pos.x>b.shots[1].pos.x and b.shots[1].pos.x>b.shots[2].pos.x)
			assert(s.events.filter(func(e):return e.get("sound")=="bombardino_launch").size()==3)
			advance(s,h,58)
		else:
			advance(s,h,60)
		assert(not b.flying)
		assert(s.hearts==(2.5 if scenario=="impact" else 3.))
		if scenario=="rock":
			assert(b.burst.x<=-14.)
		if scenario=="quake":
			assert(b.cover==1. and b.buried==1. and b.charge==0.)
			b.hit(h,s)
			assert(b.hp==6)
			s.world.cells.erase(Vector2i(-16,-1))
			advance(s,h,2)
			b.hit(h,s)
			assert(b.buried==0. and b.hp==5)
			b.hit(h,s,true)
			assert(not h.gone and b.hp==3 and b.airborne)
	var e = load("res://arcade/editor/map_editor.tscn").instantiate()
	e.index = Design.WORLDS.find("Vulcania")
	e.draft_directory = "user://bomb-test-"+str(Time.get_ticks_usec())
	e.published_directory = e.draft_directory
	root.add_child(e)
	e._select_section(4)
	assert(e._section_entries().has([e.BOMBER,B.NAME]))
	e.tool = e.BOMBER
	e._paint(Vector2i(19,0),true)
	e._restore(JSON.parse_string(JSON.stringify(Design.build_patch(e.base,e.world))))
	assert(e.world.hazard_positions[B.NAME].has(Vector2(19.5,0)))
	e.tool = e.NO_HAZARD
	e._paint(Vector2i(19,0),true)
	assert(not e.world.hazard_positions[B.NAME].has(Vector2(19.5,0)))
	print("Bombardino OK")
	quit()
