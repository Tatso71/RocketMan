extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const STEP := 1./60.

func run_with(items: Array) -> Rush:
	var s := Rush.new("Ocra",77)
	s.enemies.clear()
	s.loot.clear()
	s.diamond_balance = 24
	s.blue_available = 21
	s.belt.unlocked.fill(true)
	for i in items.size():
		assert_bool(s.belt.discover(items[i])).is_true()
		assert_bool(s.belt.equip(s,items[i],i)).is_true()
	return s

func advance(s: Rush, frames: int, move := Vector2.ZERO, fire := false) -> void:
	for i in frames:
		s.tick(STEP,move,Vector2.RIGHT,false,false,fire,false,false)

func test_three_independent_slots_and_free_storage_at_lab() -> void:
	var s := run_with(["cloak","recall","heal"])
	assert_int(s.diamond_balance).is_equal(24)
	assert_int(s.blue_available).is_equal(21)
	assert_int(s.cargo_used()).is_zero()
	assert_bool(s.belt.equip(s,"cloak",0)).is_false()
	assert_bool(s.belt.store(s,0)).is_true()
	s.diamond_balance = 12
	assert_bool(s.belt.equip(s,"recall",1)).is_false()
	assert_bool(s.belt.equip(s,"cloak",0)).is_true()
	assert_int(s.diamond_balance).is_equal(12)
	s.pos.x += 5.
	assert_bool(s.belt.store(s,1)).is_false()
	s.belt.use(s,0)
	assert_bool(s.belt.equip(s,"cloak",0)).is_false()
	s.pos = s.START
	s.diamond_balance = 3
	assert_bool(s.belt.equip(s,"cloak",0)).is_false()
	assert_int(s.diamond_balance).is_equal(3)

func test_recharge_only_fills_missing_hearts_and_unused_items_survive_loss() -> void:
	var s := run_with(["heal","recall","cloak"])
	s.belt.use(s,0)
	assert_str(s.belt.slots[0]).is_equal("heal")
	s.hearts = .25
	s.stain = .6
	s.fuel = .4
	s.oxygen = .3
	s.belt.use(s,0)
	assert_float(s.hearts).is_equal(3.)
	assert_float(s.stain).is_equal(.6)
	assert_float(s.fuel).is_equal(.4)
	assert_float(s.oxygen).is_equal(.3)
	s.belt.use(s,2)
	s.hearts = .5
	s._hurt(.5,Vector2.ZERO,"Contatto")
	advance(s,1)
	s.belt.stock.heal = 1
	s.belt.use(s,1)
	assert_float(s.hearts).is_zero()
	s.respawn()
	assert_array(s.belt.slots).contains_exactly(["","recall",""])
	assert_float(s.belt.cloak).is_zero()

func test_mimetic_breaks_aim_but_contact_remains_dangerous() -> void:
	var s := run_with(["cloak"])
	s.pos = Vector2(1.,Rush.HALF.y)
	var blob := s.spawn_blob("electric",Vector2(4.,.53))
	blob.wait = 0.
	advance(s,16)
	assert_float(blob.charge).is_greater(0.)
	s.belt.use(s,0)
	advance(s,45)
	assert_float(blob.charge).is_zero()
	assert_float(s.hearts).is_equal(3.)
	blob.p = s.pos
	advance(s,1)
	assert_float(s.hearts).is_equal(2.5)
	advance(s,1,Vector2.ZERO,true)
	assert_float(s.belt.cloak).is_zero()

func test_cloak_expires_and_cannot_waste_a_second_one() -> void:
	var s := run_with(["cloak"])
	s.belt.use(s,0)
	s.belt.slots[0] = "cloak"
	advance(s,300)
	s.belt.use(s,0)
	assert_str(s.belt.slots[0]).is_equal("cloak")
	advance(s,181)
	assert_float(s.belt.cloak).is_zero()

func test_recall_requires_dry_ground_and_uninterrupted_channel() -> void:
	var s := run_with(["recall"])
	s.belt.use(s,0)
	assert_float(s.belt.recall).is_zero()
	s.pos = Vector2(6.5,Rush.HALF.y)
	s.swimming = true
	s.belt.use(s,0)
	assert_float(s.belt.recall).is_zero()
	s.swimming = false
	s.belt.use(s,0)
	advance(s,25)
	assert_float(s.belt.recall).is_greater(0.)
	advance(s,1,Vector2.RIGHT)
	assert_float(s.belt.recall).is_zero()
	advance(s,30)
	s.belt.use(s,0)
	advance(s,30)
	s._hurt(.5,Vector2.ZERO,"Contatto")
	assert_float(s.belt.recall).is_zero()
	assert_int(s.belt.charges).is_equal(3)
	assert_str(s.belt.slots[0]).is_equal("recall")

func test_recall_keeps_cargo_in_transit_until_hatch_closes() -> void:
	var s := run_with(["recall"])
	s.pos = Vector2(6.5,Rush.HALF.y)
	s.gas_cargo.append({"color":2,"amount":42})
	s.belt.use(s,0)
	advance(s,149)
	assert_bool(s.at_ship()).is_false()
	advance(s,1)
	assert_bool(s.at_ship()).is_true()
	assert_str(s.belt.slots[0]).is_equal("recall")
	assert_int(s.belt.charges).is_equal(2)
	assert_int(s.cargo_used()).is_equal(1)
	assert_bool(s.dock()).is_true()
	assert_int(s.gas_bank[2]).is_equal(42)
	assert_int(s.cargo_used()).is_zero()

func test_passive_magnet_only_extends_pickup_while_fitted() -> void:
	var s := run_with(["magnet"])
	s.belt.use(s,0)
	assert_str(s.belt.slots[0]).is_equal("magnet")
	s.loot.append({"p":s.pos+Vector2(2.,0.),"v":Vector2.ZERO,"age":1.,"kind":"blue"})
	assert_bool(s.belt.store(s,0)).is_true()
	s.update_loot(STEP)
	assert_bool(s.loot[0].has("pull")).is_false()
	assert_bool(s.belt.equip(s,"magnet",0)).is_true()
	s.update_loot(STEP)
	assert_bool(s.loot[0].has("pull")).is_true()

func test_robbie_recovers_one_nearby_gem_at_a_time() -> void:
	var s := run_with([])
	s.buddy = s.pos+Vector2(2.,0.)
	for offset in [2.,2.1]:
		s.loot.append({"p":s.pos+Vector2(offset,0.),"v":Vector2.ZERO,"age":1.,"kind":"blue"})
	s.update_loot(STEP)
	assert_bool(s.loot[1].has("pull")).is_false()
	assert_bool(s.upgrade("robbie")).is_true()
	for frame in 60:
		s.update_loot(STEP)
	assert_int(s.loot.size()).is_equal(1)
	assert_int(s.gems).is_equal(1)
