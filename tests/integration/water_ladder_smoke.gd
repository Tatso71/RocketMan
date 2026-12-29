extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const DT := 1./60.

func step(s, move := Vector2.ZERO, build := false):
	s.tick(DT,move,Vector2.RIGHT,false,false,false,false,false,false,build)

func _initialize():
	var s := Rush.new("Fulmen",71,71,false,true)
	var w = s.world
	for y in range(-5,0):
		for x in range(6,9):
			w.cells[Vector2i(x,y)] = Map.STONE
		if y>-5:
			w.cells.erase(Vector2i(7,y))
	w.liquid = Map.Liquid.new(w.cells,[Rect2(7,-4,1,3.5)],[0])
	s.pos = Vector2(7.5,-.65)
	assert(not s.jetpack_available)
	step(s,Vector2.ZERO,true)
	assert(s.swimming and not s.ladder_drop.is_empty() and not w.rung(Vector2i(7,-4)))
	for i in 3:
		step(s,Vector2.ZERO,true)
	for i in 100:
		step(s)
	for y in range(-4,0):
		assert(w.rung(Vector2i(7,y)))
	s.pos.y = -3.2
	step(s,Vector2.DOWN)
	assert(s.swimming and s.climbing and s.oxygen<1.)
	for i in 110:
		step(s,Vector2.DOWN)
	assert(s.at_ladder_top() and not s.swimming)
	for i in 16:
		step(s,Vector2.RIGHT)
	assert(s.pos.x>8. and s.grounded)
	print("Water ladder OK")
	quit()
