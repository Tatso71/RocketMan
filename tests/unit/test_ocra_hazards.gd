extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		for h in s.hazards:
			h.step(s,STEP)

func test_slab_warns_falls_once_and_does_not_respawn() -> void:
	var s := Rush.new()
	var h = s.hazards[0]
	s.pos = Vector2(-14.5,-4.+Rush.HALF.y)
	advance(s,60)
	assert_bool(h.warning()).is_false()
	s.world.cells.erase(Vector2i(-15,-2))
	advance(s,50)
	assert_bool(h.warning()).is_true()
	assert_float(h.floor_y).is_equal(-4.)
	assert_float(s.hearts).is_equal(3.)
	advance(s,40)
	assert_float(s.hearts).is_equal(2.5)
	assert_bool(h.gone).is_true()
	s.respawn()
	advance(s,150)
	assert_bool(h.gone).is_true()

func test_falling_slab_stops_on_a_new_bridge_and_follows_a_dug_floor() -> void:
	var s := Rush.new()
	var h = s.hazards[0]
	s.pos = Vector2(-14.5,-6.)
	s.world.cells.erase(Vector2i(-15,-2))
	s.world.cells.erase(Vector2i(-15,-5))
	advance(s,35)
	assert_float(h.floor_y).is_less(-6.)
	s.world.cells[Vector2i(-15,-4)] = Rush.Burrow.BLUE_CUBE
	advance(s,5)
	assert_float(h.floor_y).is_equal(-3.)
	advance(s,50)
	assert_bool(h.gone).is_true()
	assert_float(s.hearts).is_equal(3.)

func test_mushroom_puffs_once_then_rests_and_uses_suit_filter() -> void:
	var s := Rush.new("Viridia")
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
		var s := Rush.new("Viridia")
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
		var s := Rush.new("Viridia")
		s.pos = Vector2(17.5,-14.4)
		advance(s,30)
		s.gas_bursts.append(Rush.GasBurst.new(s.pos,color,2.))
		advance(s,22)
		assert_bool(s.stain>0.).is_equal(color==1)
		s.gas_bursts.clear()
		advance(s,120)
		assert_bool(s.hazards[0].warning()).is_false()

func test_two_spikes_warn_then_hit_once_and_allow_swimming_above() -> void:
	var s := Rush.new("Nox")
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
	var s := Rush.new("Nox")
	s.pos = Vector2(-12.5,-18.3)
	advance(s,55)
	s.world.cells.erase(Vector2i(-13,-20))
	s.world.cells[Vector2i(-12,-19)] = Rush.Burrow.BLUE_CUBE
	advance(s,20)
	assert_bool(s.hazards[0].gone).is_true()
	assert_bool(s.hazards[1].hidden).is_true()
	assert_float(s.hearts).is_equal(3.)

func test_last_half_heart_records_the_hazard_that_struck() -> void:
	for planet in ["Ocra","Nox"]:
		var s := Rush.new(planet)
		s.hearts = .5
		if planet=="Ocra":
			s.pos = Vector2(-14.5,-3.3)
			s.world.cells.erase(Vector2i(-15,-2))
		else:
			s.pos = Vector2(-12.,-18.33)
		advance(s,95)
		assert_float(s.hearts).is_equal(0.)
		assert_float(s.last_hearts).is_equal(.5)
		assert_str(s.death_cause).contains("lastra" if planet=="Ocra" else "spuntoni")

func test_wall_between_gas_bomb_and_fungus_preserves_the_puff() -> void:
	var s := Rush.new("Viridia")
	s.pos = Vector2(17.5,-14.4)
	s.world.cells[Vector2i(16,-15)] = Rush.Burrow.BLUE_CUBE
	s.gas_bursts.append(Rush.GasBurst.new(Vector2(15.5,-14.4),2,3.))
	advance(s,50)
	assert_str(s.stain_source).is_equal("spores")

func test_violet_cloud_then_three_seconds_of_rest_then_full_warning() -> void:
	var s := Rush.new("Viridia")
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
