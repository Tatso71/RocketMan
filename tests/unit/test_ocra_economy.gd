extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Grid = Rush.Burrow
const STEP := 1./60.

func test_each_species_uses_the_same_planet_rarity_draw() -> void:
	var s := Rush.new("Nox",71)
	var weights: Array = Rush.Gems.PLANET_WEIGHTS.Nox
	var colours := Rush.Gems.TIERS.keys()
	var first := []
	for kind in Rush.Blobs.NAMES:
		var source: Rush.Blobs.Fissure = s.blobs.fissures[0]
		var sequence := []
		s._gem_rng.seed = 735
		for i in 200:
			sequence.append(s.spawn_blob(kind,source.origin,source).gem)
			s.enemies.pop_back()
		if first.is_empty():
			first = sequence
		assert_array(sequence).is_equal(first)
		assert_bool(sequence.has("")).is_true()
		for i in colours.size():
			assert_bool(sequence.has(colours[i])).is_equal(weights[i]>0)
	var counts := {}
	var holes := s.blobs.fissures
	for i in 20000:
		var hole := holes[i%holes.size()]
		var e := s.spawn_blob(hole.kind,hole.origin,hole)
		counts[e.gem] = counts.get(e.gem,0)+1
		s.enemies.pop_back()
	assert_float(counts[""]/20000.).is_equal_approx(.5,.015)
	for i in colours.size():
		assert_float(counts.get(colours[i],0)/20000.).is_equal_approx(.5*weights[i]/100.,.012)

func test_every_planet_has_a_valid_gem_distribution() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 428
	var atlas = preload("res://arcade/story/stellar_atlas.gd")
	var colours := Rush.Gems.TIERS.keys()
	for planet in atlas.PLANETS:
		var weights: Array = Rush.Gems.PLANET_WEIGHTS[planet]
		assert_int(weights.reduce(func(a,b): return a+b,0)).is_equal(100)
		var counts := {}
		for i in 10000:
			var kind := Rush.Gems.roll(rng,planet)
			counts[kind] = counts.get(kind,0)+1
		for i in colours.size():
			var observed: int = counts.get(colours[i],0)
			if weights[i]==0:
				assert_int(observed).is_zero()
			else:
				assert_float(observed/10000.).is_equal_approx(.5*weights[i]/100.,.015)

func test_mining_budget_includes_the_starter_veins_on_each_planet() -> void:
	for planet in Grid.SITES:
		var s := Rush.new(planet,23)
		var terrain := s.world.cells
		var eligible := 0
		for cell: Vector2i in terrain:
			if cell.y< -1 and not s.world.site.lake.has_point(cell) and terrain[cell] in [Grid.DIRT,Grid.STONE,Grid.CYAN,Grid.GREEN]:
				eligible += 1
		assert_int(terrain.values().count(Grid.CYAN)).is_equal(roundi(eligible*.08))
		assert_int(terrain.values().count(Grid.GREEN)).is_equal(roundi(eligible*.03))
		assert_int(s.loot.size()).is_equal(22 if Grid.biome(planet)=="Ocra" else 20)
		assert_dict(Grid.new(Grid.SEEDS[planet],planet).cells).is_equal(terrain)

func test_blob_currency_round_trip_keeps_counts_separate_from_value() -> void:
	var s := Rush.new("Nox",37)
	s.belt.discover("builder")
	s.belt.equip(s,"builder",0)
	s.loot.clear()
	var prizes := {"electric":"red","red":"green","violet":"gold","green":"violet"}
	for kind in prizes:
		var blob: Dictionary = s.enemies.filter(func(e): return e.kind==kind)[0]
		blob.gem = prizes[kind]
		blob.p = s.pos
		s.destroy(blob)
	for i in 100:
		s.update_loot(STEP)
	assert_int(s.risk_count()).is_equal(4)
	assert_int(s.risk_value()).is_equal(14)
	assert_int(s.banked_progress()).is_zero()
	assert_bool(s.dock()).is_true()
	assert_int(s.banked_progress()).is_equal(14)
	assert_bool(s.belt.upgrade(s,"jetpack")).is_true()
	assert_int(s.diamond_balance).is_equal(9)
	assert_int(s.gem_counts.green).is_equal(1)
	for kind in Rush.Gems.TIERS:
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":1.,"kind":kind})
	s.update_loot(STEP)
	assert_int(s.risk_value()).is_equal(15)
	assert_bool(s.build_cube(Vector2i(-11,1))).is_true()
	assert_int(s.risk_value()).is_equal(14)
	assert_int(s.risk_count()).is_equal(4)
	s.hearts = 0.
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
	assert_bool(s.ended).is_true()
	assert_int(s.banked_progress()).is_equal(14)
	assert_int(s.diamond_balance).is_equal(9)
	assert_int(s.gem_counts.green).is_equal(1)
	assert_int(s.blue_available).is_zero()

func test_coloured_diamonds_and_purchase_messages() -> void:
	assert_array(Rush.Gems.TIERS.keys()).is_equal(["blue","green","red","violet","gold"])
	assert_int(Rush.Gems.value({"blue":1,"green":1,"red":1,"violet":1,"gold":1})).is_equal(15)
	assert_dict(Grid.ORES).is_equal({Grid.CYAN:"blue",Grid.GREEN:"green"})
	var colors := {"blue":"blu","gold":"giallo","violet":"viola","red":"rosso","green":"verde"}
	for kind in colors:
		assert_str(Rush.Gems.TIERS[kind].name).is_equal("Diamante "+colors[kind])
	assert_str(Rush.Gems.missing(1)).is_equal("Ti manca 1 diamante blu")
	assert_str(Rush.Gems.missing(2)).is_equal("Ti mancano 2 diamanti blu")
