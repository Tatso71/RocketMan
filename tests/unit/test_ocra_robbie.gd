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

func test_species_record_requires_a_close_unobstructed_encounter_and_persists() -> void:
	var s := Rush.new()
	var path := "user://test-encounters-%s.cfg"%Time.get_ticks_usec()
	assert_int(s.album.open_profile(path)).is_equal(OK)
	s.pos = Vector2(-.35,2.1)
	var body := Vector2(.3,.3)
	s.album.observe(s,"red",s.pos+Vector2(.71,0),body)
	assert_bool(s.album.found.is_empty()).is_true()
	s.world.cells[Vector2i(0,2)] = Rush.Burrow.STONE
	s.album.observe(s,"red",s.pos+Vector2(.65,0),body)
	assert_bool(s.album.found.is_empty()).is_true()
	s.world.cells.erase(Vector2i(0,2))
	s.album.observe(s,"red",s.pos+Vector2(.65,0),body)
	s.album.observe(s,"red",s.pos,body)
	assert_array(s.album.announcements).contains_exactly(["red"])
	assert_int(s.album.save()).is_equal(OK)
	s.album.observe(s,"quartz",s.pos,body)
	assert_int(s.album.save()).is_equal(OK)
	var other := Rush.new("Nox")
	assert_int(other.album.open_profile(path)).is_equal(OK)
	assert_str(other.album.found.get("red","")).is_equal("Ocra")
	assert_bool(other.album.found.has("quartz")).is_true()
	assert_bool(other.album.announcements.is_empty()).is_true()
	assert_int(DirAccess.remove_absolute(path)).is_equal(OK)

func test_album_distinguishes_pepe_from_the_egg_and_records_an_idle_cap() -> void:
	var s := Rush.new()
	var e := {"kind":"egg"}
	assert_str(Rush.Album.enemy_id(e)).is_equal("egg")
	e.stage = "egg"
	assert_str(Rush.Album.enemy_id(e)).is_empty()
	e.stage = "crawl"
	assert_str(Rush.Album.enemy_id(e)).is_equal("pepe")
	s.pos = s.fungi.caps[0]
	s.album.obstacles(s)
	assert_bool(s.album.found.has("electric_fungi")).is_true()
	s.ended = true
	s.respawn()
	assert_bool(s.album.found.has("electric_fungi")).is_true()

func test_robbie_interrupts_discovery_with_one_air_joke_per_dive() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.album.observe(s,"pepe",s.pos,Rush.Spider.HALF)
	guide.update(s,.1)
	assert_str(guide.lines(s,false)[1]).contains("nuova specie")
	s.submerged = true
	s.oxygen = .28
	guide.update(s,.1)
	var joke := guide.lines(s,false)
	assert_str(joke[2]).contains("riemergere")
	guide.update(s,.2)
	assert_array(guide.lines(s,false)).is_equal(joke)
	s.oxygen = 0.
	guide.update(s,.1)
	assert_str(guide.lines(s,false)[0]).contains("esaurito")
	s.submerged = false
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("discovery")
	guide.update(s,4.)
	assert_bool(s.album.announcements.is_empty()).is_true()
	s.submerged = true
	s.oxygen = .2
	guide.update(s,.1)
	assert_str(guide.lines(s,false)[0]).is_not_equal(joke[0])
