extends SceneTree

const Design = preload("res://arcade/editor/map_design.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = preload("res://arcade/editor/map_editor.tscn").instantiate()
	var folder := "res://reports/lighting-test-%d/"%Time.get_ticks_usec()
	editor.draft_directory = folder+"draft"
	editor.published_directory = folder+"published"
	root.add_child(editor)
	current_scene = editor
	await process_frame
	check(not Design.has_changes(editor.saved) and editor.world.darkness==0,"Mappa senza impostazioni di luce")
	editor._select_section(7)
	check(not editor._section_entries().any(func(row): return row[0] in [editor.CRYSTAL,editor.MIMIC]),"Ambiente senza flora e imitatori")
	editor._select_section(4)
	check(editor._section_entries().has([editor.MIMIC,"Falsoquarzo · Ombra"]),"Imitatore tra i pericoli")
	editor._select_section(8)
	check(editor.tool==editor.CRYSTAL and editor.section_picker.get_item_text(8)=="Flora autoctona","Pennello flora")
	editor.darkness.drag_started.emit()
	editor.darkness.value = 25
	editor.darkness.value = 95
	editor.darkness.drag_ended.emit(true)
	editor._undo()
	check(editor.world.darkness==0 and editor.darkness.value==0,"Annulla regolazione")
	editor._redo()
	check(editor.world.darkness==95,"Ripristina regolazione")
	for x in [-12,-11,-10,-3,-2,-1]:
		editor.tool = editor.MIMIC if x==-2 else editor.CRYSTAL
		editor._paint(Vector2i(x,2),true)
		editor._finish_stroke()
	check(editor.world.crystals.size()==6,"Sei cristalli")
	editor.tool = editor.ERASE_CRYSTAL
	editor._paint(Vector2i(-2,2),true)
	editor._finish_stroke()
	check(editor.world.crystals.size()==6,"Togli flora rispetta il Falsoquarzo")
	editor.tool = editor.NO_HAZARD
	editor._paint(Vector2i(-2,2),true)
	editor._finish_stroke()
	check(editor.world.crystals.size()==5,"Togli pericolo rimuove il Falsoquarzo")
	editor._undo()
	check(editor.world.crystals.get(Vector2i(-2,2))==Design.MIMIC,"Ripristino Falsoquarzo")
	editor._save()
	editor._load_planet(1)
	check(editor.world.crystals.size()==6 and editor.world.darkness==95,"Rilettura bozza")
	editor._push()
	var official = editor._new_world()
	Design.apply(official,Design.read(official,editor.published_directory))
	check(official.darkness==95 and official.crystals==editor.world.crystals,"Pubblicazione")
	editor._switch_planet(3)
	check(editor.world.darkness==0 and editor.world.crystals.is_empty(),"Impostazioni distinte per pianeta")
	editor.darkness.value = 100
	editor._play()
	var game = editor.trial_holder.get_child(0)
	check(game.hud.uses_torch() and game.hud.torch.sources.is_empty(),"Buio totale senza cristalli")
	editor._end_trial()
	await process_frame
	editor._switch_planet(1)
	editor._play()
	game = editor.trial_holder.get_child(0)
	check(game.hud.torch.sources.size()==6 and game.hud.torch.mimics.size()==1,"Prova oltre quattro luci")
	var s = game.s
	s.pos = Vector2(-6,2.3)
	s.levels.sonar = 2
	game.hud.torch.lit = false
	game.hud.torch.sync(s,s.pos,.1)
	check(not s.set_sonar_target(Design.MIMIC),"Imitatore ancora mimetizzato")
	game.hud.torch.lit = true
	game.hud.torch.sync(s,s.pos,.1,Vector2(-1.5,2.3))
	check(s.set_sonar_target(Design.MIMIC) and s.signals().size()==1,"Scoperta del Falsoquarzo alla luce diretta")
	s.pos = Vector2(-10,2.3)
	game.hud.torch.sync(s,s.pos,.1)
	check(s.set_sonar_target(Design.CRYSTAL) and s.signals().size()==3,"Flora scoperta al ritiro e tre segnali")
	check(not game.hud.torch.trial and not game.hud._planet_task_list().is_empty(),"Obiettivo Ocra conservato")
	editor._end_trial()
	await process_frame
	editor.darkness.value = 0
	editor._play()
	game = editor.trial_holder.get_child(0)
	check(not game.hud.uses_torch() and game.hud.torch.sources.size()==6,"Cristalli senza alterare la mira diurna")
	editor._end_trial()
	await process_frame
	editor.queue_free()
	await create_timer(0.35).timeout
	print("Luci editor · errori ",failures)
	quit(int(failures>0))
