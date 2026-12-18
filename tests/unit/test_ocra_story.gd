extends GdUnitTestSuite
const Chart = preload("res://arcade/story/chart.gd")
const Text = preload("res://arcade/story/text.gd")

func test_every_locale_has_the_same_story_keys_and_formats() -> void:
	var source: Translation = Text.TABLES.it
	for table: Translation in Text.TABLES.values():
		assert_int(table.get_message_count()).is_equal(source.get_message_count())
		for key in source.get_message_list():
			var message := String(table.get_message(key))
			assert_bool(message.is_empty()).is_false()
			assert_int(message.count("%d")).is_equal(String(source.get_message(key)).count("%d"))
	Text.select("en-US")
	assert_str(Text.line("INTRO_GALAXY")).is_equal("Unknown galaxy")
	Text.select("missing")
	assert_str(Text.line("INTRO_GALAXY")).is_equal("Galassia sconosciuta")

func test_capacity_applies_per_leg_and_cannot_be_banked() -> void:
	var chart := Chart.new()
	chart.begin("Ocra")
	for i in 12:
		assert_bool(chart.allowed(1)).is_true()
		chart.choose(2)
		assert_int(chart.cost(2)).is_equal(4)
		chart.choose(3)
		assert_int(chart.path.back()).is_equal(1)
		chart.choose(1)
		assert_int(chart.cost(2)).is_zero()
		assert_bool(chart.allowed(2)).is_false()
	chart.choose(Chart.LEVEL)
	assert_bool(chart.allowed(2)).is_false()
	chart.choose(2)
	assert_bool(chart.allowed(2)).is_false()
	chart.choose(2)
	assert_bool(chart.allowed(2)).is_true()
	chart.choose(Chart.LEVEL)
	assert_int(chart.path.back()).is_zero()
	assert_bool(chart.allowed(2)).is_false()
	chart.choose(3)
	chart.choose(Chart.RESET)
	assert_array(chart.path).contains_exactly([0])

func test_zoom_keeps_the_anchor_and_planet_hitboxes_aligned() -> void:
	var chart := Chart.new()
	chart.begin("Ocra")
	var anchor: Vector2 = chart.project(Chart.CENTRES[0])
	chart.magnify(1.35,anchor)
	assert_vector(chart.project(Chart.CENTRES[0])).is_equal_approx(anchor,Vector2(.01,.01))
	assert_bool(chart.button(1).has_point(anchor)).is_true()
	chart.magnify(.01,anchor)
	assert_float(chart.zoom).is_equal(.45)
	assert_bool(chart.allowed(2)).is_false()
