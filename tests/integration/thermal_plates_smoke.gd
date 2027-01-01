extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Mine = preload("res://arcade/vulcania_mine.gd")
const Caldera = preload("res://arcade/vista/caldera.gd")

func _initialize():
	run.call_deferred()

func run():
	var e = load("res://arcade/editor/map_editor.tscn").instantiate()
	e.index = Design.WORLDS.find("Vulcania")
	e.draft_directory = "user://plate-test-"+str(Time.get_ticks_usec())
	e.published_directory = e.draft_directory
	root.add_child(e)
	e._select_section(7)
	assert(e.tool==e.PLATE_A and Mine.spans(e.world).size()==4)
	var top := Vector2i(19,0)
	var rock := top+Vector2i.UP
	var original: int = e.world.cells[rock]
	e._paint(Vector2i(-2,-5),true)
	assert(not e.world.thermal_plates.has(Vector2i(-2,-5)))
	e._paint(rock,true)
	assert(Mine.spans(e.world).has(Vector4(19,0,1,0)))
	e._paint(top+Vector2i.RIGHT,false)
	e._finish_stroke()
	assert(Mine.spans(e.world).has(Vector4(19,0,2,0)))
	e.tool = e.PLATE_B
	e._paint(top,true)
	e._finish_stroke()
	assert(Mine.spans(e.world).has(Vector4(19,0,1,4)))
	e._undo()
	assert(Mine.spans(e.world).has(Vector4(19,0,2,0)))
	e._redo()
	e._save()
	e._load_planet(e.index)
	assert(e.world.thermal_plates[top]==4)
	var patch = Design.read(e.base,e.draft_directory)
	var s := Rush.new("Vulcania",1,2,false,false,false,patch)
	assert(s.world.cells[rock]==s.world.CORE)
	var view := Caldera.new()
	root.add_child(view)
	view.refresh(s.world)
	view.bind_rock(ShaderMaterial.new(),s,{},{})
	assert(view.plates.size()==6)
	for x in [20,19]:
		s.pos = Vector2(x+.5,s.HALF.y)
		s.time = 1.2
		s.invulnerable = 0.
		Mine.contact(s)
		assert(s.hearts==(3. if x==20 else 2.5))
	e.tool = e.ERASE_PLATE
	for cell in e.world.thermal_plates.keys():
		e._paint(cell,true)
	e._save()
	e._load_planet(e.index)
	assert(e.world.thermal_plates.is_empty() and e.world.cells[rock]==original)
	view.refresh(e.world)
	assert(view.plates.is_empty())
	e._load_planet(Design.WORLDS.find("Duna"))
	assert(e.tool not in e.PLATE_TOOLS)
	print("Thermal plates OK")
	quit()
