extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1.0/60.0

const GALLERY := Vector2(-.65,-4.+Rush.HALF.y)

func in_gallery() -> Rush:
	var run := Rush.new()
	run.pos = GALLERY
	run.buddy = GALLERY+Vector2(-2.2,.44)
	return run

func advance(run, frames: int, move := Vector2.ZERO, aim := Vector2.ZERO, ray := false, fly := false, place := false) -> void:
	for i in frames:
		run.tick(STEP,move,aim,fly and i==0,fly,ray,place and i==0,false,place and i==14)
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

func test_only_blobs_drop_one_rare_gem_of_their_own_colour() -> void:
	var run := Rush.new()
	run.loot.clear()
	run.shatter(Vector2(3.5,-3.5),1.2)
	assert_bool(run.loot.any(func(g): return g.has("rare"))).is_false()
	run.loot.clear()
	var colours := {}
	for enemy: Dictionary in run.enemies.duplicate():
		run.destroy(enemy)
		run.destroy(enemy)
		assert_int(run.loot.size()).is_equal(1)
		assert_str(run.loot[0].get("rare","")).is_equal(enemy.kind)
		colours[enemy.kind] = true
		run.loot.clear()
	assert_bool(colours.has_all(["red","green","violet"])).is_true()

func test_rare_gems_use_the_magnet_and_are_credited_only_on_pickup() -> void:
	var run := in_gallery()
	run.loot.clear()
	var enemy := run.enemies[0]
	enemy.p = Vector2(1.5,-3.4)
	run.destroy(enemy)
	run.enemies.clear()
	advance(run,130)
	assert_int(run.gems).is_zero()
	run.pos.x = .18
	advance(run,60)
	assert_array(run.loot).is_empty()
	assert_int(run.gems).is_equal(1)
	assert_int(run.gem_counts[enemy.kind]).is_equal(1)
	assert_int(run.lumen).is_equal(1)

func test_colour_totals_count_each_pickup_once_and_ignore_spending() -> void:
	var run := Rush.new()
	run.loot.clear()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_dict(run.gem_counts).is_equal({"blue":0,"gold":0,"red":0,"violet":0,"green":0})
	for kind in ["red","violet","green","red"]:
		var blob: Dictionary = run.enemies.filter(func(e): return e.kind==kind)[0]
		blob.p = run.pos
		run.destroy(blob)
	assert_int(run.gem_counts.red).is_zero()
	for i in 100:
		run.update_loot(STEP)
	var collected := {"blue":0,"gold":0,"red":2,"violet":1,"green":1}
	assert_dict(run.gem_counts).is_equal(collected)
	run.loot.append({"p":run.pos,"v":Vector2.ZERO,"age":0.,"value":2})
	run.update_loot(STEP)
	collected.gold = 1
	assert_dict(run.gem_counts).is_equal(collected)
	assert_int(run.gems).is_equal(6)
	assert_bool(run.upgrade("magnet")).is_true()
	assert_int(run.lumen).is_equal(1)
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
	run.lumen = Rush.STUDY_COST
	assert_bool(run.study("luccivola")).is_false()
	assert_bool(run.dock()).is_false()
	assert_bool(run.transporting("luccivola")).is_true()
	run.pos = ship
	assert_bool(run.dock()).is_true()
	assert_bool(run.transporting("luccivola")).is_false()
	assert_bool(run.toggle_companion("luccivola")).is_false()
	assert_bool(run.study("mossback")).is_false()
	assert_int(run.lumen).is_equal(Rush.STUDY_COST)
	run.lumen -= 1
	assert_bool(run.study("luccivola")).is_false()
	assert_str(run.ability("luccivola")).is_empty()
	run.lumen += 1
	assert_bool(run.study("luccivola")).is_true()
	assert_int(run.lumen).is_zero()
	assert_str(run.ability("luccivola")).is_equal(Rush.GIFTS.luccivola)
	assert_array(run.squad).is_empty()
	assert_bool(run.toggle_companion("luccivola")).is_true()
	assert_array(run.squad).contains(["luccivola"])
	assert_bool(run.toggle_companion("luccivola")).is_true()
	assert_array(run.squad).is_empty()
	run.lumen = 50
	assert_bool(run.study("luccivola")).is_false()
	assert_int(run.lumen).is_equal(50)

func test_lab_upgrades_and_study_do_not_reduce_mission_progress() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.loot.clear()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_int(run.signals().size()).is_equal(1)
	assert_bool(run.upgrade("sonar")).is_false()
	run.lumen = 49
	run.gems = 49
	for i in 3:
		assert_bool(run.upgrade("sonar")).is_true()
	assert_int(run.signals().size()).is_equal(3)
	var before := run.lumen
	assert_bool(run.upgrade("sonar")).is_false()
	assert_int(run.lumen).is_equal(before)
	assert_int(run.gems).is_equal(49)
	for f in run.friends:
		run.joined[f.kind] = run.joined.size()
	run.loot.append({"p":run.pos,"v":Vector2.ZERO,"age":0.,"value":1})
	advance(run,1)
	assert_int(run.lumen).is_equal(before+1)
	assert_bool(run.won and run.ended).is_true()
	run.continue_exploring()
	advance(run,2)
	assert_bool(run.ended).is_false()
	assert_bool(run.dock()).is_true()
	assert_bool(run.study("echofin")).is_true()
	assert_int(run.gems).is_equal(50)

func test_night_sites_are_distinct_playable_expeditions() -> void:
	var ocra := Rush.new()
	for name in ["Viridia","Nox"]:
		var run := Rush.new(name)
		assert_str(run.world.planet).is_equal(name)
		assert_bool(run.world.cells==ocra.world.cells).is_false()
		assert_bool(run.world.blocked(run.pos,Rush.HALF)).is_false()
		assert_bool(run.at_ship() and run.at_ladder_top()).is_true()
		for unit: Dictionary in run.enemies+run.friends+run.loot:
			assert_bool(run.world.solid(unit.p)).is_false()
		_descend_to_gallery(run)
		advance(run,40,Vector2.ZERO,Vector2(0,-1),true)
		advance(run,28)
		assert_bool(run.joined.is_empty()).is_true()
		assert_bool(run.friends[0].seen).is_false()

func test_only_equipped_animals_apply_skills_and_switching_is_free() -> void:
	var run := Rush.new()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	run.lumen = Rush.STUDY_COST*3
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
		run.loot.append({"p":run.pos+Vector2(1.65,0),"v":Vector2.ZERO,"age":0.,"value":1})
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
		assert_int(run.lumen).is_zero()
		assert_int(run.joined.size()).is_equal(3)

func test_filter_and_workshop_change_exposure_and_recharge_after_purchase() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.lumen = 10
	assert_bool(run.upgrade("filter")).is_false()
	run.pos = Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	assert_bool(run.upgrade("filter")).is_true()
	assert_bool(run.upgrade("workshop")).is_true()
	assert_int(run.lumen).is_zero()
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
	run.lumen = 5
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
	run.place_bomb(Vector2(.5,-3.5))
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
		assert_int(run.hearts).is_equal(2 if kind=="green" else 3)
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
	assert_int(run.hearts).is_equal(2)
	assert_float(run.vel.x).is_less(0.)
	assert_float(run.vel.y).is_greater(0.)
	assert_array(run.blobs.hazards).is_empty()
	assert_int(run.events.filter(func(e): return e.kind=="hurt").size()).is_equal(1)
	assert_bool(run.events.any(func(e): return e.kind=="acid_hit")).is_true()
	run.spawn_blob("red",run.pos)
	_acid_shot(run,run.pos)
	advance(run,1)
	assert_int(run.hearts).is_equal(2)
	run.enemies.clear()
	advance(run,115)
	_acid_shot(run,run.pos+Vector2(.18,-.56))
	advance(run,1)
	assert_int(run.hearts).is_equal(1)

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
	assert_int(run.hearts).is_equal(3)
	assert_float(run.stain).is_zero()

func test_four_star_bombs_are_stationary_until_triggered_in_order() -> void:
	var run := in_gallery()
	# Isolate timed recharge from the refill granted for meeting Luccivola.
	run.friends[0].home = Vector2(-14,-7)
	for i in 4:
		var pointer := Vector2(1.5-i,-3.5)
		run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,true,false,false,pointer)
		advance(run,16)
		assert_vector(run.placed[i]).is_equal(pointer)
	advance(run,250)
	assert_int(run.dug).is_equal(0)
	assert_int(run.bombs).is_equal(0)
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,true)
	assert_int(run.placed.size()).is_equal(3)
	assert_vector(run.placed[0]).is_equal(Vector2(.5,-3.5))
	advance(run,30)
	assert_int(run.placed.size()).is_equal(0)
	assert_int(run.dug).is_greater(20)
	assert_int(run.hearts).is_equal(3)
	advance(run,225)
	assert_int(run.bombs).is_equal(1)

func test_blocked_pointer_snaps_to_near_wall_and_duplicate_is_free() -> void:
	var run := in_gallery()
	run.place_bomb(Vector2(5,-3))
	assert_vector(run.placed[0]).is_equal(Vector2(2.5,-3.5))
	run.place_bomb(Vector2(5,-3))
	assert_int(run.bombs).is_equal(3)
	assert_int(run.placed.size()).is_equal(1)
	run.shatter(Vector2(9,Rush.Burrow.BOTTOM+1),4.0)
	assert_int(run.world.cells[Vector2i(9,Rush.Burrow.BOTTOM)]).is_equal(Rush.Burrow.CORE)

func test_friend_bonus_counts_bombs_already_in_the_world() -> void:
	var run := in_gallery()
	run.place_bomb(Vector2(1.5,-3.5))
	run.bombs = 1
	run.friends[0].home = run.pos
	advance(run,3)
	assert_int(run.joined.size()).is_equal(1)
	assert_int(run.bombs).is_equal(3)
	assert_int(run.placed.size()).is_equal(1)

func test_jetpack_recharges_only_after_touching_ground() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(-4,Rush.HALF.y)
	advance(run,70,Vector2.ZERO,Vector2.ZERO,false,true)
	assert_bool(run.thrust).is_true()
	assert_float(run.fuel).is_less(.6)
	advance(run,110)
	assert_bool(run.grounded).is_true()
	assert_float(run.fuel).is_equal(1.0)

func test_damage_has_a_grace_period_and_loss_stops_the_run() -> void:
	var run := Rush.new()
	run.enemies.clear()
	for i in 3:
		run.spawn_blob("violet",run.pos)
		run.invulnerable = 0.0
		advance(run,1)
		advance(run,2)
		assert_int(run.hearts).is_equal(2-i)
	advance(run,25,Vector2.RIGHT,Vector2.RIGHT,true)
	assert_bool(run.ended).is_true()
	assert_bool(run.won).is_false()
	assert_int(run.dug).is_equal(0)

func test_complete_route_uses_only_player_controls() -> void:
	for destination in Rush.Burrow.SITES:
		_complete_route(Rush.new(destination))

func _descend_to_gallery(run: Rush) -> void:
	assert_bool(run.at_ladder_top() and run.at_ship()).is_true()
	advance(run,96,Vector2(0,-1))
	# Jump the fissure beside the ladder on Nox.
	advance(run,1,Vector2.RIGHT,Vector2.ZERO,false,true)
	advance(run,52,Vector2.RIGHT)
	advance(run,10)
	assert_float(run.pos.y).is_equal_approx(GALLERY.y,.001)
	assert_float(run.pos.x).is_equal_approx(GALLERY.x,.13)

# Follow three complete routes with the same tick inputs as a player. Aim at
# visible patrols, jump back over shafts and build ladders to reach the ship.
func _defend(run: Rush, fallback := Vector2.ZERO) -> Vector2:
	var closest := 6.6
	var aim := fallback
	for e in run.enemies:
		var dist := run.pos.distance_to(e.p)
		if dist<closest and run.world.clear_path(run.pos,e.p):
			closest = dist
			aim = run.pos.direction_to(e.p)
			if absf(e.p.y-run.pos.y)<.65:
				aim = Vector2(signf(aim.x),0)
	return aim

func _walk_to(run: Rush, x: float) -> void:
	for i in 665:
		var gap := x-run.pos.x
		if run.ended or absf(gap)<.065 and absf(run.vel.x)<.1:
			break
		var move := Vector2(signf(gap),0)
		var brake := absf(run.vel.x)*(absf(run.vel.x)/52.-STEP)*.5
		var aim := _defend(run)
		var jump := run.grounded and run.pos.y>0. and absf(gap)>3. and not run.world.solid(run.pos+move*.9-Vector2(0,1.)) and not run.at_ship()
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
			advance(run,1,Vector2.ZERO,_defend(run,Vector2(0,-1)),true)
	for i in 63:
		var aim := _defend(run)
		advance(run,1,Vector2.ZERO,aim,aim!=Vector2.ZERO)

func _climb_out(run: Rush) -> void:
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,Vector2.INF,true)
	for i in 650:
		if run.ended or run.at_ladder_top():
			break
		var aim := _defend(run)
		advance(run,1,Vector2(0,1),aim,aim!=Vector2.ZERO)
	advance(run,5)
	assert_bool(run.at_ladder_top()).is_true()

func _complete_route(run: Rush) -> void:
	var site := run.world.site
	var planet := run.world.planet
	_dig_to(run,floori(site.den.x),roundi(-site.den.y))
	assert_bool(run.transporting(run.friends[1].kind)).is_true()
	_climb_out(run)
	_walk_to(run,Rush.Burrow.SHAFT)
	assert_bool(run.dock()).is_true()
	if planet=="Viridia":
		assert_bool(run.study("sporello")).is_true()
		assert_bool(run.toggle_companion("sporello")).is_true()
	else:
		assert_bool(run.upgrade("ray")).is_true()
	var fly_x := -25 if planet=="Nox" else floori(site.roost.x)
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
	var left := planet!="Nox"
	var x := site.lake.position.x-2 if left else site.lake.end.x+2
	_dig_to(run,x,2-site.lake.end.y)
	advance(run,60)
	var dir := Vector2.RIGHT if left else Vector2.LEFT
	advance(run,50,Vector2.ZERO,dir,true)
	assert_bool(run.lake_open()).is_true()
	advance(run,60 if left else 71,dir)
	advance(run,52,Vector2(0,-1))
	assert_bool(run.joined.has("echofin")).is_true()
	assert_int(run.gems).is_greater_equal(Rush.GOAL)
	assert_int(run.lumen).is_equal(run.gems-Rush.STUDY_COST if planet=="Viridia" else run.gems-Rush.COSTS[0])
	assert_bool(run.won).is_true()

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
	assert_int(dirty.hearts).is_equal(clean.hearts)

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
	run.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,true,true,false,Vector2.INF,true)
	assert_bool(run.swimming).is_true()
	assert_bool(run.thrust).is_false()
	assert_float(run.charge).is_zero()
	assert_float(run.boost).is_zero()
	assert_int(run.world.ladders.size()).is_zero()
	assert_int(run.placed.size()).is_equal(1)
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

func test_build_pause_and_remove_a_ladder_in_a_dug_shaft() -> void:
	var run := in_gallery()
	run.enemies.clear()
	run.shatter(Vector2(-.5,-.5),.6)
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,Vector2.INF,true)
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
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,Vector2.INF,true)
	assert_int(run.world.ladders.size()).is_zero()
	advance(run,40)
	assert_bool(run.climbing).is_false()
	assert_bool(run.grounded).is_true()
	assert_int(run.world.toggle_ladder(Vector2(run.world.SHAFT,-2))).is_zero()
	assert_bool(run.world.rung(Vector2i(-7,-3))).is_true()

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
	var moss := run.friends[1]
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
	var fish := run.friends[2]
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
	run.drop(Vector2(1.5,-3.3),1,true)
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
		run.loot.append({"p":p,"v":Vector2.ZERO,"age":1.,"value":1})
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
	assert_int(run.loot.size()).is_equal(8)
	assert_int(run.gems).is_zero()
	assert_float(run.loot[0].p.distance_to(run.loot[2].p)).is_greater(.4)
	advance(run,150)
	assert_int(run.gems).is_zero()
	assert_int(run.loot.size()).is_equal(8)
	var low := INF
	var high := -INF
	for gem: Dictionary in run.loot:
		assert_float(gem.floor_y).is_equal(-4.)
		assert_vector(gem.v).is_equal(Vector2.ZERO)
		assert_bool(run.world.solid(gem.p)).is_false()
	var x: float = run.loot[0].p.x
	var half := Rush.GEM_HALF.y*(1.2 if run.loot[0].value>1 else 1.)
	for tick in 120:
		advance(run,1)
		var bottom: float = run.loot[0].p.y+4.-half
		low = minf(bottom,low)
		high = maxf(bottom,high)
	assert_float(low).is_between(.05,.07)
	assert_float(high).is_between(.14,.16)
	assert_float(run.loot[0].p.x).is_equal(x)
	advance(run,60,Vector2.RIGHT)
	assert_int(run.gems).is_equal(13)
	assert_int(run.gem_counts.blue).is_equal(3)
	assert_int(run.gem_counts.gold).is_equal(5)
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
