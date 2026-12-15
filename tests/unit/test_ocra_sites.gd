extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const STEP := 1./60.

func test_landing_pad_protects_the_feet_and_keeps_the_ladder_open() -> void:
	for planet in Map.SITES:
		var s := Rush.new(planet)
		var grid := s.world
		var shaft := floori(Map.SHAFT)
		var pad: Array[Vector2i] = []
		for side in [-1,1]:
			for distance in range(1,4):
				pad.append(Vector2i(shaft+side*distance,-1))
			var edge := Vector2i(shaft+side*4,-1)
			assert_int(grid.cells[edge]).is_equal(Map.DIRT)
			s.shatter(Vector2(edge)+Vector2(.5,.5),.6)
			assert_bool(grid.cells.has(edge)).is_false()
		for cell in pad:
			var center := Vector2(cell)+Vector2(.5,.5)
			assert_int(grid.cells[cell]).is_equal(Map.LANDING_PAD)
			s.shatter(center-Vector2(0,1),.6)
			assert_bool(grid.solid(center-Vector2(0,1))).is_false()
		var dug := s.dug
		var prizes := s.loot.size()
		s.levels.ray = 4
		for cell in pad:
			var center := Vector2(cell)+Vector2(.5,.5)
			for direction in [Vector2(0,1),Vector2(0,-1)]:
				s.pos = center-direction*1.3
				for tool in [Map.Tool.RAY,Map.Tool.DASH,Map.Tool.BOMB]:
					s.shatter(center,.6,Vector2.ZERO if tool==Map.Tool.BOMB else direction,tool)
			assert_bool(grid.solid(center)).is_true()
			assert_bool(grid.wear.has(cell)).is_false()
		assert_int(s.dug).is_equal(dug)
		assert_int(s.loot.size()).is_equal(prizes)
		assert_str(s.rock_hint).contains("Base di atterraggio")
		s.pos = Rush.START
		for direction in [-1,1]:
			for i in 96:
				s.tick(STEP,Vector2(0,direction),Vector2.ZERO,false,false,false,false,false)
			if direction<0:
				assert_float(s.pos.y).is_less(-3.)
		assert_bool(s.at_ladder_top() and s.dock()).is_true()

func test_three_different_wild_sites() -> void:
	var habitats := {}
	var basins := {}
	for planet in Map.SITES:
		var s := Rush.new(planet)
		var grid := s.world
		assert_int(s.enemies.size()).is_greater_equal(58)
		if planet=="Nox":
			assert_int(grid.pools.filter(func(pool): return pool.size.y>10.).size()).is_greater_equal(7)
		if planet=="Viridia":
			assert_int(grid.gas_zones.size()).is_greater_equal(12)
		assert_int(grid.pool_kinds.count(1)+grid.pool_kinds.count(2)).is_greater_equal(10)
		assert_int(s.friends.size()).is_equal(3)
		assert_bool(s.friends[1].kind=="sporello").is_equal(planet=="Viridia")
		for f in s.friends:
			assert_float(s.pos.distance_to(f.p)).is_greater(11.)
			assert_bool(f.get("seen",true)).is_false()
			assert_bool(habitats.has(f.p)).is_false()
			habitats[f.p] = true
		for pool in grid.pools:
			basins[pool] = true
		for e in s.enemies:
			assert_float(s.pos.distance_to(e.p)).is_greater(7.)
			assert_bool(grid.blocked(e.p,Rush.Blobs.HALF[e.kind])).is_false()
		for unit: Dictionary in s.friends+s.loot:
			assert_bool(grid.solid(unit.p)).is_false()
		for zone: Rect2 in grid.falls+grid.pools+grid.gas_zones:
			for x in range(floori(zone.position.x),ceili(zone.end.x)):
				for y in range(floori(zone.position.y),ceili(zone.end.y)):
					assert_bool(grid.cells.has(Vector2i(x,y))).is_false()
		var rev := grid.liquid.revision
		for i in 50:
			grid.liquid.step(STEP)
		assert_int(grid.liquid.revision).is_equal(rev)
	assert_int(basins.size()).is_greater(35)

func test_chase_requires_sight_and_ends_even_if_the_player_stops() -> void:
	var s := Rush.new()
	var f := s.friends[0]
	s.pos = f.p-Vector2(3.,0.)
	var wall := Vector2i((f.p-Vector2(1.5,0)).floor())
	s.world.cells[wall] = Map.CORE
	s.update_friends(STEP)
	assert_bool(f.get("seen",false)).is_false()
	s.world.cells.erase(wall)
	var start: Vector2 = f.p
	for i in 100:
		s.update_friends(STEP)
	assert_bool(f.get("seen",false)).is_true()
	assert_float(f.p.x-start.x).is_greater(4.)
	assert_bool(s.joined.has(f.kind)).is_false()
	s.pos = f.p
	s.update_friends(STEP)
	assert_bool(s.transporting(f.kind)).is_true()
	assert_int(s.events.filter(func(e): return e.kind=="chase").size()).is_equal(1)

func test_gates_keep_their_seal_until_the_right_visit() -> void:
	for planet in Map.SITES:
		var s := Rush.new(planet)
		var grid := s.world
		var seal := 0
		for i in 2:
			var gate: Vector2i = grid.gates[i]
			var center := Vector2(gate)+Vector2(.5,1.)
			s.pos = center+Vector2(-1. if i==0 else 1.,0.)
			for tool in [Map.Tool.RAY,Map.Tool.BOMB,Map.Tool.DASH]:
				s.shatter(center,3.,s.pos.direction_to(center),tool)
			assert_bool(grid.cells.has(gate)).is_true()
			if grid.cells[gate]!=Map.COMPACT:
				seal = i
		var key := "sporello" if planet=="Viridia" else "luccivola"
		var cell: Vector2i = grid.gates[seal]
		s.pos = Vector2(cell)+Vector2(-.5 if seal==0 else 1.5,1.)
		s.update_friends(STEP)
		assert_bool(grid.cells.has(cell)).is_true()
		assert_int(s.near_gate).is_equal(seal)
		s.pos = Rush.START
		s.joined[key] = 0
		s.lumen = Rush.STUDY_COST
		assert_bool(s.dock()).is_true()
		assert_bool(s.study(key)).is_true()
		assert_bool(s.toggle_companion(key)).is_true()
		s.pos = Vector2(cell)+Vector2(-.5 if seal==0 else 1.5,1.)
		assert_vector(s.gate_target()).is_equal(Vector2(cell)+Vector2(.5,1.))
		s.update_friends(STEP)
		assert_bool(grid.cells.has(cell)).is_false()
		assert_bool(grid.cells.has(cell+Vector2i.DOWN)).is_false()
		s.pos = Rush.START
		assert_bool(s.toggle_companion(key)).is_true()
		s.update_friends(STEP)
		assert_bool(s.lake_open()).is_true()

func test_a_blast_on_the_roof_reveals_a_side_entrance_but_cannot_breach_the_lake() -> void:
	for planet in Map.SITES:
		var s := Rush.new(planet)
		var lake := s.world.site.lake
		var shell := lake.grow(1)
		s.shatter(Vector2(lake.get_center().x,lake.end.y+.5),9.)
		for x in range(shell.position.x,shell.end.x):
			for y in range(shell.position.y,shell.end.y):
				var cell := Vector2i(x,y)
				if not lake.has_point(cell):
					assert_bool(s.world.cells.has(cell)).is_true()
		assert_bool(s.lake_open()).is_false()
		assert_bool(s.known_gates.is_empty()).is_false()
		assert_bool(s.signals().has(s.friends[2])).is_false()

func test_spore_filter_opens_both_passages_and_sporello_only_filters_natural_clouds() -> void:
	var s := Rush.new("Viridia")
	s.lumen = s.price("filter")
	assert_bool(s.upgrade("filter")).is_true()
	for i in 2:
		var cell: Vector2i = s.world.gates[i]
		s.pos = Vector2(cell)+Vector2(-.5 if i==0 else 1.5,1.)
		s.update_friends(STEP)
		assert_bool(s.world.cells.has(cell)).is_false()
	s.pos = s.world.gas_zones[0].get_center()
	s.update_suit(STEP)
	assert_float(s.stain).is_greater(0.)
	var before := s.stain
	s.squad.append("sporello")
	s.update_suit(STEP)
	assert_float(s.stain).is_equal(before)
	s.pos = s.world.pools[s.world.pool_kinds.find(1)].get_center()
	s.update_suit(STEP)
	assert_float(s.stain).is_greater(before)

func test_oxygen_follows_helmet_and_only_costs_hearts_when_empty() -> void:
	var s := Rush.new("Nox")
	s.enemies.clear()
	var water: Rect2 = s.world.pools[0]
	s.pos = Vector2(water.get_center().x,water.end.y-.15)
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_bool(s.swimming).is_true()
	assert_float(s.get("oxygen")).is_equal(1.)
	s.pos = water.get_center()
	for i in 60:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_float(s.get("oxygen")).is_between(.85,.96)
	for i in 60*11-1:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_int(s.hearts).is_equal(3)
	assert_int(s.events.filter(func(e): return e.kind=="low_air").size()).is_equal(1)
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_int(s.hearts).is_equal(2)
	for i in 181:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_int(s.hearts).is_equal(1)
	s.pos = s.world.falls[0].get_center()
	for i in 90:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_float(s.get("oxygen")).is_equal(1.)
	assert_int(s.hearts).is_equal(1)
