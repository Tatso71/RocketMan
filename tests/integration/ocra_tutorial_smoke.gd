extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Guide = preload("res://arcade/ocra_tutorial.gd")
const Map = preload("res://arcade/burrow.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func observe(s: Rush, guide: Guide) -> void:
	for event in s.events:
		guide.record(event)
	s.events.clear()
	guide.observe(s)

func _initialize() -> void:
	var s := Rush.new("Ocra",1,2,true)
	var guide := Guide.new()
	check(s.practice_enabled and s.enemies.size()==1,"Training has one blob")
	for gem: Vector2 in s.world.site.diamonds:
		check(not s.world.blocked(gem,Rush.GEM_HALF),"Tutorial diamonds must clear the rock: %s"%gem)
	check(Map.SIDE_LADDER_X+.5<Rush.START.x,"The descent is left of the ship")
	check(not s.build_cube(Vector2i(-7,1)),"Cube construction is disabled on Cenere")
	s.select_mode(Rush.SUCTION)
	check(s.mode==Rush.RAY,"The gas intake is disabled on Cenere")
	check(not s.jetpack_available and s.world.gadget_positions.is_empty(),"Cenere has no jetpack")
	check(s.world.fixed_ladder(Vector2i(Map.SIDE_LADDER_X,-7)),"The side ladder reaches the lower gallery")
	check(not s.world.cells.has(Vector2i(-2,-5)),"The climbing shaft is open")
	for x in range(-1,6):
		check(s.world.cells.get(Vector2i(x,-5))==Map.CORE,"The upper floor prevents digging around the shaft")
	for cell: Vector2i in Map.PRACTICE_DIG_CELLS:
		check(s.world.cells.get(cell)==Map.DIRT,"The two digging targets are present")
	for i in 100:
		if s.pos.x<=Map.SIDE_LADDER_X+.5:
			break
		s.tick(1./60.,Vector2(-1,0),Vector2.LEFT,false,false,false,false,false)
		observe(s,guide)
	for i in 200:
		s.tick(1./60.,Vector2(0,-1),Vector2.RIGHT,false,false,false,false,false)
		observe(s,guide)
	check(guide.descended and s.pos.y-Rush.HALF.y<-6.9,"The fixed ladder leads to the lower gallery")
	# The jetpack and dash cannot lift the player over the shaft.
	s.pos = Vector2(-1.5,-7.+Rush.HALF.y)
	s.grounded = true
	s.tick(1./60.,Vector2.ZERO,Vector2(0,1),true,true,false,false,true)
	for i in 120:
		s.tick(1./60.,Vector2.ZERO,Vector2(0,1),false,true,false,false,true)
		check(not s.thrust and s.boost==0.,"Jetpack and dash stay disabled")
	check(s.pos.y-Rush.HALF.y<-6.8,"Jumping cannot reach the upper gallery")
	observe(s,guide)
	check(guide.lesson(s)==Guide.Lesson.DIG,"The digging lesson remains active")
	s.shatter(Vector2(-3.5,-6.5),.1)
	observe(s,guide)
	check(guide.lesson(s)==Guide.Lesson.DIG,"One target is insufficient")
	s.pos = Vector2(-5.4,-7.+Rush.HALF.y)
	s.vel = Vector2.ZERO
	for i in 45:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
		observe(s,guide)
	check(guide.lesson(s)==Guide.Lesson.LADDER,"A real ray clears the remaining target")
	s.pos = Vector2(-1.5,-7.+Rush.HALF.y)
	s.vel = Vector2.ZERO
	s.grounded = true
	for i in 3:
		s.build_ladder()
	observe(s,guide)
	check(guide.ladder_ready and not guide.climbed_ladder and guide.lesson(s)==Guide.Lesson.LADDER,
		"Building the three rungs alone does not complete the lesson")
	for i in 180:
		s.tick(1./60.,Vector2(0,1),Vector2.RIGHT,false,false,false,false,false)
		observe(s,guide)
		if guide.climbed_ladder:
			break
	check(guide.climbed_ladder,"Climbing reaches the upper gallery")
	for i in 40:
		s.tick(1./60.,Vector2.RIGHT,Vector2.RIGHT,false,false,false,false,false)
	check(s.pos.x>-.95 and s.pos.y-Rush.HALF.y>=-4.1,"The player can leave the ladder onto the upper ledge")
	s.pos = Vector2(-.5,-4.+Rush.HALF.y)
	s.vel = Vector2.ZERO
	observe(s,guide)
	check(guide.lesson(s) in [Guide.Lesson.BLOB,Guide.Lesson.FIRE],"The upper gallery exposes the blob")
	for enemy in s.enemies:
		s.aim = s.pos.direction_to(enemy.p)
		break
	s.pulse_wait = 0.
	s.lightning()
	observe(s,guide)
	check(guide.lesson(s)==Guide.Lesson.THROW,"A real hit unlocks the bomb lesson")
	s.pos = Vector2(1.45,-4.+Rush.HALF.y)
	s.aim = Vector2.RIGHT
	s.launch_bomb(Rush.NORMAL,.4)
	observe(s,guide)
	check(guide.lesson(s)==Guide.Lesson.DETONATE,"Throwing opens detonation")
	s.chain_wait = 0.
	s.update_bombs(1./60.)
	observe(s,guide)
	check(not s.world.cells.has(Vector2i(3,-4)) and guide.detonated,"The bomb opens the upper gallery")
	check(s.world.clear_path(Vector2(1.45,-4.+Rush.HALF.y),s.heart_bonus.p),"The heart is exposed")
	for piece in s.loot.duplicate():
		if piece.kind=="blue" and not s.world.solid(piece.p):
			s.pos = piece.p
			s.update_loot(1./60.)
			if s.blue_available>=Guide.BLUE_GOAL:
				break
	check(s.blue_available>=Guide.BLUE_GOAL and guide.lesson(s)==Guide.Lesson.DOCK,"Enough blue diamonds remain accessible")
	s.pos = Rush.START
	check(s.dock() and guide.dock(s),"Returning charges the battery")
	s.hearts = 1.5
	s.dock()
	check(s.hearts==2.,"Docking fills only the partial heart")
	var regular := Rush.new("Ocra",1,2)
	check(not regular.practice_enabled and regular.jetpack_available,"Free expedition retains the jetpack")
	var second := Rush.new("Fulmen",1,2,false,true)
	check(not second.jetpack_available and second.world.gadget_positions.has("jetpack"),"Jetpack da trovare su Fulmen")
	second.pos = second.world.gadget_positions.jetpack
	second.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(second.jetpack_available and second.cargo_used()==0 and second.belt.count()==0,"Installazione immediata")
	var next := Rush.new("Nox",1,2,false,true)
	next.belt = second.belt
	check(next.jetpack_available and not next.world.gadget_positions.has("jetpack"),"Jetpack conservato senza doppione su Nox")
	second.pos = second.START
	second.grounded = true
	second.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,true,true,false,false,false)
	second.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,true,false,false,false)
	check(second.thrust,"The recovered jetpack can be used")
	print("OCRA TUTORIAL: ",failures," failures")
	quit(1 if failures else 0)
