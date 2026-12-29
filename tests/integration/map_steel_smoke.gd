extends SceneTree

const Editor = preload("res://arcade/editor/map_editor.gd")
const Design = Editor.Design
const Map = Editor.Map
const Steel = Map.Steel

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var e := Editor.new()
	root.add_child(e)
	await process_frame
	for name in Design.WORLDS:
		e._switch_planet(Design.WORLDS.find(name))
		e._restore({})
		e._select_section(0)
		assert(e.steel_bar.visible and e.steel_palette.get_child_count()==4)
		var anchor := Vector2i(-4,5)
		for finish in Map.STEEL_WIDTH:
			var width: int = Map.STEEL_WIDTH[finish]
			var button: Button = e.steel_palette.get_child(finish-Steel.PLATE)
			button.pressed.emit()
			assert(e.tool==finish and button.icon.get_width()==width*Editor.Visuals.TILE)
			e._paint(anchor,true)
			e._finish_stroke()
			assert(e.world.steel.get(anchor)==finish)
			anchor.x += width
		var patch := Design.build_patch(e.base,e.world)
		e._restore(JSON.parse_string(JSON.stringify(patch)))
		assert(Design.build_patch(e.base,e.world)==patch)
		for x in range(-4,3):
			var c := Vector2i(x,5)
			assert(e.world.cells[c]==Map.LANDING_PAD and not e.protected.has(c))
			assert(e.world.required_hits(c,Map.Tool.BOMB,9)==0)
			assert(e.world.required_hits(c,Map.Tool.RAY,9)==0)
		e.tool = 0
		e._paint(Vector2i(1,5),true)
		e._finish_stroke()
		assert(not e.world.cells.has(Vector2i(1,5)))
		for x in [0,2]:
			assert(e.world.steel[Vector2i(x,5)]==Steel.PLATE)
		e._undo()
		assert(e.world.steel[Vector2i(0,5)]==Steel.PIPE_3)
		e._redo()
		assert(not e.world.cells.has(Vector2i(1,5)))

	e._switch_planet(Design.WORLDS.find("Fulmen"))
	e._restore({})
	var initial: Dictionary = e.world.steel.duplicate()
	e.tool = Steel.PIPE_3
	e._paint_cell(Vector2i(-4,-1)) # Last cell would cover the entrance.
	e._paint_cell(Vector2i(-5,-4)) # First explorer and violet diamond.
	e._paint_cell(Vector2i(Map.Mine.JETPACK.floor()))
	e._paint_cell(Map.Mine.HATCH)
	e._paint_cell(Map.Mine.SECOND_SUIT)
	assert(e.world.steel==initial and not e.world.cells.has(Vector2i(-5,-4)))
	assert(e.world.rung(Vector2i(-2,-1)))
	var face := Vector2i(-8,-1)
	e._paint_cell(face)
	assert(e.world.steel[face]==Steel.PIPE_3)
	e.tool = 0
	e._paint_cell(face)
	assert(e.world.cells[face]==Map.LANDING_PAD and e.world.steel[face]==Steel.PIPE_3)
	e.tool = Steel.GRILLE
	var underground := Vector2i(3,-3)
	e._paint_cell(underground)
	var patch := Design.build_patch(e.base,e.world)
	var directory := "user://steel-check-"+str(Time.get_ticks_usec())
	assert(Design.save(e.world,patch,directory)==OK)
	var saved := Design.read(e.world,directory)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Design.path_for(e.world,directory)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	var s := Editor.Rush.new("Fulmen",71,71,false,true,false,saved)
	assert(s.world.steel==e.world.steel and s.world.steel[underground]==Steel.GRILLE)
	assert(s.world.solid(Vector2(3.5,-2.5)) and not s.world.can_conceal(underground))
	e.queue_free()
	await process_frame
	print("MAP STEEL OK")
	quit()
