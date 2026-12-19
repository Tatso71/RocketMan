extends SceneTree
const Design = preload("res://arcade/editor/map_design.gd")
const Map = preload("res://arcade/burrow.gd")
const Rush = preload("res://arcade/rush.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var launcher = load("res://arcade/editor/launcher.tscn").instantiate()
	root.add_child(launcher)
	current_scene = launcher
	launcher._start_editor()
	var editor = launcher.map_editor
	await process_frame
	var canvas = editor.canvas
	var start_offset: Vector2 = canvas.offset
	var gesture := InputEventPanGesture.new()
	gesture.delta = Vector2(2.,-3.)
	canvas._gui_input(gesture)
	check(canvas.offset!=start_offset,"Trackpad pan changes the map view")
	var anchor: Vector2 = canvas.size*.5
	var at: Vector2 = canvas.world_at(anchor)
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = anchor
	pinch.factor = 1.5
	canvas._gui_input(pinch)
	check(canvas.world_at(anchor).is_equal_approx(at),"Pinch zoom is anchored on the cursor")
	var unchanged := Design.build_patch(editor.base,editor.world)
	canvas.set_pan_mode(true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = anchor
	canvas._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = anchor+Vector2(36,15)
	motion.relative = Vector2(36,15)
	var before_drag: Vector2 = canvas.offset
	canvas._gui_input(motion)
	press.pressed = false
	canvas._gui_input(press)
	check(canvas.offset.is_equal_approx(before_drag+motion.relative) and not canvas.panning,"Hand mode pans with a single finger")
	check(Design.build_patch(editor.base,editor.world)==unchanged,"Navigation does not paint terrain")
	canvas.set_pan_mode(false)
	var cell := Vector2i(1,-30)
	var initial: int = editor.world.cells.get(cell,0)
	editor.tool = Map.CYAN if initial!=Map.CYAN else Map.STONE
	var desired: int = editor.tool
	editor._paint(cell,true)
	editor._finish_stroke()
	check(editor.world.cells.get(cell,0)==desired,"Paint changes generated Ocra cell")
	editor._undo()
	check(editor.world.cells.get(cell,0)==initial,"Undo restores the original cell")
	editor._redo()
	check(editor.world.cells.get(cell,0)==desired,"Redo restores the edit")
	var colors := [editor.GEM,editor.GEM_GOLD,editor.GEM_VIOLET,editor.GEM_RED,editor.GEM_GREEN]
	var points: Array[Vector2] = []
	for x in range(-34,-29):
		var p := Vector2(x+.5,-2.5)
		points.append(p)
	for i in colors.size():
		editor.tool = colors[i]
		editor._paint(Vector2i(points[i].floor()),true,points[i])
		editor._finish_stroke()
	check(editor.world.site.colored_diamonds.size()==4,"Four new colours plus blue are placed")
	var heart := Vector2(-32.45,-2.45)
	editor.tool = editor.HEART
	editor._paint(Vector2i(heart.floor()),true,heart)
	editor._finish_stroke()
	check(editor.world.site.heart.is_equal_approx(heart),"Special reward moves to the clicked point")
	var foe := Vector2.INF
	for x in range(-34,30):
		var candidate := Vector2(x+.5,-3.61)
		var c := Vector2i(candidate.floor())
		if editor.world.cells.has(c+Vector2i(0,-1)) and not editor.world.blocked(candidate,Rush.Blobs.HALF.green) and not editor.world.site.nests.any(func(n): return n.p.distance_to(candidate)<1.):
			foe = candidate
			break
	check(foe.is_finite(),"Find a free native enemy ledge")
	editor.tool = editor.BLOB_GREEN
	editor.respawn_toggle.button_pressed = false
	editor._paint(Vector2i(foe.floor()),true,foe)
	editor._finish_stroke()
	check(editor.world.site.nests.size()==editor.base.site.nests.size()+1,"Native enemy is added: "+editor.status.text)
	var second := Vector2.INF
	for x in range(-34,30):
		var candidate := Vector2(x+.5,-3.47)
		var c := Vector2i(candidate.floor())
		if editor.world.cells.has(c+Vector2i(0,-1)) and not editor.world.blocked(candidate,Rush.Blobs.HALF.red) and not editor.world.site.nests.any(func(n): return n.p.distance_to(candidate)<1.):
			second = candidate
			break
	check(second.is_finite(),"Find a second ledge for a regenerating blob")
	if second.is_finite():
		editor.tool = editor.BLOB_RED
		editor.respawn_toggle.button_pressed = true
		editor._paint(Vector2i(second.floor()),true,second)
		editor._finish_stroke()
		check(editor.world.site.nests.size()==editor.base.site.nests.size()+2,"Regenerating enemy is added")
	var patch := Design.build_patch(editor.base,editor.world)
	var temporary := OS.get_environment("TMPDIR")
	if temporary.is_empty():
		temporary = "user://"
	var directory := temporary.path_join("rocketman-map-editor-%d"%Time.get_ticks_usec())
	check(Design.save(editor.base,patch,directory)==OK,"Save writes the authored map")
	var loaded := Design.read(editor.base,directory)
	var game := Rush.new("Ocra",1,2,false,false,true,loaded)
	check(game.world.cells.get(cell,0)==desired,"Game consumes the saved terrain")
	for kind in Map.Gems.TIERS:
		check(game.loot.any(func(g): return g.kind==kind),"Game contains loose diamond "+kind)
	check(game.heart_bonus.p.is_equal_approx(heart),"Game contains relocated heart")
	check(game.enemies.any(func(e): return e.kind=="green" and e.fissure==null),"A single native enemy spawns without fissure")
	check(game.enemies.any(func(e): return e.kind=="red" and e.fissure!=null and e.p.distance_to(second)<.01),"Regenerating enemy owns a fissure")
	var cenere := Rush.new("Ocra",1,2,true,false,false,{})
	var ferrum := Rush.new("Ferrum",1,2,false,false,false,{})
	check(Design.id_for(game.world)=="ocra" and Design.id_for(cenere.world)=="cenere" and Design.id_for(ferrum.world)=="ferrum","World IDs distinguish identical seeds")
	check(Design.read(cenere.world,directory).is_empty() and Design.read(ferrum.world,directory).is_empty(),"Edits cannot leak to other planets")
	editor._switch_planet(0)
	var protected_cell: Vector2i = Map.PRACTICE_DIG_CELLS[0]
	editor.tool = 0
	editor._paint(protected_cell,true)
	editor._finish_stroke()
	check(editor.world.cells.has(protected_cell),"Tutorial lesson cell remains intact")
	editor._switch_planet(1)
	check(editor.world.cells.get(cell,0)==desired,"Switching worlds retains unsaved drafts")
	editor._play()
	await process_frame
	var preview = editor.trial_holder.get_child(0)
	check(preview.map_preview and preview.s.world.cells.get(cell,0)==desired,"Playtest consumes unsaved draft")
	editor._end_trial()
	await process_frame
	check(editor.trial_holder==null and editor.world.cells.get(cell,0)==desired,"Returning retains the draft")
	launcher._return()
	await process_frame
	launcher._start_editor()
	check(launcher.map_editor==editor and editor.world.cells.get(cell,0)==desired,"Launcher retains editor draft")
	launcher._return()
	launcher._start_story("story")
	check(launcher.session.get_child(0).active_scene==&"prologue","Launcher opens full story")
	launcher._return()
	await process_frame
	launcher._start_story("cutscene")
	check(launcher.session.get_child(0).editing,"Launcher opens cutscene editor")
	launcher._return()
	await process_frame
	launcher._start_story("chart")
	var director = launcher.session.get_child(0)
	check(director.choosing_route and director.clip.showing_chart,"Launcher opens stellar map")
	check(director.game_root.get_child(0).map_preview,"Chart test does not write album")
	launcher._return()
	await process_frame
	launcher.selection.selected = 4
	launcher._start_planet()
	check(launcher.session.get_child(0).destination=="Nox","Launcher starts the chosen planet")
	launcher._return()
	await process_frame
	launcher.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("MAP EDITOR: %d failures"%failures)
	quit(int(failures>0))
