extends SceneTree
## sh tools/godot.sh -s res://tools/rimbombo_preview.gd
## One encounter in the gallery under the Ferrum landing pad, no profile writes.
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://arcade/ocra.tscn").instantiate()
	g.destination="Ferrum"
	g.map_preview=true
	g.s=g.Rush.new("Ferrum",71,71,false,true)
	var s=g.s
	for cell in [Vector2i(-5,-5),Vector2i(-3,-5)]:
		assert(s.world.hidden_kind(cell)=="")
		s.world.cells.erase(cell)
		s.world.cells[cell+Vector2i.UP]=s.Burrow.STONE
	var h=s.Hazard.new(s.Hazard.RUMBLE,Vector2(-4.5,-4.5))
	s.hazards.append(h)
	s.world.living_rocks[h.rumble.home]=true
	root.add_child(g)
	g.advance_passage(3.)
	g.pause_run(false)
	s.pos=Vector2(-6.5,-4+s.HALF.y)
	s.vel=Vector2.ZERO
	s.grounded=true
	s.facing=1.
	s.aim=Vector2.RIGHT
	g.center=s.pos+Vector2(.65,1.1)
	s.reset_tail()
	g.render_run(0.)
