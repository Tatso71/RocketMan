extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1.0/60.0

func advance(run, frames: int, move := Vector2.ZERO, aim := Vector2.ZERO, ray := false, fly := false, place := false) -> void:
	for i in frames:
		run.tick(STEP,move,aim,fly and i==0,fly,ray,place and i==0,false,place and i==14)
		if run.ended:
			break

func test_lightning_respects_walls_and_forks_to_nearby_robots() -> void:
	var run := Rush.new()
	run.enemies.clear()
	run.bot("flybot",Vector2(6,-3))
	run.bot("flybot",Vector2(7,-2))
	run.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
	assert_int(run.robots).is_equal(0)
	assert_int(run.dug).is_greater(0)
	advance(run,38,Vector2.RIGHT,Vector2.RIGHT,true)
	assert_int(run.robots).is_equal(2)
	assert_int(run.combo).is_greater(1)

func test_four_star_bombs_are_stationary_until_triggered_in_order() -> void:
	var run := Rush.new()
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
	var run := Rush.new()
	run.place_bomb(Vector2(5,-3))
	assert_vector(run.placed[0]).is_equal(Vector2(2.5,-3.5))
	run.place_bomb(Vector2(5,-3))
	assert_int(run.bombs).is_equal(3)
	assert_int(run.placed.size()).is_equal(1)
	run.shatter(Vector2(9,Rush.Burrow.BOTTOM+1),4.0)
	assert_int(run.world.cells[Vector2i(9,Rush.Burrow.BOTTOM)]).is_equal(Rush.Burrow.CORE)

func test_friend_bonus_counts_bombs_already_in_the_world() -> void:
	var run := Rush.new()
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
		run.bot("flybot",run.pos)
		run.invulnerable = 0.0
		advance(run,1)
		advance(run,2)
		assert_int(run.hearts).is_equal(2-i)
	advance(run,25,Vector2.RIGHT,Vector2.RIGHT,true)
	assert_bool(run.ended).is_true()
	assert_bool(run.won).is_false()
	assert_int(run.dug).is_equal(0)

func test_complete_route_uses_only_player_controls() -> void:
	var run := Rush.new()
	advance(run,40,Vector2.ZERO,Vector2(0,-1),true)
	advance(run,28)
	assert_bool(run.joined.has("luccivola")).is_true()
	advance(run,93,Vector2.ZERO,Vector2(0,1),true,true)
	advance(run,150,Vector2.RIGHT,Vector2.RIGHT,true,false,true)
	assert_bool(run.joined.has("mossback")).is_true()
	for j in 15:
		advance(run,19,Vector2.ZERO,Vector2(0,-1),true,false,j%3==0)
		if run.ended:
			break
	assert_bool(run.joined.has("echofin")).is_true()
	assert_int(run.gems).is_greater_equal(Rush.GOAL)
	assert_bool(run.won).is_true()

func test_compact_caves_keep_zones_clear_and_most_of_the_interior_diggable() -> void:
	var run := Rush.new()
	var grid := run.world
	var interior := (grid.RIGHT-grid.LEFT-2)*(-grid.BOTTOM-1)
	var diggable := grid.cells.values().filter(func(k): return k!=grid.CORE).size()
	assert_int(diggable).is_greater(int(interior*.85))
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
	var run := Rush.new()
	run.enemies.clear()
	run.shatter(Vector2(-.5,-.5),.6)
	run.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false,false,Vector2.INF,true)
	assert_int(run.world.ladders.size()).is_equal(4)
	advance(run,28,Vector2(0,1))
	assert_bool(run.climbing).is_true()
	assert_float(run.pos.y).is_greater(Rush.START.y+1)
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

func test_diamonds_fly_apart_and_hover_until_the_player_runs_through() -> void:
	var run := Rush.new()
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
	assert_array(run.loot).is_empty()

func test_removing_the_floor_drops_a_hovering_bonus_to_the_next_ledge() -> void:
	var run := Rush.new()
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
	var run := Rush.new()
	run.enemies.clear()
	run.loot.clear()
	run.joined.luccivola = 0
	run.drop(Vector2(-2.5,-3.),1)
	advance(run,210)
	assert_int(run.gems).is_zero()
	advance(run,22,Vector2.LEFT)
	assert_int(run.gems).is_equal(1)
