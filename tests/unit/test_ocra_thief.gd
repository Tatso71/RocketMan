extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const DT := 1./60.

func room(planet := "Ocra") -> Rush:
	var s := Rush.new(planet,73,71)
	s.enemies.clear()
	s.loot.clear()
	s.pos = Vector2(16.5,Rush.HALF.y)
	s.buddy = s.pos+Vector2(-1.65,.46)
	s.facing = 1.
	return s

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.update_enemies(DT)

func defeat(s: Rush, e: Dictionary) -> void:
	for i in 3:
		s.destroy(e)
		if i<2:
			advance(s,11)

func test_no_automatic_thief() -> void:
	for planet in ["Ocra","Nox","Abisso"]:
		var s := room(planet)
		if not s.friends.is_empty():
			s.friends[0].p = s.pos+Vector2.RIGHT
		s.gas_cargo.append({"color":1,"amount":47})
		for i in 310:
			s.tick(DT,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		assert_bool(s.thief.active).is_false()

func test_gadget_stolen_and_recovered_before_deposit() -> void:
	var s := room()
	var at := s.pos+Vector2.LEFT
	s.world.gadget_positions.lamp = at
	s.gadget_cargo.append({"gadget":"lamp","p":at})
	var e := s.spawn_blob("thief",at)
	advance(s,1)
	assert_int(s.cargo_used()).is_zero()
	assert_bool(s.gadget_visible("lamp")).is_false()
	s.pos = Rush.START
	s.dock()
	assert_bool(s.belt.found.has("lamp")).is_false()
	defeat(s,e)
	s.pos = s.thief.at
	s.thief.recover(s)
	assert_int(s.cargo_used()).is_equal(1)
	s.pos = Rush.START
	s.dock()
	assert_int(s.belt.stock.lamp).is_equal(1)

func test_each_pulse_counts_once_and_health_returns_after_a_pause() -> void:
	var s := room()
	s.aim = Vector2.RIGHT
	var e := s.spawn_blob("thief",s.pos+Vector2(3,0))
	s.lightning()
	assert_float(e.wounds).is_equal(1.)
	assert_float(s.fork_time).is_zero()
	s.destroy(e)
	assert_float(e.wounds).is_equal(1.)
	advance(s,11)
	s.destroy(e)
	assert_float(s.thief.health(e)).is_equal_approx(1./3.,.001)
	advance(s,77)
	assert_float(s.thief.health(e)).is_between(.4,.9)
	advance(s,50)
	assert_float(e.wounds).is_zero()
	defeat(s,e)
	assert_array(s.enemies).is_empty()
	assert_int(s.popped).is_equal(1)

func test_stolen_friend_cannot_be_banked_or_duplicated_and_waits_for_room() -> void:
	var s := room()
	var f := s.friends[0]
	f.p = s.pos+Vector2.LEFT
	s.joined[f.kind] = 0
	var e := s.spawn_blob("thief",f.p)
	advance(s,1)
	assert_vector(f.p).is_equal(s.thief.at)
	assert_float(f.p.y).is_less(e.p.y)
	assert_bool(s.transporting(f.kind)).is_false()
	assert_int(s.cargo_used()).is_zero()
	s.pos = Rush.START
	s.dock()
	assert_bool(s.aboard.has(f.kind)).is_false()
	defeat(s,e)
	assert_vector(s.thief.at).is_equal(e.p)
	s.pos = s.thief.at
	assert_vector(f.p).is_equal(e.p)
	s.gas_cargo.append({"color":2,"amount":38})
	s.thief.recover(s)
	s.update_friends(DT)
	assert_bool(s.thief.dropped).is_true()
	assert_bool(s.joined.has(f.kind)).is_false()
	s.gas_cargo.clear()
	s.thief.recover(s)
	assert_bool(s.transporting(f.kind)).is_true()
	assert_bool(f.has("stolen")).is_false()
	assert_dict(s.thief.cargo).is_empty()

func test_steals_only_one_vial_and_returns_the_exact_partial_amount() -> void:
	var s := room()
	s.levels.cargo = 2
	s.gas_cargo.append({"color":1,"amount":32})
	s.gas_cargo.append({"color":2,"amount":87})
	var e := s.spawn_blob("thief",s.thief.gas_position(s,1))
	advance(s,20)
	assert_int(s.gas_cargo.size()).is_equal(1)
	assert_int(s.thief.cargo.amount).is_equal(87)
	assert_float(s.thief.at.y).is_less(e.p.y)
	defeat(s,e)
	assert_vector(s.thief.at).is_equal(e.p)
	s.pos = s.thief.at
	s.thief.recover(s)
	s.thief.recover(s)
	assert_int(s.gas_cargo.size()).is_equal(2)
	assert_int(s.gas_cargo[1].amount).is_equal(87)
	assert_int(s.gas_cargo[1].color).is_equal(2)

func test_death_returns_a_stolen_friend_to_its_habitat() -> void:
	var s := room()
	var f := s.friends[0]
	f.p = s.pos+Vector2.LEFT
	s.joined[f.kind] = 0
	s.spawn_blob("thief",f.p)
	advance(s,1)
	s._lose_cargo()
	assert_vector(f.p).is_equal(f.spawn)
	assert_bool(f.has("stolen")).is_false()
	assert_dict(s.thief.cargo).is_empty()
	assert_int(s.lost_bubbles).is_equal(1)

func test_escape_rounds_a_corner_and_replans_after_construction() -> void:
	var s := room()
	var start := Vector2(10.5,1.5)
	for y in range(0,5):
		s.world.cells[Vector2i(12,y)] = Rush.Burrow.STONE
	s.thief.plan(s.world,start,Vector2(14.5,1.5),false)
	assert_bool(s.thief.route.any(func(p): return p.y>5.)).is_true()
	s.world.cells.erase(Vector2i(12,1))
	s.world.cells.erase(Vector2i(12,2))
	s.thief.plan(s.world,start,Vector2(14.5,1.5),false)
	assert_int(s.thief.route.size()).is_equal(4)
	s.world.cells[Vector2i(12,1)] = Rush.Burrow.STONE
	s.thief.plan(s.world,start,Vector2(8.5,1.5),true)
	assert_bool(s.thief.route.has(Vector2(12.5,1.5))).is_false()
	assert_float(s.thief.route.back().distance_to(Vector2(8.5,1.5))).is_greater(5.)

func test_three_real_ray_pulses_free_the_stolen_vial() -> void:
	var s := room()
	s.gas_cargo.append({"color":1,"amount":65})
	var e := s.spawn_blob("thief",s.thief.gas_position(s,0))
	advance(s,1)
	for i in 3:
		s.aim = s.pos.direction_to(e.p)
		s.lightning()
		if i<2:
			assert_bool(s.enemies.has(e)).is_true()
			for frame in 11:
				s.tick(DT,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_array(s.enemies).is_empty()
	assert_bool(s.thief.dropped).is_true()
	assert_int(s.thief.cargo.amount).is_equal(65)

func test_cloak_ship_and_equipped_companions_are_safe() -> void:
	var s := room("Abisso")
	s.belt.cloak = 2.
	advance(s,5)
	assert_array(s.enemies).is_empty()
	s.belt.cloak = 0.
	s.pos = Rush.START
	advance(s,5)
	assert_array(s.enemies).is_empty()
	s.friend("luccivola",s.pos)
	var f := s.friends[0]
	s.joined[f.kind] = 0
	s.aboard[f.kind] = true
	s.squad.append(f.kind)
	s.pos = Vector2(16.5,Rush.HALF.y)
	f.p = s.pos+Vector2.RIGHT
	s.spawn_blob("thief",f.p)
	advance(s,2)
	assert_dict(s.thief.cargo).is_empty()
	assert_bool(s.aboard.has(f.kind)).is_true()

func test_blink_warns_then_lands_behind_and_never_repeats_with_loot() -> void:
	for facing in [-1.,1.]:
		var s := room()
		s.facing = facing
		s.buddy_side = -facing
		s.buddy = s.pos+Vector2(1.65*s.buddy_side,.46)
		s.gas_cargo.append({"color":1,"amount":65})
		s.gas_cargo.append({"color":2,"amount":40})
		var e := s.spawn_blob("thief",s.pos+Vector2(5.*facing,0))
		advance(s,20)
		assert_float(e.charge).is_greater(0.)
		assert_float((e.p.x-s.pos.x)*facing).is_greater(0.)
		advance(s,22)
		assert_float((e.p.x-s.pos.x)*facing).is_less(0.)
		assert_float(e.arrival).is_greater(0.)
		assert_int(s.events.filter(func(a): return a.kind=="blink_pop").size()).is_equal(1)
		assert_dict(s.thief.cargo).is_empty()
		advance(s,24)
		assert_int(s.gas_cargo.size()).is_equal(1)
		for i in 360:
			var before: Vector2 = e.p
			advance(s,1)
			assert_float(e.p.distance_to(before)).is_less(.081)
			assert_float(e.charge).is_zero()
		assert_int(s.gas_cargo.size()).is_equal(1)

func test_blink_rechecks_destination_and_target_during_warning() -> void:
	for reason in ["turn","block","cloak","empty","ship"]:
		var s := room()
		s.gas_cargo.append({"color":1,"amount":65})
		var e := s.spawn_blob("thief",s.pos+Vector2(5,0))
		advance(s,30)
		assert_float(e.charge).is_greater(0.)
		match reason:
			"turn": s.facing = -1.
			"block": s.world.cells[Vector2i((s.pos+e.blink_offset).floor())] = Rush.Burrow.STONE
			"cloak": s.belt.cloak = 1.
			"empty": s.gas_cargo.clear()
			"ship": s.pos = Rush.START
		advance(s,1)
		assert_float(e.charge).is_zero()
		assert_float(e.arrival).is_zero()
		assert_bool(s.events.any(func(a): return a.kind=="blink_pop")).is_false()
		assert_dict(s.thief.cargo).is_empty()
