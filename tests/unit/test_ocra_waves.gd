extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.
const AT := Vector2(10.,.18)

func _room() -> Rush:
	var s := Rush.new()
	s.enemies.clear()
	s.loot.clear()
	s.pos = Vector2(1.,Rush.HALF.y)
	for x in range(2,20):
		s.world.cells[Vector2i(x,-1)] = Rush.Burrow.CORE
	return s

func _gem(s: Rush, p: Vector2) -> Dictionary:
	var g := {"p":p,"v":Vector2.ZERO,"age":1.,"value":1}
	s.loot.append(g)
	return g

func _burst(s: Rush) -> void:
	s.placed.append(AT)
	s.chain_wait = 0.
	s.update_bombs(STEP)

func _advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)

func test_blast_kicks_settled_and_floating_diamonds_and_a_partial_vial() -> void:
	var s := _room()
	s.drop(Vector2(9.,.5),1,true)
	_advance(s,110)
	var gold := s.loot[0]
	var blue := _gem(s,Vector2(11.,.45))
	var far := _gem(s,Vector2(18.,.45))
	var bubble := {"p":Vector2(11.5,.17),"color":1,"amount":60}
	s.gas_drops.append(bubble)
	_burst(s)
	_advance(s,8)
	assert_float(gold.p.x).is_less(8.82)
	assert_float(blue.p.x).is_greater(11.2)
	assert_float(blue.p.y).is_greater(.6)
	assert_float(bubble.p.x).is_greater(11.6)
	assert_float(bubble.p.y).is_greater(.25)
	assert_vector(far.p).is_equal(Vector2(18.,.45))
	_advance(s,140)
	assert_bool(gold.has("floor_y") and blue.has("floor_y")).is_true()
	assert_float(bubble.p.y).is_equal_approx(.17,.002)
	s.pos = bubble.p+Vector2(0,.5)
	_advance(s,1)
	assert_int(s.gas_cargo.size()).is_equal(1)
	assert_int(s.gas_cargo[0].amount).is_equal(60)

func test_wave_spares_and_pushes_survivors_and_wildlife() -> void:
	for kind in ["red","green","violet"]:
		var s := _room()
		s.spawn_blob(kind,Vector2(14.,Rush.Blobs.HALF[kind].y))
		s.spawn_blob(kind,Vector2(12.,.65))
		var moss := s.friends[1]
		moss.p = Vector2(8.,Rush.MOSS_HALF.y)
		moss.home = moss.p
		moss.phase = 0.
		_burst(s)
		_advance(s,8)
		assert_int(s.popped).is_equal(1)
		assert_int(s.enemies.size()).is_equal(1)
		assert_float(s.enemies[0].p.x).is_greater(14.15)
		assert_float(moss.p.x).is_less(7.85)
		assert_float(moss.p.y).is_greater(Rush.MOSS_HALF.y+.06)
		assert_int(s.loot.size()).is_equal(1)
		assert_str(s.loot[0].rare).is_equal(kind)
		_advance(s,60)
		assert_float(moss.p.y).is_equal_approx(Rush.MOSS_HALF.y,.002)

func test_wall_shields_before_excavation_and_chain_keeps_loot_in_bounds() -> void:
	var s := _room()
	s.world.cells[Vector2i(11,0)] = Rush.Burrow.CYAN
	var hidden := _gem(s,Vector2(12.5,.4))
	_burst(s)
	_advance(s,5)
	assert_vector(hidden.p).is_equal(Vector2(12.5,.4))
	assert_bool(s.world.cells.has(Vector2i(11,0))).is_false()
	for y in range(6):
		s.world.cells[Vector2i(13,y)] = Rush.Burrow.CORE
	s.placed.append_array([AT,AT,AT])
	s.chain_wait = 0.
	_advance(s,35)
	assert_int(s.loot.size()).is_equal(4)
	assert_bool(hidden.has("launch")).is_true()
	for g in s.loot:
		assert_float(g.p.x).is_less(13.)
		assert_bool(s.world.solid(g.p)).is_false()
		assert_float(g.v.length()).is_less(13.)

func test_vacuum_tugs_inward_and_leaves_new_vial_at_the_impact() -> void:
	var s := _room()
	var p: Vector2 = s.world.gas_zones[0].get_center()
	var gem := _gem(s,p+Vector2.RIGHT)
	s.spawn_blob("violet",p+Vector2.LEFT)
	s._land_capsule({"mode":Rush.SUCTION,"p":p})
	_advance(s,7)
	assert_float(gem.p.x).is_less(p.x+.86)
	assert_float(s.enemies[0].p.x).is_greater(p.x-.86)
	assert_vector(s.gas_drops[0].p).is_equal(p)
	assert_int(s.popped).is_zero()

func test_landing_jostles_nearby_gems_before_q_without_excavating() -> void:
	var s := _room()
	var gem := _gem(s,AT+Vector2(.6,.11))
	s.flights.append({"mode":Rush.NORMAL,"p":AT,"v":Vector2(0,-6),"bounces":0})
	_advance(s,4)
	assert_float(gem.p.y).is_greater(AT.y+.15)
	assert_int(s.dug).is_zero()
	assert_int(s.active_bombs()).is_equal(1)

func test_a_blast_stirs_a_partially_collected_cloud_without_creating_more_gas() -> void:
	var s := _room()
	var zone := s.world.pockets[0]
	var center := zone.area.get_center()
	var taken := s.world.extract_gas(center,.8,1)
	s.world.step_gas(.22)
	var before := zone.points.duplicate()
	s.placed.append(center+Vector2.RIGHT)
	s.chain_wait = 0.
	s.update_bombs(STEP)
	assert_bool(zone.points==before).is_true()
	s.world.step_gas(.65)
	assert_bool(zone.points!=before).is_true()
	s.world.step_gas(2.)
	assert_int(s.world.extract_gas(center,4.,1)+taken).is_equal(zone.capacity)

func test_blast_moves_a_swimmer_inside_the_pool_and_does_not_detach_cargo() -> void:
	var s := _room()
	var fish := s.friends[2]
	var start: Vector2 = fish.p
	# Isolate the wave from drainage through the breakable shelf.
	for cell: Vector2i in s.world.cells:
		if s.world.site.lake.has_point(cell):
			s.world.cells[cell] = Rush.Burrow.CORE
	s.gas_cargo.append({"color":2,"amount":45})
	s.pos = start+Vector2(2.,0)
	s.placed.append(start+Vector2.RIGHT)
	s.chain_wait = 0.
	s.update_bombs(STEP)
	_advance(s,7)
	assert_float(fish.p.x).is_less(start.x-.1)
	assert_bool(s.world.wet(fish.p)).is_true()
	assert_float(s.sway.length()).is_greater(.05)
	assert_int(s.gas_cargo[0].amount).is_equal(45)
	assert_int(s.cargo_used()).is_equal(1)

func test_gas_rounds_do_not_apply_physical_forces() -> void:
	var s := _room()
	var gem := _gem(s,AT+Vector2.RIGHT)
	s.spawn_blob("red",AT+Vector2(1.,.35))
	s._land_capsule({"mode":Rush.GAS,"p":AT})
	assert_bool(gem.has("launch")).is_false()
	assert_bool(s.enemies[0].has("push")).is_false()
	assert_int(s.popped).is_zero()
