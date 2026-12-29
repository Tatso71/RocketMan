extends GdUnitTestSuite
const Rush = preload("res://arcade/rush.gd")
const Network = preload("res://arcade/electric_fungi.gd")
const STEP := 1./60.

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.fungi.step(s,STEP)

func test_three_pulses_then_live_and_safe_windows() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new(Network.CAVE_CAPS)
	advance(s,1)
	assert_int(s.fungi.links.size()).is_equal(2)
	s.pos = Network.CAVE_CAPS[0]
	advance(s,87)
	assert_float(s.hearts).is_equal(float(s.MAX_HEARTS))
	assert_int(s.events.filter(func(e): return e.kind=="fungus_pulse").size()).is_equal(3)
	advance(s,1)
	assert_int(s.fungi.circuit_at[0].phase).is_equal(Network.Phase.ACTIVE)
	assert_float(s.hearts).is_equal(s.MAX_HEARTS-.25)
	advance(s,20)
	assert_float(s.hearts).is_equal(s.MAX_HEARTS-.25)
	advance(s,1)
	assert_float(s.hearts).is_equal(s.MAX_HEARTS-.5)
	assert_int(s.events.filter(func(e): return e.kind=="shock").size()).is_equal(1)
	s.pos = Vector2(-43.3,-19.35)
	advance(s,161)
	assert_int(s.fungi.circuit_at[0].phase).is_equal(Network.Phase.COOLING)
	s.pos = Network.CAVE_CAPS[0]
	advance(s,170)
	assert_float(s.hearts).is_equal(s.MAX_HEARTS-.5)
	advance(s,15)
	assert_int(s.fungi.circuit_at[0].phase).is_equal(Network.Phase.WARNING)

func test_crossing_a_line_preserves_movement_and_respects_immunity() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new(Network.CAVE_CAPS)
	advance(s,1)
	s.pos = Network.CAVE_CAPS[1].lerp(Network.CAVE_CAPS[2],.5)
	s.vel = Vector2.RIGHT
	s.invulnerable = 1.
	advance(s,90)
	assert_float(s.hearts).is_equal(float(s.MAX_HEARTS))
	s.invulnerable = 0.
	s.hearts = .25
	advance(s,1)
	assert_float(s.hearts).is_equal(0.)
	assert_vector(s.vel).is_equal(Vector2.RIGHT)
	assert_str(s.death_cause).contains("funghi elettrici")

func test_normal_green_and_violet_bombs_leave_fungi_intact() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new(Network.CAVE_CAPS)
	advance(s,1)
	var p: Vector2 = Network.CAVE_CAPS[0]
	s._land_capsule({"mode":Rush.NORMAL,"p":p})
	s.chain_wait = 0.
	s.update_bombs(STEP)
	s._land_capsule({"mode":Rush.GAS,"p":p})
	advance(s,1)
	assert_int(s.fungi.links.size()).is_equal(2)
	s._land_capsule({"mode":Rush.GAS+1,"p":p-Vector2(1.85,0.)})
	advance(s,1)
	assert_int(s.fungi.links.size()).is_equal(2)
	s._land_capsule({"mode":Rush.GAS+1,"p":Network.CAVE_CAPS[1]})
	advance(s,1)
	assert_int(s.fungi.links.size()).is_equal(2)
	assert_bool(s.fungi.alive.has(false)).is_false()

func test_excavation_keeps_caps_and_a_block_interrupts_the_beam() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new(Network.CAVE_CAPS)
	advance(s,1)
	s.world.cells.erase(Vector2i(-42,-21))
	var block := Vector2i(-40,-19)
	s.world.cells[block] = s.world.BLUE_CUBE
	advance(s,1)
	assert_bool(s.fungi.links.has(Vector2i(1,2))).is_false()
	assert_bool(s.fungi.links.has(Vector2i(0,2))).is_true()
	s.world.cells.erase(block)
	advance(s,1)
	assert_int(s.fungi.links.size()).is_equal(2)

func test_vault_shell_and_both_charged_crossings() -> void:
	var s := Rush.new("Fulmen")
	var room: Rect2i = Network.VAULTS["Fulmen"][0]
	for x in range(room.position.x,room.end.x):
		for y in [room.position.y-1,room.end.y]:
			var cell := Vector2i(x,y)
			assert_int(s.world.cells[cell]).is_equal(s.world.CORE)
			for tool in s.world.Tool.values():
				assert_int(s.world.required_hits(cell,tool,3)).is_equal(0)
	s.pos = Vector2(-29.,-43.6)
	advance(s,90)
	assert_bool(s.fungi.links.has(Vector2i(6,9))).is_true()
	assert_int(s.fungi.circuit_at[6].edges.size()).is_equal(10)
	assert_int(s.fungi.circuit_at[9].phase).is_equal(Network.Phase.ACTIVE)
	assert_int(s.fungi.circuit_at[0].phase).is_equal(Network.Phase.IDLE)
	assert_float(s.hearts).is_equal(s.MAX_HEARTS-.25)
	var block := Vector2i(-30,-44)
	s.world.cells[block] = s.world.STONE
	advance(s,1)
	assert_bool(s.fungi.links.has(Vector2i(6,9))).is_false()
	assert_int(s.fungi.circuit_at[6].phase).is_equal(Network.Phase.ACTIVE)
	s.world.cells.erase(block)
	advance(s,1)
	assert_bool(s.fungi.links.has(Vector2i(6,9))).is_true()
	assert_int(s.fungi.circuit_at[6].phase).is_equal(Network.Phase.WARNING)

func test_range_includes_exactly_four_and_a_half_metres() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new([Vector2(-32.,-44.),Vector2(-27.5,-44.),Vector2(-27.49,-44.)])
	advance(s,1)
	assert_bool(s.fungi.links.has(Vector2i(0,1))).is_true()
	assert_bool(s.fungi.links.has(Vector2i(1,2))).is_true()
	assert_bool(s.fungi.links.has(Vector2i(0,2))).is_false()

func test_vault_has_safe_centre_and_can_be_walked_both_ways_without_gas() -> void:
	for direction in [1.,-1.]:
		var s := Rush.new("Fulmen")
		s.pos = Vector2(-29.,-46.+s.HALF.y)
		s.grounded = true
		advance(s,280)
		assert_float(s.hearts).is_equal(float(s.MAX_HEARTS))
		assert_int(s.fungi.circuit_at[6].phase).is_equal(Network.Phase.COOLING)
		s.pos.x -= 8.4*direction
		for i in 156:
			s.tick(STEP,Vector2(direction,0.),Vector2.RIGHT,false,false,false,false,false)
		assert_float((s.pos.x+29.)*direction).is_greater(8.)
		assert_float(s.hearts).is_equal(float(s.MAX_HEARTS))

func test_missing_relay_restores_direct_bolt_with_warning() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new([Vector2(-32.,-44.),Vector2(-30.,-44.),Vector2(-28.,-44.)])
	s.pos = Vector2(-30.,-44.)
	advance(s,90)
	assert_array(s.fungi.links).is_equal([Vector2i(0,1),Vector2i(1,2)])
	s.fungi.alive[1] = false
	advance(s,1)
	assert_array(s.fungi.links).is_equal([Vector2i(0,2)])
	assert_int(s.fungi.circuit_at[0].phase).is_equal(Network.Phase.WARNING)
	advance(s,87)
	var bolt := s.fungi.offsets[Vector2i(0,2)]
	assert_float(bolt[0]).is_equal(0.)
	assert_float(bolt[-1]).is_equal(0.)
	assert_float(absf(bolt[8])).is_greater(.1)
	advance(s,7)
	assert_bool(bolt!=s.fungi.offsets[Vector2i(0,2)]).is_true()

func test_caps_flash_independently_while_the_circuit_stays_live() -> void:
	var s := Rush.new("Fulmen")
	s.pos = Vector2(-29.,-46.+s.HALF.y)
	advance(s,87)
	assert_float(s.fungi.cap_brightness(6)).is_equal(0.)
	var patterns := {}
	for i in range(3,3+Network.VAULT_OFFSETS.size()):
		patterns[i] = ""
	for frame in 180:
		advance(s,1)
		assert_bool(s.fungi.discharging(6)).is_true()
		assert_float(s.fungi.cap_brightness(0)).is_equal(0.)
		for i in patterns:
			var light := s.fungi.cap_brightness(i)
			assert_float(light).is_greater(.7)
			patterns[i] += "1" if light==1. else "0"
	var distinct := {}
	for pattern: String in patterns.values():
		assert_int(pattern.count("01")).is_greater(7)
		distinct[pattern] = true
	assert_int(distinct.size()).is_equal(patterns.size())
	advance(s,2)
	assert_float(s.fungi.cap_brightness(6)).is_equal(0.)

func test_only_fulmen_starts_with_connected_exposed_caps() -> void:
	var networks := {"Ocra":0,"Ferrum":0,"Viridia":0,"Nox":0,"Fulmen":4,"Abisso":0}
	for planet in networks:
		var s := Rush.new(planet)
		assert_int(s.fungi.circuits.size()).is_equal(networks[planet])
		assert_bool(s.fungi.caps.is_empty()).is_equal(planet!="Fulmen")
		for i in s.fungi.caps.size():
			assert_bool(s.fungi.exposed[i]).is_true()
			assert_bool(s.fungi.circuit_at[i]!=null).is_true()

func test_no_ingredients_are_placed_by_the_map() -> void:
	for planet in ["Ocra","Fulmen","Nox","Abisso"]:
		var s := Rush.new(planet)
		assert_bool(s.loot.all(func(piece): return Rush.Gems.TIERS.has(piece.kind))).is_true()
		assert_bool(s.pending_ingredients.is_empty() and s.stored_ingredients.is_empty()).is_true()

func test_overload_checks_release_time_then_explodes_locally_only_once() -> void:
	var s := Rush.new("Fulmen")
	s.loot.clear()
	s.fungi = Network.new(Network.CAVE_CAPS)
	s.pos = Network.CAVE_CAPS[0]
	advance(s,86)
	s.mode = Rush.SUCTION
	s.cycle_mode()
	assert_int(s.mode).is_equal(Rush.OVERLOAD)
	s.launch_bomb(s.mode,.05)
	assert_int(s.bombs).is_equal(Rush.MAGAZINE-1)
	assert_int(s.active_bombs()).is_equal(1)
	advance(s,5)
	assert_bool(s.fungi.discharging(0)).is_true()
	s._land_capsule(s.flights.pop_back())
	assert_bool(s.loot.is_empty()).is_true()
	s.bomb_wait = 0.
	s.launch_bomb(s.mode,.05)
	var ball: Dictionary = s.flights.pop_back()
	# Simulate impact at the first cap, not at the launcher muzzle.
	ball.p = Network.CAVE_CAPS[0]
	advance(s,180)
	assert_bool(s.fungi.discharging(0)).is_false()
	s._land_capsule(ball)
	s._land_capsule(ball)
	advance(s,1)
	assert_array(s.fungi.alive).contains_exactly([false,false,true])
	assert_int(s.fungi.links.size()).is_zero()
	assert_int(s.loot.size()).is_equal(6)
	assert_bool(s.loot.all(func(piece): return piece.kind==Rush.FUNGUS_PIECE)).is_true()

func test_overload_respects_rock_at_impact() -> void:
	var s := Rush.new("Fulmen")
	s.fungi = Network.new(Network.CAVE_CAPS)
	s.pos = Network.CAVE_CAPS[0]
	advance(s,90)
	s.launch_bomb(Rush.OVERLOAD,.05)
	s.world.cells[Vector2i(-42,-19)] = s.world.BLUE_CUBE
	var ball: Dictionary = s.flights.pop_back()
	ball.p = Network.CAVE_CAPS[0]
	s._land_capsule(ball)
	assert_array(s.fungi.alive).contains_exactly([false,true,true])

func test_overload_flight_hover_pickup_and_deposit_are_independent_of_diamonds() -> void:
	var s := Rush.new("Fulmen")
	s.loot.clear()
	s.enemies.clear()
	s.pos = Vector2(-29.,-46.+Rush.HALF.y)
	s.select_mode(Rush.OVERLOAD)
	for i in 230:
		s.tick(STEP,Vector2.ZERO,Vector2(1.,-.51),false,false,i>=85 and i<102,false,false)
	assert_bool(s.loot.any(func(piece): return piece.has("floor_y"))).is_true()
	for i in 60:
		s.tick(STEP,Vector2.RIGHT,Vector2.RIGHT,false,false,false,false,false)
	assert_int(s.pending_ingredients.get(Rush.FUNGUS_PIECE,0)).is_equal(6)
	assert_int(s.diamond_balance).is_zero()
	assert_int(s.gems).is_zero()
	assert_int(s.cargo_used()).is_equal(1)
	s.pos = Rush.START
	assert_bool(s.dock()).is_true()
	assert_bool(s.pending_ingredients.is_empty()).is_true()
	s.pending_ingredients[Rush.FUNGUS_PIECE] = 2
	s._lose_cargo()
	assert_int(s.lost_ingredients).is_equal(2)
	assert_bool(s.pending_ingredients.is_empty()).is_true()
	assert_int(s.stored_ingredients.get(Rush.FUNGUS_PIECE,0)).is_equal(6)
