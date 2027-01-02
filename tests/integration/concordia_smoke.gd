extends SceneTree

const Design = preload("res://arcade/editor/map_design.gd")
const Rush = preload("res://arcade/rush.gd")
const Chart = preload("res://arcade/story/chart.gd")
const Mine = preload("res://arcade/concordia_mine.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	assert("Concordia" in Design.PLAYABLE)
	assert(Chart.missing_content("Concordia")!="!!")
	var s := Rush.new("Concordia",1,2,false,false,false,{})
	var w := s.world
	assert(s.at_ship() and s.dock())
	var rock: Vector2i = w.cells.find_key(Rush.Burrow.CORE)
	w.resisted[rock] = Rush.Burrow.CORE
	s._rock_feedback(Vector2(rock),Rush.Burrow.Tool.RAY)
	assert(s.rock_hint.is_empty() and s.rock_hint_time==0.)
	w.resisted.clear()
	assert(s.loot.size()==29)
	assert(not s.loot.any(func(g): return g.p.is_equal_approx(Vector2(13.5,-4.2))))
	check_egg()
	check_spider_lips()
	assert(s.webs.size()==1)
	var net := s.webs[0]
	for height in range(2,6):
		var web := Rush.Web.new(Rect2i(0,0,3,height))
		var radius := minf(1.34,height*.403)
		for i in 8:
			var tip := web.rim(i,web.hub)
			assert(web.area.has_point(Vector2i(tip.floor())))
			assert(absf(web.hub.distance_to(tip)-radius)<.06)
	s.pos = net.hub

	var tick := func(x: float): s.tick(.016,Vector2(x,0),Vector2.RIGHT,false,false,false,false,false)
	tick.call(0.)
	assert(not s.snare)
	assert(net.mother.alert)
	s = Rush.new("Concordia",1,2,false,false,false,{})
	net = s.webs[0]
	tick = func(x: float): s.tick(.016,Vector2(x,0),Vector2.RIGHT,false,false,false,false,false)
	s.pos = Vector2(-7.,-5.+s.HALF.y)
	var feet := net.mother.feet.duplicate()
	for i in 6:
		tick.call(0.)
	var planted := 0
	for i in 8:
		if feet[i]==net.mother.feet[i]:
			planted += 1
	assert(planted==4)
	for i in 115:
		tick.call(0.)
		if s.snare:
			break
	assert(s.snare==net and net.mother.brood.is_empty())
	for i in 12:
		tick.call(1.)
	assert(is_equal_approx(net.effort,.1))
	for i in 9:
		tick.call(-1. if i%2==0 else 1.)
	assert(not s.snare and s.web_grace>s.time)
	assert(net.bundle_offset()==Vector2.ZERO and net.bundle_rotation()==0.)
	s.lightning()
	assert(s.pulse_wait>0.)
	var shot := Rush.new("Concordia",1,2,false,false,false,{})
	var silk := shot.webs[0]
	shot.pos = silk.hub
	shot.aim = Vector2(0,1)
	shot.lightning()
	shot.smash(silk.hub,.45,true)
	shot.world.cells.erase(silk.area.position+Vector2i(0,silk.area.size.y))
	for i in 30:
		shot._web_step(1./60.,0.)
	assert(shot.webs.has(silk) and silk.mother.hp==silk.mother.HP)
	var dig := Rush.new("Concordia",1,2,false,false,false,{})
	dig.pos = Vector2(-1.,-5.+dig.HALF.y)
	var hp := dig.hearts
	var swing_min := 0.
	var swing_max := 0.
	var raised := 0.
	var dragged := false
	var lifted := false
	for i in 240:
		dig.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		if dig.snare and dig.snare.mother.phase==net.mother.Phase.WRAP:
			var offset := dig.snare.bundle_offset()
			var mother = dig.snare.mother
			for j in 8:
				if mother.spread(j)*mother.tow_side>0.:
					assert(mother.feet[j]==mother.land_at[j])
					assert(dig.world.solid(mother.feet[j]-Vector2(0,.05)))
			assert(absf(dig.snare.mother.pos.x-dig.pos.x-offset.x)>.75)
			swing_min = minf(swing_min,offset.x)
			swing_max = maxf(swing_max,offset.x)
			raised = maxf(raised,offset.y)
			assert(dig.snare.effort==0. and dig.pos==dig.snare.mother.caught)
		if dig.snare and dig.snare.mother.phase==net.mother.Phase.RETURN:
			assert(dig.snare.bundle_offset()==Vector2.ZERO)
			if dig.snare.mother.hoist>0.:
				assert(is_equal_approx(dig.pos.x,net.hub.x))
				lifted = true
			else:
				assert(dig.pos.y<-4.2)
				dragged = true
		if dig.snare and dig.snare.mother.brood.size()==5:break
	assert(dragged and lifted)
	assert(swing_min<-.08 and swing_max>.08 and raised>.25)
	assert(dig.snare and dig.snare.mother.brood.size()==5 and dig.hearts==hp)
	assert(dig.events.filter(func(e): return e.kind=="elio_yelp").size()==1)
	for i in 96:
		dig.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
	assert(dig.hearts==hp-.25 and dig.pulse_wait<=0.)
	dig.world.cells.erase(net.area.position+Vector2i.UP)
	dig.tick(.016,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(dig.snare and dig.webs.size()==1)
	var hunt := Rush.new("Concordia",1,2,false,false,false,{})
	var hunter := hunt.webs[0].mother
	hunt.pos = Vector2(-1.5,-2.8)
	assert(hunter.visible(hunt))
	hunt.pos = Vector2(-6.,-4.34)
	assert(hunter.visible(hunt))
	hunt.world.cells.erase(Vector2i(-3,-6))
	assert(hunter.visible(hunt) and not hunter.can_return(hunt,hunt.pos.x))
	hunt.world.cells[Vector2i(-3,-6)] = hunt.world.STONE
	var swing := 0.
	for i in 115:
		hunt.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		swing = maxf(swing,absf(hunter.sway))
	assert(swing>.25 and hunt.snare)
	for distance in [1.5,4.0,8.0]:
		var strike := Rush.new("Concordia",1,2,false,false,false,{})
		var attacker := strike.webs[0].mother
		strike.pos = Vector2(attacker.home.x-distance,-5.+strike.HALF.y)
		for frame in 46:
			strike.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
			if frame==0:
				assert(attacker.phase==attacker.Phase.CROUCH)
				assert(is_equal_approx(attacker.target.distance_to(attacker.home),distance))
			if frame==14:
				assert(attacker.phase==attacker.Phase.LEAP)
				assert(is_equal_approx(attacker.flight,maxf(.185,distance/18.5)))
			if strike.snare:
				break
		assert(strike.snare)
		assert(absf(attacker.pos.x-strike.pos.x)>=attacker.GRIP_GAP-.001)
	var dodge := Rush.new("Concordia",1,2,false,false,false,{})
	dodge.pos = Vector2(-1.,-5.+dodge.HALF.y)
	var widow := dodge.webs[0].mother
	for i in 10:
		dodge.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(widow.crouch>.85 and widow.feet[0].distance_to(widow.feet[7])<1.1)
	dodge.aim = Vector2.RIGHT
	dodge.lightning()
	assert(widow.phase==widow.Phase.PUSH and widow.hp==3)
	var footholds := widow.feet.duplicate()
	for i in 36:
		dodge.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		if i<4:
			assert(widow.feet==footholds and widow.phase==widow.Phase.PUSH)
	assert(widow.on_route and absf(widow.angle)>3.13 and not dodge.snare)
	var perch := widow.pos
	widow.hurt(dodge,1)
	for i in 40:
		dodge.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		assert(not dodge.snare and not dodge.world.blocked(widow.pos,widow.BODY))
	assert(widow.pos.x>perch.x+4. and is_equal_approx(widow.pos.y,widow.home.y))
	var combat := Rush.new("Concordia",1,2,false,false,false,{})
	combat.pos = Vector2(-1.,-5.+combat.HALF.y)
	combat.aim = Vector2.RIGHT
	for i in 4:
		combat.pulse_wait = 0.
		combat.lightning()
		assert(combat.webs[0].mother.hp==3-i)
	var remains := combat.webs[0].mother
	assert(remains.body_offset(combat.time+.04).x>.15)
	for i in 185:
		combat._web_step(1./60.,0.)
	assert(remains.curl==1. and remains.brood.size()==5)
	var hearts := func(): return combat.loot.filter(func(g): return g.kind==remains.HEART).size()
	combat.pulse_wait = 0.
	combat.aim = combat.pos.direction_to(remains.brood[2])
	combat.lightning()
	assert(hearts.call()==1)
	combat.smash(remains.pos,1.3,true)
	assert(hearts.call()==5)
	var leftover := remains.shell_scale
	assert(leftover<1. and leftover>remains.SHELL_HEIGHT)
	for i in 280:
		combat._web_step(1./60.,0.)
	assert(combat.webs[0].mother==remains and remains.brood.is_empty() and remains.charred==1.)
	assert(hearts.call()==5 and remains.shell_scale==leftover)
	var survivors := Rush.new("Concordia",1,2,false,false,false,{})
	var nest := survivors.webs[0]
	nest.mother.pos.y = nest.mother.roof-.6
	nest.mother.angle = PI
	survivors.smash(nest.hub,2.4,true)
	for i in 455:
		survivors._web_step(1./60.,0.)
		if i==205:
			assert(survivors.webs.has(nest) and nest.mother.brood.size()==5)
			assert(nest.mother.pos.y<nest.mother.home.y)
	assert(nest.mother.brood.is_empty() and nest.mother.feast_done)
	assert(is_equal_approx(nest.mother.shell_scale,nest.mother.SHELL_HEIGHT))
	var miss := Rush.new("Concordia",1,2,false,false,false,{})
	miss.pos = combat.pos
	for i in 8:
		miss.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(miss.webs[0].mother.phase==net.mother.Phase.CROUCH)
	miss.pos.x -= 2.
	for i in 22:
		miss.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(not miss.snare and miss.webs[0].mother.phase==net.mother.Phase.REST)
	for shift in [-1.2,1.2]:
		var step := Rush.new("Concordia",1,2,false,false,false,{})
		var pursuer := step.webs[0].mother
		step.pos = combat.pos
		var ran := false
		for i in 55:
			if i==15:
				step.pos.x += shift
			step.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
			ran = ran or pursuer.phase==pursuer.Phase.FOLLOW_UP
			if step.snare:
				break
		assert(step.snare and (shift>0. or ran))
	# With a rock face on the left and open space on the right, the
	# patrol uses one wall, the ceiling and one spun vertical line.
	var patrol := Rush.new("Concordia",1,2,false,false,false,{})
	var spider := patrol.webs[0].mother
	for y in range(-5,-1):
		patrol.world.cells[Vector2i(0,y)] = patrol.world.STONE
	patrol.pos = Vector2(-4.,-4.34)
	assert(not spider.visible(patrol))
	var climbed := false
	var inverted := false
	for i in 210:
		patrol.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		assert(not patrol.world.blocked(spider.pos,spider.BODY))
		if absf(spider.angle+PI*.5)<.01:
			climbed = true
		if absf(spider.angle)>3.13:
			inverted = true
			break
	assert(climbed and inverted and spider.thread==[false,true])
	patrol.pos = Vector2(2.5,-4.34)
	for dx in [-1.,0.,1.]:
		var probe := preload("res://arcade/concordia/widow.gd").new(net.area)
		probe.pos = Vector2(2.5,probe.roof-probe.OFFSET)
		probe.angle = PI
		probe.target = Vector2(2.5+dx,probe.home.y)
		probe.push_off(probe.Phase.LEAP)
		probe.step(patrol,net,probe.PUSH_TIME+.001,0.)
		assert(probe.phase==probe.Phase.LEAP)
		var heading := Vector2(probe.facing,0).rotated(probe.angle)
		assert(heading.dot(probe.start.direction_to(probe.target))>.99)
	var planted_frames := 0
	var compressed := 0.
	var last_lift := 0.
	var launched := false
	var trailing := false
	var reaching := false
	for i in 80:
		patrol.tick(1./120.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		if spider.phase==spider.Phase.PUSH:
			if planted_frames==0:
				compressed = spider.lift
			assert(spider.feet==spider.takeoff and spider.pos==spider.start)
			if planted_frames>=4:
				assert(spider.lift-last_lift>.025)
			last_lift = spider.lift
			planted_frames += 1
		if spider.phase==spider.Phase.LEAP and not launched:
			assert(spider.age>0. and spider.pos!=spider.start)
			assert(spider.lift>compressed+.3)
			launched = true
		if spider.phase==spider.Phase.LEAP and spider.sweep>.95:
			trailing = true
			for toe in spider.feet:
				assert((toe-spider.pos).rotated(-spider.angle).x*spider.facing<0.)
		if spider.phase==spider.Phase.LEAP and spider.grasp>.95:
			for j in 8:
				if spider.spread(j)*spider.facing>0.:
					assert((spider.feet[j]-spider.pos).rotated(-spider.angle).x*spider.facing>.3)
			reaching = true
		if patrol.snare:break
	assert(launched and planted_frames>=7 and trailing and reaching and spider.bite>.9)
	assert(patrol.snare and spider.phase==spider.Phase.WRAP)
	assert(absf(spider.pos.x-patrol.pos.x)>=.81)
	for i in 8:
		patrol.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(patrol.snare and absf(spider.angle)<.05)
	const Botany = preload("res://arcade/concordia/botany.gd")
	for plant in Botany.SPECIES:
		assert(plant in w.wetland.values())
	assert(not w.marsh_grass.is_empty())
	for item in s.loot:
		assert(not w.cells.has(Vector2i(item.p.floor())))
	for shaft in Mine.SHAFTS:
		for y in range(shaft.y,shaft.z):
			var cell := Vector2i(shaft.x,y)
			assert(w.rung(cell) and not w.cells.has(cell))
	for path in [Vector3i(-16,16,-5),Vector3i(-18,20,-10),Vector3i(-10,19,-15)]:
		for x in range(path.x,path.y):
			assert(not w.blocked(Vector2(x+.5,path.z+s.HALF.y+.01),s.HALF))
			assert(w.cells.has(Vector2i(x,path.z-1)) or w.rung(Vector2i(x,path.z-1)))
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Concordia")
	editor.draft_directory = OS.get_environment("TMPDIR").path_join("test-concordia-"+str(Time.get_ticks_usec()))
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	assert(editor.palette.get_child_count()==4)
	editor.tool = editor.NO_SILK_EGG
	editor._paint(Vector2i(14,-4),true)
	editor._finish_stroke()
	assert(editor.world.silk_eggs.is_empty())
	editor.tool = editor.SILK_EGG
	editor._paint(Vector2i(11,-2),true)
	editor._finish_stroke()
	assert(editor.world.silk_eggs.is_empty())
	editor._paint(Vector2i(13,-3),true)
	editor._finish_stroke()
	var site := Vector2i(2,-4)
	editor.tool = editor.NO_WEB
	editor._paint(site,true)
	editor._finish_stroke()
	editor._save()
	editor._load_planet(editor.index)
	assert(editor.world.webs.is_empty())
	assert(editor.world.silk_eggs.keys()==[Vector2i(13,-3)])
	editor.tool = editor.WEB
	editor._paint(site,true)
	editor._finish_stroke()
	assert(editor.world.webs.size()==1)
	editor._select_section(editor.PLANTS_SECTION)
	assert(editor.palette.get_child_count()==10)
	editor.palette.get_child(8).pressed.emit()
	var at := Vector2(32.75,0.)
	editor._paint(Vector2i(32,0),true,at)
	editor._finish_stroke()
	var rung := Vector2i(6,-5)
	assert(not editor.world.rung(rung))
	editor.tool = editor.LADDER
	editor._paint(rung,true)
	editor._finish_stroke()
	editor._save()
	editor._load_planet(editor.index)
	assert(editor.world.wetland[at]==Botany.SPECIES[5])
	assert(editor.world.rung(rung))
	editor.tool = editor.NO_LADDER
	editor._paint(rung,true)
	editor._finish_stroke()
	editor._save()
	editor._load_planet(editor.index)
	assert(not editor.world.rung(rung))
	assert(editor.world.wetland[at]==Botany.SPECIES[5])
	editor.free()
	var game = load("res://arcade/concordia_sandbox.tscn").instantiate()
	root.add_child(game)
	assert(game.destination=="Concordia" and game.terrain._continuous_core)
	assert(game.silk._threads[Vector2i(-5,-1)].visible)
	game.s.world.cells.erase(Vector2i(-5,-1))
	game.silk.refresh(game.s.world)
	assert(not game.silk._threads[Vector2i(-5,-1)].visible)
	game.free()
	print("Concordia OK")
	quit()

func check_egg() -> void:
	var s := Rush.new("Concordia",1,2,false,false,false,{})
	var egg := s.silk_eggs[0]
	assert(s.world.rooted(Vector2i(14,-2)))
	s.pos = Vector2(12.,-4.34)
	for i in 3:
		s.aim = s.pos.direction_to(egg.pos)
		s.pulse_wait = 0.
		s.lightning()
		assert(s.endpoint.is_equal_approx(egg.pos))
		assert(egg.hp==2-i)
		if i<2:
			var start := egg.pos
			for j in 18:
				egg.step(s,1./60.)
			assert(egg.pos.distance_to(start)>.05 and egg.spiders.is_empty())
	assert(not s.world.rooted(Vector2i(14,-2)))
	assert(egg.spiders.size()==20 and s.loot.back().kind=="spider_slime")
	s.pos = egg.pos
	var life := s.hearts
	for i in 27:
		s.time += 1./60.
		egg.step(s,1./60.)
	assert(s.hearts==life-1. and egg.gas_hit)
	assert(egg.spiders.any(func(b): return not b.jumping))
	for i in 60:
		s.time += 1./60.
		egg.step(s,1./60.)
	s.spider_safe = 0.
	life = s.hearts
	for bug in egg.spiders:
		bug.center = s.pos
	egg.step(s,.001)
	assert(s.hearts==life-.125)
	s.smash(s.pos,1.,true)
	assert(egg.spiders.all(func(b): return b.dead))

func check_spider_lips() -> void:
	var s := Rush.new("Concordia",1,2,false,false,false,{})
	s.pos = Vector2(11.5,-4.35)
	for x in [11.08,11.93]:
		var bug := Rush.SilkEgg.Spider.new(Vector2(x,.6),0)
		bug.velocity = Vector2(0,-1)
		for j in 30:
			bug.move(s,1./60.)
			assert(not s.world.blocked(bug.center,bug.HALF))
		assert(bug.center.y < -1.)
	var egg := s.silk_eggs[0]
	s.pos = Vector2(14.5,-4.34)
	s.tick(1./60.,Vector2.ZERO,s.pos.direction_to(egg.pos),false,false,true,false,false)
	assert(egg.hp==2 and s.charge>0. and s.endpoint.distance_to(egg.pos)<.02)
