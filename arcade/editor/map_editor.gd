extends CanvasLayer
## Standalone arcade map editor. A playtest uses a copy of the unsaved draft.
signal launcher_requested
const Map = preload("res://arcade/burrow.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Canvas = preload("res://arcade/editor/map_canvas.gd")
const GAME = preload("res://arcade/ocra.tscn")
const LADDER := 20
const NO_LADDER := 21
const GEM := 22
const NO_GEM := 23
const GEM_GOLD := 24
const GEM_VIOLET := 25
const GEM_RED := 26
const GEM_GREEN := 27
const HEART := 28
const NO_ENEMY := 29
const BLOB_RED := 30
const BLOB_GREEN := 31
const BLOB_VIOLET := 32
const BLOB_CORAL := 33
const BLOB_EGG := 34
const BLOB_ELECTRIC := 35
const Rush = preload("res://arcade/rush.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const GEM_KINDS := {GEM:"blue",GEM_GOLD:"gold",GEM_VIOLET:"violet",GEM_RED:"red",GEM_GREEN:"green"}
const ENEMY_KINDS := {BLOB_RED:"red",BLOB_GREEN:"green",BLOB_VIOLET:"violet",BLOB_CORAL:"coral",BLOB_EGG:"egg",BLOB_ELECTRIC:"electric"}
const SECTIONS := [
	[[0,"Scava"],[1,"Roccia tenera"],[2,"Roccia dura"],[5,"Indistruttibile"],
	[6,"Compatta"],[7,"Breccia"],[8,"Radici"],[9,"Spore"],[3,"Vena blu"],
	[4,"Vena gialla"],[LADDER,"Scala"],[NO_LADDER,"Togli scala"]],
	[[GEM,"Diamante blu"],[GEM_GOLD,"Diamante giallo"],[GEM_VIOLET,"Diamante viola"],
	[GEM_RED,"Diamante rosso"],[GEM_GREEN,"Diamante verde"],[NO_GEM,"Togli diamante"]],
	[[BLOB_RED,"Blob Rosso"],[BLOB_GREEN,"Blob Verde"],[BLOB_VIOLET,"Blob Viola"],
	[BLOB_CORAL,"Blob Corallo"],[BLOB_EGG,"Blob Egg"],[BLOB_ELECTRIC,"Blob Elettrico"],[NO_ENEMY,"Togli nemico"]],
	[[HEART,"Sposta il cuore"]]
]
var section := 0
var section_picker := OptionButton.new()
var palette := GridContainer.new()
var respawn_toggle := CheckButton.new()
var zoom_slider := HSlider.new()
var zoom_label := Label.new()
var hand_button := Button.new()
var index := 1
var base
var world
var canvas := Canvas.new()
var root_ui := Control.new()
var planet_picker := OptionButton.new()
var status := Label.new()
var coordinates := Label.new()
var summary := Label.new()
var undo_button: Button
var redo_button: Button
var save_button: Button
var test_button: Button
var return_button: Button
var tools := ButtonGroup.new()
var tool := 0
var brush_radius := 0
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var stroke_before: Dictionary = {}
var saved: Dictionary = {}
var protected := {}
var drafts := {}
var trial_holder: Node
var test_layer: CanvasLayer

func _ready() -> void:
	layer = 80
	_build_ui()
	_load_planet(index)
	get_viewport().size_changed.connect(func(): canvas.queue_redraw())

func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34
	button.pressed.connect(on_press)
	return button

func _build_ui() -> void:
	add_child(root_ui)
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("10192b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,12)
	root_ui.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",8)
	column.add_child(bar)
	var title := Label.new()
	title.text = "EDITOR MAPPE"
	title.add_theme_font_size_override("font_size",22)
	bar.add_child(title)
	bar.add_child(_button("Launcher",_back_to_launcher))
	for name in Design.WORLDS:
		planet_picker.add_item(name)
	planet_picker.selected = index
	planet_picker.custom_minimum_size.x = 135
	planet_picker.item_selected.connect(_switch_planet)
	bar.add_child(planet_picker)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	undo_button = _button("↶ Annulla",_undo)
	redo_button = _button("↷ Ripristina",_redo)
	bar.add_child(undo_button)
	bar.add_child(redo_button)
	bar.add_child(_button("Inquadra mappa",func(): canvas.fit()))
	save_button = _button("Salva mappa",_save)
	save_button.add_theme_color_override("font_color",Color("9bf0d1"))
	bar.add_child(save_button)
	test_button = _button("▶ Prova livello",_play)
	test_button.add_theme_color_override("font_color",Color("ffe09c"))
	bar.add_child(test_button)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 270
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation",5)
	scroll.add_child(side)
	var brush_label := Label.new()
	brush_label.text = "PENNELLI"
	side.add_child(brush_label)
	for name in ["Terreno e scale","Diamanti sciolti","Nemici autoctoni","Ricompense"]:
		section_picker.add_item(name)
	section_picker.item_selected.connect(_select_section)
	side.add_child(section_picker)
	palette.columns = 2
	palette.add_theme_constant_override("h_separation",5)
	palette.add_theme_constant_override("v_separation",5)
	side.add_child(palette)
	respawn_toggle.text = "Fenditura rigenerante"
	respawn_toggle.button_pressed = true
	respawn_toggle.hide()
	side.add_child(respawn_toggle)
	_rebuild_palette()
	var radius_row := HBoxContainer.new()
	side.add_child(radius_row)
	var radius_label := Label.new()
	radius_label.text = "Pennello"
	radius_row.add_child(radius_label)
	var brush := OptionButton.new()
	for n in [1,3,5]:
		brush.add_item("%d × %d"%[n,n])
	brush.item_selected.connect(func(n: int): brush_radius=n; canvas.brush_radius=n; canvas.queue_redraw())
	radius_row.add_child(brush)
	var grid := CheckButton.new()
	grid.text = "Griglia"
	grid.button_pressed = true
	grid.toggled.connect(func(value): canvas.grid=value; canvas.queue_redraw())
	side.add_child(grid)
	var objects := CheckButton.new()
	objects.text = "Mostra oggetti e pericoli"
	objects.button_pressed = true
	objects.toggled.connect(func(value): canvas.show_objects=value; canvas.queue_redraw())
	side.add_child(objects)
	side.add_child(_button("Ripristina mappa generata",_reset_generated))
	var legend := Label.new()
	legend.text = "◆ Diamanti sciolti\n● Colorati · Blob / fenditura\n● Verde · creatura\n● Arancio / viola · pericolo\n▧ Giallo · celle protette"
	legend.add_theme_font_size_override("font_size",13)
	legend.modulate = Color("b9cadc")
	side.add_child(legend)
	var help := Label.new()
	help.text = "Clic e trascina: dipingi\nMano / Spazio + trascina: sposta\nMac: due dita sposta, pizzico zoom"
	help.add_theme_font_size_override("font_size",13)
	help.modulate = Color("88cbd9")
	side.add_child(help)
	var map_column := VBoxContainer.new()
	map_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(map_column)
	var zoom_bar := HBoxContainer.new()
	map_column.add_child(zoom_bar)
	hand_button.text = "Mano"
	hand_button.toggle_mode = true
	hand_button.custom_minimum_size = Vector2(76,34)
	hand_button.tooltip_text = "Trascina per spostare la mappa. Scorciatoia: Spazio + trascina."
	hand_button.toggled.connect(func(value): canvas.set_pan_mode(value))
	zoom_bar.add_child(hand_button)
	zoom_bar.add_child(_button("−",func(): canvas.zoom_at(canvas.size*.5,1./1.25)))
	zoom_slider.min_value = 2.
	zoom_slider.max_value = 240.
	zoom_slider.step = 1.
	zoom_slider.custom_minimum_size.x = 150
	zoom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_slider.value_changed.connect(func(value): canvas.zoom_at(canvas.size*.5,value/canvas.scale_px))
	zoom_bar.add_child(zoom_slider)
	zoom_bar.add_child(_button("+",func(): canvas.zoom_at(canvas.size*.5,1.25)))
	zoom_label.custom_minimum_size.x = 95
	zoom_bar.add_child(zoom_label)
	var detail_toggle := CheckButton.new()
	detail_toggle.text = "Sprite"
	detail_toggle.button_pressed = true
	detail_toggle.toggled.connect(func(value): canvas.detail=value; canvas.queue_redraw())
	zoom_bar.add_child(detail_toggle)
	canvas.zoom_changed.connect(func(value): zoom_slider.set_value_no_signal(value); zoom_label.text="%d px/m"%roundi(value))
	var map_panel := PanelContainer.new()
	map_panel.clip_contents = true
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_column.add_child(map_panel)
	map_panel.add_child(canvas)
	canvas.painted.connect(_paint)
	canvas.stroke_finished.connect(_finish_stroke)
	canvas.cursor_changed.connect(_cursor)
	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bottom.add_child(status)
	bottom.add_child(coordinates)
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(summary)

func _select_section(next: int) -> void:
	section = next
	hand_button.button_pressed = false
	section_picker.selected = next
	tool = SECTIONS[section][0][0]
	_rebuild_palette()
	_refresh()

func _tool_icon(id: int) -> String:
	if GEM_KINDS.has(id):
		var kind: String = GEM_KINDS[id]
		return "blue_diamond" if kind=="blue" else "blob_"+kind
	if id in [Map.CYAN,Map.GOLD]:
		return "blue_diamond" if id==Map.CYAN else "blob_gold"
	if ENEMY_KINDS.has(id):
		return "enemy:"+ENEMY_KINDS[id]
	match id:
		LADDER, NO_LADDER: return "ladder"
		HEART: return "arcade_heart"
		Map.CORE: return "bedrock"
		_: return ""

func _rebuild_palette() -> void:
	for child in palette.get_children():
		palette.remove_child(child)
		child.queue_free()
	palette.columns = 2 if section==0 else 1
	respawn_toggle.visible = section==2
	for entry: Array in SECTIONS[section]:
		var id: int = entry[0]
		var b := Button.new()
		b.text = entry[1]
		b.toggle_mode = true
		b.button_group = tools
		b.custom_minimum_size = Vector2(126,29)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = id==tool
		b.pressed.connect(func(): tool=id; hand_button.button_pressed=false; _refresh())
		if ENEMY_KINDS.has(id) and world!=null:
			b.disabled = world.practice_world or Blobs.PROFILES[Map.biome(world.planet)].weights.get(ENEMY_KINDS[id],0)<=0
		if id in [NO_ENEMY,HEART] and world!=null:
			b.disabled = world.practice_world
		var icon_key := _tool_icon(id)
		if not icon_key.is_empty():
			b.icon = Canvas.sprite(icon_key)
			b.add_theme_constant_override("icon_max_width",21)
		if GEM_KINDS.has(id):
			b.add_theme_color_override("font_color",Blobs.COLORS.get(GEM_KINDS[id],Color("f7c748") if id==GEM_GOLD else Color("83eaff")).lightened(.2))
		elif Canvas.COLORS.has(id) and id!=0:
			b.add_theme_color_override("font_color",Canvas.COLORS[id].lightened(.35))
		palette.add_child(b)

func _new_world():
	var name: String = Design.WORLDS[index]
	var planet := "Ocra" if name=="Cenere" else name
	return Map.new(Map.SEEDS[planet],planet,name=="Cenere",name=="Ocra")

func _switch_planet(next: int) -> void:
	# Keep every planet's unsaved draft in memory during the editing session.
	drafts[index] = {"patch":Design.build_patch(base,world),"undo":undo_stack.duplicate(true),"redo":redo_stack.duplicate(true)}
	_load_planet(next)

func _load_planet(next: int) -> void:
	index = next
	planet_picker.selected = next
	base = _new_world()
	saved = Design.read(base)
	world = _new_world()
	undo_stack.clear()
	redo_stack.clear()
	if drafts.has(index):
		Design.apply(world,drafts[index].patch)
		undo_stack.assign(drafts[index].undo)
		redo_stack.assign(drafts[index].redo)
	else:
		Design.apply(world,saved)
	_protect()
	canvas.world = world
	canvas.protected = protected
	_rebuild_palette()
	canvas.fit.call_deferred()
	status.text = "Mappa %s · %s"%[Design.WORLDS[index],"generata" if saved.is_empty() else "modifiche salvate caricate"]
	_refresh()

func _protect() -> void:
	protected.clear()
	for c: Vector2i in base.cells:
		var perimeter := (c.x==Map.PRACTICE_LEFT or c.x==Map.PRACTICE_RIGHT or c.y==-9) if base.practice_world else (c.x==Map.LEFT or c.x==Map.RIGHT-1 or c.y==Map.BOTTOM)
		if perimeter or base.cells[c]==Map.LANDING_PAD:
			protected[c] = true
	for x in range(floori(Map.SHAFT)-1,floori(Map.SHAFT)+2):
		for y in range(0,3):
			protected[Vector2i(x,y)] = true
	for y in range(-7,0):
		for x in [Map.SIDE_LADDER_X,floori(Map.SHAFT)]:
			var c := Vector2i(x,y)
			if base.fixed_ladder(c):
				protected[c] = true
	if base.practice_world:
		for c in Map.PRACTICE_DIG_CELLS+Map.PRACTICE_RUNG_CELLS:
			protected[c] = true
		for y in range(-4,-1):
			protected[Vector2i(3,y)] = true
		for p in [Map.PRACTICE_BLOB,Map.PRACTICE_BLUE,base.site.heart]:
			protected[Vector2i(p.floor())] = true

func _cursor(cell: Vector2i) -> void:
	if world==null:
		return
	coordinates.text = "X %+d m  /  Y %+d m%s"%[cell.x,cell.y,"  ·  Protetta" if protected.has(cell) else ""]

func _paint(cell: Vector2i, first: bool, point := Vector2.INF) -> void:
	if first:
		stroke_before = Design.build_patch(base,world)
	if tool>=GEM:
		if first:
			_paint_cell(cell,point if point.is_finite() else Vector2(cell)+Vector2(.5,.5))
		_refresh()
		return
	for dx in range(-brush_radius,brush_radius+1):
		for dy in range(-brush_radius,brush_radius+1):
			_paint_cell(cell+Vector2i(dx,dy))
	_refresh()

func _paint_cell(cell: Vector2i, point := Vector2.INF) -> void:
	if not Design.within(world,cell) or protected.has(cell):
		return
	if tool==LADDER:
		if world.ladder_cell(cell):
			world.ladders[cell] = true
		return
	if tool==NO_LADDER:
		world.ladders.erase(cell)
		return
	if GEM_KINDS.has(tool):
		_place_gem(point,GEM_KINDS[tool])
		return
	if tool==NO_GEM:
		_erase_gem(point)
		return
	if ENEMY_KINDS.has(tool):
		_place_enemy(cell,point,ENEMY_KINDS[tool])
		return
	if tool==NO_ENEMY:
		if not world.practice_world:
			_erase_enemy(point)
		return
	if tool==HEART:
		if world.practice_world:
			status.text = "Il cuore del tutorial resta nella sua posizione."
			return
		if not world.blocked(point,Rush.HEART_HALF):
			world.site.heart = point
			status.text = "Cuore spostato."
		else:
			status.text = "Il cuore richiede spazio libero."
		return
	if tool==0:
		world.cells.erase(cell)
	else:
		# Do not bury fixed actors or unique pickups when drawing new rock.
		if not world.cells.has(cell) and _fixed_object_at(cell):
			status.text = "Oggetto fisso in questa cella."
			return
		world.cells[cell] = tool
		world.ladders.erase(cell)
		_remove_gems(cell)
		world.liquid.water.erase(cell)
		world.liquid.kinds.erase(cell)

func _fixed_object_at(c: Vector2i) -> bool:
	var tile := Rect2(Vector2(c),Vector2.ONE)
	var heart: Vector2 = world.site.heart
	if tile.intersects(Rect2(heart-Rush.HEART_HALF,Rush.HEART_HALF*2.)):
		return true
	for nest in world.site.nests:
		var half: Vector2 = Blobs.HALF[nest.kind]
		if tile.intersects(Rect2(nest.p-half,half*2.)) or Vector2i(nest.hole.floor())==c:
			return true
	return false

func _place_gem(point: Vector2, kind: String) -> void:
	if world.blocked(point,Rush.GEM_HALF):
		status.text = "Il diamante deve stare in uno spazio libero."
		return
	for p: Vector2 in world.site.diamonds:
		if p.distance_to(point)<.3:
			return
	for gem in world.site.colored_diamonds:
		if gem.p.distance_to(point)<.3:
			return
	if kind=="blue":
		world.site.diamonds.append(point)
	else:
		world.site.colored_diamonds.append({"p":point,"kind":kind})
	status.text = "Diamante sciolto posizionato."

func _erase_gem(point: Vector2) -> void:
	var nearest := .65
	var found := -1
	var colored := false
	for i in world.site.diamonds.size():
		var distance: float = point.distance_to(world.site.diamonds[i])
		if distance<nearest:
			nearest = distance
			found = i
	for i in world.site.colored_diamonds.size():
		var distance: float = point.distance_to(world.site.colored_diamonds[i].p)
		if distance<nearest:
			nearest = distance
			found = i
			colored = true
	if found>=0:
		if colored:
			world.site.colored_diamonds.remove_at(found)
		else:
			world.site.diamonds.remove_at(found)

func _place_enemy(cell: Vector2i, point: Vector2, kind: String) -> void:
	if world.practice_world or Blobs.PROFILES[Map.biome(world.planet)].weights.get(kind,0)<=0:
		status.text = "Specie non presente su questo pianeta."
		return
	var half: Vector2 = Blobs.HALF[kind]
	var at := point
	if kind!="violet":
		at = Vector2(clampf(point.x,cell.x+half.x,cell.x+1.-half.x),cell.y+half.y)
		if not world.cells.has(cell+Vector2i(0,-1)) or world.wet(at):
			status.text = "Il Blob terrestre richiede un pavimento asciutto."
			return
	if world.blocked(at,half):
		status.text = "Spazio insufficiente per il Blob. Scava prima una cavità."
		return
	for nest in world.site.nests:
		if nest.p.distance_to(at)<1.:
			status.text = "C'è già un nemico in questo punto."
			return
	world.site.nests.append({"kind":kind,"p":at,"hole":at,"respawn":respawn_toggle.button_pressed})
	status.text = "Blob e fenditura posizionati." if respawn_toggle.button_pressed else "Blob singolo posizionato."

func _erase_enemy(point: Vector2) -> void:
	var nearest := 1.
	var found := -1
	for i in world.site.nests.size():
		var nest: Dictionary = world.site.nests[i]
		var distance := minf(point.distance_to(nest.p),point.distance_to(nest.hole))
		if distance<nearest:
			nearest = distance
			found = i
	if found>=0:
		world.site.nests.remove_at(found)

func _remove_gems(c: Vector2i) -> void:
	for i in range(world.site.diamonds.size()-1,-1,-1):
		if Vector2i(world.site.diamonds[i].floor())==c:
			world.site.diamonds.remove_at(i)
	for i in range(world.site.colored_diamonds.size()-1,-1,-1):
		if Vector2i(world.site.colored_diamonds[i].p.floor())==c:
			world.site.colored_diamonds.remove_at(i)

func _finish_stroke() -> void:
	if not stroke_before.is_empty() and stroke_before!=Design.build_patch(base,world):
		undo_stack.append(stroke_before)
		redo_stack.clear()
		if undo_stack.size()>120:
			undo_stack.pop_front()
	stroke_before = {}
	_refresh()

func _restore(patch: Dictionary) -> void:
	world = _new_world()
	Design.apply(world,patch)
	canvas.world = world
	_refresh()

func _undo() -> void:
	if undo_stack.is_empty():
		return
	redo_stack.append(Design.build_patch(base,world))
	_restore(undo_stack.pop_back())

func _redo() -> void:
	if redo_stack.is_empty():
		return
	undo_stack.append(Design.build_patch(base,world))
	_restore(redo_stack.pop_back())

func _reset_generated() -> void:
	undo_stack.append(Design.build_patch(base,world))
	redo_stack.clear()
	_restore({})
	status.text = "Mappa generata ripristinata nella bozza."

func _refresh() -> void:
	if world==null:
		return
	canvas.brush_icon = _tool_icon(tool) if tool>=LADDER else ""
	canvas.brush_radius = 0 if tool>=GEM else brush_radius
	canvas.queue_redraw()
	undo_button.disabled = undo_stack.is_empty()
	redo_button.disabled = redo_stack.is_empty()
	var patch := Design.build_patch(base,world)
	var changed: bool = patch!=saved and not (saved.is_empty() and not Design.has_changes(patch))
	save_button.text = "Salva mappa •" if changed else "Salva mappa"
	var blue: int = world.site.diamonds.size()
	for material in world.cells.values():
		if material==Map.CYAN:
			blue += Map.Gems.TIERS.blue.pieces
	var goal := 8 if world.practice_world else (50 if world.expedition_world else 0)
	summary.text = "%s  ·  %d celle modificate  ·  %d diamanti blu potenziali  ·  %d scale  ·  %d nemici%s"%[Design.WORLDS[index],patch.terrain.size(),blue,world.ladders.size(),world.site.nests.size()+(1 if world.practice_world else 0),"  ⚠ Obiettivo: %d blu"%goal if goal>0 and blue<goal else ""]
	summary.modulate = Color("ffb682") if goal>0 and blue<goal else Color("8baabf")

func _save() -> void:
	var patch := Design.build_patch(base,world)
	var result := Design.save(base,patch)
	if result==OK:
		saved = patch
		status.text = "Salvata · "+Design.path_for(base)
	else:
		status.text = "Salvataggio non riuscito · "+error_string(result)
	_refresh()

func _play() -> void:
	if trial_holder!=null:
		return
	trial_holder = Node.new()
	add_child(trial_holder)
	var game = GAME.instantiate()
	var name: String = Design.WORLDS[index]
	game.destination = "Ocra" if name=="Cenere" else name
	game.training_requested = name=="Cenere"
	game.expedition_requested = name=="Ocra"
	game.map_preview = true
	game.map_patch = Design.build_patch(base,world)
	root_ui.hide()
	trial_holder.add_child(game)
	test_layer = CanvasLayer.new()
	test_layer.layer = 90
	add_child(test_layer)
	return_button = _button("← Torna all’editor",_end_trial)
	return_button.position = Vector2(12,86)
	test_layer.add_child(return_button)

func _end_trial() -> void:
	if trial_holder!=null:
		for game in trial_holder.get_children():
			game.input_disabled = true
		trial_holder.queue_free()
		trial_holder = null
	if test_layer!=null:
		test_layer.queue_free()
		test_layer = null
	root_ui.show()
	status.text = "Prova terminata. La bozza è ancora aperta."

func _back_to_launcher() -> void:
	if not launcher_requested.get_connections().is_empty():
		launcher_requested.emit()
		return
	var changed := Design.build_patch(base,world)
	var dirty: bool = changed!=saved and not (saved.is_empty() and not Design.has_changes(changed))
	for key in drafts:
		if key!=index:
			var draft: Dictionary = drafts[key].patch
			# Keep the editor open when a planet has an unsaved draft.
			var path: String = Design.DIRECTORY+"/"+Design.WORLDS[key].to_lower()+".json"
			var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
			if draft!=on_disk and not (on_disk=={} and not Design.has_changes(draft)):
				dirty = true
	if dirty:
		var dialog := ConfirmationDialog.new()
		dialog.title = "Modifiche non salvate"
		dialog.dialog_text = "Uscire dall’editor e abbandonare le bozze non salvate?"
		dialog.confirmed.connect(func(): get_tree().change_scene_to_file("res://arcade/editor/launcher.tscn"))
		root_ui.add_child(dialog)
		dialog.popup_centered()
	else:
		get_tree().change_scene_to_file("res://arcade/editor/launcher.tscn")

func _input(event: InputEvent) -> void:
	if trial_holder!=null:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.ctrl_pressed or event.meta_pressed):
		match event.keycode:
			KEY_Z:
				if event.shift_pressed:
					_redo()
				else:
					_undo()
			KEY_Y: _redo()
			KEY_S: _save()
			_: return
		get_viewport().set_input_as_handled()
