extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func chamber(planet := "Ocra", gem := true) -> Rush:
	var s := Rush.new(planet,315)
	s.enemies.clear()
	s.loot.clear()
	s.pos = Vector2(1.,Rush.HALF.y)
	s.aim = Vector2.RIGHT
	var blob := s.spawn_blob("coral",Vector2(5.,.53))
	blob.gem = "green" if gem else ""
	return s

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.time += STEP
		s.update_enemies(STEP)

func test_a_single_pulse_leaves_two_live_children_and_no_immediate_drop() -> void:
	var s := chamber()
	s.lightning()
	assert_int(s.enemies.size()).is_equal(2)
	assert_array(s.loot).is_empty()
	assert_int(s.popped).is_zero()
	if s.enemies.size()!=2:
		return
	assert_int(s.enemies.filter(func(e): return e.gem=="green").size()).is_equal(1)
	assert_bool(s.enemies[0].index!=s.enemies[1].index).is_true()
	s.smash(Vector2(5.,.5),4.)
	assert_int(s.enemies.size()).is_equal(2)
	advance(s,26)
	s.smash(Vector2(5.,.5),4.)
	assert_array(s.enemies).is_empty()
	assert_int(s.loot.size()).is_equal(1)
	assert_str(s.loot[0].kind).is_equal("green")
	assert_int(s.popped).is_equal(1)
	assert_int(s.score).is_equal(75)

func test_siblings_attack_at_different_times_and_heights() -> void:
	var s := chamber()
	s.destroy(s.enemies[0])
	var a := s.enemies[0]
	var b := s.enemies[1]
	advance(s,26)
	var dash := -1
	var jump := -1
	for i in 80:
		advance(s,1)
		if absf(a.v.x)>7. and a.v.y>0. and a.v.y<3. and dash<0:
			dash = i
		if b.v.y>6. and jump<0:
			jump = i
	assert_int(dash).is_greater_equal(0)
	assert_int(jump).is_greater(dash+12)

func test_overlapping_siblings_make_space_against_a_wall() -> void:
	var s := chamber()
	s.destroy(s.enemies[0])
	s.world.cells[Vector2i(4,0)] = s.world.DIRT
	for e in s.enemies:
		e.p = Vector2(5.34,.371)
		e.v = Vector2.ZERO
		e.wait = 1.
	advance(s,16)
	assert_float(absf(s.enemies[0].p.x-s.enemies[1].p.x)).is_greater(.6)
	for e in s.enemies:
		assert_float(e.p.x).is_greater(5.33)

func test_two_splits_stop_at_four_and_preserve_the_original_prize() -> void:
	for planet in ["Nox","Abisso"]:
		for carries in [true,false]:
			var s := chamber(planet,carries)
			for count in [2,4,0]:
				for e in s.enemies.duplicate():
					s.destroy(e)
				assert_int(s.enemies.size()).is_equal(count)
				if s.enemies.size()!=count:
					return
				var carriers := s.enemies.filter(func(e): return not e.gem.is_empty())
				assert_int(carriers.size()+s.loot.size()).is_equal(int(carries))
				assert_int(s.score).is_equal(75 if count==0 else 0)
				advance(s,26)
			assert_int(s.loot.size()).is_equal(int(carries))
			if carries:
				assert_str(s.loot[0].kind).is_equal("green")
			assert_int(s.popped).is_equal(1)

func test_children_separate_at_a_wall_without_instant_contact_damage() -> void:
	var s := chamber()
	for y in range(3):
		s.world.cells[Vector2i(4,y)] = s.world.DIRT
	s.enemies[0].p.x = 5.5
	s.pos = Vector2(5.5,.7)
	s.destroy(s.enemies[0])
	assert_int(s.enemies.size()).is_equal(2)
	if s.enemies.size()!=2:
		return
	advance(s,16)
	assert_float(s.hearts).is_equal(3.)
	var left := s.enemies[0]
	var right := s.enemies[1]
	assert_float(right.p.distance_to(left.p)).is_greater(.7)
	for e in s.enemies:
		assert_float(e.p.x).is_greater(5.3)
		assert_bool(s.world.blocked(e.p,Vector2(.33,.36))).is_false()
	s.pos = left.p
	advance(s,12)
	assert_float(s.hearts).is_equal(2.75)

func test_a_second_pulse_can_fork_to_the_landed_pair_and_still_reach_the_smallest() -> void:
	var s := chamber("Abisso")
	s.lightning()
	advance(s,27)
	s.pulse_wait = 0.
	s.lightning()
	assert_int(s.enemies.size()).is_equal(4)
	if s.enemies.size()!=4:
		return
	advance(s,26)
	s.pulse_wait = 0.
	s.lightning()
	assert_int(s.enemies.size()).is_less(4)

func test_small_fragments_fit_low_passages_and_run_faster_after_each_split() -> void:
	var s := chamber("Abisso")
	var speeds := []
	for stage in 3:
		if s.enemies.is_empty():
			fail("Expected a surviving branch")
			return
		var e: Dictionary = s.enemies.back()
		if stage>0:
			s.world.cells[Vector2i(5,1)] = s.world.DIRT
		e.p = Vector2(5.,[.53,.371,.2597][stage])
		e.v = Vector2.ZERO
		e.wait = 1.
		s.blobs.step(e,s.world,s.pos,s.time,STEP)
		assert_float(e.p.x).is_less(5.)
		s.world.cells.erase(Vector2i(5,1))
		speeds.append((5.-e.p.x)/STEP)
		s.destroy(e)
		advance(s,26)
	assert_float(speeds[1]).is_greater(speeds[0])
	assert_float(speeds[2]).is_greater(speeds[1])

func test_a_coral_hole_waits_for_the_last_fragment_then_releases_a_whole_blob() -> void:
	var s := chamber()
	var adult := s.enemies.front() as Dictionary
	s.destroy(adult)
	advance(s,26)
	s.destroy(s.enemies.front())
	s.blobs.update_fissures(s,16.)
	assert_int(s.enemies.size()).is_equal(1)
	assert_bool(s.events.any(func(e): return e.kind=="stir")).is_false()
	s.destroy(s.enemies.front())
	advance(s,1060)
	assert_int(s.enemies.size()).is_equal(1)
	if s.enemies.size()==1:
		var next := s.enemies[0]
		assert_int(next.generation).is_zero()
		assert_int(next.index).is_equal(adult.index)
		assert_int(next.splits).is_equal(1 if next.kind=="coral" else 0)

func test_each_planet_has_a_reachable_coral_on_solid_ground() -> void:
	for planet in Rush.Burrow.SITES:
		var s := Rush.new(planet)
		var corals := s.enemies.filter(func(e): return e.kind=="coral")
		assert_bool(corals.is_empty()).is_false()
		for e in corals:
			assert_bool(e.fissure!=null).is_true()
			assert_bool(s.world.blocked(e.p,Vector2(.48,.53))).is_false()
			assert_bool(s.world.solid(e.p-Vector2(0,.55))).is_true()
			assert_bool(s.world.wet(e.p)).is_false()
