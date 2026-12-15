extends GdUnitTestSuite

const Liquid = preload("res://arcade/liquid.gd")
const Burrow = preload("res://arcade/burrow.gd")
const Surface = preload("res://arcade/rock/fluid_surface.gd")
const STEP := 1.0/60

func _rock(openings: Array[Rect2i]) -> Dictionary:
	var cells := {}
	for y in range(-16,0):
		for x in range(-10,10):
			cells[Vector2i(x,y)] = 1
	for r in openings:
		for x in range(r.position.x,r.end.x):
			for y in range(r.position.y,r.end.y):
				cells.erase(Vector2i(x,y))
	return cells

func _volume(flow: Liquid) -> float:
	var total := 0.
	for value: float in flow.water.values():
		total += value
	return total

func _advance(flow: Liquid, frames := 240) -> void:
	for i in frames:
		flow.step(STEP)

func test_partial_top_cell_and_sleep_until_excavation() -> void:
	var cells := _rock([Rect2i(-3,-8,3,4)])
	var flow := Liquid.new(cells,[Rect2(-3,-8,3,2.25)],[1])
	assert_float(_volume(flow)).is_equal_approx(6.75,.00001)
	assert_int(flow.sample(Vector2(-.5,-5.76))).is_equal(1)
	assert_int(flow.sample(Vector2(-.5,-5.75))).is_equal(-1)
	assert_int(flow.sample(Vector2(-3.01,-7.8))).is_equal(-1)
	var rev := flow.revision
	_advance(flow)
	assert_int(flow.revision).is_equal(rev)
	cells.erase(Vector2i(0,-5))
	flow.wake()
	_advance(flow)
	assert_int(flow.revision).is_equal(rev)

func test_side_opening_levels_gradually_and_preserves_dictionary_references() -> void:
	var cells := _rock([Rect2i(-3,-8,3,3),Rect2i(1,-8,2,3)])
	var flow := Liquid.new(cells,[Rect2(-3,-8,3,1.5)],[0])
	var water := flow.water
	var kinds := flow.kinds
	_advance(flow)
	cells.erase(Vector2i(0,-8))
	flow.wake()
	flow.step(STEP)
	assert_float(water[Vector2i(0,-8)]).is_between(.001,.25)
	assert_int(flow.sample(Vector2(2.5,-7.9))).is_equal(-1)
	_advance(flow)
	assert_bool(is_same(flow.water,water)).is_true()
	assert_bool(is_same(flow.kinds,kinds)).is_true()
	assert_int(water.size()).is_equal(6)
	for x in range(-3,3):
		assert_float(water[Vector2i(x,-8)]).is_equal_approx(.75,.0001)
	assert_float(_volume(flow)).is_equal_approx(4.5,.000001)
	var rev := flow.revision
	_advance(flow)
	assert_int(flow.revision).is_equal(rev)

func test_floor_breach_drains_every_drop_into_lower_room() -> void:
	var cells := _rock([Rect2i(-2,-8,4,4),Rect2i(-1,-11,1,2),Rect2i(-2,-14,5,3)])
	var flow := Liquid.new(cells,[Rect2(-2,-8,4,2.4)],[1])
	var volume := _volume(flow)
	_advance(flow)
	cells.erase(Vector2i(-1,-9))
	flow.wake()
	flow.step(STEP)
	assert_int(flow.sample(Vector2(-.5,-8.99))).is_equal(1)
	assert_int(flow.sample(Vector2(-.5,-13.99))).is_equal(-1)
	_advance(flow)
	assert_int(flow.water.size()).is_equal(10)
	assert_float(_volume(flow)).is_equal_approx(volume,.000001)
	for x in range(-2,3):
		assert_float(flow.water[Vector2i(x,-14)]).is_equal(1.)
		assert_float(flow.water[Vector2i(x,-13)]).is_equal_approx(.92,.0001)
		assert_int(flow.sample(Vector2(x+.5,-12.1))).is_equal(1)

func test_a_falling_column_has_one_continuous_jet_and_no_floating_waterlines() -> void:
	var cells := _rock([Rect2i(0,-12,1,11)])
	var flow := Liquid.new(cells,[Rect2(0,-4,1,2.4)],[2])
	var surface := Surface.new()
	add_child(surface)
	_advance(flow,5)
	surface.setup(flow.water,flow.kinds,cells)
	var strips := surface._columns.visible_instance_count
	var height := surface._data[5]
	var base := surface._data[7]-.5*height
	_advance(flow,120)
	surface.sync(2.,flow.revision)
	var settled := surface._data[13]
	surface.free()
	assert_int(strips).is_equal(1)
	assert_float(height).is_greater(4.)
	assert_float(base).is_equal_approx(-12.,.001)
	assert_float(settled).is_equal_approx(-9.6,.001)

func test_submerged_pipe_raises_the_other_surface_and_stops_at_equal_height() -> void:
	var cells := _rock([Rect2i(-3,-8,1,6),Rect2i(1,-8,1,6),Rect2i(-3,-8,5,1)])
	var flow := Liquid.new(cells,[Rect2(-3,-8,1,5.9)],[0])
	_advance(flow)
	for x in [-3,1]:
		assert_float(flow.water[Vector2i(x,-7)]).is_equal_approx(.45,.0001)
	for x in range(-3,2):
		assert_float(flow.water[Vector2i(x,-8)]).is_equal(1.)
	assert_float(_volume(flow)).is_equal_approx(5.9,.00001)

func test_mixing_requires_face_contact_and_pink_persists_after_separation() -> void:
	var cells := _rock([Rect2i(-4,-7,2,1),Rect2i(-1,-7,2,1),Rect2i(2,-7,2,1),
		Rect2i(-4,-11,1,3),Rect2i(3,-11,1,3)])
	var flow := Liquid.new(cells,[Rect2(-4,-7,2,1),Rect2(-1,-7,2,1),Rect2(2,-7,2,1)],[0,1,2])
	_advance(flow)
	assert_int(flow.sample(Vector2(-3.5,-6.8))).is_equal(0)
	cells.erase(Vector2i(-2,-7))
	flow.wake()
	_advance(flow)
	assert_int(flow.sample(Vector2(-3.5,-6.8))).is_equal(1)
	cells.erase(Vector2i(1,-7))
	flow.wake()
	_advance(flow)
	assert_int(flow.sample(Vector2(-3.5,-6.8))).is_equal(2)
	cells.erase(Vector2i(-4,-8))
	cells.erase(Vector2i(3,-8))
	flow.wake()
	_advance(flow)
	assert_float(_volume(flow)).is_equal_approx(6.,.000001)
	assert_int(flow.water.size()).is_equal(flow.kinds.size())
	assert_int(flow.sample(Vector2(-.5,-6.99))).is_equal(-1)
	assert_int(flow.sample(Vector2(-3.5,-10.9))).is_equal(2)
	assert_int(flow.sample(Vector2(3.5,-10.9))).is_equal(2)
	assert_bool(flow.kinds.values().all(func(k): return k == 2)).is_true()

func test_stray_drops_in_a_vertical_drain_cannot_split_its_rendered_stream() -> void:
	var cells := _rock([Rect2i(0,-12,1,11)])
	var flow := Liquid.new(cells,[Rect2(0,-12,1,1.3),Rect2(0,-8,1,.001),Rect2(0,-4,1,.6)],[1,1,1])
	var surface := Surface.new()
	add_child(surface)
	surface.setup(flow.water,flow.kinds,cells)
	var gap := 0.
	var strips := surface._columns.visible_instance_count
	for i in strips:
		var offset := i*surface.STRIDE
		if int(surface._data[offset+12])&Surface.STREAM:
			var base := surface._data[offset+7]-.5*surface._data[offset+5]
			gap = maxf(gap,base-(-10.7))
	surface.free()
	assert_int(strips).is_equal(2)
	assert_float(gap).is_less(.01)

func test_diagonal_pockets_do_not_mix_or_leak_through_a_corner() -> void:
	var cells := _rock([Rect2i(-1,-8,1,1),Rect2i(0,-7,1,1)])
	var flow := Liquid.new(cells,[Rect2(-1,-8,1,.5),Rect2(0,-7,1,.5)],[0,2])
	_advance(flow)
	assert_int(flow.sample(Vector2(-.5,-7.9))).is_equal(0)
	assert_int(flow.sample(Vector2(.5,-6.9))).is_equal(2)
	assert_int(flow.water.size()).is_equal(2)

func test_last_film_between_two_drains_chooses_an_outlet_and_sleeps() -> void:
	var cells := _rock([Rect2i(-3,-8,6,1),Rect2i(-3,-9,1,1),Rect2i(2,-9,1,1)])
	var flow := Liquid.new(cells,[Rect2(-1,-8,1,.000001)],[1])
	var volume := _volume(flow)
	_advance(flow,30)
	var rev := flow.revision
	_advance(flow,30)
	assert_int(flow.revision).is_equal(rev)
	assert_int(flow.water.size()).is_equal(1)
	assert_int(flow.water.keys()[0].y).is_equal(-9)
	assert_float(_volume(flow)).is_equal(volume)

func test_repeated_blasts_preserve_volume_and_never_fill_solid_cells() -> void:
	var world := Burrow.new()
	var flow := world.liquid
	var initial := _volume(flow)
	var max_error := 0.
	var invalid := false
	for center in [Vector2(-10,-11),Vector2(-12,-13),Vector2(-9,-15),Vector2(-6,-16)]:
		world.carve(center,2.5)
		for i in 45:
			flow.step(STEP)
			max_error = maxf(max_error,absf(_volume(flow)-initial))
			for c: Vector2i in flow.water:
				var level: float = flow.water[c]
				if world.cells.has(c) or not flow.kinds.has(c) or level <= 0. or level > 1.:
					invalid = true
	assert_bool(invalid).is_false()
	assert_float(max_error).is_less(.000001)
	assert_int(flow.revision).is_greater(2)
