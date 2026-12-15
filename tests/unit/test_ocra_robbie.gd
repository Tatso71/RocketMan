extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Advice = preload("res://arcade/robbie_advice.gd")

func test_robbie_explains_the_empty_jetpack_on_surfacing() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.swimming = true
	s.fuel = 0.
	s.submerged = true
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("swim")
	s.submerged = false
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("refill")
	assert_str(guide.lines(s,false)[1]).contains("Spazio")
	assert_str(guide.lines(s,true)[1]).contains("Tieni A")
	s.swimming = false
	guide.update(s,.1)
	assert_str(guide.topic).is_empty()

func test_first_cloud_contact_interrupts_the_bubble_tip_then_resumes_it() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.gas_cargo.append({"color":1,"amount":25})
	guide.update(s,.5)
	assert_str(guide.topic).is_equal("cargo")
	s.pos = s.world.gas_zones[0].get_center()
	s.update_suit(.1)
	guide.update(s,.2)
	assert_str(guide.topic).is_equal("cloud")
	for i in 50:
		guide.update(s,.1)
	assert_str(guide.topic).is_equal("cargo")
	for i in 60:
		guide.update(s,.1)
	assert_str(guide.topic).is_empty()
	s.pos = s.START
	assert_bool(s.dock()).is_true()
	s.pos = s.world.gas_zones[1].get_center()
	s.update_suit(.1)
	guide.update(s,.1)
	assert_str(guide.topic).is_empty()

func test_critical_air_interrupts_advice_and_return_discards_stale_topics() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.gas_cargo.append({"color":2,"amount":10})
	guide.update(s,.2)
	s.submerged = true
	s.oxygen = .1
	guide.update(s,5.)
	assert_str(guide.topic).is_equal("air")
	s.submerged = false
	guide.update(s,.2)
	assert_str(guide.topic).is_equal("cargo")
	s.dock()
	guide.update(s,.2)
	assert_str(guide.topic).is_empty()

func test_tutorial_is_remembered_after_respawn_but_low_air_still_warns() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.submerged = true
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("swim")
	guide.update(s,6.)
	s.ended = true
	guide.reset_trip()
	s.respawn()
	s.submerged = true
	guide.update(s,.1)
	assert_str(guide.topic).is_empty()
	s.oxygen = .1
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("air")
