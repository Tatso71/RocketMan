extends SceneTree
const Design = preload("res://arcade/editor/map_design.gd")
const Map = preload("res://arcade/burrow.gd")
const Rush = preload("res://arcade/rush.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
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
	editor._restore({})
	check(editor.world.gadget_positions.is_empty(),"Nessun gadget obbligatorio")
	editor._select_section(9)
	var tiles := []
	for cell in editor.world.cells:
		if editor.world.can_conceal(cell) and not editor.protected.has(cell) and not editor._fixed_object_at(cell):
			tiles.append(cell)
		if tiles.size()==4:
			break
	for i in 4:
		editor.tool = editor.REMOVE_PACK+1+i
		editor._paint_cell(tiles[i])
	editor._restore(JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world))))
	for i in 4:
		check(editor.world.sticker_packs.get(tiles[i])==i+1,"Box salvato e riaperto")
	editor.tool = editor.REMOVE_PACK+4
	editor._paint_cell(tiles[0])
	check(editor.world.sticker_packs.get(tiles[0])==4,"Sostituzione box")
	editor.tool = editor.REMOVE_PACK
	for cell in tiles:
		editor._paint_cell(cell)
	check(editor.world.sticker_packs.is_empty(),"Rimozione box")
	editor._select_section(6)
	editor.tool = editor.GADGET_BASE+Rush.Belt.RECIPES.keys().find("recall")
	var reward := Vector2i(8,1)
	editor._paint_cell(reward)
	var rewards := Design.build_patch(editor.base,editor.world)
	editor._restore(JSON.parse_string(JSON.stringify(rewards)))
	check(editor.world.gadget_positions.get("recall")==Vector2(8.5,1.5),"Gadget salvato e riaperto")
	var run := Rush.new("Ocra",77,1,false,false,true,rewards)
	run.pos = Vector2(8.5,1.5)
	run.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(run.belt.found.is_empty() and run.cargo_used()==1 and run.carrying_gadget("recall"),"Gadget in bolla")
	run._lose_cargo()
	check(run.gadget_visible("recall"),"Gadget recuperabile")
	run.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	run.pos = Rush.START
	check(run.dock() and run.belt.stock.recall==1 and run.belt.charges==3 and run.cargo_used()==0,"Deposito in scorta")
	run.pos = Vector2(8.5,1.5)
	run.belt.charges = 1
	run.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(run.belt.charges==1 and run.belt.stock.recall==1,"Nessun duplicato")
	editor.tool = editor.NO_GADGET
	editor._paint_cell(reward)
	check(editor.world.gadget_positions.is_empty(),"Rimozione gadget")
	editor.tool = editor.GADGET_BASE+editor._gadgets().find("builder")
	editor._paint_cell(reward)
	var builder := Rush.new("Ocra",77,1,false,true,true,Design.build_patch(editor.base,editor.world))
	check(builder.world.gadget_positions.get("builder")==Vector2(8.5,1.5),"Crea blocchi nella mappa")
	editor.tool = editor.NO_GADGET
	editor._paint_cell(reward)
	editor.tool = editor.GADGET_BASE+editor._gadgets().find("jetpack")
	editor._paint_cell(reward)
	var jet := Rush.new("Ocra",77,1,false,true,true,Design.build_patch(editor.base,editor.world))
	jet.pos = Vector2(8.5,1.5)
	jet.gas_cargo.append({"color":1,"amount":50})
	jet.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(jet.jetpack_available and jet.gadget_cargo.is_empty() and jet.gas_cargo.size()==1,"Installazione con bolla piena")
	check(not jet.gadget_visible("jetpack") and jet.belt.count()==0,"Nessuno slot occupato")
	jet.pos = Rush.START
	check(not jet.belt.equip(jet,"jetpack",0) and jet.jetpack_available,"Il jetpack non si monta nella cintura")
	editor.tool = editor.NO_GADGET
	editor._paint_cell(reward)
	editor._select_section(5)
	editor.tool = editor.CREATURE_BASE+Rush.NAMES.keys().find("luccivola")
	editor._paint_cell(reward)
	editor._select_section(2)
	editor.tool = editor.BLOB_THIEF
	editor._paint_cell(Vector2i(12,1))
	editor._paint_cell(Vector2i(13,1))
	var authored := Design.build_patch(editor.base,editor.world)
	var trial := Rush.new("Ocra",77,1,false,true,true,authored)
	check(trial.friends.any(func(f): return f.kind=="luccivola" and f.p==Vector2(8.5,1.5)),"Creatura nel punto scelto")
	check(trial.enemies.filter(func(e): return e.kind=="thief").size()==1,"Un ladro")
	trial.update_enemies(.1)
	check(trial.enemies.any(func(e): return e.kind=="thief" and e.p==Vector2(13.5,1.5)),"Ladro distante presente")
	editor.tool = editor.NO_ENEMY
	editor._paint_cell(Vector2i(13,1))
	editor.tool = editor.NO_CREATURE
	editor._paint_cell(reward)
	check(not editor.world.creature_positions.has("luccivola") and not editor.world.site.nests.any(func(n): return n.kind=="thief"),"Rimozione creatura e ladro")
	editor._select_section(0)
	editor._restore({})
	var canvas = editor.canvas
	for row in Visuals.BRECCIA_BIOMES.size():
		var biome: String = Visuals.BRECCIA_BIOMES[row]
		for variant in 4:
			var tile := Visuals.breccia_texture(biome,biome=="Cenere",variant) as AtlasTexture
			check(tile!=null and tile.region==Rect2(Vector2(variant,row)*Visuals.ROCK_TILE,Vector2.ONE*Visuals.ROCK_TILE),
				"Breccia uses the gameplay capture for %s variant %d"%[biome,variant])
	check(Visuals.breccia_texture("Ferrum",false,0)==Visuals.breccia_texture("Ocra",false,0),"Ferrum uses the same terrain biome as Ocra")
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
	var before_recolor := Design.build_patch(editor.base,editor.world)
	var recolor_point := points[0]+Vector2(.1,.05)
	for replacement in [editor.GEM_GOLD,editor.GEM_RED,editor.GEM]:
		editor.tool = replacement
		editor._paint(Vector2i(recolor_point.floor()),true,recolor_point)
		editor._finish_stroke()
		var found: Dictionary = editor._nearest_gem(points[0],.3)
		check(found.kind==editor.GEM_KINDS[replacement] and found.p.is_equal_approx(points[0]),"Replacing a diamond keeps its original position and updates its color")
		var nearby: int = editor.world.site.diamonds.filter(func(p): return p.distance_to(points[0])<.3).size()+editor.world.site.colored_diamonds.filter(func(g): return g.p.distance_to(points[0])<.3).size()
		check(nearby==1,"Recolor does not duplicate the diamond")
	editor._undo()
	check(editor._nearest_gem(points[0],.3).kind=="red","Undo restores the previous color")
	editor._redo()
	check(editor._nearest_gem(points[0],.3).kind=="blue","Redo reapplies the replacement")
	editor._restore(before_recolor)
	editor._select_section(1)
	check(editor.snap_button.visible,"Snap is available in the diamond palette")
	var snap_points: Array[Vector2] = []
	for x in range(-34,29):
		var candidate := Vector2(x+.5,-1.5)
		if not editor.world.blocked(candidate,Vector2(.4,.4)) and not editor.world.site.diamonds.any(func(p): return p.distance_to(candidate)<.65):
			snap_points.append(candidate)
		if snap_points.size()==3:
			break
	check(snap_points.size()==3,"Find free cells for snapping")
	if snap_points.size()==3:
		for i in range(3):
			editor.snap_button.button_pressed = i==1
			press.shift_pressed = i==2
			var clicked := snap_points[i]+Vector2(.32,-.05)
			press.position = canvas.to_screen(clicked)
			press.pressed = true
			canvas._gui_input(press)
			press.pressed = false
			canvas._gui_input(press)
			var expected := clicked if i==0 else snap_points[i]
			check(editor.world.site.diamonds.any(func(p): return p.is_equal_approx(expected)),"Diamond placement mode %d"%i)
		press.shift_pressed = false
		editor.snap_button.button_pressed = true
		editor.tool = editor.GEM_GREEN
		var off_center := snap_points[0]+Vector2(.32,-.05)
		press.position = canvas.to_screen(off_center)
		press.pressed = true
		canvas._gui_input(press)
		press.pressed = false
		canvas._gui_input(press)
		check(editor._nearest_gem(off_center,.3).kind=="green" and editor._nearest_gem(snap_points[0],.3).is_empty(),"SNAP recolors a clicked off-center diamond without moving it")
		editor._undo()
		editor.snap_button.button_pressed = false
	check(editor.snap_button.get_theme_stylebox("normal").bg_color!=editor.snap_button.get_theme_stylebox("pressed").bg_color,"Snap active and inactive backgrounds differ")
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
		editor._paint(Vector2i(second.floor()),true,second)
		editor._finish_stroke()
		check(editor.world.site.nests.size()==editor.base.site.nests.size()+2,"A second single enemy is added")
	var before_overlap := Design.build_patch(editor.base,editor.world)
	editor.tool = editor.BLOB_GREEN
	editor._paint(Vector2i(points[0].floor()),true,points[0])
	editor._finish_stroke()
	check(Design.build_patch(editor.base,editor.world)==before_overlap and "diamante" in editor.status.text,"A Blob cannot hide an existing loose diamond")
	editor.tool = editor.GEM
	editor._paint(Vector2i(foe.floor()),true,foe)
	editor._finish_stroke()
	check(Design.build_patch(editor.base,editor.world)==before_overlap and "Blob" in editor.status.text,"A diamond cannot be placed inside a Blob")
	var airborne := Vector2(-24.5,-2.5)
	editor.tool = editor.BLOB_GREEN
	var wet_cell := Vector2i(airborne.floor())
	editor.world.liquid.water[wet_cell] = 1.
	editor.world.liquid.kinds[wet_cell] = 0
	var submerged := Design.build_patch(editor.base,editor.world)
	editor._paint(wet_cell,true,airborne)
	editor._finish_stroke()
	check(Design.build_patch(editor.base,editor.world)==submerged and "acqua" in editor.status.text,"The water warning is reserved for a genuinely submerged placement")
	editor.world.liquid.water.erase(wet_cell)
	editor.world.liquid.kinds.erase(wet_cell)
	editor._paint(Vector2i(airborne.floor()),true,airborne)
	editor._finish_stroke()
	check(editor.world.site.nests.any(func(n): return n.p.is_equal_approx(airborne)),"A grounded species can be authored in free dry air")
	var edge_click := Vector2(-1.05,-3.95)
	editor.tool = editor.BLOB_CORAL
	editor._paint(Vector2i(edge_click.floor()),true,edge_click)
	editor._finish_stroke()
	var edge_center := Vector2(edge_click.floor())+Vector2(.5,.5)
	check(editor.world.site.nests.any(func(n): return n.kind=="coral" and n.p.is_equal_approx(edge_center)),"Coral always occupies the selected cell center")
	var floor_blob := Vector2(-19.5,-2.5)
	var blob_cell := Vector2i(floor_blob.floor())
	editor.tool = editor.BLOB_RED
	editor._paint(blob_cell,true,floor_blob+Vector2(.2,.2))
	editor._finish_stroke()
	check(editor.world.site.nests.any(func(n): return n.kind=="red" and n.p.is_equal_approx(floor_blob)),"Off-center click stores a centered red Blob")
	editor.tool = Map.STONE
	var added_floor := blob_cell+Vector2i(0,-1)
	var added_ceiling := blob_cell+Vector2i(0,1)
	for rock in [added_floor,added_ceiling]:
		editor._paint(rock,true)
		editor._finish_stroke()
		check(editor.world.cells.get(rock,0)==Map.STONE,"An adjacent terrain cell can be added around a Blob")
	check(editor.world.site.nests.any(func(n): return n.p.is_equal_approx(floor_blob)),"Adding a floor and ceiling preserves the Blob")
	editor._paint(blob_cell,true)
	editor._finish_stroke()
	check(not editor.world.cells.has(blob_cell),"Terrain cannot overwrite the occupied cell")
	editor.tool = editor.FISSURE
	editor._paint(Vector2i(second.floor()),true,second)
	editor._finish_stroke()
	check(editor.world.fissure_positions.size()==1,"A fissure is placed independently of a Blob")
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
	check(game.enemies.any(func(e): return e.kind=="red" and e.fissure==null and e.p.distance_to(second)<.01),"Second Blob is independent")
	var edge_spawn := Rush.Blobs.placement(game.world,edge_center,"coral")
	check(edge_spawn.is_finite() and game.enemies.any(func(e): return e.kind=="coral" and e.p.is_equal_approx(edge_spawn)),"Game resolves the centered Coral on the floor")
	var squeezed := game.enemies.filter(func(e): return e.kind=="red" and Vector2i(e.p.floor())==blob_cell)
	check(squeezed.size()==1,"Blob in one-cell cavity appears in the game")
	if squeezed.size()==1:
		check(squeezed[0].has("spawn_half") and not game.world.blocked(squeezed[0].p,Rush.Blobs.half_size(squeezed[0])),"Blob fits its one-cell cavity")
		game.world.cells.erase(added_ceiling)
		game.blobs.step(squeezed[0],game.world,game.pos,game.time,1./60.)
		check(not squeezed[0].has("spawn_half"),"Blob regains normal dimensions when a ceiling is removed")
	var falling := game.enemies.filter(func(e): return e.p.is_equal_approx(airborne))
	check(falling.size()==1,"Saved airborne placement is preserved in the runtime")
	if falling.size()==1:
		for i in 60:
			game.blobs.step(falling[0],game.world,game.pos,game.time,1./60.)
		check(falling[0].p.y<airborne.y-.5 and not game.world.blocked(falling[0].p,Rush.Blobs.HALF.green),"Airborne Blob falls naturally without crossing the ground")
	check(game.blobs.fissures.any(func(f): return f.origin.is_equal_approx(editor.world.fissure_positions[0]) and f.cooldown==0.),"Independent fissure starts empty and ready")
	editor.tool = editor.NO_FISSURE
	editor._paint(Vector2i(second.floor()),true,second)
	editor._finish_stroke()
	check(editor.world.fissure_positions.is_empty() and editor.world.site.nests.any(func(n): return Vector2i(n.p.floor())==Vector2i(second.floor())),"Removing a fissure leaves the Blob")
	editor._undo()
	editor.tool = editor.NO_ENEMY
	editor._paint(Vector2i(second.floor()),true,second)
	editor._finish_stroke()
	check(editor.world.fissure_positions.size()==1 and not editor.world.site.nests.any(func(n): return Vector2i(n.p.floor())==Vector2i(second.floor())),"Removing the Blob leaves its separate fissure")
	editor._undo()
	var cenere := Rush.new("Ocra",1,2,true,false,false,{})
	var ferrum := Rush.new("Ferrum",1,2,false,false,false,{})
	check(Design.id_for(game.world)=="ocra" and Design.id_for(cenere.world)=="cenere" and Design.id_for(ferrum.world)=="ferrum","World IDs distinguish identical seeds")
	check(Design.read(cenere.world,directory).is_empty() and Design.read(ferrum.world,directory).is_empty(),"Edits cannot leak to other planets")
	for planet_index in [2,3,4,5]:
		editor._switch_planet(planet_index)
		var planet_name: String = editor.world.planet
		await process_frame
		check(editor.canvas.slabs.visible and editor.canvas._slab_finish==planet_name,"Anteprima dei lastroni di "+planet_name)
		editor._play()
		await process_frame
		var terrain = editor.trial_holder.get_child(0).terrain
		var finish = preload("res://arcade/rock/slab_tiles.gd").FINISHES[planet_name]
		check(terrain._continuous_core and terrain._material.get_shader_parameter("slab_dark")==finish.slab_dark,"Palette dei lastroni di "+planet_name)
		editor._end_trial()
		await process_frame
		if planet_name=="Fulmen":
			continue # Fulmen has authored ladders.
		var central := Vector2i(floori(Map.SHAFT),-2)
		check(not editor.world.rung(central) and not editor.protected.has(central),"Old central shaft no longer has a protected ladder")
		var side_cell := Vector2i(floori(Map.SHAFT)+Map.PAD_BLOCKS_PER_SIDE+1,-2)
		editor.tool = editor.LADDER
		editor._paint(side_cell,true)
		editor._finish_stroke()
		check(editor.world.rung(side_cell),"Can place ladder outside the landing pad")
		editor.tool = editor.NO_LADDER
		editor._paint(side_cell,true)
		editor._finish_stroke()
		check(not editor.world.rung(side_cell),"Can remove the ladder in the editor")
		var replacement = editor._new_world()
		Design.apply(replacement,Design.build_patch(editor.base,editor.world))
		check(not replacement.rung(side_cell),"Removed ladder stays removed when the map is loaded")
	editor._switch_planet(0)
	var protected_cell: Vector2i = Map.PRACTICE_DIG_CELLS[0]
	editor.tool = 0
	editor._paint(protected_cell,true)
	editor._finish_stroke()
	check(editor.world.cells.has(protected_cell),"Tutorial lesson cell remains intact")
	editor._restore({})
	editor._select_section(0)
	var monolith := Vector2i(1,-7)
	var brush = editor.palette.get_child(3)
	check(not brush.disabled,"Indistruttibile disponibile su Cenere")
	brush.pressed.emit()
	editor._paint(monolith,true)
	editor._paint(monolith+Vector2i.RIGHT,false)
	editor._finish_stroke()
	await process_frame
	check(editor.canvas.slabs.visible and editor.world.cells.get(monolith)==Map.CORE,"Anteprima del monolite")
	editor._undo()
	check(editor.world.cells.get(monolith)==Map.DIRT,"Annulla monolite")
	editor._redo()
	editor._play()
	await process_frame
	var tutorial = editor.trial_holder.get_child(0)
	check(tutorial.terrain._regions.get(monolith)==Rect2i(monolith,Vector2i(2,1)),"Monolite nella prova di Cenere")
	for lesson_cell in Map.PRACTICE_DIG_CELLS:
		check(tutorial.s.world.cells.get(lesson_cell)==Map.DIRT,"Roccia del tutorial scavabile")
	editor._end_trial()
	await process_frame
	editor._switch_planet(1)
	check(editor.world.cells.get(cell,0)==desired,"Switching worlds retains unsaved drafts")
	await process_frame
	check(editor.canvas.slabs.visible and editor.canvas._slab_finish=="Ocra","Anteprima dei lastroni di Ocra")
	editor._play()
	await process_frame
	var preview = editor.trial_holder.get_child(0)
	var ocra_finish = preload("res://arcade/rock/slab_tiles.gd").FINISHES["Ocra"]
	check(preview.terrain._continuous_core and preview.terrain._material.get_shader_parameter("slab_dark")==ocra_finish.slab_dark,"Palette dei lastroni di Ocra in gioco")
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
	var title = launcher.session.get_child(0)
	check(title.scene_file_path=="res://arcade/story/title_menu.tscn" and title.play_button.is_visible_in_tree(),"Launcher opens the title menu")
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
	launcher.selection.selected = Design.PLAYABLE.find("Nox")
	launcher._start_planet()
	check(launcher.session.get_child(0).destination=="Nox","Launcher starts the chosen planet")
	launcher._return()
	await process_frame
	launcher.queue_free()
	await process_frame
	var workflow = load("res://arcade/editor/map_editor.tscn").instantiate()
	workflow.draft_directory = directory.path_join("drafts")
	workflow.published_directory = directory.path_join("published")
	root.add_child(workflow)
	await process_frame
	check(workflow.push_button.disabled,"Generated world is aligned")
	workflow.tool = desired
	workflow._paint(cell,true)
	workflow._finish_stroke()
	check(not workflow.push_button.disabled,"An edit makes the draft diverge")
	workflow._save()
	check(Design.read(workflow.base,workflow.published_directory).is_empty(),"Save affects only the draft")
	check(not Design.read(workflow.base,workflow.draft_directory).is_empty(),"Draft persisted to disk")
	workflow._load_planet(1)
	check(workflow.world.cells.get(cell,0)==desired and workflow.saved!=workflow.published,"Saved draft reopens independently")
	workflow._push()
	check(workflow.push_button.disabled and workflow._read_published()==workflow.saved,"Push publishes the draft and updates alignment")
	workflow._load_planet(1)
	check(workflow.push_button.disabled and workflow.published==workflow.saved,"Published alignment survives editor reload")
	workflow.tool = initial
	workflow._paint(cell,true)
	workflow._finish_stroke()
	workflow._save()
	workflow._pull()
	var confirmation = workflow.root_ui.get_child(workflow.root_ui.get_child_count()-1)
	check(confirmation is ConfirmationDialog,"Pull asks before discarding changes")
	confirmation.confirmed.emit()
	check(workflow.world.cells.get(cell,0)==desired and workflow.push_button.disabled,"Pull restores the official map")
	workflow.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("MAP EDITOR: %d failures"%failures)
	quit(int(failures>0))
