extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func chamber() -> Rush:
	var s := Rush.new("Ocra",315)
	s.enemies.clear()
	s.loot.clear()
	s.pos = Vector2(1.,Rush.HALF.y)
	s.spawn_blob("electric",Vector2(4.,.53)).wait = 0.
	return s

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.time += STEP
		s.update_enemies(STEP)

func test_a_close_target_gets_a_warning_then_one_hit_and_a_rest() -> void:
	var s := chamber()
	s.hearts = 1
	advance(s,40)
	assert_float(s.hearts).is_equal(1.)
	assert_float(s.enemies[0].charge).is_greater(.8)
	advance(s,5)
	assert_float(s.hearts).is_zero()
	assert_str(s.death_cause).is_equal("Ti ha colpito la scarica del Blob Elettrico")
	assert_float(s.last_hearts).is_equal(1.)
	advance(s,74)
	assert_float(s.enemies[0].charge).is_zero()
	assert_int(s.events.filter(func(e): return e.kind=="discharge").size()).is_equal(1)

func test_lock_can_be_dodged_or_blocked_after_the_warning() -> void:
	for dodge in ["jump","back","wall"]:
		var s := chamber()
		advance(s,29)
		match dodge:
			"jump": s.pos.y += 1.4
			"back": s.pos.x -= .55
			"wall": s.world.cells[Vector2i(2,0)] = s.world.DIRT
		advance(s,18)
		assert_float(s.hearts).is_equal(3.)
		if dodge=="wall":
			assert_float(s.enemies[0].beam_end.x).is_greater_equal(3.)

func test_no_charge_from_far_away_or_through_a_wall() -> void:
	for barrier in [true,false]:
		var s := chamber()
		if barrier:
			s.world.cells[Vector2i(2,0)] = s.world.DIRT
		else:
			s.pos.x = -3.
		advance(s,65)
		assert_float(s.enemies[0].charge).is_zero()
		assert_float(s.hearts).is_equal(3.)

func test_electric_can_carry_a_violet_gem_and_has_real_nests() -> void:
	for planet in Rush.Burrow.SITES:
		var run := Rush.new(planet)
		assert_bool(run.enemies.any(func(e): return e.kind=="electric")).is_equal(planet!="Ocra")
	var s := chamber()
	var e := s.enemies.front() as Dictionary
	e.gem = "violet"
	s.destroy(e)
	assert_str(s.loot[0].kind).is_equal("violet")

func test_a_heavy_hit_can_take_the_last_quarter_without_negative_health() -> void:
	var s := chamber()
	s.enemies.clear()
	s.hearts = .25
	s.spawn_blob("red",s.pos)
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_bool(s.ended).is_true()
	assert_float(s.hearts).is_zero()
	assert_str(s.death_cause).is_equal("Hai toccato il Blob Rosso")
	assert_float(s.last_hearts).is_equal(.25)
	s.respawn()
	assert_float(s.hearts).is_equal(3.)
	assert_float(s.last_hearts).is_zero()

func test_loss_distinguishes_the_adult_coral_from_its_fragments() -> void:
	for split in [false,true]:
		var s := chamber()
		s.enemies.clear()
		var coral := s.spawn_blob("coral",s.pos)
		if split:
			s.destroy(coral)
			s.enemies[0].grace = 0.
			s.enemies[0].p = s.pos
		s.hearts = .25 if split else .5
		advance(s,1)
		assert_float(s.last_hearts).is_equal(.25 if split else .5)
		assert_str(s.death_cause).is_equal("Hai toccato un piccolo di Corallo" if split else "Hai toccato il Blob Corallo")

func test_boarding_completes_the_damaged_heart_and_rescuing_does_not_heal() -> void:
	var s := chamber()
	var electric := s.enemies.pop_back() as Dictionary
	var coral := s.spawn_blob("coral",s.pos)
	s.destroy(coral)
	s.enemies[0].grace = 0.
	s.enemies[0].p = s.pos
	advance(s,1)
	assert_float(s.hearts).is_equal(2.75)
	s.enemies.clear()
	s.invulnerable = 0.
	s.blobs.hazards.append({"kind":"green","p":s.pos,"v":Vector2.ZERO,"life":1.})
	s.update_suit(STEP)
	assert_float(s.hearts).is_equal(2.25)
	assert_float(s.stain).is_greater(0.)
	s.invulnerable = 0.
	s.enemies.append(electric)
	advance(s,45)
	assert_float(s.hearts).is_equal(1.25)
	s.pos = s.START
	assert_bool(s.dock()).is_true()
	assert_float(s.hearts).is_equal(2.)
	s.pos = s.friends[0].p
	s.update_friends(STEP)
	assert_bool(s.transporting(s.friends[0].kind)).is_true()
	assert_float(s.hearts).is_equal(2.)
	s.update_friends(STEP)
	assert_float(s.hearts).is_equal(2.)
