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

func _take(s: Rush, kind: String) -> void:
	s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":kind})
	s.update_loot(STEP)

# Disturb a known set of samples to test the density field independently of aiming.
func _cut(pocket, at: Vector2, radius: float) -> int:
	var indices := PackedInt32Array()
	for i in pocket.points.size():
		if at.distance_squared_to(pocket.points[i])<=radius*radius:
			indices.append(i)
	pocket.take(indices,at)
	return indices.size()

func test_only_a_successful_return_washes_the_suit_without_healing_or_spending() -> void:
	for color in [1,2]:
		var s := _run()
		s.hearts = 1
		s.stain = 1.
		s.chemical = color
		s.acid = color
		s.cloud_id = color
		s.intake.held = true
		s.gas_cargo.append({"color":color,"amount":42})
		s.pos = Vector2(5.,s.HALF.y)
		assert_bool(s.dock()).is_false()
		assert_float(s.stain).is_equal(1.)
		s.pos = s.START
		assert_bool(s.dock()).is_true()
		assert_float(s.stain).is_zero()
		assert_bool(s.suit_tint()==Color.TRANSPARENT).is_true()
		assert_int(s.acid+s.chemical+s.cloud_id).is_zero()
		assert_bool(s.intake.held).is_false()
		assert_float(s.hearts).is_equal(1.)
		assert_int(s.diamond_balance).is_zero()
		assert_int(s.gas_bank[color]).is_equal(42)

func test_each_colour_combines_across_visits_and_costs_two_diamond_balance() -> void:
	for color in [1,2]:
		var s := _run()
		s.diamond_balance = 10
		s.gas_cargo.append({"color":color,"amount":60})
		assert_bool(s.dock()).is_true()
		assert_bool(s.convert_gas(color)).is_false()
		assert_int(s.diamond_balance).is_equal(10)
		assert_int(s.gas_bank[color]).is_equal(60)
		s.gas_cargo.append({"color":color,"amount":60})
		assert_bool(s.dock()).is_true()
		s.diamond_balance = 1
		assert_bool(s.convert_gas(color)).is_false()
		assert_int(s.gas_bank[color]).is_equal(120)
		s.diamond_balance = 2
		assert_bool(s.convert_gas(color)).is_true()
		assert_int(s.diamond_balance).is_zero()
		assert_int(s.gas_ammo[color]).is_equal(1)
		assert_int(s.gas_bank[color]).is_equal(20)
		assert_int(s.gas_bank[3-color]).is_zero()

func test_gas_closes_the_hole_but_never_replaces_extracted_volume() -> void:
	var s := _run()
	var c: Vector2 = s.world.gas_zones[0].get_center()
	var first: int = _cut(s.world.pockets[0],c,.8)
	assert_int(first).is_between(20,30)
	assert_int(s.world.cloud(c)).is_zero()
	assert_int(s.world.cloud(c+Vector2.RIGHT)).is_equal(1)
	assert_int(_cut(s.world.pockets[0],c,.8)).is_zero()
	for i in 45:
		_frame(s)
	assert_int(s.world.cloud(c)).is_equal(1)
	var next: int = _cut(s.world.pockets[0],c,.8)
	assert_int(next).is_greater(0)
	for i in 8:
		_frame(s)
	var rest: int = _cut(s.world.pockets[0],c,4.)
	assert_int(first+next+rest).is_equal(100)
	for i in 90:
		_frame(s)
	assert_int(_cut(s.world.pockets[0],c,4.)).is_zero()
	assert_int(s.world.cloud(c)).is_zero()

func _mean_x(points: PackedVector2Array) -> float:
	var total := 0.
	for p in points:
		total += p.x
	return total/points.size()

func test_side_suction_sends_a_damped_wave_through_the_remaining_gas() -> void:
	var pocket = _run().world.pockets[0]
	var center: Vector2 = pocket.area.get_center()
	var removed: int = _cut(pocket,center+Vector2(1.65,0.),2.)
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
	var first := _cut(pocket,center+Vector2.RIGHT*1.65,2.)
	s.world.step_gas(.62)
	var at := center+Vector2.RIGHT*.7
	var outside := PackedVector2Array()
	for p in pocket.points:
		if p.distance_squared_to(at)>1.:
			outside.append(p)
	var second := _cut(pocket,at,1.)
	assert_int(second).is_greater(0)
	assert_int(outside.size()).is_greater(0)
	assert_bool(pocket.points==outside).is_true()
	assert_int(s.world.cloud(at)).is_zero()
	s.world.step_gas(2.)
	assert_int(first+second+pocket.points.size()).is_equal(pocket.capacity)

func test_gas_and_new_crew_share_the_same_slot_until_docked() -> void:
	var s := _run()
	s.gas_cargo.append({"color":2,"amount":65})
	var f: Dictionary = s.friends[0]
	f.p = s.pos
	f.home = s.pos
	s.update_friends(STEP)
	assert_bool(s.joined.has(f.kind)).is_false()
	assert_bool(s.dock()).is_true()
	_frame(s)
	assert_bool(s.transporting(f.kind)).is_true()
	assert_bool(s.can_carry_gas(2)).is_false()
	assert_bool(s.dock()).is_true()
	assert_bool(s.can_carry_gas(2)).is_true()

func test_death_rolls_back_only_the_trip_and_allows_recapture() -> void:
	var s := _run()
	_take(s,"green")
	_take(s,"blue")
	s.gas_cargo.append({"color":2,"amount":100})
	s.levels.cargo = 2
	s.joined.mossback = 0
	s.dock()
	assert_bool(s.convert_gas(2)).is_true()
	_take(s,"green")
	_take(s,"blue")
	assert_int(s.risk_count()).is_equal(2)
	assert_int(s.risk_value()).is_equal(3)
	s.pos = Vector2(-1.5, Rush.HALF.y)
	s.gas_cargo.append({"color":1,"amount":100})
	s.joined.luccivola = 1
	s.hearts = 0
	_frame(s)
	assert_bool(s.ended and not s.won).is_true()
	assert_int(s.cargo_used()).is_zero()
	assert_int(s.gas_ammo[2]).is_equal(1)
	assert_int(s.diamond_balance).is_equal(1)
	assert_int(s.gems).is_equal(3)
	assert_int(s.blue_available).is_equal(1)
	assert_int(s.gem_counts.green).is_equal(1)
	assert_int(s.gem_counts.blue).is_equal(1)
	assert_bool(s.joined.has("mossback") and not s.joined.has("luccivola")).is_true()
	assert_int(s.lost_crystals).is_equal(2)
	assert_int(s.lost_bubbles).is_equal(2)
	var map := s.world
	s.respawn()
	assert_bool(s.world==map and not s.ended and s.at_ship()).is_true()
	assert_float(s.hearts).is_equal(3.)
	assert_bool(s.friends[0].p.distance_to(s.world.site.roost)<.5).is_true()

func test_blue_spent_on_cubes_is_not_debited_again_on_loss() -> void:
	var s := _run()
	s.belt.discover("builder")
	s.belt.equip(s,"builder",0)
	_take(s,"blue")
	s.dock()
	_take(s,"blue")
	assert_bool(s.build_cube(Vector2i(-11,1))).is_true()
	assert_int(s.risk_count()).is_zero()
	s.hearts = 0
	_frame(s)
	assert_int(s.blue_available).is_equal(1)
	assert_int(s.diamond_balance).is_equal(1)
	assert_int(s.gems).is_equal(1)

func test_independent_radius_upgrades_and_three_slots_max() -> void:
	var s := _run()
	s.diamond_balance = 500
	var original: float = s.bomb_radius()
	var intake: float = s.vacuum_reach()
	assert_bool(s.upgrade("bomb")).is_true()
	assert_float(s.bomb_radius()).is_greater(original)
	assert_float(s.vacuum_reach()).is_equal(intake)
	assert_bool(s.upgrade("vacuum")).is_true()
	assert_float(s.vacuum_reach()).is_greater(intake)
	for i in 2:
		assert_bool(s.upgrade("cargo")).is_true()
	assert_int(s.levels.cargo).is_equal(3)
	assert_bool(s.upgrade("cargo")).is_false()

func test_team_capacity_is_independent_from_bubbles() -> void:
	var s := Rush.new("Ocra",1,2,false,false,true,{})
	s.diamond_balance = 30
	for kind in ["luccivola","mossback","echofin"]:
		if kind!="luccivola":
			s.studied[kind] = true
		s.joined[kind] = s.joined.size()
		s.dock()
	assert_int(s.squad.size()).is_equal(1)
	assert_bool(s.toggle_companion("mossback")).is_false()
	assert_bool(s.upgrade("cargo")).is_true()
	assert_bool(s.toggle_companion("mossback")).is_false()
	assert_bool(s.upgrade("team")).is_true()
	assert_bool(s.toggle_companion("mossback")).is_true()
	assert_bool(s.toggle_companion("echofin")).is_false()
	assert_bool(s.upgrade("team")).is_true()
	assert_int(s.levels.cargo).is_equal(2)
	assert_bool(s.upgrade("cargo")).is_true()
	assert_bool(s.toggle_companion("echofin")).is_true()
	assert_int(s.cargo_used()).is_zero()
	assert_int(s.diamond_balance).is_zero()

func test_mixed_bubbles_share_capacity_and_only_bank_at_ship() -> void:
	var s := _run()
	s.diamond_balance = 15
	s.gadget_cargo.append({"gadget":"lamp","p":s.pos})
	_take(s,Rush.FUNGUS_PIECE)
	assert_int(s.loot.size()).is_equal(1)
	assert_bool(s.upgrade("cargo")).is_true()
	s.update_loot(STEP)
	_take(s,Rush.FUNGUS_PIECE)
	assert_int(s.cargo_used()).is_equal(2)
	assert_bool(s.upgrade("cargo")).is_true()
	assert_int(s.diamond_balance).is_zero()
	s.joined[s.friends[0].kind] = 0
	assert_int(s.cargo_used()).is_equal(3)
	assert_bool(s.belt.found.has("lamp")).is_false()
	assert_bool(s.dock()).is_true()
	assert_int(s.cargo_used()).is_zero()
	assert_int(s.belt.stock.lamp).is_equal(1)
	assert_int(s.stored_ingredients[Rush.FUNGUS_PIECE]).is_equal(2)
	assert_bool(s.aboard.has(s.friends[0].kind)).is_true()

func test_q_only_detonates_the_normal_projectile_and_never_the_prepared_gas() -> void:
	var s := _run()
	s.gas_ammo[1] = 1
	s.launch_bomb(Rush.GAS,1.)
	for i in 12:
		_frame(s)
	s.launch_bomb(Rush.NORMAL,1.)
	assert_int(s.flights.size()).is_equal(2)
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,true)
	assert_int(s.flights.size()).is_equal(1)
	assert_int(s.flights[0].mode).is_equal(Rush.GAS)
	assert_int(s.bombs).is_equal(3)

func test_gas_round_costs_one_prepared_bomb_and_preserves_a_natural_pocket() -> void:
	var s := _run()
	s.gas_ammo[1] = 1
	s.mode = Rush.SUCTION
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.GAS)
	s.pos = s.world.gas_zones[0].get_center()
	s.launch_bomb(s.mode,.05)
	for i in 85:
		s.update_bombs(STEP)
	assert_int(s.gas_ammo[1]).is_zero()
	assert_int(s.bombs).is_equal(4)
	assert_bool(s.events.any(func(e): return e.kind=="gas_release" and e.value==1)).is_true()
	assert_int(s.gas_bursts.size()).is_equal(1)
	assert_int(s.world.cloud(s.pos)).is_equal(1)
	assert_int(s.dug).is_zero()
	assert_bool(s.gas_cargo.is_empty()).is_true()
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.RAY)

func test_special_cloud_respects_rock_cannot_be_vacuumed_and_expires() -> void:
	for color in [1,2]:
		var s := _run()
		s.pos = Vector2(1.,Rush.HALF.y)
		s.aim = Vector2.RIGHT
		s.world.cells[Vector2i(2,0)] = s.world.DIRT
		s.gas_ammo[color] = 1
		s.launch_bomb(Rush.GAS+color-1,.05)
		for i in 30:
			s.update_bombs(STEP)
		assert_int(s.gas_bursts.size()).is_equal(1)
		var cloud = s.gas_bursts.front()
		assert_int(cloud.color).is_equal(color)
		assert_bool(cloud.covers(s.world,Vector2(1.7,.5))).is_true()
		assert_bool(cloud.covers(s.world,Vector2(3.1,.5))).is_false()
		assert_bool(s.world.solid(Vector2(2.5,.5))).is_true()
		s.pos.x = -.3
		for i in 100:
			s.intake.step(s,STEP,true)
			s.update_bombs(STEP)
		assert_array(s.gas_cargo).is_empty()
		assert_int(s.gas_bursts.size()).is_equal(1)
		for i in 150:
			s.update_bombs(STEP)
		assert_array(s.gas_bursts).is_empty()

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
	assert_float(distances[0]).is_greater(.82)
	assert_float(distances[1]).is_greater(distances[0])
	assert_float(distances[2]).is_greater(distances[1]+1.)
	assert_float(distances[2]).is_equal_approx(distances[3],.01)

func test_gas_and_diamonds_only_become_secure_at_dock() -> void:
	var s := _run()
	s.gems = 48
	s.diamond_balance = 48
	s.aboard.luccivola = true
	s.joined = s.aboard.duplicate()
	_take(s,"green")
	_frame(s)
	assert_int(s.banked_progress()).is_equal(48)
	assert_bool(s.won).is_false()
	s.gas_cargo.append({"color":1,"amount":100})
	assert_bool(s.dock()).is_true()
	assert_bool(s.convert_gas(1)).is_true()
	_frame(s)
	assert_int(s.diamond_balance).is_equal(48)
	assert_int(s.banked_progress()).is_equal(50)
	assert_bool(s.won).is_true()
