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
	print("OCRA PILOT: ",failures," failures")
	quit(1 if failures else 0)
