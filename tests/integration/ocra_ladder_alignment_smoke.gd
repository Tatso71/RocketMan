extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const Design = preload("res://arcade/editor/map_design.gd")
const STEP := 1./60.
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func at_top(s: Rush, x: int) -> void:
	s.enemies.clear()
	s.loot.clear()
	s.hazards.clear()
	s.pos = Vector2(x+.5,-1.+Rush.HALF.y)
	s.vel = Vector2.ZERO
	s.grounded = true
	s.climbing = true

func finish_ascent(s: Rush, x: int) -> void:
	check(s.at_ladder_top() and not s.world.rung(Vector2i(x,-1)),"Player is on the incomplete ladder")
	s.events.clear()
	s.build_ladder()
	check(s.world.rung(Vector2i(x,-1)),"The last free rung can be built")
	check(s.events.any(func(e): return e.kind=="ladder" and e.value==1),"The HUD reports the new rung")
	for i in 90:
		s.tick(STEP,Vector2(0,1),Vector2.UP,false,false,false,false,false)
	check(s.at_ladder_top() and is_equal_approx(s.pos.y,Rush.HALF.y),"Climb onto the surface without a jetpack")

func _initialize() -> void:
	var original := Rush.new("Ocra",1,2,false,false,true,{})
	for y in range(-4,-1):
		original.world.ladders[Vector2i(-3,y)] = true
	at_top(original,-3)
	finish_ascent(original,-3)
	var base := Map.new(Map.SEEDS.Ocra,"Ocra",false,true)
	var patch := {"version":Design.VERSION,"world":"ocra","terrain":[],"ladders":[]}
	# Author a new shaft at a different x and extend an original shaft
	# deeper than its predefined rectangle. Both must follow the actual map.
	for x in [8,-3]:
		for y in range(-7,0):
			patch.terrain.append([x,y,0])
		patch.terrain.append([x,-8,Map.CORE])
		for y in range(-4,-1):
			patch.ladders.append([x,y])
		patch.ladders.append([x,0])
		patch.ladders.append([x,-8])
	Design.apply(base,patch)
	for x in [8,-3]:
		check(not base.ladders.has(Vector2i(x,0)) and not base.ladders.has(Vector2i(x,-8)),"Map loading follows the same ladder placement rule as the editor")
		var s := Rush.new("Ocra",1,2,false,false,true,patch)
		check(s.world.ladders==base.ladders,"Editor and game load identical ladder cells")
		at_top(s,x)
		finish_ascent(s,x)
		check(not s.world.rung(Vector2i(x,-7)),"The nearby missing rung is built before gaps in the deeper shaft")
	print("LADDER ALIGNMENT: %d failures"%failures)
	quit(int(failures>0))
