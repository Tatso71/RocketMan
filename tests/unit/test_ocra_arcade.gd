extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1.0/60.0

const GALLERY := Vector2(-.65,-4.+Rush.HALF.y)

func in_gallery() -> Rush:
	var run := Rush.new()
	run.pos = GALLERY
	run.buddy = GALLERY+Vector2(-2.2,.44)
	return run

# Ladder-specific tests author their shaft instead of relying on the old
# permanently installed ladder beneath the ship.
func install_test_ladder(run: Rush) -> void:
	var x := floori(run.world.SHAFT)
	for y in range(-4,0):
		run.world.cells.erase(Vector2i(x,y))
		run.world.ladders[Vector2i(x,y)] = true

func advance(run, frames: int, move := Vector2.ZERO, aim := Vector2.ZERO, ray := false, fly := false, place := false) -> void:
	for i in frames:
		if place and i==0:
			run.cycle_mode()
		run.tick(STEP,move,aim,fly and i==0,fly,ray or (place and i==0),false,false,place and i==14)
		if place and i==14:
			for n in Rush.MODES.size():
				if run.mode==Rush.RAY:
					break
				run.cycle_mode()
		if run.ended:
			break

func test_lightning_respects_walls_and_forks_to_nearby_blobs() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.spawn_blob("violet",Vector2(6,-3))
	run.spawn_blob("violet",Vector2(7,-2))
	run.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
	assert_int(run.popped).is_equal(0)
	assert_int(run.dug).is_greater(0)
	advance(run,38,Vector2.RIGHT,Vector2.RIGHT,true)
	assert_int(run.popped).is_equal(2)
	assert_int(run.score).is_equal(run.dug*5+2*75+run.gems*10)

func test_a_low_diamond_does_not_stop_a_shallow_ray_or_expose_a_second_wall() -> void:
	for diamonds in [false,true]:
		var run := in_gallery()
		run.enemies.clear()
		run.loot.clear()
		var target := Vector2(2.6,-3.69)
		if diamonds:
			run.loot.append({"p":target,"v":Vector2.ZERO,"age":0.0,"kind":"blue"})
		run.world.cells[Vector2i(3,-4)] = run.world.DIRT
		run.world.cells[Vector2i(4,-4)] = run.world.CYAN
		run.aim = run.pos.direction_to(target)
		run.lightning()
		assert_float(run.endpoint.x).is_equal_approx(3.,.001)
		assert_bool(run.world.cells.has(Vector2i(3,-4))).is_false()
		assert_bool(run.world.cells.has(Vector2i(4,-4))).is_true()
		assert_int(run.loot.size()).is_equal(int(diamonds))

func test_repeated_pulses_keep_the_same_depth_and_points() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	for x in range(1,8):
		for y in [-4,-3]:
			run.world.cells[Vector2i(x,y)] = run.world.DIRT
	for x in range(1,7):
		run.pulse_wait = 0.
		run.lightning()
		assert_int(run.dug).is_equal(x*2)
		assert_int(run.score).is_equal(x*10)
		assert_bool(run.world.cells.has(Vector2i(x+1,-4))).is_true()

func test_impulse_stays_on_first_face_until_next_pulse() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	var grid := run.world
	for y in [-4,-3]:
		grid.cells[Vector2i(1,y)] = grid.DIRT
		grid.cells[Vector2i(2,y)] = grid.CYAN
	advance(run,7,Vector2.ZERO,Vector2.RIGHT,true)
	assert_float(run.endpoint.x).is_equal_approx(1.,.0001)
	assert_int(run.dug).is_equal(2)
	assert_array(run.loot).is_empty()
	advance(run,6,Vector2.ZERO,Vector2.RIGHT,true)
	assert_float(run.endpoint.x).is_equal_approx(2.,.0001)
	assert_int(run.dug).is_equal(4)
	assert_int(run.loot.size()).is_equal(6)

func test_glancing_hit_and_close_wall_stop_the_ray() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.pos = Vector2(.5,-3.70)
	run.aim = Vector2(.49,.70).normalized()
	run.world.cells[Vector2i(0,-3)] = run.world.STONE
	run.world.cells[Vector2i(1,-3)] = run.world.CYAN
	run.lightning()
	assert_vector(run.endpoint).is_equal_approx(Vector2(.99,-3.),Vector2.ONE*.001)
	assert_bool(run.world.cells.has(Vector2i(1,-3))).is_true()
	run.pos = Vector2(.7,-3.35)
	run.aim = Vector2.RIGHT
	run.world.cells.erase(Vector2i(0,-3))
	run.world.cells[Vector2i(1,-4)] = run.world.CORE
	run.pulse_wait = 0.
	run.lightning()
	assert_float(run.endpoint.x).is_equal_approx(1.,.0001)
	assert_int(run.dug).is_zero()

func test_ray_cannot_pass_between_touching_corners() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	run.pos = Vector2(-.5,-3.5)
	run.aim = Vector2.ONE.normalized()
	var grid := run.world
	grid.cells[Vector2i(1,-3)] = grid.CORE
	grid.cells[Vector2i(0,-2)] = grid.CORE
	grid.cells[Vector2i(1,-2)] = grid.CYAN
	run.lightning()
	assert_vector(run.endpoint).is_equal_approx(Vector2(1.,-2.),Vector2.ONE*.001)
	assert_int(run.dug).is_zero()
	assert_array(run.loot).is_empty()
	grid.cells.erase(Vector2i(1,-2))
	run.spawn_blob("violet",Vector2(1.5,-1.5))
	run.pulse_wait = 0.
	run.lightning()
	assert_int(run.popped).is_zero()
	assert_vector(run.endpoint).is_equal_approx(Vector2(1.,-2.),Vector2.ONE*.001)

func test_lightning_cannot_chain_around_a_wall_to_a_hidden_blob() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.world.cells[Vector2i(1,-4)] = run.world.CORE
	run.spawn_blob("violet",Vector2(.8,-2.61))
	run.spawn_blob("violet",Vector2(2.5,-3.05))
	run.lightning()
	assert_int(run.popped).is_equal(1)
	assert_float(run.fork_time).is_zero()

func test_a_pulse_cannot_wear_down_the_next_layer_in_any_direction() -> void:
	for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var run := in_gallery()
		run.enemies.clear()
		run.world.cells.clear()
		run.pos = Vector2(-.5,-3.5)
		run.aim = Vector2(step)
		var near_cell := Vector2i(run.pos.floor())+Vector2i(step)*2
		var far_cell := near_cell+Vector2i(step)
		run.world.cells[near_cell] = run.world.DIRT
		run.world.cells[far_cell] = run.world.STONE
		run.lightning()
		assert_vector(run.endpoint).is_equal_approx(run.pos+run.aim*1.5,Vector2.ONE*.001)
		assert_bool(run.world.cells.has(near_cell)).is_false()
		assert_bool(run.world.cells.has(far_cell)).is_true()
		assert_bool(run.world.wear.has(far_cell)).is_false()

func test_moving_during_a_pulse_clips_the_arc_without_a_second_hit() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.world.cells.clear()
	run.pos = Vector2(-.5,-2.25)
	run.world.cells[Vector2i(0,-4)] = run.world.STONE
	run.vel.y = -15.
	advance(run,5,Vector2.ZERO,Vector2.RIGHT,true)
	assert_float(run.endpoint.x).is_equal_approx(0.,.001)
	assert_bool(run.world.wear.is_empty()).is_true()
	assert_int(run.dug).is_zero()

func test_initial_blob_cores_predict_their_single_drop_even_after_returning_to_the_ship() -> void:
	var run := Rush.new("Ocra",713)
	run.loot.clear()
	run.shatter(Vector2(3.5,-3.5),1.2)
	assert_bool(run.loot.any(func(g): return g.kind not in ["blue","green"])).is_false()
	run.loot.clear()
	var cores := run.enemies.map(func(e): return e.gem)
	assert_bool(cores.has("") and cores.any(func(g): return not g.is_empty())).is_true()
	assert_bool(run.dock()).is_true()
	run.ended = true
	run.respawn()
	assert_array(run.enemies.map(func(e): return e.gem)).is_equal(cores)
	var colours := {}
	for enemy: Dictionary in run.enemies.duplicate():
		var full: bool = not enemy.gem.is_empty()
		run.destroy(enemy)
		run.destroy(enemy)
		if enemy.kind=="coral":
			assert_array(run.loot).is_empty()
			for child in run.enemies.filter(func(e): return e.family==enemy.family):
				for i in 26:
					run.blobs.step(child,run.world,run.pos,run.time,STEP)
				run.destroy(child)
		assert_int(run.loot.size()).is_equal(1 if full else 0)
		if full and not run.loot.is_empty():
			var colour: String = enemy.gem
			assert_str(run.loot[0].kind).is_equal(colour)
			colours[colour] = true
		run.loot.clear()
	assert_int(colours.size()).is_greater(1)

func test_rare_gems_use_the_magnet_and_are_credited_only_on_pickup() -> void:
	var run := in_gallery()
	run.loot.clear()
	var enemy := run.enemies[0]
	enemy.gem = "red"
	enemy.p = Vector2(1.5,-3.4)
	run.destroy(enemy)
	run.enemies.clear()
	advance(run,130)
	assert_int(run.gems).is_zero()
	run.pos.x = .18
	advance(run,60)
	assert_array(run.loot).is_empty()
	assert_int(run.gems).is_equal(3)
	assert_int(run.gem_counts.red).is_equal(1)
	assert_int(run.diamond_balance).is_equal(3)

func test_colour_totals_count_each_pickup_once_and_ignore_spending() -> void:
	var run := Rush.new()
	run.loot.clear()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_dict(run.gem_counts).is_equal({"blue":0,"gold":0,"red":0,"violet":0,"green":0})
	for kind in ["red","violet","green","red"]:
		var blob: Dictionary = run.enemies.filter(func(e): return e.kind==kind)[0]
		blob.gem = kind
		blob.p = run.pos
		run.destroy(blob)
	assert_int(run.gem_counts.red).is_zero()
	for i in 100:
		run.update_loot(STEP)
	var collected := {"blue":0,"gold":0,"red":2,"violet":1,"green":1}
	assert_dict(run.gem_counts).is_equal(collected)
	run.loot.append({"p":run.pos,"v":Vector2.ZERO,"age":0.,"kind":"gold"})
	run.update_loot(STEP)
	collected.gold = 1
	assert_dict(run.gem_counts).is_equal(collected)
	assert_int(run.gems).is_equal(17)
	assert_bool(run.upgrade("magnet")).is_true()
	assert_int(run.diamond_balance).is_equal(12)
	assert_dict(run.gem_counts).is_equal(collected)

func test_discovery_and_study_are_distinct_and_payment_is_atomic() -> void:
	var run := in_gallery()
	var ship := Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	run.enemies.clear()
	run.loot.clear()
	run.friends[0].home = run.pos
	advance(run,3)
	assert_bool(run.joined.has("luccivola")).is_true()
	assert_str(run.ability("luccivola")).is_empty()
	run.diamond_balance = Rush.STUDY_COST
	assert_bool(run.study("luccivola")).is_false()
	assert_bool(run.dock()).is_false()
	assert_bool(run.transporting("luccivola")).is_true()
	run.pos = ship
	assert_bool(run.dock()).is_true()
	assert_bool(run.transporting("luccivola")).is_false()
	assert_bool(run.toggle_companion("luccivola")).is_false()
	assert_bool(run.study("mossback")).is_false()
	assert_int(run.diamond_balance).is_equal(Rush.STUDY_COST)
	run.diamond_balance -= 1
	assert_bool(run.study("luccivola")).is_false()
	assert_str(run.ability("luccivola")).is_empty()
	run.diamond_balance += 1
	assert_bool(run.study("luccivola")).is_true()
	assert_int(run.diamond_balance).is_zero()
	assert_str(run.ability("luccivola")).is_equal(Rush.GIFTS.luccivola)
	assert_array(run.squad).is_empty()
	assert_bool(run.toggle_companion("luccivola")).is_true()
	assert_array(run.squad).contains(["luccivola"])
	assert_bool(run.toggle_companion("luccivola")).is_true()
	assert_array(run.squad).is_empty()
	run.diamond_balance = 50
	assert_bool(run.study("luccivola")).is_false()
	assert_int(run.diamond_balance).is_equal(50)

# Synthetic three-species fixture for tests exercising several skills at once.
func _mixed_habitat(run: Rush) -> void:
	run.friends.clear()
	run.world.creature_positions.clear()
	run.world.creature_positions.luccivola = run.world.site.roost
	run.world.creature_positions["sporello" if run.world.planet=="Nox" else "mossback"] = run.world.site.den+Vector2(0,.328)
	run.world.creature_positions.echofin = run.world.pools[1].get_center()
	for kind in run.world.creature_positions:
		run.friend(kind,run.world.creature_positions[kind])

func test_lab_upgrades_and_study_do_not_reduce_mission_progress() -> void:
	var run := Rush.new()
	_mixed_habitat(run)
	run.enemies.clear()
	run.loot.clear()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_bool(run.signals().is_empty()).is_true()
	for f in run.friends:
		run.album.found[f.kind] = "Ocra"
	assert_int(run.signals().size()).is_equal(1)
	assert_bool(run.upgrade("sonar")).is_false()
	run.diamond_balance = 49
	run.gems = 49
	for i in 3:
		assert_bool(run.upgrade("sonar")).is_true()
	assert_int(run.signals().size()).is_equal(3)
	var before := run.diamond_balance
	assert_bool(run.upgrade("sonar")).is_false()
	assert_int(run.diamond_balance).is_equal(before)
	assert_int(run.gems).is_equal(49)
	for f in run.friends:
		run.joined[f.kind] = run.joined.size()
	run.loot.append({"p":run.pos,"v":Vector2.ZERO,"age":0.,"kind":"blue"})
	advance(run,1)
	assert_int(run.diamond_balance).is_equal(before+1)
	assert_bool(run.won).is_false()
	assert_bool(run.dock()).is_true()
	advance(run,1)
	assert_bool(run.won and run.ended).is_true()
	run.continue_exploring()
	advance(run,2)
	assert_bool(run.ended).is_false()
	assert_bool(run.dock()).is_true()
	assert_bool(run.study("echofin")).is_true()
	assert_int(run.gems).is_equal(50)

func test_night_sites_are_distinct_playable_expeditions() -> void:
	var ocra := Rush.new()
	for name in ["Nox","Abisso"]:
		var run := Rush.new(name)
		assert_str(run.world.planet).is_equal(name)
		assert_bool(run.world.cells==ocra.world.cells).is_false()
		assert_bool(run.world.blocked(run.pos,Rush.HALF)).is_false()
		assert_bool(run.at_ship() and run.world.solid(run.pos-Vector2(0,1.))).is_true()
		for unit: Dictionary in run.enemies+run.friends+run.loot:
			assert_bool(run.world.solid(unit.p)).is_false()
		_descend_to_gallery(run)
		advance(run,40,Vector2.ZERO,Vector2(0,-1),true)
		advance(run,28)
		assert_bool(run.joined.is_empty()).is_true()
		assert_bool(run.friends.any(func(f): return f.seen)).is_false()

func test_only_equipped_animals_apply_skills_and_switching_is_free() -> void:
	var run := Rush.new()
	_mixed_habitat(run)
	run.levels.team = 3
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	run.diamond_balance = Rush.STUDY_COST*3
	for f in run.friends:
		run.joined[f.kind] = run.joined.size()
	assert_bool(run.dock()).is_true()
	for kind in run.joined:
		assert_bool(run.study(kind)).is_true()
	for phase in 3:
		var active := phase==1
		if phase>0:
			for kind in run.joined:
				run.toggle_companion(kind)
		run.loot.clear()
		run.loot.append({"p":run.pos+Vector2(1.65,0),"v":Vector2.ZERO,"age":0.,"kind":"blue"})
		run.update_loot(STEP)
		assert_bool(run.loot[0].has("pull")).is_equal(active)
		run.placed.append(Vector2(32.,3.))
		run.chain_wait = 0.
		run.update_bombs(STEP)
		assert_float(run.events.back().value).is_equal_approx(Rush.BUBBLE_RADIUS+(.8 if active else 0.),.001)
		run.grounded = false
		run.vel.y = 1.
		run.fuel = 1.
		run.motion(.1,Vector2.ZERO,false,true)
		assert_float(run.fuel).is_equal_approx(1.-.1/(3.15 if active else 2.25),.001)
		assert_int(run.diamond_balance).is_zero()
		assert_int(run.joined.size()).is_equal(3)

func test_filter_and_workshop_change_exposure_and_recharge_after_purchase() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.diamond_balance = 10
	assert_bool(run.upgrade("filter")).is_false()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_bool(run.upgrade("filter")).is_true()
	assert_bool(run.upgrade("workshop")).is_true()
	assert_int(run.diamond_balance).is_zero()
	run.pos = Vector2(6.7,-3.3)
	run.bombs -= 1
	advance(run,30)
	assert_float(run.stain).is_equal_approx(.68*.5*.85,.005)
	advance(run,170)
	assert_int(run.bombs).is_equal(Rush.MAGAZINE)

func test_red_blob_warns_then_leaps() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.spawn_blob("red",Vector2(1.7,-3.47))
	advance(run,19)
	assert_float(run.enemies[0].charge).is_greater(0.)
	assert_float(run.enemies[0].p.y).is_equal_approx(-3.47,.001)
	advance(run,15)
	assert_float(run.enemies[0].v.y).is_greater(0.)
	assert_float(run.enemies[0].v.x).is_less(0.)

func test_materials_require_the_correct_tool_and_soft_rock_keeps_damage() -> void:
	var run := in_gallery()
	var grid := run.world
	var cell := Vector2i(1,-4)
	var center := Vector2(cell)+Vector2(.5,.5)
	grid.cells[cell] = grid.STONE
	run.shatter(center,.6,Vector2.RIGHT,grid.Tool.RAY)
	assert_bool(grid.cells.has(cell)).is_true()
	assert_int(run.dug).is_zero()
	run.shatter(center,.6,Vector2.RIGHT,grid.Tool.RAY)
	assert_bool(grid.cells.has(cell)).is_false()
	for kind in [grid.COMPACT,grid.BRECCIA,grid.CORE]:
		grid.cells[cell] = kind
		for i in 5:
			run.shatter(center,.6,Vector2.RIGHT,grid.Tool.DASH)
			run.shatter(center,.6,Vector2.RIGHT,grid.Tool.RAY)
		assert_bool(grid.cells.has(cell)).is_true()
		run.shatter(center,.6,Vector2.ZERO,grid.Tool.BOMB)
		assert_bool(grid.cells.has(cell)).is_equal(kind!=grid.BRECCIA)
	run.diamond_balance = 5
	run.pos = Vector2(grid.SHAFT,Rush.HALF.y)
	assert_bool(run.upgrade("ray")).is_true()
	run.pos = GALLERY
	for kind in [grid.COMPACT,grid.BRECCIA,grid.CORE]:
		grid.cells[cell] = kind
		for i in 4:
			run.shatter(center,.6,Vector2.RIGHT,grid.Tool.RAY)
		assert_bool(grid.cells.has(cell)).is_equal(kind!=grid.COMPACT)

func test_ray_does_not_mine_crystals_through_a_resistant_face() -> void:
	var run := in_gallery()
	run.loot.clear()
	run.enemies.clear()
	for y in [-4,-3]:
		run.world.cells[Vector2i(1,y)] = run.world.BRECCIA
		run.world.cells[Vector2i(2,y)] = run.world.CYAN
	run.shatter(Vector2(1.,-3.5),2.1,Vector2.RIGHT,run.world.Tool.RAY)
	assert_int(run.dug).is_zero()
	assert_int(run.score).is_zero()
	assert_array(run.loot).is_empty()
	assert_bool(run.world.cells.has(Vector2i(2,-4))).is_true()
	run.launch_bomb(Rush.NORMAL,0.)
	run.chain_wait = 0.
	run.update_bombs(STEP)
	assert_bool(run.world.cells.has(Vector2i(1,-4))).is_false()
	assert_bool(run.loot.size()>0).is_true()

func test_green_bead_and_violet_trail_stain_the_suit() -> void:
	for kind in ["green","violet"]:
		var run := in_gallery()
		run.enemies.clear()
		run.spawn_blob(kind,Vector2(1.9,-3.48))
		advance(run,44)
		assert_bool(run.blobs.hazards.is_empty()).is_false()
		run.enemies.clear()
		if kind=="violet":
			run.pos = run.blobs.hazards[0].p
		advance(run,34)
		assert_int(run.chemical).is_equal(1 if kind=="green" else 2)
		assert_float(run.stain).is_greater(.2)
		assert_float(run.hearts).is_equal(2.5 if kind=="green" else 3.)
		advance(run,90)
		assert_array(run.blobs.hazards).is_empty()

func _acid_shot(run: Rush, point: Vector2, velocity := Vector2(-5.6,0.)) -> void:
	run.blobs.hazards.append({"kind":"green","p":point,"v":velocity,"life":1.45})

func test_acid_shots_hit_the_whole_suit_and_share_contact_immunity() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.stain = 1.
	run.chemical = 1
	_acid_shot(run,run.pos+Vector2(.23,.59))
	_acid_shot(run,run.pos+Vector2(.22,-.58))
	advance(run,1)
	assert_float(run.hearts).is_equal(2.5)
	assert_float(run.vel.x).is_less(0.)
	assert_float(run.vel.y).is_greater(0.)
	assert_array(run.blobs.hazards).is_empty()
	assert_int(run.events.filter(func(e): return e.kind=="hurt").size()).is_equal(1)
	assert_bool(run.events.any(func(e): return e.kind=="acid_hit")).is_true()
	run.spawn_blob("red",run.pos)
	_acid_shot(run,run.pos)
	advance(run,1)
	assert_float(run.hearts).is_equal(2.5)
	run.enemies.clear()
	advance(run,115)
	_acid_shot(run,run.pos+Vector2(.18,-.56))
	advance(run,1)
	assert_float(run.hearts).is_equal(2.)

func test_rock_and_falling_water_stop_acid_shots() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(2.7,-3.35)
	_acid_shot(run,Vector2(3.21,-3.35))
	advance(run,1)
	assert_array(run.blobs.hazards).is_empty()
	run.pos = Vector2(7.7,-8.35)
	_acid_shot(run,run.pos)
	advance(run,1)
	assert_array(run.blobs.hazards).is_empty()
	assert_float(run.hearts).is_equal(3.)
	assert_float(run.stain).is_zero()

func test_four_taps_drop_bombs_and_q_triggers_them_in_order() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.cycle_mode()
	for i in 4:
		advance(run,1,Vector2.ZERO,Vector2.ZERO,true)
		advance(run,25)
		assert_int(run.placed.size()).is_equal(i+1)
	advance(run,250)
	assert_int(run.dug).is_equal(0)
	assert_int(run.bombs).is_equal(0)
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,true)
	assert_int(run.placed.size()).is_equal(3)
	advance(run,30)
	assert_int(run.placed.size()).is_zero()
	assert_int(run.dug).is_greater(0)
	assert_float(run.hearts).is_equal(2.25)
	advance(run,225)
	assert_int(run.bombs).is_equal(1)

func test_charged_bomb_bounces_off_wall_and_does_not_cross_it() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.cycle_mode()
	advance(run,60,Vector2.ZERO,Vector2.RIGHT,true)
	assert_float(run.winding).is_equal(1.)
	assert_int(run.bombs).is_equal(4)
	advance(run,1)
	assert_int(run.bombs).is_equal(3)
	var bounced := false
	for i in 150:
		if run.flights.is_empty():
			break
		assert_float(run.flights[0].p.x).is_less(3.)
		bounced = bounced or run.flights[0].v.x<0.
		advance(run,1)
	assert_bool(bounced).is_true()
	assert_int(run.placed.size()).is_equal(1)
	run.shatter(Vector2(9,Rush.Burrow.BOTTOM+1),4.0)
	assert_int(run.world.cells[Vector2i(9,Rush.Burrow.BOTTOM)]).is_equal(Rush.Burrow.CORE)

func test_friend_bonus_counts_bombs_already_in_the_world() -> void:
	var run := in_gallery()
	run.launch_bomb(Rush.NORMAL,0.)
	run.bombs = 1
	run.friends[0].home = run.pos
	advance(run,22)
	assert_int(run.joined.size()).is_equal(1)
	assert_int(run.bombs).is_equal(3)
	assert_int(run.placed.size()).is_equal(1)

func test_jetpack_refills_while_coasting_and_on_the_ground() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(-4,Rush.HALF.y)
	advance(run,70,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_bool(run.thrust).is_true()
	assert_float(run.fuel).is_less(.6)
	var used := run.fuel
	advance(run,20)
	assert_bool(run.grounded).is_false()
	assert_float(run.fuel).is_equal_approx(used+20.*STEP/3.2,.001)
	advance(run,60)
	assert_bool(run.grounded).is_true()
	assert_float(run.fuel).is_equal_approx(used+80.*STEP/3.2,.001)
	advance(run,100)
	assert_float(run.fuel).is_equal(1.0)

func test_jetpack_refills_on_a_ladder_and_underwater_even_with_echofin() -> void:
	var run := Rush.new("Abisso")
	install_test_ladder(run)
	run.enemies.clear()
	run.pos = Vector2(run.world.SHAFT,-2.)
	run.fuel = 0.
	advance(run,15,Vector2(0,1))
	assert_bool(run.climbing and not run.grounded).is_true()
	assert_float(run.fuel).is_equal_approx(15.*STEP/3.2,.001)
	run.pos = run.world.pools[0].get_center()
	run.vel = Vector2.ZERO
	run.fuel = 0.
	run.belt.levels.jetpack = 4
	run.squad.append("echofin")
	advance(run,60)
	assert_bool(run.swimming and run.submerged and not run.thrust).is_true()
	assert_float(run.fuel).is_equal_approx(1.2/1.7,.001)
	assert_float(run.oxygen).is_less(1.)

func test_held_jump_at_empty_tank_restarts_cleanly_in_open_air() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(-4,6.)
	run.vel.y = 4. # Allow room to coast and fall before relighting.
	run.grounded = false
	run.coyote = 0.
	run.fuel = .001
	advance(run,1,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_float(run.fuel).is_zero()
	for i in 39:
		run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,true,false,false,false)
		assert_bool(run.thrust).is_false()
	assert_float(run.fuel).is_greater_equal(.2)
	assert_bool(run.grounded).is_false()
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,true,false,false,false)
	assert_bool(run.thrust).is_true()

func test_holding_jump_through_a_landing_restarts_with_a_normal_jump() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(-4,2.)
	run.grounded = false
	run.coyote = 0.
	run.fuel = 0.
	advance(run,38,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_bool(run.grounded and not run.thrust).is_true()
	for i in 4:
		run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,true,false,false,false)
	assert_bool(run.thrust and not run.grounded).is_true()

func test_held_jump_launches_from_a_pool_with_empty_fuel_and_clogged_suit() -> void:
	for kind in [0,1,2]:
		var run := Rush.new("Abisso")
		run.enemies.clear()
		run.loot.clear()
		# Open a vertical escape route above a six-metre pool. Isolate it
		# from the reservoir overhead so the waterline stays fixed.
		var pool := Rect2(24,-27,6,1.8)
		for x in range(24,30):
			run.world.cells[Vector2i(x,-28)] = run.world.DIRT
			for y in range(-27,-19):
				run.world.cells.erase(Vector2i(x,y))
		for x in [23,30]:
			for y in [-27,-26]:
				run.world.cells[Vector2i(x,y)] = run.world.DIRT
		run.world.liquid = run.world.Liquid.new(run.world.cells,[pool],[kind])
		run.pos = Vector2(26.5,pool.end.y-.08)
		run.pending_gems.blue = 99
		run.hearts = .5
		run.stain = 1.
		run.chemical = 2
		run.fuel = 0.
		run.mode = Rush.NORMAL
		var high := 0.
		for i in 80:
			run.tick(STEP,Vector2.ZERO,Vector2.ZERO,i==0,true,false,false,false)
			if run.swimming:
				assert_bool(run.thrust).is_false()
			high = maxf(high,run.pos.y-pool.end.y)
		assert_float(high).is_greater(1.65)
		assert_int(run.events.filter(func(e): return e.kind=="splash").size()).is_equal(1)
		assert_int(run.risk_count()).is_equal(99)
		assert_float(run.hearts).is_equal(.5)
		assert_float(run.stain).is_equal(1.)

func test_jetpack_refill_improves_in_lab_and_only_with_active_echofin() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.diamond_balance = 35
	run.joined.echofin = true
	assert_bool(run.dock() and run.study("echofin")).is_true()
	for seconds: float in [3.2,2.6,2.1,1.7]:
		run.fuel = 0.
		advance(run,60)
		assert_float(run.fuel).is_equal_approx(1./seconds,.001)
		assert_bool(run.toggle_companion("echofin")).is_true()
		run.fuel = 0.
		advance(run,60)
		assert_float(run.fuel).is_equal_approx(1.2/seconds,.001)
		assert_bool(run.toggle_companion("echofin")).is_true()
		if seconds>1.7:
			assert_bool(run.belt.upgrade(run,"jetpack")).is_true()
	assert_int(run.diamond_balance).is_zero()
	run.diamond_balance = 50
	assert_bool(run.belt.upgrade(run,"jetpack")).is_false()

func test_damage_has_a_grace_period_and_loss_stops_the_run() -> void:
	var run := Rush.new()
	run.enemies.clear()
	for i in 6:
		run.spawn_blob("violet",run.pos)
		run.invulnerable = 0.0
		advance(run,1)
		advance(run,2)
		assert_float(run.hearts).is_equal(3.-(i+1)*.5)
	advance(run,25,Vector2.RIGHT,Vector2.RIGHT,true)
	assert_bool(run.ended).is_true()
	assert_bool(run.won).is_false()
	assert_int(run.dug).is_equal(0)

# Worst case for the economy. Even a player who never wins a drop must
# be able to afford the lake gate and finish without farming a fissure.
class NoDrops extends Rush:
	func spawn_blob(kind: String, p: Vector2, source: Blobs.Fissure = null) -> Dictionary:
		var e := super.spawn_blob(kind,p,source)
		e.gem = ""
		return e

func test_complete_route_uses_only_player_controls() -> void:
	for destination in Rush.Burrow.SITES:
		_complete_route(NoDrops.new(destination,40,40))

func _descend_to_gallery(run: Rush) -> void:
	assert_bool(run.at_ship() and not run.has_ladder()).is_true()
	var x := floori(run.world.SHAFT)+run.world.PAD_BLOCKS_PER_SIDE+1
	_walk_to(run,x+.5)
	for i in 12:
		if not run.world.cells.has(Vector2i(x,-1)):
			break
		advance(run,1,Vector2.ZERO,Vector2(0,-1),true)
	advance(run,60)
	assert_float(run.pos.y).is_equal_approx(GALLERY.y,.001)
	_walk_to(run,GALLERY.x)
	assert_float(run.pos.y).is_equal_approx(GALLERY.y,.001)
	assert_float(run.pos.x).is_equal_approx(GALLERY.x,.13)

# Follow three complete routes with the same tick inputs as a player. Aim at
# visible patrols, jump back over shafts and build ladders to reach the ship.
func _defend(run: Rush, fallback := Vector2.ZERO) -> Vector2:
	var closest := 6.6
	var aim := fallback
	for e in run.enemies:
		# Keep the surface intact when a new patrol emerges below it.
		if run.pos.y>0. and e.p.y<0.:
			continue
		if e.has("stage") and e.grace>0.:
			continue
		var dist := run.pos.distance_to(e.p)
		if dist<closest and run.world.clear_path(run.pos,e.p):
			closest = dist
			aim = run.pos.direction_to(e.p)
			if absf(e.p.y-run.pos.y)<.65 or (run.grounded and run.pos.y>0. and e.p.y<run.pos.y):
				aim = Vector2(signf(aim.x),0)
	return aim

func _rise(run: Rush) -> void:
	if run.world.blocked(run.pos+Vector2(0,.35),Rush.HALF):
		advance(run,1,Vector2.ZERO,Vector2(0,1),true)
	elif run.grounded and run.fuel<.95:
		advance(run,1,Vector2.ZERO)
	else:
		run.tick(STEP,Vector2(0,1),Vector2(0,1),run.grounded,true,false,false,run.pos.y< -5. and run.boost_wait<=0.)

func _walk_to(run: Rush, x: float) -> void:
	# A bite can knock us into an earlier shaft. Recover with the jetpack
	# on surface trips, leaving the underwater lake crossing alone.
	var surface := run.pos.y>0. or x==Rush.Burrow.SHAFT
	for i in 665:
		var gap := x-run.pos.x
		if run.ended or absf(gap)<.065 and absf(run.vel.x)<.1:
			break
		var move := Vector2(signf(gap),0)
		var brake := absf(run.vel.x)*(absf(run.vel.x)/52.-STEP)*.5
		var aim := _defend(run)
		var jump := run.grounded and run.pos.y>0. and absf(gap)>3. and not run.world.solid(run.pos+move*.9-Vector2(0,1.)) and not run.at_ship()
		if surface and run.pos.y<0. and not run.at_ship():
			_rise(run)
			continue
		advance(run,1,move if absf(gap)>maxf(.04,brake+.05) else Vector2.ZERO,aim,aim!=Vector2.ZERO,jump)
	advance(run,5)
	assert_float(run.pos.x).is_equal_approx(x,.1)

func _dig_to(run: Rush, x: int, depth: int) -> void:
	_walk_to(run,x+.5)
	for i in 550:
		var closed := false
		for y in range(-1,-depth,-1):
			if run.world.cells.has(Vector2i(x,y)):
				closed = true
				break
		if run.ended or not closed:
			break
		if run.grounded and run.world.cells.get(Vector2i(x,floori(run.pos.y)-1))==Rush.Burrow.BRECCIA:
			advance(run,15,Vector2.ZERO,Vector2(0,-1),false,false,true)
		else:
			# Stay on the narrow dry path between Abisso's reservoirs.
			var down := Vector2(0,-1)
			advance(run,1,Vector2.ZERO,down if x>=33 else _defend(run,down),true)
	for i in 63:
		var aim := _defend(run)
		advance(run,1,Vector2.ZERO,aim,aim!=Vector2.ZERO)

func _climb_out(run: Rush) -> void:
	# Rest on the starting rung, then fly up the shaft. Dash on long ascents.
	_press_l(run)
	for i in 300:
		if run.ended or (run.at_ladder_top() and run.fuel>=.999):
			break
		var aim := _defend(run)
		advance(run,1,Vector2(0,1),aim,aim!=Vector2.ZERO)
	assert_bool(run.at_ladder_top()).is_true()
	for i in 210:
		if run.ended or run.pos.y>Rush.HALF.y:
			break
		var dash := i>0 and run.pos.y < -6 and run.boost_wait<=0.
		var aim := Vector2(0,1) if dash else _defend(run)
		run.tick(STEP,Vector2.ZERO,aim,i==0,true,not dash and aim!=Vector2.ZERO,false,dash)
	assert_float(run.pos.y).is_greater(0.)

func _mine_and_bank(run: Rush, x: int) -> void:
	_dig_to(run,x,18)
	if run.swimming:
		# Abisso's last seam opens into the shallow end of a water shaft.
		advance(run,180,Vector2(0,1))
		assert_bool(run.swimming and not run.submerged).is_true()
		for i in 240:
			if run.pos.y>Rush.HALF.y:
				break
			_rise(run)
		assert_float(run.pos.y).is_greater(0.)
	else:
		_climb_out(run)
	_walk_to(run,Rush.Burrow.SHAFT)
	assert_bool(run.dock()).is_true()
	advance(run,1)

func _complete_route(run: Rush) -> void:
	var site := run.world.site
	_mixed_habitat(run)
	var planet := run.world.planet
	if planet!="Ocra":
		_mine_and_bank(run,-3 if planet=="Abisso" else 3)
	_dig_to(run,floori(site.den.x),roundi(-site.den.y))
	assert_bool(run.transporting(run.friends[1].kind)).is_true()
	_climb_out(run)
	_walk_to(run,Rush.Burrow.SHAFT)
	assert_bool(run.dock()).is_true()
	if planet=="Nox":
		assert_bool(run.study("sporello")).is_true()
		assert_bool(run.toggle_companion("sporello")).is_true()
	else:
		assert_bool(run.upgrade("ray")).is_true()
	var fly_x := -25 if planet=="Abisso" else floori(site.roost.x)
	_dig_to(run,fly_x,ceili(-site.roost.y)+1)
	assert_bool(run.friends[0].seen).is_true()
	assert_bool(run.joined.has("luccivola")).is_false()
	var chase := signf(run.friends[0].p.x-run.pos.x)
	for i in 75:
		if run.ended or run.joined.has("luccivola"):
			break
		advance(run,1,Vector2(chase,0))
	advance(run,10)
	assert_bool(run.transporting("luccivola")).is_true()
	_walk_to(run,fly_x+.5)
	_climb_out(run)
	_walk_to(run,Rush.Burrow.SHAFT)
	assert_bool(run.dock()).is_true()
	var left := planet!="Abisso"
	var x := site.lake.position.x-2 if left else site.lake.end.x+2
	_dig_to(run,x,2-site.lake.end.y)
	advance(run,60)
	var dir := Vector2.RIGHT if left else Vector2.LEFT
	advance(run,96,Vector2.ZERO,dir,true)
	assert_bool(run.lake_open()).is_true()
	advance(run,60 if left else 71,dir)
	advance(run,52,Vector2(0,-1))
	assert_bool(run.joined.has("echofin")).is_true()
	assert_int(run.diamond_balance).is_equal(run.gems-Rush.STUDY_COST if planet=="Nox" else run.gems-Rush.COSTS[0])
	assert_bool(run.won).is_false()
	_return_from_lake(run,x)
	assert_int(run.aboard.size()).is_equal(3)
	if run.banked_progress()<Rush.GOAL:
		assert_bool(run.won).is_false()
		_mine_and_bank(run,3)
	assert_int(run.banked_progress()).override_failure_message("%s total %d"%[planet,run.banked_progress()]).is_greater_equal(Rush.GOAL)
	assert_bool(run.won).is_true()

func _return_from_lake(run: Rush, x: int) -> void:
	for i in 145:
		if run.pos.y>run.world.site.lake.end.y-1.42:
			break
		advance(run,1,Vector2(0,1))
	var swim := Vector2(signf(x+.5-run.pos.x),1.)
	for i in 74:
		if absf(x+.5-run.pos.x)<1.:
			break
		run.tick(STEP,swim,Vector2.ZERO,false,true,false,false,false)
	_walk_to(run,x+.5)
	for leg in 4:
		if run.pos.y>0. or run.ended:
			break
		for i in 235:
			var shot := _defend(run)
			advance(run,1,Vector2.ZERO,shot,shot!=Vector2.ZERO)
			if run.fuel>=.999 and run.grounded:
				break
		for frame in 200:
			var dash := frame>0 and run.pos.y < -6 and run.boost_wait<=0.
			run.tick(STEP,Vector2.ZERO,Vector2(0,1),frame==0,true,false,false,dash)
			if run.pos.y>Rush.HALF.y or run.ended:
				break
			if run.fuel<.32 and run.pos.y< -2 and run.boost<=0.:
				var ledge := Vector2(x+.5,floorf(run.pos.y-Rush.HALF.y)-.5)
				if run.cube_issue(Vector2i(ledge.floor())).is_empty():
					run.tick(STEP,Vector2.ZERO,Vector2(0,-1),false,false,true,false,false,false,false,ledge)
					break
	_walk_to(run,Rush.Burrow.SHAFT)
	assert_bool(run.dock()).is_true()
	advance(run,1)

func test_compact_caves_keep_zones_clear_and_most_of_the_interior_diggable() -> void:
	var run := Rush.new()
	var grid := run.world
	var interior := (grid.RIGHT-grid.LEFT-2)*(-grid.BOTTOM-1)
	var diggable := grid.cells.values().filter(func(k): return k!=grid.CORE).size()
	assert_int(diggable).is_greater(int(interior*.78))
	var blocked := []
	for unit: Dictionary in run.enemies+run.friends+run.loot:
		if grid.solid(unit.p):
			blocked.append(unit.p)
	for zone: Rect2 in grid.falls+grid.pools+grid.gas_zones:
		for x in range(floori(zone.position.x),ceili(zone.end.x)):
			for y in range(floori(zone.position.y),ceili(zone.end.y)):
				if grid.cells.has(Vector2i(x,y)):
					blocked.append(Vector2i(x,y))
	assert_array(blocked).is_empty()

func test_both_clouds_stain_until_washed_under_a_fall() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = run.world.gas_zones[0].get_center()
	advance(run,32)
	assert_int(run.chemical).is_equal(1)
	var soiled := run.stain
	assert_float(soiled).is_greater(0.3)
	run.pos = Rush.START
	advance(run,40)
	assert_float(run.stain).is_equal(soiled)
	run.pos = run.world.gas_zones[1].get_center()
	advance(run,75)
	assert_int(run.chemical).is_equal(2)
	assert_float(run.stain).is_equal(1.0)
	run.pos = run.world.pools[0].get_center()
	advance(run,60)
	assert_float(run.stain).is_equal(1.0)
	run.pos = run.world.falls[0].get_center()
	advance(run,15)
	assert_bool(run.washing).is_true()
	assert_bool(run.swimming).is_false()
	assert_float(run.stain).is_between(.6,.7)
	advance(run,40)
	assert_float(run.stain).is_zero()
	assert_int(run.chemical).is_zero()
	assert_int(run.events.filter(func(e): return e.kind=="clean").size()).is_equal(1)

func test_a_dirty_suit_drains_fuel_faster_but_never_health() -> void:
	var clean := Rush.new()
	var dirty := Rush.new()
	dirty.stain = 1.0
	dirty.chemical = 2
	for run in [clean,dirty]:
		run.enemies.clear()
		run.pos = Vector2(-4,Rush.HALF.y)
		advance(run,45,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_float(dirty.fuel).is_less(clean.fuel)
	assert_float(dirty.hearts).is_equal(clean.hearts)

func test_a_clogged_jetpack_loses_lift_but_keeps_jump_and_braking() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(1.,2.)
	for level in [0.,.5,1.]:
		run.stain = level
		run.grounded = true
		run.coyote = .1
		run.motion(STEP,Vector2.ZERO,true,true)
		assert_float(run.vel.y).is_equal_approx(10.3,.001)
		run.grounded = false
		run.vel.y = -17.
		run.motion(STEP,Vector2.ZERO,false,true)
		assert_float(run.vel.y).is_equal_approx(-16.5,.001)
		run.vel.y = 0.
		run.motion(STEP,Vector2.ZERO,false,true)
		assert_float(run.vel.y).is_equal_approx(.5*(1.-.2*level),.001)
		for i in 23:
			run.motion(STEP,Vector2.ZERO,false,true)
		assert_float(run.vel.y).is_equal_approx(8.5*(1.-.2*level),.001)
		run.fuel = 1.
	run.chemical = 2
	run.pos = Vector2(.5,-8.+Rush.HALF.y)
	for y in range(-9,0):
		run.world.cells.erase(Vector2i(0,y))
	run.world.cells[Vector2i(0,-9)] = run.world.STONE
	run.vel = Vector2.ZERO
	advance(run,1)
	advance(run,78,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_float(run.pos.y).is_greater(Rush.HALF.y)
	assert_bool(run.thrust).is_true()

func test_swimming_cancels_the_ray_and_dash_but_allows_star_bombs() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = run.world.pools[0].get_center()
	run.charge = 1.0
	run.thrust = true
	run.boost = .12
	run.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,true,true,false,true)
	advance(run,1,Vector2.ZERO,Vector2.RIGHT,true)
	advance(run,1)
	assert_bool(run.swimming).is_true()
	assert_bool(run.thrust).is_false()
	assert_float(run.charge).is_zero()
	assert_float(run.boost).is_zero()
	assert_int(run.world.ladders.size()).is_zero()
	assert_int(run.active_bombs()).is_equal(1)
	var start := run.pos
	advance(run,15,Vector2.LEFT,Vector2.LEFT,true)
	assert_float(run.pos.x).is_less(start.x)
	assert_float(run.pos.y).is_equal(start.y)
	assert_int(run.dug).is_zero()
	var pool := run.world.pools[0]
	var before := run.world.liquid.revision
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,true,false,false,true)
	assert_int(run.dug).is_greater(0)
	assert_int(run.placed.size()).is_zero()
	advance(run,45)
	assert_int(run.world.liquid.revision).is_greater(before)
	assert_bool(run.world.wet(pool.get_center())).is_false()
	assert_bool(run.world.wet(pool.get_center()-Vector2(0,2.4))).is_true()

func test_swim_up_and_resume_the_ray_when_out_of_the_water() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = run.world.pools[0].get_center()
	advance(run,8,Vector2.ZERO,Vector2.ZERO,true,true)
	assert_bool(run.swimming).is_true()
	assert_bool(run.thrust).is_false()
	assert_float(run.fuel).is_equal(1.0)
	advance(run,24,Vector2.ZERO,Vector2.ZERO,true,true)
	assert_bool(run.swimming).is_false()
	assert_float(run.charge).is_equal(1.0)

func test_treading_water_does_not_repeat_the_entry_or_hide_the_swim_pose() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = run.world.pools[0].get_center()
	advance(run,130,Vector2(0,1))
	assert_bool(run.swimming).is_true()
	assert_int(run.events.filter(func(e): return e.kind=="splash").size()).is_equal(1)
	var surface := run.pos
	advance(run,45)
	assert_vector(run.pos).is_equal(surface)
	advance(run,60,Vector2(0,-1))
	assert_float(run.vel.y).is_zero()
	assert_bool(run.swimming).is_true()

func _press_l(run: Rush) -> void:
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,true)

func test_ladder_levels_add_a_section_per_press_and_preserve_existing_rungs() -> void:
	var run := Rush.new()
	install_test_ladder(run)
	run.enemies.clear()
	run.diamond_balance = 30
	run.world.liquid = Rush.Burrow.Liquid.new(run.world.cells,[],[])
	run.world.cells[Vector2i(-7,-36)] = Rush.Burrow.STONE
	run.world.cells[Vector2i(-7,-35)] = Rush.Burrow.STONE
	for y in range(-34,0):
		run.world.cells.erase(Vector2i(-7,y))
	for count: int in [1,5,15,30]:
		_press_l(run)
		assert_int(run.world.ladders.size()).is_equal(count+4)
		assert_bool(run.world.rung(Vector2i(-7,-34))).is_true()
		assert_bool(run.at_ladder_top()).is_true()
		if run.diamond_balance>0:
			assert_bool(run.upgrade("ladder")).is_true()
	assert_int(run.diamond_balance).is_zero()
	run.world.cells.erase(Vector2i(-7,-35))
	_press_l(run)
	assert_int(run.world.ladders.size()).is_equal(35)

func test_each_press_in_midair_extends_the_ladder_from_below() -> void:
	var run := in_gallery()
	run.pos.y = -2.05
	run.grounded = false
	for i in 3:
		_press_l(run)
		assert_int(run.world.ladders.size()).is_equal(i+1)
		assert_bool(run.world.rung(Vector2i(-1,-4+i))).is_true()
	_press_l(run)
	assert_int(run.world.ladders.size()).is_equal(3)

func test_first_rung_is_a_stable_recharge_stop_and_can_be_descended_or_jumped_from() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.shatter(Vector2(-.5,-.5),.6)
	_press_l(run)
	assert_int(run.world.ladders.size()).is_equal(1)
	advance(run,48,Vector2(0,1))
	assert_float(run.pos.y).is_equal_approx(GALLERY.y+1.,.001)
	assert_bool(run.at_ladder_top() and run.grounded).is_true()
	run.fuel = 0.
	advance(run,60)
	assert_float(run.fuel).is_equal_approx(1./3.2,.001)
	advance(run,18,Vector2(0,-1))
	assert_float(run.pos.y).is_less(GALLERY.y+.5)
	advance(run,36,Vector2(0,1))
	advance(run,1,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_float(run.vel.y).is_greater(9.)

func test_early_side_exit_finishes_climbing_on_ship_and_built_ladders() -> void:
	for x in [Rush.Burrow.SHAFT,-.5]:
		for side in [-1.,1.]:
			var run := Rush.new()
			run.enemies.clear()
			if x==Rush.Burrow.SHAFT:
				install_test_ladder(run)
			else:
				run.world.cells.erase(Vector2i(-1,-1))
				run.world.ladders[Vector2i(-1,-1)] = true
				run.world.cells[Vector2i(-1+int(side),-1)] = Rush.Burrow.STONE
			run.pos = Vector2(x,Rush.HALF.y-.48)
			advance(run,1,Vector2(0,1))
			advance(run,11,Vector2(side,0))
			assert_bool(run.at_ladder_top() and run.grounded).is_true()
			assert_float(run.vel.y).is_zero()
			advance(run,14,Vector2(side,0))
			assert_float((run.pos.x-x)*side).is_greater(.6)
			assert_float(run.pos.y).is_equal_approx(Rush.HALF.y,.001)

func test_full_last_metre_supports_repeated_turns_and_stick_drift() -> void:
	for depth in [.5,.7,.98,1.]:
		for side in [-1.,1.]:
			var run := Rush.new()
			install_test_ladder(run)
			run.enemies.clear()
			run.pos.y -= depth
			run.climbing = true
			run.grounded = false
			for i in 36:
				var previous := run.pos.y
				var x: float = side if i%6<3 else -side
				advance(run,1,Vector2(x,-.32))
				assert_bool(run.pos.y>=previous-.0001).is_true()
				if run.pos.y<previous-.0001:
					break
			assert_bool(run.grounded).is_true()
			assert_float(run.pos.y).is_equal_approx(Rush.HALF.y,.001)
			# Some turns end on the adjacent pad. Walk back over the opening.
			for i in 12:
				if run.at_ladder_top():
					break
				advance(run,1,Vector2(signf(Rush.START.x-run.pos.x),0))
			assert_bool(run.at_ladder_top()).is_true()
			advance(run,5,Vector2(0,-1))
			assert_bool(run.climbing and run.vel.y<0.).is_true()

func test_turn_on_the_last_climb_frame_does_not_launch_or_drop_the_player() -> void:
	var run := Rush.new()
	install_test_ladder(run)
	run.pos.y -= .02
	advance(run,1,Vector2(0,1))
	assert_bool(run.grounded and run.at_ladder_top()).is_true()
	advance(run,4,Vector2.RIGHT)
	advance(run,4,Vector2.LEFT)
	assert_bool(run.grounded and run.at_ladder_top()).is_true()

func test_ladder_exit_assist_allows_jump_descent_and_midway_release() -> void:
	var run := Rush.new()
	install_test_ladder(run)
	run.pos.y -= .4
	advance(run,1,Vector2(0,1))
	advance(run,1,Vector2.RIGHT)
	assert_bool(run.climbing and run.vel.y>0.).is_true()
	advance(run,1,Vector2(0,-1))
	assert_float(run.vel.y).is_less(0.)
	advance(run,1,Vector2.RIGHT,Vector2.ZERO,false,true)
	assert_float(run.vel.y).is_greater(9.)
	run = Rush.new()
	install_test_ladder(run)
	run.pos.y -= 1.25
	advance(run,1,Vector2(0,1))
	advance(run,1,Vector2.RIGHT)
	assert_bool(run.climbing).is_false()

func test_pressing_l_in_a_full_shaft_keeps_the_ladder_and_the_climber() -> void:
	var run := in_gallery()
	run.levels.ladder = 4
	run.enemies.clear()
	run.shatter(Vector2(-.5,-.5),.6)
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,true)
	assert_int(run.world.ladders.size()).is_equal(4)
	advance(run,28,Vector2(0,1))
	assert_bool(run.climbing).is_true()
	assert_float(run.pos.y).is_greater(GALLERY.y+1)
	var held := run.pos
	advance(run,36)
	assert_vector(run.pos).is_equal(held)
	advance(run,76,Vector2(0,1))
	assert_float(run.pos.y).is_equal_approx(Rush.HALF.y,.001)
	advance(run,21,Vector2(0,-1))
	assert_float(run.pos.y).is_less(0.0)
	var stopped := run.pos
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,true)
	assert_int(run.world.ladders.size()).is_equal(4)
	advance(run,40)
	assert_bool(run.climbing).is_true()
	assert_vector(run.pos).is_equal(stopped)
	assert_int(run.world.extend_ladder(Vector2(-.5,-2))).is_zero()
	assert_bool(run.world.rung(Vector2i(-1,-3))).is_true()

func test_acid_stains_on_contact_in_both_colours_and_persists_on_land() -> void:
	for i in [2,3]:
		var run := Rush.new()
		run.enemies.clear()
		run.pos = run.world.pools[i].get_center()
		advance(run,30,Vector2.ZERO,Vector2.RIGHT,true)
		assert_int(run.acid).is_equal(run.world.pool_kinds[i])
		assert_int(run.chemical).is_equal(run.acid)
		assert_float(run.stain).is_greater(.6)
		assert_float(run.charge).is_zero()
		run.pos = Rush.START
		advance(run,2)
		assert_int(run.acid).is_zero()
		assert_int(run.chemical).is_equal(run.world.pool_kinds[i])

func test_mossback_falls_to_each_new_floor_and_can_still_join() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.friend("mossback",Vector2(4.,Rush.MOSS_HALF.y))
	var moss: Dictionary = run.friends.back()
	moss.p = Vector2(4.,Rush.MOSS_HALF.y)
	moss.home = moss.p
	advance(run,45)
	var surface: float = moss.p.y
	run.shatter(Vector2(4,-1.5),1.85)
	advance(run,8)
	assert_float(moss.p.y).is_between(surface-1.,surface-.1)
	advance(run,90)
	assert_float(moss.p.y).is_equal_approx(surface-3.,.002)
	run.shatter(Vector2(4,-3.5),.8)
	advance(run,100)
	assert_float(moss.p.y).is_equal_approx(surface-4.,.002)
	assert_bool(run.world.solid(moss.p)).is_false()
	run.pos = Vector2(4,-4.+Rush.HALF.y)
	advance(run,2)
	assert_bool(run.joined.has("mossback")).is_true()

func test_waterfall_extends_only_over_open_cells_and_washes_at_the_new_floor() -> void:
	var run := Rush.new()
	run.enemies.clear()
	var grid := run.world
	run.shatter(Vector2(7.5,-9.5),.55)
	assert_bool(grid.shower(Vector2(7.5,-9.5))).is_true()
	assert_bool(grid.shower(Vector2(8.5,-9.5))).is_false()
	assert_bool(grid.shower(Vector2(7.5,-10.5))).is_false()
	run.shatter(Vector2(7.5,-11),.65)
	assert_bool(grid.shower(Vector2(7.5,-11.5))).is_true()
	assert_bool(grid.shower(Vector2(7.5,-4.9))).is_false()
	run.pos = Vector2(7.5,-12+Rush.HALF.y)
	run.chemical = 2
	run.stain = 1.
	advance(run,50)
	assert_bool(run.washing).is_true()
	assert_float(run.stain).is_zero()
	assert_bool(grid.wet(run.pos)).is_false()

func test_distant_red_blob_finishes_falling_while_violet_stays_up() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.spawn_blob("red",Vector2(35.5,.53))
	run.spawn_blob("violet",Vector2(35.5,2.1))
	run.shatter(Vector2(35.5,-1.),1.3)
	advance(run,80)
	assert_float(run.enemies[0].p.y).is_equal_approx(-1.47,.002)
	assert_float(run.enemies[1].p.y).is_greater(1.)

func test_echofin_swims_until_the_pool_drains_then_falls() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.friend("echofin",run.world.pools[1].get_center())
	var fish: Dictionary = run.friends.back()
	advance(run,60)
	assert_bool(run.world.wet(fish.p)).is_true()
	var pool: Rect2 = run.world.pools[1]
	run.shatter(Vector2(pool.get_center().x,pool.position.y-.5),3.8)
	advance(run,240)
	assert_float(fish.p.y).is_less(pool.position.y)
	assert_bool(run.world.solid(fish.p)).is_false()

func test_magnet_draws_in_a_hovering_gem_before_awarding_it_once() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	run.drop(Vector2(1.5,-3.3),1,"green")
	advance(run,120)
	var start: Vector2 = run.loot[0].p
	run.pos.x = .18
	advance(run,5)
	assert_int(run.gems).is_zero()
	assert_float(run.loot[0].p.x).is_less(start.x-.08)
	assert_float(run.loot[0].p.y).is_greater(start.y)
	advance(run,60)
	assert_int(run.gems).is_equal(2)
	assert_array(run.loot).is_empty()
	assert_int(run.events.filter(func(e): return e.kind=="collect").size()).is_equal(1)

func test_magnet_upgrade_reaches_a_farther_trail_and_respects_rock() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.loot.clear()
	run.pos = Vector2(.5,-4.+Rush.HALF.y)
	var far := Vector2(2.6,run.pos.y)
	var below := Vector2(.5,-6.2)
	for p in [far,below]:
		run.loot.append({"p":p,"v":Vector2.ZERO,"age":1.,"kind":"blue"})
	advance(run,60)
	assert_vector(run.loot[0].p).is_equal(far)
	run.levels.magnet = 4
	advance(run,60)
	assert_int(run.gems).is_equal(1)
	assert_vector(run.loot[0].p).is_equal(below)
	run.world.carve(Vector2(.5,-5),.65)
	advance(run,60)
	assert_int(run.gems).is_equal(2)

func test_diamonds_fly_apart_and_hover_until_the_player_approaches() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	advance(run,10,Vector2.ZERO,Vector2.RIGHT,true)
	assert_int(run.loot.size()).is_equal(7)
	assert_int(run.gems).is_zero()
	assert_float(run.loot[0].p.distance_to(run.loot[2].p)).is_greater(.4)
	advance(run,150)
	assert_int(run.gems).is_zero()
	assert_int(run.loot.size()).is_equal(7)
	var low := INF
	var high := -INF
	for gem: Dictionary in run.loot:
		assert_float(gem.floor_y).is_equal(-4.)
		assert_vector(gem.v).is_equal(Vector2.ZERO)
		assert_bool(run.world.solid(gem.p)).is_false()
	var x: float = run.loot[0].p.x
	var half := Rush.GEM_HALF.y*(1.2 if run.loot[0].kind=="green" else 1.)
	for tick in 120:
		advance(run,1)
		var bottom: float = run.loot[0].p.y+4.-half
		low = minf(bottom,low)
		high = maxf(bottom,high)
	assert_float(low).is_between(.05,.07)
	assert_float(high).is_between(.14,.16)
	assert_float(run.loot[0].p.x).is_equal(x)
	advance(run,60,Vector2.RIGHT)
	assert_int(run.gems).is_equal(11)
	assert_int(run.gem_counts.blue).is_equal(3)
	assert_int(run.gem_counts.green).is_equal(4)
	assert_array(run.loot).is_empty()

func test_removing_the_floor_drops_a_hovering_bonus_to_the_next_ledge() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	run.drop(Vector2(1.5,-3.3),1)
	advance(run,120)
	assert_float(run.loot[0].floor_y).is_equal(-4.)
	run.shatter(Vector2(1.5,-4.5),.55)
	advance(run,4)
	assert_float(run.loot[0].v.y).is_less(0.)
	advance(run,105)
	assert_float(run.loot[0].floor_y).is_equal(-5.)
	assert_int(run.gems).is_zero()

func test_robbie_and_luccivola_cannot_take_a_bonus_for_the_player() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.loot.clear()
	run.joined.luccivola = 0
	run.drop(Vector2(-2.5,-3.),1)
	advance(run,210)
	assert_int(run.gems).is_zero()
	advance(run,22,Vector2.LEFT)
	assert_int(run.gems).is_equal(1)

func test_upgraded_radar_filters_the_three_nearest_live_caps_in_straight_line() -> void:
	var run := Rush.new()
	assert_bool(run.set_sonar_target("electric_fungi")).is_false()
	assert_str(run.sonar_target).is_equal(Rush.ANIMALS)
	run.levels.sonar = 2
	assert_bool(run.set_sonar_target("electric_fungi")).is_false()
	run.album.found["electric_fungi"] = "Fulmen"
	run.pos = Vector2.ZERO
	run.fungi = Rush.ElectricFungi.new([Vector2(12,0),Vector2(3,4),Vector2(7,0),Vector2(2,0)])
	run.fungi.exposed.fill(true)
	assert_bool(run.set_sonar_target("electric_fungi")).is_true()
	var distances := func(t): return t.distance
	assert_array(run.signals().map(distances)).contains_exactly([2.,5.,7.])
	run.fungi.alive[3] = false
	assert_array(run.signals().map(distances)).contains_exactly([5.,7.,12.])
	run.pos = Vector2(11,0)
	assert_vector(run.signals()[0].p).is_equal(Vector2(12,0))
	assert_bool(run.set_sonar_target(Rush.ANIMALS)).is_true()
	assert_bool(run.signals().is_empty()).is_true()

func test_radar_tracks_lava_source_between_eruptions_and_skips_missing_targets() -> void:
	var run := Rush.new()
	run.levels.sonar = 2
	run.album.found = {"lava":"Ocra","quartz":"Ocra","spikes":"Abisso"}
	run.set_sonar_target("lava")
	var mouth: Vector2 = Rush.Hazard.ENCOUNTERS["Ocra"][Rush.Hazard.LAVA][0]
	run.pos = mouth+Vector2(6,8)
	assert_int(run.signals().size()).is_equal(1)
	assert_float(run.signals()[0].distance).is_equal(10.)
	run.set_sonar_target("quartz")
	assert_int(run.signals().size()).is_equal(3)
	run.set_sonar_target("spikes")
	assert_bool(run.signals().is_empty()).is_true()
