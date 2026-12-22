extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		for h in s.hazards:
			h.step(s,STEP)

func test_mushroom_puffs_once_then_rests_and_uses_suit_filter() -> void:
	var s := Rush.new("Nox")
	s.pos = Vector2(17.5,-14.4)
	s.levels.filter = 3
	advance(s,39)
	assert_bool(s.hazards[0].warning()).is_true()
	assert_float(s.stain).is_equal(0.)
	advance(s,8)
	assert_str(s.stain_source).is_equal("spores")
	assert_float(s.stain).is_between(.29,.39)
	var first := s.stain
	advance(s,155)
	assert_float(s.stain).is_equal(first)
	advance(s,80)
	assert_float(s.stain).is_greater(first)
	assert_float(s.hearts).is_equal(3.)

func test_avoid_spores_by_retreating_taking_cover_or_bringing_sporello() -> void:
	for choice in ["leave","cover","pet","uproot"]:
		var s := Rush.new("Nox")
		s.pos = Vector2(17.5,-14.4)
		advance(s,30)
		match choice:
			"leave": s.pos.x -= 2.
			"cover":
				s.pos = Vector2(16.8,-13.68)
				s.world.cells[Vector2i(17,-14)] = Rush.Burrow.BLUE_CUBE
			"pet": s.squad.append("sporello")
			"uproot": s.world.cells.erase(Vector2i(17,-16))
		advance(s,20)
		assert_float(s.stain).is_equal(0.)
		if choice=="uproot":
			assert_bool(s.hazards[0].gone).is_true()

func test_only_prepared_violet_gas_in_reach_calms_the_fungus() -> void:
	for color in [1,2]:
		var s := Rush.new("Nox")
		s.pos = Vector2(17.5,-14.4)
		advance(s,30)
		s.gas_bursts.append(Rush.GasBurst.new(s.pos,color,2.))
		advance(s,22)
		assert_bool(s.stain>0.).is_equal(color==1)
		s.gas_bursts.clear()
		advance(s,120)
		assert_bool(s.hazards[0].warning()).is_false()

func test_two_spikes_warn_then_hit_once_and_allow_swimming_above() -> void:
	var s := Rush.new("Abisso")
	s.pos = Vector2(-12.,-18.33)
	advance(s,54)
	assert_int(s.hazards.size()).is_equal(2)
	for h in s.hazards:
		assert_bool(h.warning()).is_true()
	assert_float(s.hearts).is_equal(3.)
	advance(s,20)
	assert_float(s.hearts).is_equal(2.5)
	s.invulnerable = 0.
	s.pos.y = -16.9
	advance(s,165)
	assert_float(s.hearts).is_equal(2.5)

func test_spikes_do_not_hit_through_rock_and_detach_with_the_floor() -> void:
	var s := Rush.new("Abisso")
	s.pos = Vector2(-12.5,-18.3)
	advance(s,55)
	s.world.cells.erase(Vector2i(-13,-20))
	s.world.cells[Vector2i(-12,-19)] = Rush.Burrow.BLUE_CUBE
	advance(s,20)
	assert_bool(s.hazards[0].gone).is_true()
	assert_bool(s.hazards[1].hidden).is_true()
	assert_float(s.hearts).is_equal(3.)

func test_last_half_heart_records_the_hazard_that_struck() -> void:
	for planet in ["Ferrum","Abisso"]:
		var s := Rush.new(planet)
		s.hearts = .5
		if planet=="Ferrum":
			s.pos = Vector2(17.5,-4.+Rush.HALF.y)
		else:
			s.pos = Vector2(-12.,-18.33)
		advance(s,95)
		assert_float(s.hearts).is_equal(0.)
		assert_float(s.last_hearts).is_equal(.5)
		assert_str(s.death_cause).contains("cristallo baionetta" if planet=="Ferrum" else "spuntoni")

func test_wall_between_gas_bomb_and_fungus_preserves_the_puff() -> void:
	var s := Rush.new("Nox")
	s.pos = Vector2(17.5,-14.4)
	s.world.cells[Vector2i(16,-15)] = Rush.Burrow.BLUE_CUBE
	s.gas_bursts.append(Rush.GasBurst.new(Vector2(15.5,-14.4),2,3.))
	advance(s,50)
	assert_str(s.stain_source).is_equal("spores")

func test_violet_cloud_then_three_seconds_of_rest_then_full_warning() -> void:
	var s := Rush.new("Nox")
	s.pos = Vector2(17.5,-14.4)
	advance(s,33)
	s._land_capsule({"mode":Rush.GAS+1,"p":s.pos})
	for i in 415:
		s.update_bombs(STEP)
		advance(s,1)
	assert_int(s.gas_bursts.size()).is_zero()
	assert_bool(s.hazards[0].warning()).is_false()
	advance(s,41)
	assert_bool(s.hazards[0].warning()).is_true()
	assert_float(s.stain).is_equal(0.)
	advance(s,12)
	assert_str(s.stain_source).is_equal("spores")

func test_quartz_wave_starts_on_approach_side_and_costs_one_heart() -> void:
	for left in [true,false]:
		var s := Rush.new()
		var first = s.hazards[0 if left else 2]
		var last = s.hazards[2 if left else 0]
		s.pos = Vector2(15.5 if left else 21.5,-4.+Rush.HALF.y)
		assert_bool(s.world.blocked(s.pos,s.HALF)).is_false()
		advance(s,10)
		assert_bool(first.warning()).is_true()
		assert_bool(last.warning()).is_false()
		s.pos.x = first.origin.x
		advance(s,39)
		assert_float(s.hearts).is_equal(3.)
		advance(s,12)
		assert_float(first.extension()).is_greater(.9)
		assert_float(last.extension()).is_zero()
		assert_float(s.hearts).is_equal(2.)
		s.pos.x = last.origin.x
		advance(s,33)
		assert_float(last.extension()).is_greater(.9)
		assert_float(s.hearts).is_equal(2.)
		advance(s,50)
		assert_float(last.extension()).is_zero()
		assert_int(s.events.filter(func(a): return a.kind=="quartz").size()).is_equal(1)

func test_quartz_gap_cover_and_flight_allow_safe_crossing() -> void:
	for choice in ["dig","cover","fly"]:
		var s := Rush.new()
		var middle = s.hazards[1]
		s.pos = Vector2(18.5,-4.+Rush.HALF.y)
		advance(s,35)
		match choice:
			"dig": s.world.cells.erase(middle.support)
			"cover":
				s.world.place_cube(Vector2i(18,-4))
				s.pos.y += 1.
			"fly": s.pos.y += 1.2
		assert_bool(s.world.blocked(s.pos,s.HALF)).is_false()
		advance(s,58)
		assert_bool(middle.gone).is_equal(choice=="dig")
		assert_bool(middle.hidden).is_equal(choice=="cover")
		assert_float(s.hazards[2].extension()).is_greater(.9)
		assert_float(s.hearts).is_equal(3.)

func test_quartz_can_end_a_trip_but_never_hits_through_the_roof() -> void:
	var s := Rush.new()
	s.pos = Vector2(17.5,Rush.HALF.y)
	advance(s,95)
	assert_bool(s.events.any(func(a): return a.kind=="quartz")).is_false()
	s.pos.y -= 4.
	s.hearts = 1.
	advance(s,65)
	assert_float(s.hearts).is_zero()
	assert_str(s.death_cause).contains("cristallo baionetta")

func test_quartz_support_survives_nine_pulses_then_releases_the_spike() -> void:
	for level in [1,4]:
		var s := Rush.new()
		s.levels.ray = level
		s.enemies.clear()
		var h = s.hazards[1]
		s.pos = h.origin+Vector2(0,1.3)
		s.aim = Vector2(0,-1)
		for i in 9:
			s.pulse_wait = 0.
			s.lightning()
		advance(s,40)
		assert_bool(h.warning()).is_true()
		assert_str(s.rock_hint).contains("1/10")
		assert_int(s.world.wear[h.support]).is_equal(9)
		s.pulse_wait = 0.
		s.lightning()
		advance(s,1)
		assert_bool(h.gone).is_true()
		assert_bool(s.world.cells.has(h.support)).is_false()
		s.world.place_cube(h.support)
		assert_int(s.world.required_hits(h.support,Rush.Burrow.Tool.RAY,1)).is_equal(1)

func test_quartz_support_resists_dash_and_counts_bomb_once() -> void:
	var s := Rush.new()
	var cell: Vector2i = s.hazards[0].support
	var p := Vector2(cell)+Vector2(.5,.5)
	s.shatter(p,.6,Vector2.ZERO,Rush.Burrow.Tool.DASH)
	assert_bool(s.world.wear.has(cell)).is_false()
	s.shatter(p,.6)
	assert_int(s.world.wear[cell]).is_equal(1)
	assert_bool(s.world.quartz_supports.has(cell+Vector2i.LEFT)).is_false()

func test_lava_warns_then_falls_and_spares_the_side_ledge() -> void:
	var s := Rush.new()
	var h = s.hazards.back()
	s.pos = h.origin+Vector2(0,-2.3)
	advance(s,76)
	assert_bool(h.warning()).is_true()
	assert_float(h.floor_depth).is_equal_approx(3.,.01)
	assert_float(s.hearts).is_equal(3.)
	advance(s,12)
	assert_float(h.stream_bottom).is_between(.01,1.)
	s.pos = h.origin+Vector2(1.7,-2.3)
	assert_bool(s.world.blocked(s.pos,s.HALF)).is_false()
	advance(s,44)
	assert_float(h.stream_bottom).is_equal_approx(3.,.01)
	assert_float(s.hearts).is_equal(3.)
	s.pos = h.origin+Vector2(0,-2.3)
	advance(s,1)
	assert_float(s.hearts).is_zero()
	assert_str(s.death_cause).contains("lava")

func test_lava_stops_at_cube_and_warns_again_when_dug() -> void:
	var s := Rush.new()
	var h = s.hazards.back()
	s.pos = h.origin+Vector2(0,-2.3)
	var cell := Vector2i(h.origin.floor())+Vector2i(0,-2)
	s.world.place_cube(cell)
	advance(s,125)
	assert_float(h.stream_bottom).is_equal_approx(1.,.01)
	assert_float(s.hearts).is_equal(3.)
	s.world.cells.erase(cell)
	advance(s,1)
	assert_bool(h.warning()).is_true()
	assert_float(h.stream_bottom).is_zero()
	advance(s,70)
	assert_float(s.hearts).is_equal(3.)

func test_lava_blocks_knockback_but_dash_is_fatal_and_rest_is_safe() -> void:
	var s := Rush.new()
	s.enemies.clear()
	var h = s.hazards.back()
	s.pos = h.origin+Vector2(-1.6,-3.+Rush.HALF.y)
	advance(s,125)
	s._hurt(.5,Vector2(8,7),"urto")
	assert_float(s.vel.x).is_zero()
	for i in 6:
		s.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,i==0)
	assert_bool(s.ended).is_true()
	assert_str(s.death_cause).contains("lava")
	var safe := Rush.new()
	safe.pos = h.origin+Vector2(2.,-2.3)
	advance(safe,280)
	safe.pos.x = h.origin.x
	advance(safe,90)
	assert_float(safe.hearts).is_equal(3.)
