extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Guide = preload("res://arcade/ocra_tutorial.gd")
const Pilot = preload("res://arcade/tutorial_pilot.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var s := Rush.new("Ocra",1,2,true)
	var guide := Guide.new()
	var pilot := Pilot.new()
	var stages := [
		[Guide.Lesson.DESCEND,Rush.START],
		[Guide.Lesson.DIG,Vector2(-3.5,-6.5)],
		[Guide.Lesson.LADDER,s.world.PRACTICE_LADDER],
		[Guide.Lesson.FIRE,s.world.PRACTICE_BLOB],
		[Guide.Lesson.THROW,s.world.PRACTICE_BRECCIA],
		[Guide.Lesson.BLUE,s.world.PRACTICE_BLUE],
		[Guide.Lesson.DOCK,Rush.START]
	]
	for stage in stages:
		if stage[0]==Guide.Lesson.LADDER:
			for cell: Vector2i in s.world.PRACTICE_DIG_CELLS:
				s.shatter(Vector2(cell)+Vector2(.5,.5),.1)
		if stage[0]==Guide.Lesson.BLUE:
			for y in range(-4,-1):
				s.shatter(Vector2(3.5,float(y)+.5),.1)
		var target: Vector2 = stage[1]
		var preferred: Vector2 = guide.guide_station(s,stage[0],target)
		for frame in 600:
			pilot.step(s,stage[0],target,preferred,1./60.)
			check(not s.world.blocked(s.buddy,Pilot.Half),"Robbie stays clear of rock")
			if pilot.ready:
				break
		check(pilot.ready,"Robbie reaches the station for lesson %d"%stage[0])
		check(s.world.clear_path(s.buddy,target,Vector2i(target.floor())),
			"Robbie can see the target from the station for lesson %d"%stage[0])
		var station := s.buddy
		s.pos = Rush.START
		for frame in 60:
			pilot.step(s,stage[0],target,preferred,1./60.)
		check(s.buddy.distance_to(station)<.03,"Robbie stays at the station while the player moves")
	check(not Rush.new("Ocra",1,2).tutorial_guiding,"Free expeditions retain normal following")
	var follow := Rush.new("Ocra",1,2)
	follow.world.cells.clear()
	for x in range(-8,9):
		for y in [-3,-4]:
			follow.world.cells[Vector2i(x,y)] = follow.world.STONE
	follow.buddy = Vector2(.5,-1.5)
	follow.pos = Vector2(.5,-5.5)
	for frame in 360:
		var before := follow.buddy
		follow._follow_buddy(1./60.)
		check(follow.buddy.distance_to(before)<.15 and not follow.world.blocked(follow.buddy,Rush.BUDDY_HALF),"Robbie flies around the shelf")
	check(follow.buddy.distance_to(follow.pos)<2.,"Robbie reaches Elio on the lower floor")
	for direction in [-1.,1.]:
		var ladder := Rush.new("Duna",1,2)
		ladder.pos = Vector2(14.5,-10.5)
		ladder.climbing = true
		ladder.buddy_ladder_direction = direction
		ladder.buddy = ladder.pos-Vector2(0.,.04*direction)
		for frame in 90:
			ladder._follow_buddy(1./60.)
		check(absf(ladder.buddy.y-ladder.pos.y+1.18*direction)<.01,"Robbie restores spacing on a paused ladder")
		ladder.world.cells.clear()
		var wall_y := -13 if direction>0. else -9
		ladder.world.cells[Vector2i(14,wall_y)] = ladder.world.CORE
		ladder.pos.y = -10.5-.1*direction
		ladder.buddy = ladder.pos
		for frame in 90:
			ladder._follow_buddy(1./60.)
		var clearance := ladder.buddy.y+12. if direction>0. else -9.-ladder.buddy.y
		check(clearance>.45 and clearance<.51,"Robbie keeps hover clearance at ladder ends")
		ladder.pos.y += direction*.6
		for frame in 90:
			ladder._follow_buddy(1./60.)
		check(absf(ladder.buddy.y-ladder.pos.y+1.18*direction)<.01,"Spacing returns when the ladder clears")
	var landing := Rush.new("Duna",1,2)
	landing.world.cells.clear()
	for x in range(10,18):
		landing.world.cells[Vector2i(x,-13)] = landing.world.CORE
	for y in range(-12,-7):
		landing.world.cells[Vector2i(15,y)] = landing.world.CORE
	landing.pos = Vector2(15.-Rush.HALF.x,-12.+Rush.HALF.y)
	landing.buddy = Vector2(14.5,landing.pos.y)
	landing.buddy_side = -1.
	for frame in 90:
		landing._follow_buddy(1./60.)
	check(landing.buddy.x<landing.pos.x-1.4,"Robbie clears Elio beside a landing wall")
	landing.climbing = true
	landing.buddy_ladder_direction = 1.
	for frame in 90:
		landing._follow_buddy(1./60.)
	check(landing.buddy.distance_to(landing.pos)>1.1,"Floor cannot pin Robbie under Elio")
	for y in range(-12,-7):
		landing.world.cells[Vector2i(13,y)] = landing.world.CORE
	landing.buddy = Vector2(14.5,landing.pos.y)
	for frame in 90:
		landing._follow_buddy(1./60.)
	check(landing.buddy.y>landing.pos.y+1.15,"Robbie waits above Elio in a narrow shaft")
	print("OCRA PILOT: ",failures," failures")
	quit(1 if failures else 0)
