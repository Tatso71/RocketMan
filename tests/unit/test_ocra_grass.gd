extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Grass = preload("res://arcade/rock/grass.gd")

func test_patches_only_grow_on_exposed_natural_ledges() -> void:
	for planet in ["Ocra","Viridia","Nox"]:
		var s := Rush.new(planet)
		var grass := Grass.new()
		grass.setup(s)
		assert_int(grass.multimesh.visible_instance_count).is_greater(0)
		for cell: Vector2i in grass._roots:
			assert_bool(s.world.cells[cell] in [s.world.DIRT,s.world.STONE]).is_true()
			assert_bool(s.world.cells.has(cell+Grass.ABOVE)).is_false()
			assert_bool(s.world.quartz_supports.has(cell)).is_false()
		grass.free()

func test_patch_returns_after_flood_or_cover_but_not_after_digging() -> void:
	var s := Rush.new()
	var grass := Grass.new()
	grass.setup(s)
	var count := grass.multimesh.visible_instance_count
	var cell := Vector2i(-2,-1)
	var above := cell+Grass.ABOVE
	s.world.liquid.water[above] = .8
	s.world.liquid.revision += 1
	grass.sync(s)
	assert_int(grass.multimesh.visible_instance_count).is_equal(count-1)
	s.world.liquid.water.erase(above)
	s.world.liquid.revision += 1
	grass.sync(s)
	assert_int(grass.multimesh.visible_instance_count).is_equal(count)
	s.world.cells[above] = s.world.BLUE_CUBE
	grass.refresh(s.world)
	assert_int(grass.multimesh.visible_instance_count).is_equal(count-1)
	s.world.cells.erase(above)
	grass.refresh(s.world)
	assert_int(grass.multimesh.visible_instance_count).is_equal(count)
	s.world.cells.erase(cell)
	grass.refresh(s.world)
	assert_int(grass.multimesh.visible_instance_count).is_equal(count-1)
	assert_bool(grass._roots.has(cell)).is_false()
	grass.free()
