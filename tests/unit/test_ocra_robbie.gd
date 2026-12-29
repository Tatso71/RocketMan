extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Advice = preload("res://arcade/robbie_advice.gd")
const Pilot = preload("res://arcade/tutorial_pilot.gd")

func test_robbie_does_not_change_sides_when_aiming_in_place() -> void:
	var s := Rush.new()
	s.pos = Vector2(0,4)
	s.buddy = s.pos+Vector2(-1.65,.46)
	s.vel = Vector2.ZERO
	for i in 180:
		s.facing = 1. if i%2 else -1.
		s._follow_buddy(1./60.)
		assert_float(s.buddy.x).is_less(-1.)
	s.vel = Vector2(-4,0)
	for i in 30:
		s._follow_buddy(1./60.)
	assert_float(s.buddy.x).is_greater(.7)

func test_formation_ignores_aim_and_limits_speed_on_reversal() -> void:
	var s := Rush.new("Nox",1,2,false,true,false,{})
	var dt := 1./60.
	s.pos = Vector2(0,5)
	s.buddy = s.pos+Vector2(-1.65,.46)
	s.levels.team = 3
	s.levels.cargo = 3
	for f in s.friends:
		f.p = s.pos+s.squad_offset(s.squad.size())
		s.joined[f.kind] = s.squad.size()
		s.aboard[f.kind] = true
		s.squad.append(f.kind)
	s.gadget_cargo.append({"gadget":"lamp","p":s._bubble_target(0)})
	s.pending_ingredients[Rush.FUNGUS_PIECE] = 1
	s.gas_cargo.append({"color":1,"amount":50})
	var previous := []
	var fastest := 0.
	for i in 180:
		s.facing = 1. if i%2 else -1.
		s.vel.x = -4. if i>=60 or i%10<5 else 4.
		s._follow_buddy(dt)
		s.update_friends(dt)
		var points := [s.buddy,s.gadget_cargo[0].p,s.thief.gas_position(s,0),s.ingredient_flights[Rush.FUNGUS_PIECE].p]
		for f in s.friends:
			points.append(f.p)
		if previous:
			for j in points.size():
				fastest = maxf(fastest,points[j].distance_to(previous[j])/dt)
		if i==59:
			for p in points:
				assert_float(p.x).is_less(0.)
		previous = points
	assert_float(fastest).is_less(8.51)
	for p in previous:
		assert_float(p.x).is_greater(0.)

func test_jump_reaches_squad_and_bubbles_in_order() -> void:
	var s := Rush.new("Nox",1,2,false,true,false,{})
	s.levels.team = 3
	s.levels.cargo = 3
	s.enemies.clear()
	# Nox supplies only Sporello. Set up a full travelling squad for the six followers.
	s.friend("luccivola",s.pos)
	s.friend("mossback",s.pos)
	for f in s.friends:
		f.p = s.pos+s.squad_offset(s.squad.size())
		s.joined[f.kind] = s.squad.size()
		s.aboard[f.kind] = true
		s.squad.append(f.kind)
	for kind in ["lamp","magnet","sonar"]:
		s.gadget_cargo.append({"gadget":kind,"p":s._bubble_target(s.gadget_cargo.size())})
	var peaks := [0,0,0,0,0,0]
	var heights := [0.,0.,0.,0.,0.,0.]
	var followers := s.friends+s.gadget_cargo
	for i in 90:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,i==0,false,false,false,false)
		for j in followers.size():
			if followers[j].p.y>heights[j]:
				heights[j] = followers[j].p.y
				peaks[j] = i
	for j in [1,2,4,5]:
		assert_int(peaks[j]).is_greater(peaks[j-1])
	assert_bool(s.grounded).is_true()
	assert_float(s._tail_age).is_less_equal(0.)

func test_pink_stain_gets_its_own_longer_explanation() -> void:
	var s := Rush.new()
	var guide := Advice.new()
	s.contaminate(1,.7,"cloud")
	guide.update(s,9.)
	s.contaminate(2,.7,"cloud")
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("cloud_pink")
	assert_str(guide.lines(s,false)[0]).contains("rosa")
	assert_str(guide.lines(s,false)[1]).contains("jetpack")
	guide.update(s,5.)
	assert_str(guide.topic).is_equal("cloud_pink")
	s.contaminate(2,.7,"trail")
	guide.update(s,.1)
	assert_str(guide.topic).is_equal("trail")

func test_robbie_recommends_the_nearest_cleaning_source() -> void:
	var s := Rush.new("Ocra",1,2,false,false,true,{})
	var guide := Advice.new()
	s.pos = Vector2(-14.5,-3.35)
	s.contaminate(1,.7,"acid")
	guide.update(s,.1)
	assert_str(s.cleaning_target().name).is_equal("Nave")
	assert_str(guide.lines(s,false).back()).contains("Nave")
	# A nearby water column is preferred over the distant ship.
	s.world.falls.append(Rect2(-13,-4,1,2))
	s.world.fall_offsets.append(Vector3.ZERO)
	s.world.cells.erase(Vector2i(-13,-4))
	assert_str(s.cleaning_target().name).is_equal("Cascata")
	assert_str(guide.lines(s,false).back()).contains("Cascata")
	# If the cascade dries up, the advice and radar fall back to the ship.
	s.world.falls.clear()
	s.world.fall_offsets.clear()
	assert_str(s.cleaning_target().name).is_equal("Nave")
	assert_str(guide.lines(s,false).back()).contains("Nave")

func test_tutorial_pilot_holds_a_valid_station_for_a_moving_target() -> void:
	var s := Rush.new("Ocra",1,2,true)
	var pilot := Pilot.new()
	const Guide = preload("res://arcade/ocra_tutorial.gd")
	for cell: Vector2i in s.world.PRACTICE_DIG_CELLS:
		s.shatter(Vector2(cell)+Vector2(.5,.5),.1)
	var target := s.world.PRACTICE_BLOB
	var station_hint := Guide.new().guide_station(s,Guide.Lesson.FIRE,target)
	for i in 600:
		pilot.step(s,Guide.Lesson.FIRE,target,station_hint,1./60.)
		if pilot.ready:
			break
	assert_bool(pilot.ready).is_true()
	var station := s.buddy
	for i in 120:
		pilot.step(s,Guide.Lesson.FIRE,target+Vector2(.6 if i%2 else 0.,0),station_hint,1./60.)
	assert_float(s.buddy.distance_to(station)).is_less(.03)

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
	for i in ceili(Advice.READ_TIMES.cloud * 10.) + 1:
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
	assert_str(guide.topic).is_equal("cloud_pink")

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
	var other := Rush.new("Abisso")
	assert_int(other.album.open_profile(path)).is_equal(OK)
	assert_str(other.album.found.get("red","")).is_equal("Ocra")
	assert_bool(other.album.found.has("quartz")).is_true()
	assert_bool(other.album.announcements.is_empty()).is_true()
	assert_int(DirAccess.remove_absolute(path)).is_equal(OK)

func test_album_distinguishes_pepe_from_the_egg_and_records_an_idle_cap() -> void:
	var s := Rush.new("Fulmen")
	var e := {"kind":"egg"}
	assert_str(Rush.Album.enemy_id(e)).is_equal("egg")
	e.stage = "egg"
	assert_str(Rush.Album.enemy_id(e)).is_empty()
	e.stage = "crawl"
	assert_str(Rush.Album.enemy_id(e)).is_equal("pepe")
	s.pos = s.fungi.caps[0]
	s.album.obstacles(s)
	assert_str(s.album.found.get("electric_fungi","")).is_equal("Fulmen")
	s.ended = true
	s.respawn()
	assert_str(s.album.found.get("electric_fungi","")).is_equal("Fulmen")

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
