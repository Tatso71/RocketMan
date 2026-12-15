extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func _run() -> Rush:
	var s := Rush.new()
	s.enemies.clear()
	s.loot.clear()
	return s

func _frame(s: Rush) -> void:
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)

func _take(s: Rush, value: int) -> void:
	s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"value":value})
	s.update_loot(STEP)

func test_vacuum_uses_one_shared_charge_and_cuts_only_the_matching_gas_in_reach() -> void:
	for color in [1,2]:
		var s := _run()
		var zone: Rect2 = s.world.gas_zones[color-1]
		var at := zone.get_center()
		var other: Vector2 = s.world.gas_zones[2-color].get_center()
		assert_int(s.world.cloud(at)).is_equal(color)
		assert_int(s.world.extract_gas(at,1.,3-color)).is_zero()
		s.pos = at
		s.mode = s.SUCTION+color-1
		s.launch_bomb(s.mode,0.)
		assert_int(s.bombs).is_equal(3)
		assert_bool(s.placed.is_empty()).is_true()
		for i in 45:
			s.update_bombs(STEP)
		assert_int(s.world.cloud(at)).is_zero()
		assert_int(s.world.cloud(other)).is_equal(3-color)
		assert_int(s.gas_drops.size()).is_equal(1)
		assert_int(s.gas_drops[0].color).is_equal(color)
		var first: int = s.gas_drops[0].amount
		assert_int(first).is_between(50,90)
		assert_int(s.world.extract_gas(s.gas_drops[0].p,s.vacuum_radius(),color)).is_zero()
		assert_int(s.dug).is_zero()
		s.pos = s.gas_drops[0].p
		_frame(s)
		assert_int(s.cargo_used()).is_equal(1)
		assert_bool(s.gas_drops.is_empty()).is_true()
		assert_bool(s.dock()).is_false()
		s.pos = Rush.START
		assert_bool(s.dock()).is_true()
		assert_int(s.cargo_used()).is_zero()
		assert_int(s.gas_bank[color]).is_equal(first)
		s.lumen = 10
		assert_bool(s.convert_gas(color)).is_false()
		assert_int(s.lumen).is_equal(10)
		assert_int(s.gas_bank[color]).is_equal(first)
		var more: int = s.world.extract_gas(at,5.,color)
		assert_int(more).is_greater_equal(100-first)
		s.gas_cargo.append({"color":color,"amount":more})
		assert_bool(s.dock()).is_true()
		s.lumen = 1
		assert_bool(s.convert_gas(color)).is_false()
		assert_int(s.gas_bank[color]).is_equal(first+more)
		s.lumen = 2
		assert_bool(s.convert_gas(color)).is_true()
		assert_int(s.lumen).is_zero()
		assert_int(s.gas_ammo[color]).is_equal(1)
		assert_int(s.gas_bank[color]).is_equal(first+more-100)
		s.lumen = 10
		assert_bool(s.convert_gas(color)).is_false()
		assert_int(s.lumen).is_equal(10)

func test_gas_closes_the_hole_but_never_replaces_extracted_volume() -> void:
	var s := _run()
	var c: Vector2 = s.world.gas_zones[0].get_center()
	var first: int = s.world.extract_gas(c,.8,1)
	assert_int(first).is_between(20,30)
	assert_int(s.world.cloud(c)).is_zero()
	assert_int(s.world.cloud(c+Vector2.RIGHT)).is_equal(1)
	assert_int(s.world.extract_gas(c,.8,1)).is_zero()
	for i in 45:
		_frame(s)
	assert_int(s.world.cloud(c)).is_equal(1)
	var next: int = s.world.extract_gas(c,.8,1)
	assert_int(next).is_greater(0)
	for i in 8:
		_frame(s)
	var rest: int = s.world.extract_gas(c,4.,1)
	assert_int(first+next+rest).is_equal(100)
	for i in 90:
		_frame(s)
	assert_int(s.world.extract_gas(c,4.,1)).is_zero()
	assert_int(s.world.cloud(c)).is_zero()

func _mean_x(points: PackedVector2Array) -> float:
	var total := 0.
	for p in points:
		total += p.x
	return total/points.size()

func test_side_suction_sends_a_damped_wave_through_the_remaining_gas() -> void:
	var pocket = _run().world.pockets[0]
	var center: Vector2 = pocket.area.get_center()
	var removed: int = pocket.extract(center+Vector2(1.65,0.),2.)
	pocket.step(.63)
	var crest: PackedVector2Array = pocket.points.duplicate()
	pocket.step(.4)
	var return_x := _mean_x(pocket.points)
	pocket.step(1.)
	var settled := _mean_x(pocket.points)
	# The cloud crosses its centre, recoils less and rolls at different rates.
	var overshoot := _mean_x(crest)-settled
	assert_float(overshoot).is_greater(.09)
	assert_float(return_x-settled).is_less(-.03)
	assert_float(settled-return_x).is_less(overshoot)
	var spread := 0.
	for i in crest.size():
		var delta: Vector2 = crest[i]-pocket.points[i]
		spread = maxf(spread,absf(delta.x-overshoot))
	assert_float(spread).is_greater(.08)
	var revision: int = pocket.revision
	pocket.step(.1)
	assert_int(pocket.revision).is_equal(revision)
	assert_int(pocket.points.size()+removed).is_equal(pocket.capacity)

func test_a_second_vacuum_samples_the_wave_without_teleporting_the_survivors() -> void:
	var s := _run()
	var pocket = s.world.pockets[1]
	var center: Vector2 = pocket.area.get_center()
	var first := s.world.extract_gas(center+Vector2.RIGHT*1.65,2.,2)
	s.world.step_gas(.62)
	var at := center+Vector2.RIGHT*.7
	var outside := PackedVector2Array()
	for p in pocket.points:
		if p.distance_squared_to(at)>1.:
			outside.append(p)
	var second := s.world.extract_gas(at,1.,2)
	assert_int(second).is_greater(0)
	assert_int(outside.size()).is_greater(0)
	assert_bool(pocket.points==outside).is_true()
	assert_int(s.world.cloud(at)).is_zero()
	s.world.step_gas(2.)
	assert_int(first+second+pocket.points.size()).is_equal(pocket.capacity)

func test_top_up_the_same_vial_even_when_full_and_leave_overflow_for_later() -> void:
	var s := _run()
	s.gas_drops.append({"p":s.pos,"color":1,"amount":60})
	_frame(s)
	s.gas_drops.append({"p":s.pos,"color":2,"amount":45})
	s.gas_drops.append({"p":s.pos,"color":1,"amount":60})
	_frame(s)
	assert_int(s.cargo_used()).is_equal(1)
	assert_int(s.gas_cargo[0].amount).is_equal(100)
	assert_int(s.gas_drops[0].amount).is_equal(45)
	assert_int(s.gas_drops[1].amount).is_equal(20)
	s.dock()
	assert_int(s.gas_bank[1]).is_equal(100)
	assert_int(s.gas_bank[2]).is_zero()
	s.levels.cargo = 2
	_frame(s)
	s.dock()
	assert_int(s.gas_bank[1]).is_equal(120)
	assert_int(s.gas_bank[2]).is_equal(45)
	s.lumen = 4
	assert_bool(s.convert_gas(1)).is_true()
	assert_bool(s.convert_gas(1) or s.convert_gas(2)).is_false()
	assert_int(s.lumen).is_equal(2)
	assert_int(s.gas_bank[1]).is_equal(20)
	assert_int(s.gas_bank[2]).is_equal(45)

func test_a_large_pocket_can_fill_multiple_vials_without_overflow_loss() -> void:
	var s := Rush.new("Nox")
	s.enemies.clear()
	var at: Vector2 = s.world.gas_zones[0].get_center()
	s.levels.vacuum = 4
	s._land_capsule({"p":at,"mode":s.SUCTION+1})
	assert_int(s.gas_drops.size()).is_equal(2)
	assert_int(s.gas_drops[0].amount).is_equal(100)
	assert_int(s.gas_drops[1].amount).is_equal(53)
	s.levels.cargo = 2
	s.pos = at
	_frame(s)
	assert_bool(s.gas_drops.is_empty()).is_true()
	assert_int(s.cargo_used()).is_equal(2)

func test_crew_and_gas_share_one_slot_and_full_pickups_stay_in_the_world() -> void:
	var s := _run()
	var f: Dictionary = s.friends[0]
	f.p = s.pos
	f.home = s.pos
	s.update_friends(STEP)
	assert_int(s.cargo_used()).is_equal(1)
	s.gas_drops.append({"p":s.pos,"color":2,"amount":65})
	_frame(s)
	assert_int(s.gas_drops.size()).is_equal(1)
	assert_bool(s.dock()).is_true()
	_frame(s)
	assert_int(s.gas_drops.size()).is_zero()
	assert_int(s.cargo_used()).is_equal(1)
	var next: Dictionary = s.friends[1]
	next.p = s.pos
	next.home = s.pos
	_frame(s)
	assert_bool(s.joined.has(next.kind)).is_false()
	assert_bool(s.dock()).is_true()
	_frame(s)
	assert_bool(s.transporting(next.kind)).is_true()

func test_death_rolls_back_only_the_trip_and_allows_recapture() -> void:
	var s := _run()
	_take(s,2)
	_take(s,1)
	s.gas_cargo.append({"color":2,"amount":100})
	s.levels.cargo = 2
	s.joined.mossback = 0
	s.dock()
	assert_bool(s.convert_gas(2)).is_true()
	_take(s,2)
	_take(s,1)
	assert_int(s.risk_count()).is_equal(2)
	assert_int(s.risk_lumen()).is_equal(3)
	s.pos = Vector2(-1.5, Rush.HALF.y)
	s.gas_cargo.append({"color":1,"amount":100})
	s.joined.luccivola = 1
	s.hearts = 0
	_frame(s)
	assert_bool(s.ended and not s.won).is_true()
	assert_int(s.cargo_used()).is_zero()
	assert_int(s.gas_ammo[2]).is_equal(1)
	assert_int(s.lumen).is_equal(1)
	assert_int(s.gems).is_equal(3)
	assert_int(s.blue_available).is_equal(1)
	assert_int(s.gem_counts.gold).is_equal(1)
	assert_int(s.gem_counts.blue).is_equal(1)
	assert_bool(s.joined.has("mossback") and not s.joined.has("luccivola")).is_true()
	assert_int(s.lost_crystals).is_equal(2)
	assert_int(s.lost_bubbles).is_equal(2)
	var map := s.world
	s.respawn()
	assert_bool(s.world==map and not s.ended and s.at_ship()).is_true()
	assert_int(s.hearts).is_equal(3)
	assert_bool(s.friends[0].p.distance_to(s.world.site.roost)<.5).is_true()

func test_blue_spent_on_cubes_is_not_debited_again_on_loss() -> void:
	var s := _run()
	_take(s,1)
	s.dock()
	_take(s,1)
	assert_bool(s.build_cube(Vector2i(-11,1))).is_true()
	assert_int(s.risk_count()).is_zero()
	s.hearts = 0
	_frame(s)
	assert_int(s.blue_available).is_equal(1)
	assert_int(s.lumen).is_equal(1)
	assert_int(s.gems).is_equal(1)

func test_independent_radius_upgrades_and_ten_slots_max() -> void:
	var s := _run()
	s.lumen = 500
	var original: float = s.bomb_radius()
	var intake: float = s.vacuum_radius()
	assert_bool(s.upgrade("bomb")).is_true()
	assert_float(s.bomb_radius()).is_greater(original)
	assert_float(s.vacuum_radius()).is_equal(intake)
	assert_bool(s.upgrade("vacuum")).is_true()
	assert_float(s.vacuum_radius()).is_greater(intake)
	for i in 9:
		assert_bool(s.upgrade("cargo")).is_true()
	assert_int(s.levels.cargo).is_equal(10)
	assert_bool(s.upgrade("cargo")).is_false()

func test_q_only_detonates_the_normal_projectile_and_never_the_collector() -> void:
	var s := _run()
	s.launch_bomb(Rush.SUCTION,1.)
	for i in 12:
		_frame(s)
	s.launch_bomb(Rush.NORMAL,1.)
	assert_int(s.flights.size()).is_equal(2)
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,true)
	assert_int(s.flights.size()).is_equal(1)
	assert_int(s.flights[0].mode).is_equal(Rush.SUCTION)
	assert_int(s.bombs).is_equal(2)
	assert_bool(s.gas_drops.is_empty()).is_true()

func test_gas_round_costs_one_prepared_bomb_and_is_only_visual() -> void:
	var s := _run()
	s.gas_ammo[1] = 1
	s.mode = Rush.SUCTION+1
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.GAS)
	s.pos = s.world.gas_zones[0].get_center()
	s.launch_bomb(s.mode,.05)
	for i in 85:
		s.update_bombs(STEP)
	assert_int(s.gas_ammo[1]).is_zero()
	assert_int(s.bombs).is_equal(4)
	assert_bool(s.events.any(func(e): return e.kind=="gas_release" and e.value==1)).is_true()
	assert_int(s.world.cloud(s.pos)).is_equal(1)
	assert_int(s.dug).is_zero()
	assert_bool(s.gas_drops.is_empty()).is_true()
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.RAY)

func test_aim_charge_changes_landing_and_caps_at_full_power() -> void:
	var distances := []
	for frames in [1,20,60,95]:
		var s := _run()
		s.pos = Vector2(-4.5,s.HALF.y)
		s.mode = Rush.NORMAL
		for i in frames:
			s.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
		assert_int(s.bombs).is_equal(4)
		for i in 165:
			_frame(s)
			if not s.placed.is_empty():
				break
		assert_int(s.placed.size()).is_equal(1)
		distances.append(s.placed[0].x-s.pos.x)
	assert_float(distances[0]).is_equal_approx(0.,.01)
	assert_float(distances[1]).is_greater(1.)
	assert_float(distances[2]).is_greater(distances[1]+1.)
	assert_float(distances[2]).is_equal_approx(distances[3],.01)

func test_gas_and_diamonds_only_become_secure_at_dock() -> void:
	var s := _run()
	s.gems = 48
	s.lumen = 48
	s.aboard = {"luccivola":true,"mossback":true,"echofin":true}
	s.joined = s.aboard.duplicate()
	_take(s,2)
	_frame(s)
	assert_int(s.banked_progress()).is_equal(48)
	assert_bool(s.won).is_false()
	s.gas_cargo.append({"color":1,"amount":100})
	assert_bool(s.dock()).is_true()
	assert_bool(s.convert_gas(1)).is_true()
	_frame(s)
	assert_int(s.lumen).is_equal(48)
	assert_int(s.banked_progress()).is_equal(50)
	assert_bool(s.won).is_true()
