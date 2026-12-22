extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.
const MOUTH := Vector2(9.5,-1.65)

# Stand close enough to keep the spitter's hole dormant.
func cleared_room() -> Rush:
	var s := Rush.new("Ocra",154)
	s.pos = Vector2(5.5,-3.35)
	s.enemies = s.enemies.filter(func(e): return e.home.x>5 and e.home.x<11 and e.home.y>-4 and e.home.y<0)
	for e in s.enemies.duplicate():
		s.destroy(e)
		# Isolate entrance timing from the planet draw.
		e.fissure.kind = e.kind
		e.fissure.cooldown = 12.
	return s

func advance(s: Rush, seconds: float) -> void:
	for i in roundi(seconds/STEP):
		s.time += STEP
		s.update_enemies(STEP)

func test_the_floater_returns_after_a_visible_warning() -> void:
	var s := cleared_room()
	advance(s,11.9)
	assert_array(s.enemies).is_empty()
	assert_bool(s.events.any(func(e): return e.kind=="stir")).is_false()
	advance(s,1.3)
	assert_bool(s.events.any(func(e): return e.kind=="stir" and e.p.is_equal_approx(MOUTH))).is_true()
	assert_int(s.enemies.size()).is_equal(1)
	assert_bool(s.enemies[0].has("birth")).is_true()
	advance(s,.35)
	assert_int(s.enemies.size()).is_equal(1)
	if s.enemies.is_empty():
		return
	assert_str(s.enemies[0].kind).is_equal("violet")
	assert_bool(s.enemies[0].has("birth")).is_false()
	assert_float(s.enemies[0].p.distance_to(MOUTH)).is_less(.1)
	advance(s,32.)
	assert_int(s.enemies.size()).is_equal(1)

func test_each_birth_gets_an_independent_coin_flip_and_the_same_score() -> void:
	var s := cleared_room()
	var before := s.score
	var full := 0
	var pairs := {}
	var last := false
	for i in 512:
		s.loot.clear()
		s.events.clear()
		s.blobs.update_fissures(s,11.9)
		advance(s,1.7)
		if s.enemies.size()!=1:
			fail("Expected one new resident on cycle %s"%i)
			return
		var blob := s.enemies[0]
		var carries: bool = not blob.gem.is_empty()
		if i>0:
			pairs[Vector2i(int(last),int(carries))] = true
		last = carries
		s.destroy(blob)
		s.destroy(blob)
		blob.fissure.kind = "violet"
		blob.fissure.cooldown = 12.
		assert_int(s.score).is_equal(before+75*(i+1))
		assert_int(s.loot.size()).is_equal(1 if carries else 0)
		if carries and not s.loot.is_empty():
			full += 1
			assert_str(s.loot[0].kind).is_equal(blob.gem)
	assert_int(full).is_between(210,302)
	assert_int(pairs.size()).is_equal(4)

func test_a_shot_pops_the_visible_newborn_once_even_mid_bounce() -> void:
	for elapsed in [.12,.4,.79,1.3,1.6]:
		var s := cleared_room()
		s.loot.clear()
		advance(s,12.+elapsed)
		assert_int(s.enemies.size()).is_equal(1)
		if s.enemies.is_empty():
			continue
		var e := s.enemies[0]
		var before := s.score
		s.aim = s.pos.direction_to(e.p)
		s.lightning()
		assert_vector(s.endpoint).is_equal(e.p)
		assert_array(s.enemies).is_empty()
		s.destroy(e)
		assert_int(s.score).is_equal(before+75)
		assert_int(s.loot.size()).is_equal(0 if e.gem.is_empty() else 1)
		advance(s,2.)
		assert_array(s.enemies).is_empty()

func test_first_specks_are_not_a_target_and_a_newborn_is_harmless() -> void:
	var s := cleared_room()
	advance(s,12.04)
	assert_array(s.enemies).is_empty()
	advance(s,.3)
	assert_int(s.enemies.size()).is_equal(1)
	if s.enemies.is_empty():
		return
	s.pos = s.enemies[0].p
	advance(s,.6)
	assert_float(s.hearts).is_equal(3.)
	assert_array(s.blobs.hazards).is_empty()
	assert_int(s.enemies.size()).is_equal(1)

func test_approaching_or_sealing_before_the_body_appears_restarts_the_warning() -> void:
	var s := cleared_room()
	advance(s,12.04)
	var safe := s.pos
	s.pos = MOUTH
	advance(s,3.)
	assert_array(s.enemies).is_empty()
	s.pos = safe
	advance(s,.05)
	assert_array(s.enemies).is_empty()
	var cell := Vector2i(MOUTH.floor())
	s.world.place_cube(cell)
	advance(s,15.)
	assert_array(s.enemies).is_empty()
	s.world.cells.erase(cell)
	advance(s,.05)
	assert_array(s.enemies).is_empty()
	advance(s,.6)
	assert_int(s.enemies.size()).is_equal(1)

func test_a_ready_fissure_waits_for_a_clear_approach() -> void:
	var s := cleared_room()
	s.pos = Rush.START
	advance(s,20.)
	assert_array(s.enemies).is_empty()
	s.pos = Vector2(2.5,-3.35)
	advance(s,3.)
	assert_array(s.enemies).is_empty()
	s.pos = Vector2(5.5,-3.35)
	advance(s,.05)
	assert_array(s.enemies).is_empty()
	advance(s,.55)
	assert_int(s.enemies.size()).is_equal(1)

func test_digging_the_floor_stops_a_ground_fissure_until_repaired() -> void:
	var s := Rush.new()
	s.pos = Vector2(-4,-8.35)
	var resident: Dictionary = s.enemies.filter(func(e): return e.home.is_equal_approx(Vector2(0,-8.47))).front()
	s.destroy(resident)
	s.enemies.clear()
	for x in [-1,0]:
		s.world.cells.erase(Vector2i(x,-10))
	advance(s,18.)
	assert_array(s.enemies).is_empty()
	for x in [-1,0]:
		s.world.place_cube(Vector2i(x,-10))
	advance(s,1.6)
	assert_int(s.enemies.size()).is_equal(1)

func test_all_planets_have_dry_open_fissures_away_from_the_ship() -> void:
	for planet in ["Ocra","Nox","Abisso"]:
		var s := Rush.new(planet)
		var colours := {}
		assert_int(s.blobs.fissures.size()).is_equal(s.enemies.size())
		for e in s.enemies:
			if not e.fissure:
				fail("Every initial blob needs an opening on "+planet)
				break
			assert_int(e.fissure.index).is_equal(e.index)
			var mouth: Vector2 = e.fissure.centre()
			colours[e.kind] = true
			var half: Vector2 = Rush.Blobs.HALF[e.kind]
			assert_bool(s.world.blocked(mouth,half) or s.world.wet(mouth-Vector2(0,half.y-.02)) or s.world.shower(mouth)).is_false()
			assert_float(mouth.y).is_less(1.)
			assert_float(mouth.distance_to(Rush.START)).is_greater(5.)
			if e.kind!="violet":
				assert_bool(s.world.solid(mouth-Vector2(0,half.y+.02))).is_true()
		assert_bool(colours.has_all(["red","green","violet","coral"])).is_true()

func test_surface_blobs_use_the_same_birth_cycle_as_the_caves() -> void:
	var s := Rush.new()
	s.pos = Vector2(6.5,Rush.HALF.y)
	s.enemies = s.enemies.filter(func(e): return e.home.y>0. and e.home.x>=11 and e.home.x<=13)
	for e in s.enemies.duplicate():
		s.destroy(e)
		if e.kind=="egg":
			advance(s,.95)
			s.destroy(s.enemies.back())
		e.fissure.cooldown = 12.
	advance(s,13.)
	assert_int(s.enemies.size()).is_equal(2)
	assert_bool(s.enemies.all(func(e): return e.has("birth"))).is_true()
	advance(s,.6)
	assert_int(s.enemies.size()).is_equal(2)
	for e in s.enemies:
		assert_bool(e.has("birth")).is_false()
		assert_float(e.p.y).is_less(1.)

func test_diamond_trails_do_not_hide_fissure_warnings() -> void:
	for planet in ["Ocra","Nox","Abisso"]:
		var s := Rush.new(planet)
		for f in s.blobs.fissures:
			for gem in s.loot:
				var offset: Vector2 = (gem.p-f.origin).abs()
				if offset.x<.88 and offset.y<.64:
					fail("%s diamond at %s hides the opening at %s"%[planet,gem.p,f.origin])

func test_planet_weights_and_rest_intervals() -> void:
	for planet in Rush.Blobs.PROFILES:
		var s := Rush.new(planet,17,93)
		var profile: Dictionary = Rush.Blobs.PROFILES[planet]
		var f := s.blobs.fissures[0]
		var counts := {}
		var shortest := INF
		var longest := 0.
		for i in 10000:
			s.blobs.rest(f,s.world)
			counts[f.kind] = counts.get(f.kind,0)+1
			shortest = minf(shortest,f.cooldown)
			longest = maxf(longest,f.cooldown)
		assert_float(shortest).is_between(profile.rest[0],profile.rest[0]+.1)
		assert_float(longest).is_between(profile.rest[1]-.1,profile.rest[1])
		for kind in profile.weights:
			if profile.weights[kind]==0:
				assert_bool(counts.has(kind)).is_false()
				assert_bool(s.enemies.any(func(e): return e.kind==kind)).is_false()
			else:
				assert_float(counts.get(kind,0)/100.).is_equal_approx(float(profile.weights[kind]),2.)

func test_one_surface_hole_can_change_species_without_overwriting_its_neighbour() -> void:
	var s := Rush.new("Abisso",12,72)
	s.pos = Vector2(6.5,Rush.HALF.y)
	var adult: Dictionary = s.enemies.filter(func(e): return e.p==Vector2(11,.53)).front()
	var f: Rush.Blobs.Fissure = adult.fissure
	s.enemies.clear()
	s.enemies.append(adult)
	var seen := {}
	for i in 100:
		while not s.enemies.is_empty():
			var part := s.enemies[0]
			assert_int(part.index).is_between(f.index,f.index+3)
			if part.get("stage")=="egg":
				advance(s,.8)
			part.grace = 0.
			s.destroy(part)
		assert_float(f.cooldown).is_between(8.,12.)
		var expected := f.kind
		s.blobs.update_fissures(s,f.cooldown)
		assert_int(s.enemies.size()).is_equal(1)
		if s.enemies.is_empty():
			return
		var next := s.enemies[0]
		assert_str(next.kind).is_equal(expected)
		assert_int(next.splits).is_equal(2 if expected=="coral" else 0)
		assert_bool(s.world.blocked(next.p,Rush.Blobs.HALF[expected])).is_false()
		seen[expected] = true
	assert_int(seen.size()).is_equal(Rush.Blobs.PROFILES.Abisso.weights.size())
