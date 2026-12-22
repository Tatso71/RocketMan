extends SceneTree
const Map = preload("res://arcade/burrow.gd")
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Fungi = preload("res://arcade/electric_fungi.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	current_scene = editor
	await process_frame
	editor._restore({})
	check(editor.world.expedition_world and editor.world.electric_caps.is_empty(),"Ocra begins without hazards")
	# Place on the shared initial room, with the player able to reach it.
	var points: Array[Vector2] = []
	for x in range(-34,29):
		for y in range(-5,-1):
			var c := Vector2i(x,y)
			var p := Vector2(c)+Vector2(.5,.4)
			if not editor.world.solid(p) and editor.world.cells.has(c+Vector2i(0,-1)):
				points.append(p)
	check(not points.is_empty(),"Find a dry solid ledge")
	var ledge := points[0]
	editor.tool = editor.QUARTZ
	editor._paint(Vector2i(ledge.floor()),true,ledge)
	editor._finish_stroke()
	check(editor.world.hazard_positions.get(Hazard.QUARTZ,[]).size()==1,"Place a single quartz spike on Ocra")
	var quartz: Vector2 = editor.world.hazard_positions[Hazard.QUARTZ][0]
	check(editor.section_picker.get_item_text(2)=="Pericoli generici" and editor.section_picker.get_item_text(4)=="Pericoli autoctoni" and editor.section_picker.get_item_text(5)=="Creature amiche","Distinct editor groups")
	editor.tool = editor.ELECTRIC_FUNGUS
	editor._paint(Vector2i(ledge.floor()),true,ledge)
	editor._finish_stroke()
	check(editor.world.electric_caps.is_empty(),"Ocra rejects electric fungi")
	editor._select_section(4)
	check(not editor._section_entries().any(func(entry): return entry[0]==editor.LAVA),"Native tools exclude lava")
	editor._select_section(7)
	check(editor.section_picker.get_item_text(7)=="Elementi ambientali" and editor.tool==editor.LAVA,"Environment offers lava")
	check(Rush.Album.ENVIRONMENT.has("lava") and not Rush.Album.NATIVE_HAZARDS.has("lava"),"Album separates lava")
	var lava := quartz+Vector2(0,1.5)
	editor._paint(Vector2i(lava.floor()),true,lava)
	editor._finish_stroke()
	check(editor.world.hazard_positions.get(Hazard.LAVA,[]).size()==1,"Place a lava vent")
	editor.tool = editor.NO_HAZARD
	editor._paint(Vector2i(lava.floor()),true,lava)
	editor._finish_stroke()
	check(editor.world.hazard_positions.has(Hazard.LAVA),"Native eraser preserves lava")
	editor.tool = editor.NO_LAVA
	editor._paint(Vector2i(quartz.floor()),true,quartz)
	editor._finish_stroke()
	check(not editor.world.hazard_positions.has(Hazard.LAVA) and editor.world.hazard_positions.has(Hazard.QUARTZ),"Erase stream without removing nearby quartz")
	editor._undo()
	var saved := Design.build_patch(editor.base,editor.world)
	var game := Rush.new("Ocra",1,2,false,false,true,saved)
	check(game.fungi.caps.is_empty(),"Ocra has no electric fungi")
	check(game.hazards.size()==2,"Runtime uses authored quartz and lava")
	var spike = game.hazards.filter(func(h): return h.kind==Hazard.QUARTZ)[0]
	check(game.world.quartz_supports.has(spike.support),"Quartz support receives gameplay resistance")
	game.pos = spike.origin+Vector2(0,.6)
	spike.step(game,0.)
	check(spike.phase==Hazard.Phase.WARNING,"One authored quartz can activate without a fixed row")
	for planet in ["Ocra","Ferrum","Abisso","Viridia"]:
		var other := Rush.new(planet,1,2,false,false,false,{"electric_caps":[[1.,2.],[2.,2.]]})
		check(other.fungi.caps.is_empty(),planet+" rejects imported caps")
	editor._switch_planet(Design.WORLDS.find("Nox"))
	editor._restore({"electric_caps":[]})
	var a := Vector2(6.5,-2.5)
	var b := a+Vector2.RIGHT
	editor.tool = editor.ELECTRIC_FUNGUS
	for at: Vector2 in [a,b]:
		editor._paint(Vector2i(at.floor()),true,at)
		editor._finish_stroke()
	check(editor.world.electric_caps.size()==2 and editor.canvas.hazard_links.size()==1,"Nox previews connection")
	var network := Rush.new("Nox",1,2,false,false,false,Design.build_patch(editor.base,editor.world))
	check(network.fungi.caps.size()==2 and network.fungi.links.size()==1,"Runtime uses authored network")
	editor.tool = editor.NO_HAZARD
	editor._paint(Vector2i(a.floor()),true,a)
	editor._finish_stroke()
	check(editor.world.electric_caps.size()==1 and editor.canvas.hazard_links.is_empty(),"Removing one cap breaks its circuit")
	editor._undo()
	check(editor.world.electric_caps.size()==2,"Undo restores the deleted cap")
	editor._switch_planet(Design.WORLDS.find("Ferrum"))
	check(editor.world.electric_caps.is_empty() and not editor.world.hazard_positions.is_empty(),"Generated Ferrum hazards remain editable")
	# Remove every original hazard through the same authoring state and verify
	# that an explicitly empty list survives construction of the runtime.
	editor.world.electric_caps.clear()
	editor.world.hazard_positions.clear()
	var empty_patch := Design.build_patch(editor.base,editor.world)
	check(not empty_patch.has("electric_caps") and empty_patch.has("hazards"),"Empty authored lists override original hazards")
	var ferrum := Rush.new("Ferrum",1,2,false,false,false,empty_patch)
	check(ferrum.hazards.is_empty() and ferrum.fungi.caps.is_empty(),"Deleted native hazards do not respawn from fixed data")
	for id in Visuals.model_ids():
		check(Visuals.texture(id)!=null,"Shared captured sprite exists: "+id)
	check(Visuals.texture("blue_diamond")!=null,"Shared item icon resolves")
	editor.queue_free()
	await process_frame
	print("MAP HAZARDS: %d failures"%failures)
	quit(int(failures>0))
