extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const STEP := 1./60.

func _start(blue := 4) -> Rush:
	var s := Rush.new()
	s.belt.discover("builder")
	s.belt.equip(s,"builder",0)
	s.enemies.clear()
	s.loot.clear()
	for i in blue:
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"blue"})
	s.update_loot(STEP)
	s.pos = Vector2(.5,Rush.HALF.y)
	return s

func test_a_cube_spends_one_blue_and_never_earns_back_points_or_loot() -> void:
	var s := _start()
	# Keep the area of the dash clear of natural, score-bearing rock.
	s.pos.y = 1.65
	var cell := Vector2i(2,1)
	var center := Vector2(cell)+Vector2(.5,.5)
	var score := s.score
	var balance := 4
	for tool in [Map.Tool.RAY,Map.Tool.BOMB,Map.Tool.DASH]:
		s.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false,false,false,center)
		assert_bool(s.world.solid(center)).is_true()
		assert_bool(s.world.blocked(center,Rush.HALF)).is_true()
		assert_bool(s.build_cube(cell)).is_false()
		balance -= 1
		assert_int(s.blue_available).is_equal(balance)
		assert_int(s.diamond_balance).is_equal(balance)
		s.shatter(center,.58,Vector2.ZERO if tool==Map.Tool.BOMB else Vector2.RIGHT,tool)
		assert_bool(s.world.solid(center)).is_false()
		assert_array(s.loot).is_empty()
		assert_int(s.score).is_equal(score)
		assert_int(s.dug).is_zero()
		assert_int(s.gem_counts.blue).is_equal(4)
		assert_int(s.gems).is_equal(4)

func test_lab_uses_other_diamond_balance_first_and_green_cannot_buy_blue_cubes() -> void:
	var s := _start(5)
	s.pos = Rush.START
	s.drop(s.pos,1,"green")
	s.loot[0].age = 1.
	s.update_loot(STEP)
	assert_bool(s.upgrade("magnet")).is_true()
	assert_int(s.blue_available).is_equal(2)
	assert_bool(s.build_cube(Vector2i(-2,0))).is_true()
	assert_bool(s.build_cube(Vector2i(-3,0))).is_true()
	s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"green"})
	s.update_loot(STEP)
	assert_int(s.diamond_balance).is_equal(2)
	assert_bool(s.build_cube(Vector2i(-11,0))).is_false()
	assert_int(s.gems).is_equal(9)

func test_invalid_target_never_spends_or_mines_through_a_wall() -> void:
	var s := _start()
	s.world.cells[Vector2i(2,0)] = Map.STONE
	s.spawn_blob("red",Vector2(-1.5,.53))
	s.placed.append(Vector2(1.5,.5))
	for cell in [Vector2i(0,0), Vector2i(-2,0), Vector2i(1,0), Vector2i(2,0), Vector2i(3,0), Vector2i(9,0)]:
		assert_bool(s.build_cube(cell)).is_false()
	s.pos = Rush.START
	for cell in [Vector2i(-7,-1),Vector2i(-5,1),Vector2i(-6,-1)]:
		assert_bool(s.build_cube(cell)).is_false()
	s.pos = s.world.pools[0].get_center()
	s.update_immersion()
	assert_bool(s.build_cube(Vector2i(-11,-7))).is_false()
	assert_int(s.blue_available).is_equal(4)
	assert_int(s.world.cells[Vector2i(2,0)]).is_equal(Map.STONE)

func test_walkway_over_acid_can_be_cut_out_from_under_the_player() -> void:
	var s := _start()
	var pool: Rect2 = s.world.pools[2]
	var x := floori(pool.get_center().x)
	var y := ceili(pool.end.y)
	for col in range(x-2,x+3):
		for row in range(y,y+4):
			s.world.cells.erase(Vector2i(col,row))
	s.pos = Vector2(x+.5,y+2.7)
	var volume := s.world.liquid.water.duplicate()
	assert_bool(s.build_cube(Vector2i(x,y-1))).is_false()
	for col in range(x-1,x+2):
		assert_bool(s.build_cube(Vector2i(col,y))).is_true()
	for i in 30:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_bool(s.grounded).is_true()
	assert_bool(s.world.liquid.water==volume).is_true()
	s.shatter(Vector2(x+.5,y+.5),.55)
	for i in 35:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_bool(s.swimming and s.acid>0).is_true()
	assert_int(s.blue_available).is_equal(1)
	assert_array(s.loot).is_empty()

func test_a_plug_stops_a_waterfall_until_the_cube_is_removed() -> void:
	var s := _start()
	s.pos = Vector2(6.5,-7.)
	var cell := Vector2i(7,-8)
	var below := Vector2(7.5,-8.5)
	assert_bool(s.world.shower(below)).is_true()
	assert_bool(s.build_cube(cell)).is_true()
	assert_bool(s.world.shower(below)).is_false()
	assert_bool(s.world.shower(Vector2(8.5,-8.5))).is_true()
	s.shatter(Vector2(7.5,-7.5),.55)
	assert_bool(s.world.shower(below)).is_true()
	assert_int(s.blue_available).is_equal(3)

func test_a_cube_cannot_close_a_lake_gate_or_bury_a_custom_ladder() -> void:
	var s := _start()
	var gate := s.world.gates[1]
	s.pos = Vector2(gate)+Vector2(1.5,1.)
	s.squad.append("luccivola")
	s.update_friends(STEP)
	assert_bool(s.lake_open()).is_true()
	assert_bool(s.build_cube(gate)).is_false()
	assert_bool(s.build_cube(gate+Vector2i.DOWN)).is_false()
	s.pos = Vector2(-2.5,-3.3)
	assert_int(s.world.extend_ladder(Vector2(-.5,-3.3))).is_greater(0)
	assert_bool(s.build_cube(Vector2i(-1,-4))).is_false()
	assert_int(s.blue_available).is_equal(4)
