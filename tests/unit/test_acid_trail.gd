extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Sparks = preload("res://arcade/sparks.gd")

func test_acid_drops_only_while_running() -> void:
	var run := Rush.new("Ocra",1,2,false,false,true)
	var fx := Sparks.new()
	fx.s = run
	run.pos = Vector2(0,5)
	run.grounded = true
	run.vel = Vector2(6,0)
	run.stain = .7
	run.chemical = 1
	for i in 60:
		run.pos.x += .1
		fx.update_frame(1./60.,run.pos)
	assert_int(fx.specks.size()).is_greater(0)
	assert_int(fx.specks.size()).is_less(8)
	for drop in fx.specks:
		assert_bool(drop.has("acid_drop")).is_true()
		assert_that(drop.c).is_equal(Rush.GAS_TINT[1])
	run.vel = Vector2.ZERO
	for i in 60:
		fx.update_frame(1./60.,run.pos)
	assert_int(fx.specks.size()).is_equal(0)
	run.vel = Vector2(6,0)
	run.washing = true
	fx.update_frame(1.,run.pos)
	assert_int(fx.specks.size()).is_equal(0)
	run.washing = false
	run.chemical = 2
	fx.update_frame(1.,run.pos)
	assert_int(fx.specks.size()).is_equal(0)
	fx.free()
