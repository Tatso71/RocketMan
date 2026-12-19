extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Grid = Rush.Burrow
const STEP := 1./60.

func test_each_species_uses_the_same_inverse_rarity_draw() -> void:
	var s := Rush.new("Viridia",71)
	var expected := {"blue":60,"green":30,"red":20,"violet":15,"gold":12}
	assert_dict(Rush.Gems.weights).is_equal(expected)
	assert_int(Rush.Gems.total_weight).is_equal(137)
	var counts := {}
	var first := []
	for kind in Rush.Blobs.NAMES:
		var source: Rush.Blobs.Fissure = s.blobs.fissures[0]
		var sequence := []
		s._gem_rng.seed = 735
		for i in 200:
			var e := s.spawn_blob(kind,source.origin,source)
			sequence.append(e.gem)
			s.enemies.pop_back()
		if first.is_empty():
			first = sequence
		assert_array(sequence).is_equal(first)
		assert_bool(sequence.has("")).is_true()
		for colour in expected:
			assert_bool(sequence.has(colour)).is_true()
	# Measure the real spawn path, including empty cores, with one continuous RNG.
	var holes := s.blobs.fissures
	for i in 100000:
		var hole := holes[i%holes.size()]
		var e := s.spawn_blob(hole.kind,hole.origin,hole)
		counts[e.gem] = counts.get(e.gem,0)+1
		s.enemies.pop_back()
	assert_int(counts[""]).is_between(49200,50800)
	counts.erase("")
	for kind in expected:
		assert_float(counts[kind]/100000.).is_equal_approx(.5*expected[kind]/137.,.005)
		assert_int(expected[kind]*Rush.Gems.TIERS[kind].value).is_equal(60)
	var revenue := Rush.Gems.value(counts)/100000.
	print("100000 births, gems ",counts," blue diamond equivalents per family ",revenue)
	assert_float(revenue).is_equal_approx(150./137.,.025)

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
	var s := Rush.new("Viridia",37)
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
	assert_bool(s.upgrade("jetpack")).is_true()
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
