extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Frog = Rush.Hazard.Frog
const Wetland = Design.Wetland
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func paint(editor,section: int, title: String, cell: Vector2i, at := Vector2.INF) -> void:
	editor._select_section(section)
	for b in editor.palette.get_children():
		if b.text==title:
			b.pressed.emit()
			editor._paint(cell,true,at)
			editor._finish_stroke()
			return
	check(false,"Missing brush "+title)

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://frog-test-"+str(Time.get_ticks_usec())
	root.add_child(editor)
	const ROOT := Vector2(-21.5,-13.)
	const HOME := Vector2i(-22,-13)
	for i in 5:
		paint(editor,10,Wetland.PLANTS[i],HOME+Vector2i(i-2,0))
	paint(editor,4,Frog.NAME,HOME)
	paint(editor,7,Wetland.DRIP,Vector2i(-21,-11))
	paint(editor,7,Wetland.DRIP,Vector2i(-21,-12))
	paint(editor,11,Wetland.GRASS,HOME)
	editor._paint(HOME+Vector2i.RIGHT,false)
	editor._finish_stroke()
	paint(editor,11,Wetland.GRASS,HOME+Vector2i.DOWN)
	var patch: Dictionary = JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
	var s := Rush.new("Duna",1,2,false,false,false,patch)
	check(s.world.marsh_grass.size()==2 and s.world.marsh_grass.has(ROOT),"Grass stroke and support survive JSON")
	paint(editor,11,"Togli erba",HOME)
	check(not editor.world.marsh_grass.has(ROOT) and editor.world.wetland.has(ROOT),"Grass eraser keeps plant")
	editor._undo()
	paint(editor,4,"Togli pericolo",HOME)
	check(editor.world.marsh_grass.has(ROOT) and editor.world.wetland.has(ROOT),"Removing frog keeps both foreground layers")
	editor._undo()
	check(s.world.wetland.size()==6,"Only five plants and one ceiling drip")
	check(s.world.wetland.get(ROOT)==Wetland.PLANTS[2],"Foreground shares frog cell")
	check(not Design.native_allowed(Rush.new("Ocra").world,Frog.NAME),"Exclusive to Duna")
	paint(editor,7,"Togli gocce",Vector2i(-21,-11))
	paint(editor,10,"Togli pianta",HOME)
	check(editor.world.wetland.size()==4 and editor.world.marsh_grass.has(ROOT),"Separate erasers")
	editor._undo()
	check(editor.world.wetland.size()==5,"Undo erasure")
	# Multiple roots on the same negative-X tile remain independently editable.
	var left := Vector2(-21.83,-12.22)
	var right := Vector2(-21.24,-12.92)
	paint(editor,10,Wetland.PLANTS[0],HOME,left)
	paint(editor,11,Wetland.GRASS,HOME,right)
	var saved := Design.build_patch(editor.base,editor.world)
	var other := Rush.new("Duna",1,2,false,false,false,JSON.parse_string(JSON.stringify(saved)))
	left.y = -13.
	right.y = -13.
	check(other.world.wetland.has(left) and other.world.wetland.has(ROOT),"Two plants keep exact horizontal positions")
	check(other.world.marsh_grass.has(right) and other.world.marsh_grass.has(ROOT),"Two tufts stay grounded")
	paint(editor,10,"Togli pianta",HOME,left+Vector2(.03,.52))
	paint(editor,11,"Togli erba",HOME,right+Vector2(-.04,.21))
	check(not editor.world.wetland.has(left) and editor.world.wetland.has(ROOT),"Remove nearest plant")
	check(not editor.world.marsh_grass.has(right) and editor.world.marsh_grass.has(ROOT),"Remove nearest tuft")
	editor.queue_free()
	var frogs := s.hazards.filter(func(h): return h.frog!=null)
	check(frogs.size()==1,"Editor frog round trip")
	if frogs.is_empty():
		quit(1)
		return
	s.enemies.clear()
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	var h = frogs[0]
	var f: Frog = h.frog
	for i in 120:
		h.step(s,1./60.)
		if f.state==Frog.State.PULL:
			break
	check(s.hearts==3. and f.state==Frog.State.PULL,"No damage before reaching mouth")
	s.aim = Vector2.RIGHT
	s.lightning()
	check(f.health==2 and f.state==Frog.State.REEL,"Laser breaks hold")
	for i in 2:
		s.pulse_wait = 0.
		s.lightning()
	check(h.gone and f.health==0 and s.hearts==3.,"Three hits")
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	f = h.frog
	s.pos = Vector2(-18.5,-13.+s.HALF.y)
	for i in 125:
		h.step(s,1./60.)
	check(s.hearts==2.5 and f.facing>0.,"Right-facing capture removes half a heart")
	s.invulnerable = 0.
	s.pos = Vector2(-18.5,-11.3)
	f.enter(Frog.State.STRIKE)
	for i in 30:
		h.step(s,1./60.)
	check(s.hearts==2.5 and f.tongue==0.,"Jump clears tongue")
	s.pos.y = -13.+s.HALF.y
	s.world.cells[Vector2i(-20,-13)] = s.world.STONE
	f.enter(Frog.State.STRIKE)
	for i in 30:
		h.step(s,1./60.)
	check(s.hearts==2.5 and f.tongue==0.,"Stone blocks tongue")
	s.world.cells.erase(Vector2i(-20,-13))
	s.time = 12.
	var jet := Frog.Storm.Jet.new(Vector2i(-20,-13),Vector3i(2,2,1))
	jet.trace(s.world.cells)
	s.sandstorm.jets.append(jet)
	f.enter(Frog.State.STRIKE)
	for i in 60:
		h.step(s,1./60.)
	check(s.pos.x-s.HALF.x>=-19. and s.hearts==2.5,"Release before active jet")
	s.smash(f.center,1.,true)
	check(h.gone and f.state==Frog.State.DEAD,"One bomb")
	# Hidden damage and escape are independent of the patrol timer.
	s.time = 0.
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	f = h.frog
	s.aim = Vector2.RIGHT
	s.pulse_wait = 0.
	s.lightning()
	check(f.health==2.5 and f.attack and f.state==Frog.State.CROUCH,"Hidden hit deals half and starts attack")
	for i in 9:
		h.step(s,1./60.)
	check(f.state==Frog.State.HOP and f.cover==0. and not f.escaping,"Jump out to attack")
	f.hit(h,s)
	check(f.health==1.5,"Exposed hit deals full damage")
	for i in 23:
		h.step(s,1./60.)
	var start: Vector2 = f.center
	s.world.cells[Vector2i(-25,-13)] = s.world.STONE
	for i in 5:
		h.step(s,1./60.)
	check(not f.escaping,"Ignore momentary loss of sight")
	for i in 20:
		h.step(s,1./60.)
	check(f.escaping and f.state==Frog.State.HOP and f.span>3.,"Long retreat on loss of sight")
	for i in 55:
		h.step(s,1./60.)
	check(f.buried()>.99 and f.center.x>start.x+3. and f.state==Frog.State.REST,"Hide after escaping")
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	s.smash(h.frog.center,1.,true)
	check(h.frog.health==1.5 and h.frog.escaping,"Hidden bomb deals half and triggers escape without sight")
	for i in 10:
		h.step(s,1./60.)
	check(h.frog.state==Frog.State.HOP and h.frog.facing>0.,"Jump out to flee")
	await process_frame
	print("Lingualunga: ",failures," failures")
	quit(1 if failures else 0)
