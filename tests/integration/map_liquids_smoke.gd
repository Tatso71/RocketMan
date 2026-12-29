extends SceneTree
const Design=preload("res://arcade/editor/map_design.gd")
const Brush=preload("res://arcade/editor/liquid_brush.gd")
const Rush=preload("res://arcade/rush.gd")
const Map=Rush.Burrow
var editor

func _initialize():
	call_deferred("run")

func paint(id:int,c:Vector2i):
	editor.tool=id
	if id>=Brush.FIRST:
		editor.liquid_kind=id-Brush.FIRST
	editor._paint(c,true)
	editor._finish_stroke()

func run():
	editor=load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index=Design.WORLDS.find("Ferrum")
	root.add_child(editor)
	editor._restore({})
	editor._select_section(7)
	assert(editor._section_entries().size()==Brush.Catalog.TYPES.size()+5)
	var original:Vector2i=editor.world.liquid.water.keys()[0]
	paint(Brush.ERASE,original)
	assert(not editor.world.liquid.water.has(original))
	editor._undo()
	assert(editor.world.liquid.water.has(original))
	var c:=Vector2i(-25,-20)
	for x in range(-1,5):
		for y in range(-1,4):
			var at:=c+Vector2i(x,y)
			editor.world.liquid.set_cell(at,-1)
			if x in [-1,2,4] or y in [-1,3]:
				editor.world.cells[at]=Map.STONE
			else:
				editor.world.cells.erase(at)
	editor._restore(Design.build_patch(editor.base,editor.world))
	var isolated:=c+Vector2i(3,0)
	for i in 4:
		var button=editor.volume_row.get_child(i)
		button.button_pressed=true
		button.pressed.emit()
		paint(Brush.FIRST,isolated)
		assert(editor.world.liquid.water[isolated]==(i+1)*.25)
	editor.volume_row.get_child(1).pressed.emit()
	paint(Brush.FIRST,isolated)
	paint(Brush.FIRST+1,c)
	paint(Brush.FILL,c+Vector2i.DOWN)
	assert(editor.world.liquid.kinds[c+Vector2i(1,1)]==1)
	assert(not editor.world.liquid.water.has(c+Vector2i(0,2)))
	assert(editor.world.liquid.water[c]==1. and editor.world.liquid.water[c+Vector2i.DOWN]==.5)
	editor.volume_row.get_child(3).pressed.emit()
	paint(Brush.DRAIN,c)
	assert(not editor.world.liquid.water.has(c) and editor.world.liquid.water.has(isolated))
	editor._undo()
	assert(editor.world.liquid.kinds[c]==1)
	editor._redo()
	var top:=c+Vector2i(0,2)
	paint(Brush.FIRST+2,top)
	await editor._simulate_liquids()
	assert(not editor.world.liquid.water.has(top))
	assert(editor.world.liquid.kinds[c]==2)
	assert(absf(editor.world.liquid.water[c]-.5)<.001)
	var patch:=Design.build_patch(editor.base,editor.world)
	var directory:="user://liquid-check-"+str(Time.get_ticks_usec())
	assert(Design.save(editor.world,patch,directory)==OK)
	var saved:=Design.read(editor.world,directory)
	var trial=Rush.new("Ferrum",71,71,false,false,false,saved)
	assert(trial.world.liquid.kinds[c]==2 and absf(trial.world.liquid.water[c]-.5)<.001)
	assert(trial.world.liquid.kinds[isolated]==0 and trial.world.liquid.water[isolated]==.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Design.path_for(editor.world,directory)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	editor._undo()
	assert(editor.world.liquid.kinds[top]==2 and not editor.world.liquid.water.has(c))
	editor._redo()
	assert(Design.build_patch(editor.base,editor.world)==patch)
	editor.brush_radius=1
	paint(Brush.ERASE,c)
	assert(not editor.world.liquid.water.has(c+Vector2i.RIGHT))
	assert(editor.world.cells.has(c+Vector2i.LEFT))
	print("MAP LIQUIDS OK")
	quit()
