extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Guide = preload("res://arcade/ocra_tutorial.gd")
var failures := 0

func check(ok: bool,description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _take_events(s: Rush,guide: Guide) -> void:
	for event in s.events:
		guide.record(event)
	s.events.clear()
	guide.observe(s)

func _initialize() -> void:
	var s := Rush.new("Ocra",1,2,true)
	var guide := Guide.new()
	check(s.world.cells.size()<220 and s.hazards.is_empty() and s.friends.is_empty() and s.enemies.size()==1,
		"Only the shallow training map and one red blob are present")
	check(guide.lesson(s)==Guide.Lesson.DESCEND,"Robbie commands a descent at the lander")
	check(not guide.health_instructions(s,false).is_empty(),"Robbie explains the heart meter on arrival")
	var previous_buddy_y := s.buddy.y
	for i in 96:
		s.tick(1./60.,Vector2(0,-1),Vector2.RIGHT,false,false,false,false,false)
		check(s.buddy.y<=previous_buddy_y+.001,"Robbie does not bounce upward while the player descends")
		check(not s.world.solid(s.buddy),"Robbie stays out of the shaft walls")
		previous_buddy_y = s.buddy.y
	_take_events(s,guide)
	var waiting_behind := s.buddy.y
	for i in 20:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(s.buddy.y<=waiting_behind+.001 and s.buddy.y>s.pos.y,
		"Robbie stays above the player when the descent stops")
	check(guide.lesson(s)==Guide.Lesson.DIG,"The ladder leads down to the digging lesson")

	for i in 38:
		s.tick(1./60.,Vector2.RIGHT,Vector2.RIGHT,false,false,true,false,false)
	_take_events(s,guide)
	check(guide.lesson(s)==Guide.Lesson.LADDER and s.dug>0,"A real ray breaks the practice wall")

	s.pos = Vector2(-2.51,-3.3476)
	s.facing = 1.
	s.build_ladder()
	check(not s.ladder_drop.is_empty() and s.world.ladders.is_empty(),
		"Building at the lip starts a visible fall before the rung is climbable")
	for i in 46:
		s._step_ladder_drop(1./60.)
	check(s.world.ladders.keys()==[Vector2i(-2,-7)],"First section stops on the floor")
	s.build_ladder()
	s.build_ladder()
	for i in 94:
		s._step_ladder_drop(1./60.)
	_take_events(s,guide)
	check(s.world.ladders.has(Vector2i(-2,-6)) and s.world.ladders.has(Vector2i(-2,-5)) and guide.built_ladder,
		"Following pieces stop on the existing sections without gaps")

	s.pos = Vector2(-1.5,-6.27)
	guide.observe(s)
	check(guide.lesson(s)==Guide.Lesson.FIRE,"The red blob is visible a safe distance from the bottom of the shaft")
	check(s.blobs.fissures.is_empty() and s.enemies[0].p.x-s.pos.x>2.5,"The lone blob stays horizontally separated with no fissure")
	for enemy in s.enemies:
		if enemy.home==s.world.PRACTICE_BLOB:
			s.aim = s.pos.direction_to(enemy.p)
			break
	s.pulse_wait = 0.
	s.lightning()
	_take_events(s,guide)
	check(guide.lesson(s)==Guide.Lesson.THROW,"A normal ray hit opens the bomb lesson")
	s.blobs.update_fissures(s,60.)
	check(s.enemies.is_empty(),"The practice blob never respawns")

	s.pos = Vector2(1.45,-6.34)
	check(not s.world.clear_path(s.pos,s.heart_bonus.p),"The practice breccia shields the heart")
	s.aim = Vector2.RIGHT
	s.launch_bomb(Rush.NORMAL,.4)
	_take_events(s,guide)
	check(guide.lesson(s)==Guide.Lesson.DETONATE,"Launching a bomb opens the detonation lesson")
	s.chain_wait = 0.
	s.update_bombs(1./60.)
	_take_events(s,guide)
	check(not s.world.cells.has(Vector2i(3,-7)) and guide.detonated,"A normal explosion clears the practice breccia")
	check(s.world.clear_path(Vector2(1.45,-6.34),s.heart_bonus.p),"The explosion exposes the heart")

	for piece in s.loot.duplicate():
		if piece.kind!="blue" or not Rect2(-7.,-7.,13.,5.).has_point(piece.p) or s.world.solid(piece.p):
			continue
		s.pos = piece.p
		s.update_loot(1./60.)
		if s.blue_available>=Guide.BLUE_GOAL:
			break
	check(s.blue_available>=Guide.BLUE_GOAL and guide.lesson(s)==Guide.Lesson.DOCK,
		"The shallow route contains enough usable blue gems")
	s.pos = Rush.START
	check(s.dock() and guide.dock(s) and guide.battery_charged and s.blue_available>=Guide.BLUE_GOAL,
		"Returning with blue gems charges the battery and keeps the balance available")

	s.hearts = 1.5
	guide.observe(s)
	check(not guide.health_instructions(s,false).is_empty(),"The first injury explains ship healing")
	s.dock()
	guide.boarded(1.5,s.hearts)
	check(s.hearts==2. and guide.restored_hearts==.5 and guide.ship_health_note().contains("1,5 → 2"),
		"The ship and the dock panel agree about the partial refill")
	s.hearts = 1.
	s.dock()
	guide.boarded(1.,s.hearts)
	check(s.hearts==1. and guide.restored_hearts==0.,"Docking does not replace empty hearts")
	var regular := Rush.new("Ocra",1,2)
	check(not regular.practice_enabled and not regular.world.cells.get(Vector2i(3,-7),-1)==s.world.BRECCIA,
		"The practice section is selected only when requested")
	print("OCRA TUTORIAL: ",failures," failures")
	quit(1 if failures else 0)
