extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func _scene() -> Rush:
	var s := Rush.new()
	s.enemies.clear()
	s.thief.delay = INF # Test suction without a visiting thief.
	s.loot.clear()
	s.mode = Rush.SUCTION
	s.pos = Vector2(4.5,-4.+Rush.HALF.y)
	s.shatter(Vector2(4.,-2.5),1.42)
	s.loot.clear()
	return s

func _aim(s: Rush, count: int, fire := true, direction := Vector2.ZERO) -> void:
	for i in count:
		var aim := direction if direction!=Vector2.ZERO else s.pos.direction_to(s.world.gas_zones[0].get_center())
		s.tick(STEP,Vector2.ZERO,aim,false,false,fire,false,false)

func test_a_single_intake_collects_as_you_hold_with_no_projectile_or_charge() -> void:
	var s := _scene()
	s.bombs = 0
	_aim(s,45)
	assert_int(s.gas_cargo.size()).is_equal(1)
	var left: int = s.world.pockets[0].points.size()
	assert_int(left).is_between(60,98)
	assert_float(s.winding).is_zero()
	_aim(s,10,false)
	assert_int(s.world.pockets[0].points.size()).is_equal(left)
	assert_bool(s.flights.is_empty()).is_true()
	assert_int(s.bombs).is_zero()
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.RAY)

func test_holding_at_the_edge_cannot_clear_ocra_but_closing_in_finishes_the_vial() -> void:
	var s := _scene()
	s.pos.x = 4.1
	_aim(s,230)
	var left: int = s.world.pockets[0].points.size()
	assert_int(left).is_between(20,95)
	s.pos.x = 5.85
	_aim(s,260)
	assert_bool(s.world.pockets[0].points.is_empty()).is_true()
	assert_int(s.gas_cargo.size()).is_equal(1)
	if not s.gas_cargo.is_empty():
		assert_int(s.gas_cargo[0].amount).is_equal(100)
	assert_int(s.bombs).is_equal(4)

func test_intake_needs_a_clear_cone_and_cannot_drain_a_pocket_behind_rock() -> void:
	var s := _scene()
	_aim(s,45,true,Vector2.LEFT)
	assert_bool(s.gas_cargo.is_empty()).is_true()
	s.pos.x = 3.95
	for y in range(-4,-1):
		s.world.cells[Vector2i(4,y)] = Rush.Burrow.CORE
	s.levels.vacuum = 4
	_aim(s,90)
	assert_int(s.world.pockets[0].points.size()).is_equal(100)
	assert_bool(s.gas_cargo.is_empty()).is_true()

func test_a_full_pack_blocks_other_colours_but_accepts_the_last_few_percent() -> void:
	var s := _scene()
	s.gas_cargo.append({"color":2,"amount":65})
	_aim(s,40)
	assert_int(s.world.pockets[0].points.size()).is_equal(100)
	s.gas_cargo[0] = {"color":1,"amount":94}
	_aim(s,60)
	assert_int(s.gas_cargo[0].amount).is_equal(100)
	assert_int(s.world.pockets[0].points.size()).is_equal(94)

func test_water_and_a_change_of_tool_cancel_suction_without_firing() -> void:
	var s := _scene()
	_aim(s,12)
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.RAY)
	assert_bool(s.flights.is_empty()).is_true()
	s.mode = Rush.SUCTION
	s.pos = s.world.pools[1].get_center()
	_aim(s,20)
	_aim(s,2,false)
	assert_bool(s.swimming).is_true()
	assert_bool(s.flights.is_empty()).is_true()
	assert_float(s.winding).is_zero()

func test_a_full_vial_from_outside_leaves_the_suit_clean() -> void:
	var s := _scene()
	s.levels.vacuum = 2
	s.pos.x = s.world.gas_zones[0].position.x-.1
	assert_int(s.world.cloud(s.pos)).is_zero()
	_aim(s,270)
	assert_int(s.gas_cargo[0].amount).is_equal(100)
	assert_float(s.stain).is_zero()
	assert_int(s.chemical).is_zero()

func test_only_walking_into_the_cloud_contaminates_during_collection() -> void:
	var s := _scene()
	_aim(s,75)
	assert_float(s.stain).is_zero()
	s.pos = s.world.gas_zones[0].get_center()
	_aim(s,4,true,Vector2.RIGHT)
	assert_float(s.stain).is_greater(0.)
	assert_int(s.chemical).is_equal(1)

func test_sporello_protects_the_suit_while_the_filter_slows_contamination() -> void:
	var baseline := _scene()
	var filtered := _scene()
	var protected := _scene()
	filtered.levels.filter = 4
	protected.squad.append("sporello")
	for s in [baseline,filtered,protected]:
		s.pos = s.world.gas_zones[0].get_center()
		_aim(s,30,true,Vector2.RIGHT)
		assert_int(s.gas_cargo.size()).is_equal(1)
	assert_float(baseline.stain).is_greater(filtered.stain)
	assert_float(filtered.stain).is_greater(0.)
	assert_float(protected.stain).is_zero()
	assert_int(protected.gas_cargo[0].amount).is_equal(baseline.gas_cargo[0].amount)

func test_nox_seals_one_violet_vial_per_press_and_preserves_every_remaining_sample() -> void:
	var s := Rush.new("Nox")
	s.enemies.clear()
	s.thief.delay = INF # Test suction without a visiting thief.
	s.loot.clear()
	s.mode = s.SUCTION
	s.levels.cargo = 2
	s.levels.vacuum = 4
	s.pos = Vector2(s.world.gas_zones[0].position.x-.1,-5.+s.HALF.y)
	assert_int(s.world.cloud(s.pos)).is_zero()
	_aim(s,260)
	var pocket := s.world.pockets[0]
	assert_float(s.stain).is_zero()
	assert_int(s.gas_cargo.size()).is_equal(1)
	assert_int(pocket.points.size()).is_equal(53)
	assert_bool(s.intake.sealed).is_true()
	_aim(s,2,false)
	s.pos.x = 6.4
	_aim(s,210)
	assert_int(s.gas_cargo.size()).is_equal(2)
	assert_int(pocket.points.size()).is_zero()
	s.pos = Rush.START
	s.dock()
	assert_int(s.gas_bank[1]).is_zero()
	assert_int(s.gas_bank[2]).is_equal(153)
