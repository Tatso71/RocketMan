extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Plant = Rush.Hazard.Bloom
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://spore-test-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	for i in 3:
		editor.palette.get_child(5+i).pressed.emit()
		editor._paint(Vector2i(-24+3*i,-13),true)
		editor._finish_stroke()
	var patch := Design.build_patch(editor.base,editor.world)
	var s := Rush.new("Duna",1,2,false,false,false,patch)
	s.enemies.clear()
	s.friends.clear()
	var flowers := s.hazards.filter(func(h): return h.bloom!=null)
	check(flowers.size()==3,"Round trip")
	if flowers.size()!=3:
		quit(1)
		return
	flowers.sort_custom(func(a,b): return a.origin.x<b.origin.x)
	for i in 3:
		var plant: Plant = flowers[i].bloom
		check(plant.points.size()==10+i*5,"Correct size")
		check(not Design.native_allowed(Rush.new("Ocra").world,flowers[i].kind),"Duna only")
		plant.step(s,.016)
		check(plant.airborne.is_empty(),"Dormant")
	editor._erase_hazard(Vector2(-20.5,-12.),false)
	check(editor.world.hazard_positions.get(Plant.MEDIUM,[]).is_empty(),"Erase")
	var small: Plant = flowers[0].bloom
	var medium: Plant = flowers[1].bloom
	var large: Plant = flowers[2].bloom
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	s.aim = Vector2.RIGHT
	s.lightning()
	var first := small.airborne.size()
	check(first in range(2,6) and medium.airborne.is_empty(),"Ray releases 2–5 from nearest")
	s.smash(medium.center,.6,true)
	check(medium.airborne.size()==15 and large.airborne.is_empty(),"Blast releases full crown")
	var schedule := medium.timers.duplicate()
	schedule.sort()
	check(schedule[0]>=20. and schedule[-1]<21.1,"Individual 20s regrowth")
	for i in range(1,15):
		check(schedule[i]-schedule[i-1]>.04,"Staggered bloom")
	var pop := Plant.new(medium.base,15)
	pop.timers[0] = Plant.POP_TIME*.48
	check(pop.bloom_scale(0)>1.3 and pop.bloom_scale(1)==1.,"Pop overshoots then settles")
	var support: Vector2i = flowers[1].support
	s.world.cells[support] = s.world.STONE
	s.shatter(medium.center,1.8)
	check(s.world.rooted(support) and s.world.solid(medium.base-Vector2(0,.1)),"Rooted block withstands bomb")
	medium.step(s,.1)
	var angle := medium.tilt()
	medium.step(s,.2)
	check(angle*medium.tilt()<0.,"Shake both directions")
	for i in 100:
		medium.step(s,1./60.)
	check(is_zero_approx(medium.tilt()) and medium.rooted,"Back upright")
	s.enemies.append({"p":large.center})
	large.step(s,.016)
	var touched := large.airborne.size()
	check(touched in range(2,6),"Creature")
	large.step(s,.016)
	check(large.airborne.size()==touched,"One release per contact")
	var enemy: Dictionary = s.enemies.pop_back()
	large.step(s,.016)
	s.enemies.append(enemy)
	large.step(s,.016)
	check(large.airborne.size()-touched in range(2,6),"New contact")
	s.enemies.clear()
	s.pos = small.center
	small.airborne[0].p = s.pos
	for i in range(1,first):
		small.airborne[i].p = Vector2(-19.5,-12.)
	small.step(s,.016)
	check(s.hearts==2.875 and small.airborne.size()==first-1,"One eighth")
	s.pos = Vector2(-30.,-12.)
	for i in 240:
		small.step(s,1./60.)
	small.release(Vector2.RIGHT)
	var second := small.airborne.size()-first+1
	check(second in range(2,6),"Second batch")
	for i in 985:
		small.step(s,1./60.)
	check(small.timers.count(0.)==10-second,"Only first batch regrown after stagger")
	for i in 241:
		small.step(s,1./60.)
	check(small.timers.count(0.)==10,"Full regrowth")
	check(small.airborne.size()==first+second-1,"Old seeds remain aloft")
	for seed in small.airborne:
		check(not s.world.solid(seed.p),"Stay out of rocks")
	s.time = 12.
	var wind := Plant.new(medium.base,15)
	s.sandstorm.jets.clear()
	wind.step(s,.016)
	check(wind.airborne.is_empty(),"Shelter")
	s.sandstorm.jets.append(Plant.Storm.Jet.new(Vector2i(-22,-13),Vector3i(1,5,2)))
	s.sandstorm.step(s,.016)
	for i in 10:
		wind.step(s,.016)
	check(wind.airborne.size() in range(2,6),"One release per gust")
	var gas_test := Plant.new(medium.base,15)
	s.time = 0.
	gas_test.release(Vector2.RIGHT)
	var launched := gas_test.airborne.size()
	var source := gas_test.center
	var slot := gas_test.timers.find(Array(gas_test.timers).max())
	var initial_timer := gas_test.timers[slot]
	s._land_capsule({"mode":Rush.GAS,"p":source})
	gas_test.step(s,.016)
	check(gas_test.airborne.size()==launched,"No default gas")
	s.death_spore_gas = 2
	gas_test.step(s,.016)
	check(gas_test.airborne.size()==launched,"Wrong gas")
	s.death_spore_gas = 1
	var cloud = s.gas_bursts.back()
	cloud.radius = 3.
	gas_test.airborne[0].p = source+Vector2(4.,0.)
	gas_test.airborne[1].p = source+Vector2(2.,0.)
	var wall := Vector2i(source.floor())+Vector2i.RIGHT
	s.world.cells[wall] = s.world.STONE
	gas_test.step(s,.016)
	check(gas_test.airborne.size()==2,"Rock and distance shield seeds")
	s.world.cells.erase(wall)
	gas_test.step(s,.016)
	check(gas_test.airborne.size()==1,"Exposed seed cleared")
	check(is_equal_approx(gas_test.timers[slot],initial_timer-.064),"Gas leaves regrowth timer unchanged")
	s.pos = source
	var hearts := s.hearts
	gas_test.release(Vector2.RIGHT)
	gas_test.step(s,.016)
	check(gas_test.airborne.size()==1 and s.hearts==hearts,"Gas clears newly released spores before damage")
	check(gas_test.rooted and gas_test.timers.has(0.) and gas_test.timers.count(0.)>=5,"Attached seeds survive")
	cloud.age = Rush.GasBurst.LIFETIME
	s.pos = Vector2(-30.,-12.)
	gas_test.release(Vector2.RIGHT)
	gas_test.step(s,.016)
	check(gas_test.airborne.size()>1,"Expired gas")
	s.loot.clear()
	s.gas_bursts.clear()
	s.death_spore_gas = 1
	var attached := large.timers.count(0.)
	s._land_capsule({"mode":Rush.GAS,"p":large.center})
	check(large.dead and not large.ready() and flowers[2].gone and not s.world.rooted(flowers[2].support),"Gas kills and unroots")
	check(s.loot.size()==attached,"One gem per attached spore")
	for n in 21:
		var colors := large.gem_colors(n)
		check(colors.size()==n and absf(colors.count("blue")-.5*n)<=.5 and absf(colors.count("red")-.25*n)<=.5 and absf(colors.count("violet")-.25*n)<=.5,"Gem ratio %d"%n)
	flowers[2].step(s,.4)
	check(is_equal_approx(large.death_age,.4),"Wilt continues after unrooting")
	s._land_capsule({"mode":Rush.GAS,"p":large.center})
	check(s.loot.size()==attached,"Cannot harvest twice")
	s._land_capsule({"mode":Rush.GAS+1,"p":small.center})
	check(not small.dead and small.shake>0. and not small.ready(),"Wrong gas shakes and empties flower")
	s._land_capsule({"mode":Rush.GAS,"p":medium.center})
	check(medium.dead and not s.world.rooted(support),"Black flower releases support")
	s.shatter(medium.center,1.8)
	check(not s.world.cells.has(support),"Former support can be excavated")
	editor.queue_free()
	await process_frame
	print("Spora di morte: ",failures," failures")
	quit(1 if failures else 0)
