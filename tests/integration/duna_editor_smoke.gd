extends SceneTree

const Design = preload("res://arcade/editor/map_design.gd")
const Rush = preload("res://arcade/rush.gd")
const Game = preload("res://arcade/ocra.tscn")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	var temp := OS.get_environment("TMPDIR")
	editor.draft_directory = (temp if not temp.is_empty() else "user://").path_join("test-duna-"+str(Time.get_ticks_usec()))
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	var anchor := Vector2i(12,-8)
	check(editor.tool==editor.SAND and editor.world.sand_jets.size()==2,"Sand brush and two outlets")
	editor.sand_width.value = 1
	editor.sand_reach.value = 3
	editor._paint(anchor,true)
	editor._finish_stroke()
	check(editor.world.sand_jets[anchor]==Vector3i(0,10,2),"Create never overwrites")
	editor._paint(Vector2i(6,-8),true)
	editor._finish_stroke()
	check(editor.world.sand_jets.size()==3,"Create on empty cell")
	editor._undo()
	editor.palette.get_child(1).pressed.emit()
	check(not editor.sand_panel.visible,"Wait for selection")
	editor._paint(Vector2i(11,-13),true)
	editor._finish_stroke()
	check(editor._sand_settings()==Vector3i(2,4,2),"Read vertical jet")
	editor._paint(Vector2i(6,-8),true)
	editor._finish_stroke()
	check(editor.canvas.sand_selected==anchor and editor.sand_panel.visible and editor._sand_settings()==Vector3i(0,10,2),"Select by jet area")
	editor.sand_direction.select(2)
	editor.sand_direction.item_selected.emit(2)
	check(editor._sand_settings()==Vector3i(0,10,2),"Reject out of bounds")
	editor.sand_direction.select(1)
	editor.sand_direction.item_selected.emit(1)
	editor.sand_width.value = 1
	editor.sand_reach.value = 3
	check(editor.world.sand_jets[anchor]==Vector3i(1,3,1),"Edit in place")
	check(editor.world.sand_jets[Vector2i(11,-13)]==Vector3i(2,4,2),"Other jet untouched")
	editor._undo()
	check(editor._sand_settings()==Vector3i(1,10,1),"Undo in panel")
	editor._redo()
	check(editor._sand_settings()==Vector3i(1,3,1),"Redo in panel")
	editor.palette.get_child(2).pressed.emit()
	editor._paint(anchor,true)
	editor._finish_stroke()
	check(not editor.world.sand_jets.has(anchor),"Remove")
	editor._undo()
	editor._redo()
	check(not editor.world.sand_jets.has(anchor),"Redo")
	editor._undo()
	editor._save()
	editor._load_planet(editor.index)
	check(editor.world.sand_jets[anchor]==Vector3i(1,3,1),"Save and reload")
	editor._play()
	await process_frame
	var trial = editor.trial_holder.get_child(0)
	check(trial.s.sandstorm.jets.size()==2 and trial.vista._wind.sheets.size()==3,"Playable draft")
	check(trial.s.world.sand_jets[anchor]==Vector3i(1,3,1),"Trial uses new direction")
	editor._end_trial()
	DirAccess.remove_absolute(Design.path_for(editor.world,editor.draft_directory))
	DirAccess.remove_absolute(editor.draft_directory)
	editor.queue_free()
	await process_frame
	for i in 4:
		var s := Rush.new("Duna",1,2,false,false,false,{"sand_jets":[[10,-12,i,3,1]]})
		var jet = s.sandstorm.jets[0]
		var step: Vector2i = Design.Jet.DIRECTIONS[i]
		var blocker := Vector2i(10,-12)+step
		s.pos = Vector2(10.5,-11.5)+2.*Vector2(step)
		if step.x:
			s.pos.y = -12.+s.HALF.y
		s.world.cells.erase(blocker+step)
		s.time = 12.
		s.world.cells[blocker] = s.world.DIRT
		jet.trace(s.world.cells)
		check(jet.stops[0]==1.,"Rock blocks the jet")
		s.sandstorm.step(s,.01)
		check(s.sandstorm.last_hit==-1,"Shelter")
		s.world.cells.erase(blocker)
		s.sandstorm.step(s,.01)
		check(s.sandstorm.last_hit==0 and s.vel.dot(Vector2(step))>0.,"Reopened jet "+str(i))
	var wide := Design.Jet.new(Vector2i(3,-8),Vector3i(1,10,2))
	wide.trace({Vector2i(5,-8):1})
	check(wide.stops[0]==2 and wide.stops[1]==10,"Only one lane blocked")
	var game = Game.instantiate()
	game.destination = "Fulmen"
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.hud.page = "ship"
	game._launch_to_chart()
	game._advance_flight(game.OrbitalExit.DURATION)
	var chart = game.hud.chart
	var target: int = chart.PLANETS.find("Duna")
	chart.level = 2
	check(not chart.can_travel(target),"4 charges")
	chart.level = 3
	check(chart.can_travel(target),"5 charges")
	chart.orbit_only = true
	game._arrive_from_chart(target)
	game.arrival.finish()
	await process_frame
	await process_frame
	check(chart.start==target and current_scene==game,"Orbit without landing")
	game._arrive_from_chart(target)
	game.arrival.finish()
	await process_frame
	await process_frame
	check(current_scene.destination=="Duna" and current_scene.s.sandstorm!=null,"Land from orbit")
	current_scene.queue_free()
	await process_frame
	var launcher = load("res://arcade/editor/launcher.tscn").instantiate()
	root.add_child(launcher)
	launcher.selection.selected = Design.PLAYABLE.find("Duna")
	launcher._start_planet()
	check(launcher.session.get_child(0).destination=="Duna","Direct launch")
	launcher.queue_free()
	await process_frame
	await create_timer(.3).timeout
	print("Duna editor and travel: ","FAIL" if failed else "OK")
	quit(int(failed))
