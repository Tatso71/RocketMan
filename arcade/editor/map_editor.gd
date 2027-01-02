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
const ELECTRIC_FUNGUS := 36
const LAVA := 37
const QUARTZ := 38
const SPIKE := 39
const SPORE_FUNGUS := 40
const NO_HAZARD := 41
const FISSURE := 42
const NO_FISSURE := 43
const BLOB_THIEF := 44
const NO_LAVA := 45
const BUD := 47
const CRYSTAL := 46
const ERASE_CRYSTAL := 48
var weather_row := HBoxContainer.new()
var weather_label := Label.new()
var interval := SpinBox.new()
var darkness := HSlider.new()
var darkness_label := Label.new()
var dragging_darkness := false
const NO_CREATURE := 59
const CREATURE_BASE := 60
const NO_GADGET := 49
const GADGET_BASE := 50
const Lapilli = preload("res://arcade/lapilli.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Fungi = preload("res://arcade/electric_fungi.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
const AGAVE := 70
const SCORPION := 71
const CACTUS := 72
const MOTH := 75
const SEEDLING := 74
const LIANA := 73
const VENT := 76
const RUMBLE := 79
var vent_panel := VBoxContainer.new()
var vent_times: Array[SpinBox] = []
const REMOVE_PACK := 80
const BAT := 85
const BAT_SMALL := 86
var hearing := SpinBox.new()
var bat_wings := SpinBox.new()
const BAT_COUNTS := {BAT_SMALL:Hazard.Colony.SMALL,BAT:Hazard.Colony.COUNT}
const MIOPIA := 91
const SAND := 92
const NO_SAND := 93
const EDIT_SAND := 94
const SAND_TOOLS := [SAND,EDIT_SAND,NO_SAND]
var sand_label := Label.new()
var loading_sand := false
var sand_panel := VBoxContainer.new()
var sand_direction := OptionButton.new()
var sand_width := SpinBox.new()
var sand_reach := SpinBox.new()
const Wetland = Design.Wetland
const FLEA := 66
var flea_color := OptionButton.new()
const FROG := 97
const DRIP := 98
const NO_DRIP := 99
const PLANTS_SECTION := 10
const GRASS_SECTION := 11
var plant_size := SpinBox.new()
const REEDS := 100
const GEODE := 124 # 100–123 reserved for local decorations.
const SILK_EGG := 135
const NO_SILK_EGG := 136
const WEB := 133
const NO_WEB := 134
const JELLY := 131
const LAPILLI := 132
const BOMBER := 127
const PLATE_A := 128
const PLATE_B := 129
const ERASE_PLATE := 130
const PLATE_TOOLS := [PLATE_A,PLATE_B,ERASE_PLATE]
const GRASS := GEODE+1
const NO_GRASS := GRASS+1
const BLOOM_SMALL := 67
const BLOOM_MEDIUM := 68
const BLOOM_LARGE := 69
const BEETLE := 96
const WORM := 95
const ENCOUNTER_TOOLS := {GEODE:Hazard.Geode.NAME,BOMBER:Hazard.Bomber.NAME,JELLY:Hazard.Jelly.NAME,LAPILLI:Lapilli.NAME,FLEA:Hazard.Flea.NAME,FROG:Hazard.Frog.NAME,BLOOM_SMALL:Hazard.Bloom.SMALL,BLOOM_MEDIUM:Hazard.Bloom.MEDIUM,BLOOM_LARGE:Hazard.Bloom.LARGE,BEETLE:Hazard.Beetle.NAME,WORM:Hazard.Worm.NAME,MIOPIA:Hazard.Spore.NAME,90:Hazard.Armadillo.NAME,87:Hazard.Welder.STRAIGHT,88:Hazard.Welder.DOUBLE,89:Hazard.Welder.HEAVY,
	BAT_SMALL:Hazard.BAT,BAT:Hazard.BAT,RUMBLE:Hazard.RUMBLE,MOTH:Hazard.MOTH,SEEDLING:Hazard.SEED,LIANA:Hazard.LIANA,AGAVE:Hazard.AGAVE,SCORPION:Hazard.SCORPION,CACTUS:Hazard.CACTUS,
	LAVA:Hazard.LAVA,QUARTZ:Hazard.QUARTZ,SPIKE:Hazard.SPIKE,SPORE_FUNGUS:Hazard.FUNGUS}
const Rush = preload("res://arcade/rush.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const GEM_KINDS := {GEM:"blue",GEM_GREEN:"green",GEM_RED:"red",GEM_VIOLET:"violet",GEM_GOLD:"gold"}
const BLOB_KINDS := {BLOB_RED:"red",BLOB_GREEN:"green",BLOB_VIOLET:"violet",BLOB_CORAL:"coral",BLOB_EGG:"egg",BLOB_ELECTRIC:"electric",BLOB_THIEF:"thief"}
const STEEL_TOOLS := [[Map.Steel.PLATE,"Piastra"],[Map.Steel.GRILLE,"Griglia"],
	[Map.Steel.PIPE_2,"Condotto 2×1"],[Map.Steel.PIPE_3,"Condotto 3×1"]]
const SECTIONS := [
	[[0,"Scava"],[1,"Roccia tenera"],[2,"Roccia dura"],[5,"Indistruttibile"],
	[6,"Compatta"],[7,"Breccia"],[8,"Radici"],[9,"Spore"],[3,"Vena blu"],
	[Map.GREEN,"Vena verde"],[LADDER,"Scala"],[NO_LADDER,"Togli scala"]],
	[],
	[[BLOB_RED,"Blob Rosso"],[BLOB_GREEN,"Blob Verde"],[BLOB_VIOLET,"Blob Viola"],
	[BLOB_CORAL,"Blob Corallo"],[BLOB_EGG,"Blob Egg"],[BLOB_ELECTRIC,"Blob Elettrico"],[BLOB_THIEF,"Blob Ladro"],[NO_ENEMY,"Togli Blob"],[FISSURE,"Fenditura"],[NO_FISSURE,"Togli fenditura"]],
	[[HEART,"Sposta il cuore"]],
	[[QUARTZ,Hazard.QUARTZ_NAME],
	[SPIKE,"Spuntoni di fondale"],[SPORE_FUNGUS,"Fungo a soffietto"],[NO_HAZARD,"Togli pericolo"]]
]
const Fluids = preload("res://arcade/editor/liquid_brush.gd")
var liquid_kind := 0
var volume_row := HBoxContainer.new()
var volumes := ButtonGroup.new()
var liquid_volume := 1.0
var simulate_button: Button
var fill_button: Button
var simulating := false
const ENVIRONMENT_TOOLS := [[LAVA,"Cascata di lava"],[NO_LAVA,"Togli lava"]]
const FLORA_TOOLS := [[CRYSTAL,"Cristallo timido"],[ERASE_CRYSTAL,"Togli flora"]]
var section := 0
var section_picker := OptionButton.new()
var palette := GridContainer.new()
var steel_bar := VBoxContainer.new()
var steel_palette := GridContainer.new()
var radius_row := HBoxContainer.new()
var snap_button := Button.new()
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
var alignment := Label.new()
var undo_button: Button
var redo_button: Button
var save_button: Button
var test_button: Button
var push_button: Button
var pull_button: Button
var return_button: Button
var tools := ButtonGroup.new()
var tool := 0
var brush_radius := 0
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var stroke_before: Dictionary = {}
var saved: Dictionary = {}
var published: Dictionary = {}
var draft_directory := Design.DRAFT_DIRECTORY
var published_directory := Design.DIRECTORY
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
	_style_button(button)
	return button

func _style_button(button: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(7)
		style.bg_color = Color("20334b")
		if state=="pressed" or state=="hover_pressed":
			style.bg_color = Color("257b7b")
		elif state=="hover":
			style.bg_color = Color("334b64")
		elif state=="disabled":
			style.bg_color = Color("172232")
		elif state=="focus":
			style.draw_center = false
			style.set_border_width_all(1)
			style.border_color = Color("82fff0")
		style.content_margin_left = 5.
		style.content_margin_right = 5.
		style.content_margin_top = 3.
		style.content_margin_bottom = 3.
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_pressed_color",Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color",Color.WHITE)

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
	bar.add_child(_button("Grafica",_visual_library))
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
	save_button = _button("Salva",_save)
	save_button.add_theme_color_override("font_color",Color("9bf0d1"))
	bar.add_child(save_button)
	test_button = _button("▶ Prova",_play)
	test_button.add_theme_color_override("font_color",Color("ffe09c"))
	bar.add_child(test_button)
	push_button = _button("↑ Push al gioco",_push)
	bar.add_child(push_button)
	pull_button = _button("↓ Pull dal gioco",_pull)
	bar.add_child(pull_button)
	alignment.add_theme_font_size_override("font_size",16)
	column.add_child(alignment)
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
	for name in ["Terreno e scale","Diamanti sciolti","Pericoli generici","Ricompense","Pericoli autoctoni","Creature amiche","Gadgets","Elementi ambientali","Flora autoctona","Pacchetti di figurine","Piante","Erba"]:
		section_picker.add_item(name)
	section_picker.item_selected.connect(_select_section)
	side.add_child(section_picker)
	darkness_label.add_theme_font_size_override("font_size",14)
	side.add_child(darkness_label)
	darkness.min_value = 0
	darkness.max_value = 100
	darkness.step = 1
	darkness.custom_minimum_size.y = 24
	darkness.tooltip_text = "0% luce normale · 95% come Ombra · 100% nessuna luce ambientale"
	darkness.drag_started.connect(func():
		dragging_darkness = true
		if stroke_before.is_empty():
			stroke_before = Design.build_patch(base,world))
	darkness.drag_ended.connect(func(_changed):
		dragging_darkness = false
		_finish_stroke())
	darkness.value_changed.connect(_change_darkness)
	side.add_child(darkness)
	side.add_child(weather_row)
	weather_label.add_theme_font_size_override("font_size",13)
	weather_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weather_row.add_child(weather_label)
	interval.max_value = Map.MAX_INTERVAL
	interval.step = .1
	interval.suffix = "s"
	interval.custom_minimum_size.x = 86
	interval.value_changed.connect(_change_interval)
	weather_row.add_child(interval)
	var reset_weather := _button("↺",func(): interval.value = base.event_interval)
	reset_weather.tooltip_text = "Ripristina l’intervallo originale"
	weather_row.add_child(reset_weather)
	palette.columns = 2
	palette.add_theme_constant_override("h_separation",5)
	palette.add_theme_constant_override("v_separation",5)
	plant_size.min_value = Wetland.MIN_SCALE*100.
	plant_size.max_value = 100
	plant_size.value = 100
	plant_size.tooltip_text = "Dimensione della prossima pianta rispetto alla sua taglia naturale."
	plant_size.prefix = "Scala"
	plant_size.suffix = "%"
	plant_size.value_changed.connect(func(value):
		canvas.plant_factor = value*.01
		canvas.queue_redraw())
	side.add_child(plant_size)
	side.add_child(flea_color)
	for i in Hazard.Flea.LABELS.size():
		flea_color.add_item("Macchie · "+Hazard.Flea.LABELS[i])
	flea_color.tooltip_text = "Nere senza premio. Ogni altro colore garantisce un diamante corrispondente."
	side.add_child(hearing)
	hearing.min_value = 1
	hearing.max_value = Hazard.Worm.MAX_HEARING
	hearing.value = Hazard.Worm.HEARING
	hearing.prefix = "Udito"
	hearing.suffix = "m"
	hearing.tooltip_text = "Clicca un verme per modificarlo. Il raggio segue la testa durante la caccia."
	hearing.value_changed.connect(_hearing_changed)
	side.add_child(bat_wings)
	bat_wings.prefix = "Ali di pipistrello"
	bat_wings.min_value = 0
	bat_wings.max_value = 2
	bat_wings.value = 2
	bat_wings.update_on_text_changed = true
	bat_wings.tooltip_text = "Ali totali della colonia. Una per vittima della bomba, fino a esaurimento."
	side.add_child(sand_label)
	sand_label.add_theme_font_size_override("font_size",14)
	sand_label.modulate = Color("ffcd69")
	for label in Design.Jet.LABELS:
		sand_direction.add_item(label)
	sand_panel.add_child(sand_direction)
	sand_direction.item_selected.connect(_sand_changed)
	for field in [sand_width,sand_reach]:
		field.prefix = "Larghezza" if field==sand_width else "Portata"
		field.suffix = "m"
		field.min_value = 1
		field.max_value = Design.Jet.MAX_WIDTH if field==sand_width else Design.Jet.MAX_LENGTH
		field.value = 2 if field==sand_width else 10
		field.value_changed.connect(_sand_changed)
		sand_panel.add_child(field)
	side.add_child(vent_panel)
	for i in 3:
		var row:=HBoxContainer.new()
		var label:=Label.new()
		label.text=["Getto","Pausa","Ritardo iniziale"][i]
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var seconds:=SpinBox.new()
		seconds.min_value=0. if i==2 else .1
		seconds.max_value=60.
		seconds.step=.1
		seconds.value=[1.7,2.9,0.][i]
		seconds.suffix="s"
		seconds.update_on_text_changed=true
		vent_times.append(seconds)
		row.add_child(seconds)
		vent_panel.add_child(row)
	side.add_child(palette)
	side.add_child(sand_panel)
	side.add_child(steel_bar)
	var steel_label := Label.new()
	steel_label.text = "Acciaio indistruttibile"
	steel_label.add_theme_font_size_override("font_size",14)
	steel_bar.add_child(steel_label)
	steel_palette.columns = 2
	steel_palette.add_theme_constant_override("h_separation",5)
	steel_palette.add_theme_constant_override("v_separation",5)
	steel_bar.add_child(steel_palette)
	side.add_child(volume_row)
	for percent in [25,50,75,100]:
		var button := _button("%d%%"%percent,func():
			liquid_volume=percent/100.
			_refresh())
		button.toggle_mode=true
		button.button_group=volumes
		button.button_pressed=percent==100
		button.tooltip_text="Volume per cella. Riempi cavità lo applica solo alla fila superiore."
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		volume_row.add_child(button)
	simulate_button=_button("▶ Simula liquidi",_simulate_liquids)
	simulate_button.tooltip_text="Simula fino a 3 secondi di gioco. Annulla ripristina la disposizione precedente."
	side.add_child(simulate_button)
	snap_button.text = "SNAP · centro cella"
	snap_button.toggle_mode = true
	snap_button.tooltip_text = "Aggancia i diamanti al centro. Shift lo attiva temporaneamente."
	snap_button.toggled.connect(func(value): canvas.snap_gems=value; canvas.queue_redraw())
	_style_button(snap_button)
	side.add_child(snap_button)
	_rebuild_palette()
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
	_style_button(grid)
	grid.toggled.connect(func(value): canvas.grid=value; canvas.queue_redraw())
	side.add_child(grid)
	var objects := CheckButton.new()
	objects.text = "Mostra oggetti e pericoli"
	objects.button_pressed = true
	_style_button(objects)
	objects.toggled.connect(func(value): canvas.show_objects=value; canvas.queue_redraw())
	side.add_child(objects)
	var map_column := VBoxContainer.new()
	map_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(map_column)
	var zoom_bar := HBoxContainer.new()
	map_column.add_child(zoom_bar)
	hand_button.text = "Mano"
	hand_button.toggle_mode = true
	_style_button(hand_button)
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
	_style_button(detail_toggle)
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

func _change_interval(value: float) -> void:
	if not weather_row.visible or is_equal_approx(world.event_interval,value):
		return
	stroke_before = Design.build_patch(base,world)
	world.event_interval = value
	_finish_stroke()

func _show_weather() -> void:
	weather_row.visible = Map.WEATHER.has(world.planet)
	if not weather_row.visible:
		return
	var spec: Dictionary = Map.WEATHER[world.planet]
	weather_label.text = spec.label+" ogni"
	interval.tooltip_text = "Secondi tra gli inizi di due serie di sei fulmini" if world.planet=="Fulmen" else "Secondi tra gli inizi di due eventi"
	interval.set_block_signals(true)
	interval.min_value = spec.minimum
	interval.value = world.event_interval
	interval.set_block_signals(false)

func _change_darkness(value: float) -> void:
	if world==null or world.darkness==int(value):
		return
	if stroke_before.is_empty():
		stroke_before = Design.build_patch(base,world)
	world.darkness = int(value)
	_show_darkness()
	if not dragging_darkness:
		_finish_stroke()

func _show_darkness() -> void:
	darkness.set_value_no_signal(world.darkness)
	darkness_label.text = "Buio %d%%  ·  Luce residua %d%%"%[world.darkness,100-world.darkness]
	canvas.queue_redraw()

func _select_section(next: int) -> void:
	section = next
	hand_button.button_pressed = false
	section_picker.selected = next
	tool = _section_entries()[0][0]
	_rebuild_palette()
	_refresh()

func _sand_settings() -> Vector3i:
	return Vector3i(sand_direction.selected,int(sand_reach.value),int(sand_width.value))

func _select_sand(cell: Vector2i) -> void:
	canvas.sand_selected = cell if world.sand_jets.has(cell) else Canvas.NO_SELECTION
	if canvas.sand_selected==Canvas.NO_SELECTION:
		return
	var settings: Vector3i = world.sand_jets[cell]
	loading_sand = true
	sand_direction.select(settings.x)
	sand_reach.value = settings.y
	sand_width.value = settings.z
	loading_sand = false

func _sand_changed(_value: float) -> void:
	if loading_sand:
		return
	canvas.sand_preview = _sand_settings()
	canvas.queue_redraw()
	var cell: Vector2i = canvas.sand_selected
	if tool!=EDIT_SAND or not world.sand_jets.has(cell) or world.sand_jets[cell]==canvas.sand_preview:
		return
	if not Design.Jet.new(cell,canvas.sand_preview).valid(world):
		status.text = "Il getto uscirebbe dalla mappa. Riduci la portata o la larghezza."
		_select_sand(cell)
		return
	stroke_before = Design.build_patch(base,world)
	world.sand_jets[cell] = canvas.sand_preview
	_finish_stroke()
	status.text = "Fessura aggiornata · %s · portata %d m · larghezza %d m"%[sand_direction.text,sand_reach.value,sand_width.value]

func _sand_at(cell: Vector2i, point: Vector2) -> Vector2i:
	if world.sand_jets.has(cell):
		return cell
	var at := point if point.is_finite() else Vector2(cell)+Vector2(.5,.5)
	for anchor in world.sand_jets:
		var jet := Design.Jet.new(anchor,world.sand_jets[anchor])
		if jet.area.has_point(at):
			jet.trace(world.cells)
			for i in ceili(jet.width+jet.offset):
				if jet.strip(i).has_point(at):
					return anchor
	return Canvas.NO_SELECTION

func _tool_icon(id: int) -> String:
	if id==GRASS:
		return Wetland.GRASS
	if id==NO_GRASS:
		return ""
	if id==DRIP:
		return Wetland.DRIP
	if id==NO_DRIP:
		return ""
	if id>=REEDS and id<REEDS+Wetland.species(world).size():
		return Wetland.species(world)[id-REEDS]
	if id in [WEB,NO_WEB,SILK_EGG,NO_SILK_EGG] or id in SAND_TOOLS or id in PLATE_TOOLS:
		return ""
	if id>=Fluids.ERASE:
		return ""
	if id in range(VENT,VENT+3):
		return "vent:"+str(id-VENT)
	if ENCOUNTER_TOOLS.has(id):
		return "hazard:"+ENCOUNTER_TOOLS[id]
	if id==BUD:
		return Visuals.BUD
	if id==CRYSTAL:
		return Design.CRYSTAL
	if id>=REMOVE_PACK:
		return "" if id==REMOVE_PACK else Rush.pack_icon(id-REMOVE_PACK)
	if id>=CREATURE_BASE:
		return "pet:"+str(Rush.NAMES.keys()[id-CREATURE_BASE])
	if id>=GADGET_BASE and id<NO_CREATURE:
		return Rush.Belt.pickup_icon(_gadgets()[id-GADGET_BASE])
	if GEM_KINDS.has(id):
		var kind: String = GEM_KINDS[id]
		return "blue_diamond" if kind=="blue" else "blob_"+kind
	if Map.ORES.has(id):
		return "blue_diamond" if id==Map.CYAN else "blob_"+Map.ORES[id]
	if BLOB_KINDS.has(id):
		return "enemy:"+BLOB_KINDS[id]
	if id==FISSURE:
		return "blob_fissure"
	if id==ELECTRIC_FUNGUS:
		return Visuals.ELECTRIC_FUNGUS
	match id:
		LADDER, NO_LADDER: return "ladder"
		HEART: return "arcade_heart"
		Map.CORE: return "bedrock"
		_: return ""

func _gadgets() -> Array:
	return Rush.Belt.RECIPES.keys()

func _section_entries() -> Array:
	if section==0:
		return SECTIONS[0]+STEEL_TOOLS
	if section==4 and world!=null and world.planet=="Duna":
		return [[SAND,"Crea"],[EDIT_SAND,"Modifica"],[NO_SAND,"Cancella"],[WORM,Hazard.Worm.NAME],[BEETLE,Hazard.Beetle.NAME],
			[BLOOM_SMALL,Hazard.Bloom.SMALL],[BLOOM_MEDIUM,Hazard.Bloom.MEDIUM],[BLOOM_LARGE,Hazard.Bloom.LARGE],[FROG,Hazard.Frog.NAME],[FLEA,Hazard.Flea.NAME],[NO_HAZARD,"Togli pericolo"]]
	if section==4 and world!=null and (world.expedition_world or world.planet in ["Ferrum","Viridia","Fulmen","Vulcania","Concordia"]):
		if world.planet=="Concordia":
			return [[WEB,"Tela trappola"],[NO_WEB,"Togli tela"],[SILK_EGG,"Bozzolo bianco"],[NO_SILK_EGG,"Togli bozzolo"]]
		var rows: Array=[]
		for id in ENCOUNTER_TOOLS:
			var kind: String=ENCOUNTER_TOOLS[id]
			if kind!=Hazard.LAVA and Design.native_allowed(world,kind):
				var label: String = Hazard.DISPLAY_NAMES.get(kind,kind)
				if BAT_COUNTS.has(id):
					label += " ×%d"%BAT_COUNTS[id]
				rows.append([id,label])
		if world.planet==Fungi.HOME:
			rows.append([ELECTRIC_FUNGUS,"Fungo elettrico"])
		if world.planet=="Ferrum":
			for i in Hazard.Vent.SHAPES.size():
				rows.append([VENT+i,"Cirripede · "+Hazard.Vent.SHAPES[i]])
		rows.append([NO_HAZARD,"Togli pericolo"])
		return rows
	if section==5:
		var creatures := []
		for i in Rush.NAMES.size():
			if world and not world.practice_world and Map.NATIVE_PET.get(world.planet)==Rush.NAMES.keys()[i]:
				creatures.append([CREATURE_BASE+i,Rush.NAMES.values()[i]])
		creatures.append([NO_CREATURE,"Togli creatura"])
		return creatures
	if section==6:
		var rewards := []
		for i in _gadgets().size():
			var kind: String = _gadgets()[i]
			rewards.append([GADGET_BASE+i,Rush.Belt.pickup_name(kind)+(" · permanente" if Rush.Belt.permanent(kind) else "")])
		rewards.append([NO_GADGET,"Togli gadget"])
		return rewards
	if section==9:
		return [[81,"1 figurina"],[82,"2 figurine"],[83,"3 figurine"],[84,"4 figurine"],[REMOVE_PACK,"Togli pacchetto"]]
	if section==GRASS_SECTION:
		if world!=null and world.planet=="Vulcania":
			return [[GRASS,"Pietrisco e schegge"],[NO_GRASS,"Togli pietrisco"]]
		if world.planet=="Concordia":
			return [[GRASS,"Erba di seta"],[NO_GRASS,"Togli erba"]]
		return [[GRASS,Wetland.GRASS if world.planet=="Duna" else "Erba locale"],[NO_GRASS,"Togli erba"]]
	if section==PLANTS_SECTION:
		var plants := []
		var species := Wetland.species(world)
		for i in species.size():
			plants.append([REEDS+i,species[i]])
		plants.append([ERASE_CRYSTAL,"Gomma" if world.planet=="Vulcania" else "Togli pianta"])
		return plants
	if section==8:
		if world!=null and world.planet=="Viridia":
			return [[BUD,"Bocciolo pendulo"]]+FLORA_TOOLS
		return FLORA_TOOLS
	if section==7:
		if world!=null and world.planet=="Vulcania":
			return [[PLATE_A,"Lastra A"],[PLATE_B,"Lastra B · +4 s"],[ERASE_PLATE,"Togli lastra"]]+ENVIRONMENT_TOOLS+Fluids.entries()
		if world!=null and world.planet=="Duna":
			return [[DRIP,Wetland.DRIP],[NO_DRIP,"Togli gocce"]]+ENVIRONMENT_TOOLS+Fluids.entries()
		return ENVIRONMENT_TOOLS if world!=null and world.practice_world else ENVIRONMENT_TOOLS+Fluids.entries()
	if section!=1:
		return SECTIONS[section]
	var entries := []
	for kind in Map.Gems.TIERS:
		entries.append([GEM_KINDS.find_key(kind),Map.Gems.TIERS[kind].name])
	entries.append([NO_GEM,"Togli diamante"])
	return entries

func _rebuild_palette() -> void:
	for group in [palette,steel_palette]:
		for child in group.get_children():
			group.remove_child(child)
			child.queue_free()
	steel_bar.visible = section==0
	var minerals: bool = section==PLANTS_SECTION and world!=null and world.planet=="Vulcania"
	palette.columns = 2 if section==0 or minerals else 1
	plant_size.tooltip_text = "Scala della prossima formazione" if minerals else "Dimensione della prossima pianta rispetto alla sua taglia naturale."
	snap_button.visible = section==1
	simulate_button.visible=section==7 and world!=null and not world.practice_world
	for entry: Array in _section_entries():
		var id: int = entry[0]
		var b := Button.new()
		b.text = entry[1]
		if minerals:
			b.add_theme_font_size_override("font_size",13)
		if section==PLANTS_SECTION and Wetland.species(world).is_empty():
			b.text = "Nessuna pianta locale"
			b.disabled = true
		if id==SAND:
			b.tooltip_text = "Clicca in una cella vuota per aggiungere una fessura."
		elif id==EDIT_SAND:
			b.tooltip_text = "Clicca sulla freccia o sul getto per modificare la fessura."
		elif id==NO_SAND:
			b.tooltip_text = "Clicca sulla freccia della fessura da rimuovere."
		if id==Map.CORE and world!=null and Canvas.Slabs.FINISHES.has("Cenere" if world.practice_world else world.planet):
			b.tooltip_text = "Roccia indistruttibile. Dipingi celle adiacenti per unirle. Usa Scava per separarle."
		b.toggle_mode = true
		_style_button(b)
		b.button_group = tools
		b.custom_minimum_size = Vector2(126,29)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = id==tool
		b.pressed.connect(func():
			tool=id
			if id in SAND_TOOLS:
				status.text = b.tooltip_text
			if id>=Fluids.FIRST:
				liquid_kind=id-Fluids.FIRST
			hand_button.button_pressed=false
			_refresh())
		if id>=Fluids.FIRST:
			b.add_theme_color_override("font_color",Fluids.Catalog.TYPES[id-Fluids.FIRST].color.lightened(.42))
		elif id==Fluids.FILL:
			fill_button=b
			b.tooltip_text="Scegli prima il liquido. Riempi gli spazi collegati fino alla riga cliccata inclusa."
		elif id==Fluids.DRAIN:
			b.tooltip_text="Elimina tutta la pozza collegata alla cella bagnata cliccata."
		if BLOB_KINDS.has(id) and world!=null:
			b.disabled = world.practice_world
		if (section in [3,5,6] or id in [NO_LAVA,NO_ENEMY,HEART,ELECTRIC_FUNGUS,NO_HAZARD,FISSURE,NO_FISSURE] or ENCOUNTER_TOOLS.has(id)) and world!=null:
			b.disabled = world.practice_world
		if ENCOUNTER_TOOLS.get(id,"") in Hazard.Welder.TYPES:
			b.tooltip_text="Clicca al centro di 5 celle libere in orizzontale. La rotaia si fissa allo sfondo."
		if BAT_COUNTS.has(id):
			var span := 2*Hazard.Colony.half_width(BAT_COUNTS[id])+1
			b.tooltip_text = "Clicca al centro sotto %d celle d’acciaio o su una colonia per cambiarne la dimensione."%span
		if id==DRIP:
			b.tooltip_text = "Clicca la cella vuota sotto il soffitto. Le gocce cadono fino al primo blocco."
		if id>=REEDS and id<REEDS+Wetland.species(world).size():
			b.tooltip_text = "Clicca sopra il terreno. Posizione orizzontale libera, anche più piante per blocco."
		if id==GRASS:
			b.tooltip_text = "Trascina sopra il pavimento. L’erba cresce davanti alle piante e a Lingualunga."
		if id==GRASS and world.planet=="Concordia":
			b.tooltip_text = "Trascina per disporre i ciuffi davanti alle piante. La base segue il terreno."
		if id==NO_GRASS:
			b.tooltip_text = "Rimuove solo l’erba. Per le piante usa Togli pianta."
		if world!=null and world.planet=="Vulcania":
			if id==GRASS:
				b.tooltip_text = "Trascina per spargere pietrisco e frammenti di cristallo."
			elif id==NO_GRASS:
				b.tooltip_text = "Rimuove il pietrisco più vicino."
			elif id>=REEDS and id<REEDS+Wetland.GEODES.size():
				b.tooltip_text = "Masso decorativo innocuo. Posizione orizzontale libera."
			elif minerals and id==ERASE_CRYSTAL:
				b.tooltip_text = "Rimuovi il masso o il cristallo decorativo più vicino."
			elif minerals:
				b.tooltip_text = "Cristalli decorativi con bagliore. Posizione orizzontale libera."
			elif id==GEODE:
				b.tooltip_text = "Trappola indistruttibile. Lascia spazio per saltare."
		if id in PLATE_TOOLS:
			b.tooltip_text = "Trascina sulla roccia o nello spazio sopra. Ripassa con A o B per cambiare fase. Il ciclo dura 8 s."
			if id==ERASE_PLATE:
				b.tooltip_text = "Rimuovi solo il calore delle celle selezionate."
			else:
				b.add_theme_color_override("font_color",Canvas.PLATE_COLORS[0 if id==PLATE_A else 4])
		if id==SILK_EGG:
			b.tooltip_text = "Clicca sotto il soffitto. Lascia due celle libere in verticale per il bozzolo."
		if id==WEB:
			b.tooltip_text = "Clicca nel vuoto tra pavimento e soffitto. Servono 3 colonne libere, alte da 2 a 5 celle."
		if id==LAPILLI:
			b.tooltip_text = "Clicca al centro della fila inferiore di 3 × 2 celle libere. Ogni stormo custodisce una Scheggia."
		if id==JELLY:
			b.tooltip_text = "Clicca in aria. Il calore raggiunge Elio entro 2 m se non ci sono rocce in mezzo."
		if id==BOMBER:
			b.tooltip_text = "Piazza sul pavimento. Lascia spazio per la parabola del lapillo."
		if id==FLEA:
			b.tooltip_text = "Clicca una cella libera accanto alla roccia o al centro della grotta per la parete di fondo. Ripassa per cambiare colore."
		if id==FROG:
			b.tooltip_text = "Clicca sopra il pavimento. Puoi coprirla con Piante ed Erba."
		if id==MIOPIA:
			b.tooltip_text = "Clicca una cella libera. Solo i fiorellini con il centro acceso attivano la Miopia Blu."
		if id==RUMBLE:
			b.tooltip_text = "Posa su una roccia scavabile o in una cella vuota con pavimento e due celle libere sopra."
		if id==SCORPION:
			b.tooltip_text = "Posa sulla roccia dura con spazio libero sopra."
		if id==CRYSTAL:
			b.tooltip_text = "Si ritrae quando ti avvicini"
		if id==ELECTRIC_FUNGUS and world!=null and world.planet!=Fungi.HOME:
			b.disabled = true
			b.tooltip_text = "Pericolo esclusivo di " + Fungi.HOME
		var icon_key := _tool_icon(id)
		if not icon_key.is_empty():
			if id==GRASS and world.planet=="Concordia":
				b.icon = Canvas.Flora.Concordia.crop(Canvas.Flora.Concordia.GRASS)
			elif id==GRASS and world.planet=="Vulcania":
				b.icon = Canvas.Flora.gravel(Vector2.ZERO)
			else:
				b.icon = Canvas.sprite(icon_key)
			b.add_theme_constant_override("icon_max_width",21)
		if GEM_KINDS.has(id):
			var tier: Dictionary = Map.Gems.TIERS[GEM_KINDS[id]]
			b.tooltip_text = "%s · %d blu"%[tier.rarity,tier.value]
			b.add_theme_color_override("font_color",Blobs.COLORS.get(GEM_KINDS[id],Color("f7c748") if id==GEM_GOLD else Color("83eaff")).lightened(.2))
		elif id==Map.CORE and world!=null and Canvas.Slabs.FINISHES.has("Cenere" if world.practice_world else world.planet):
			var finish = Canvas.Slabs.FINISHES["Cenere" if world.practice_world else world.planet]
			var lip: Vector3 = finish.slab_lip
			b.add_theme_color_override("font_color",Color(lip.x,lip.y,lip.z).lightened(.24))
		elif Canvas.COLORS.has(id) and id!=0:
			b.add_theme_color_override("font_color",Canvas.COLORS[id].lightened(.35))
		if Map.STEEL_WIDTH.has(id):
			b.icon = Visuals.steel_texture(id)
			b.add_theme_constant_override("icon_max_width",21 if Map.STEEL_WIDTH[id]==1 else 34)
			b.add_theme_font_size_override("font_size",13)
			b.tooltip_text = "Indistruttibile in gioco. Usa Scava per rimuovere i blocchi aggiunti."
			if Map.STEEL_WIDTH[id]>1:
				b.tooltip_text += " Clicca sulla prima cella a sinistra."
			steel_palette.add_child(b)
			continue
		palette.add_child(b)

func _new_world():
	var name: String = Design.WORLDS[index]
	var planet := "Ocra" if name=="Cenere" else name
	return Map.new(Map.SEEDS[planet],planet,name=="Cenere",name=="Ocra")

func _switch_planet(next: int) -> void:
	# Keep every planet's unsaved draft in memory during the editing session.
	drafts[index] = {"patch":Design.build_patch(base,world),"saved":saved,"undo":undo_stack.duplicate(true),"redo":redo_stack.duplicate(true)}
	_load_planet(next)

func _load_planet(next: int) -> void:
	canvas.sand_selected = Canvas.NO_SELECTION
	index = next
	planet_picker.selected = next
	base = _new_world()
	published = _read_published()
	var stored := Design.read(base,draft_directory)
	world = _new_world()
	Design.apply(world,published if stored.is_empty() else stored)
	saved = Design.build_patch(base,world)
	undo_stack.clear()
	redo_stack.clear()
	if drafts.has(index):
		world = _new_world()
		Design.apply(world,drafts[index].patch)
		undo_stack.assign(drafts[index].undo)
		redo_stack.assign(drafts[index].redo)
	_protect()
	canvas.world = world
	canvas.protected = protected
	if section in [4,5,7,8,PLANTS_SECTION,GRASS_SECTION]:
		tool = _section_entries()[0][0]
	_rebuild_palette()
	canvas.fit.call_deferred()
	status.text = "Mappa %s · %s"%[Design.WORLDS[index],"versione ufficiale caricata" if stored.is_empty() else "bozza salvata caricata"]
	_refresh()

func _read_published() -> Dictionary:
	var official = _new_world()
	Design.apply(official,Design.read(base,published_directory))
	return Design.build_patch(base,official)

func _protect() -> void:
	protected.clear()
	for c: Vector2i in base.cells:
		var perimeter := (c.x==Map.PRACTICE_LEFT or c.x==Map.PRACTICE_RIGHT or c.y==-9) if base.practice_world else (c.x==Map.LEFT or c.x==Map.RIGHT-1 or c.y==Map.BOTTOM)
		if perimeter or base.cells[c]==Map.LANDING_PAD:
			protected[c] = true
	if base.planet=="Fulmen":
		for foot: Vector2i in [Map.Mine.ENTRY,Map.Mine.HATCH]:
			for y in range(foot.y,foot.y+Map.Mine.height(foot)):
				protected[Vector2i(foot.x,y)] = true
		for suit: Vector2i in [Map.Mine.FIRST_SUIT,Map.Mine.FIRST_SUIT+Vector2i.LEFT,Map.Mine.SECOND_SUIT]:
			protected[suit] = true
	for x in range(floori(Map.SHAFT)-1,floori(Map.SHAFT)+2):
		for y in range(0,3):
			protected[Vector2i(x,y)] = true
	for y in range(-7,0):
		var c := Vector2i(Map.SIDE_LADDER_X,y)
		if base.fixed_ladder(c):
			protected[c] = true
	if base.practice_world:
		for c in Map.PRACTICE_DIG_CELLS+Map.PRACTICE_RUNG_CELLS:
			protected[c] = true
		for y in range(-4,-1):
			protected[Vector2i(3,y)] = true
		for p in [Map.PRACTICE_BLOB,Map.PRACTICE_BLUE,base.site.heart]:
			protected[Vector2i(p.floor())] = true

func _plate_top(cell: Vector2i) -> Vector2i:
	return cell+Vector2i.DOWN if world.cells.has(cell) else cell

func _cursor(cell: Vector2i) -> void:
	if world==null:
		return
	if tool in PLATE_TOOLS:
		var top := _plate_top(cell)
		if world.thermal_plates.has(top):
			var phase: int = world.thermal_plates[top]
			var width := 1
			for dir in [Vector2i.LEFT,Vector2i.RIGHT]:
				var p: Vector2i = top+dir
				while world.thermal_plates.get(p)==phase:
					width += 1
					p += dir
			coordinates.text = "Lastra %s · %d m"%["A" if phase==0 else "B",width]
		else:
			coordinates.text = "Trascina sul pavimento"
		return
	if tool in SAND_TOOLS and world.sand_jets.has(cell):
		var data: Vector3i = world.sand_jets[cell]
		coordinates.text = "Fessura %s · %d × %d m"%[Design.Jet.LABELS[data.x],data.y,data.z]
		return
	if tool>=Fluids.ERASE:
		_preview_liquid(cell)
		return
	if ENCOUNTER_TOOLS.get(tool,"") in Hazard.Welder.TYPES:
		canvas.rail_errors = Design.rail_errors(world,Vector2(cell)+Vector2(.5,1.),protected)
		coordinates.text = "Rotaia · 5 celle libere" if canvas.rail_errors.is_empty() else canvas.rail_errors.values()[0]
		return
	if _refinishable(cell):
		coordinates.text = "X %+d m  /  Y %+d m  ·  Solo finitura"%[cell.x,cell.y]
		return
	for perch: Vector2 in world.hazard_positions.get(Hazard.BAT,[]):
		var settings: Dictionary = world.roost(perch)
		if cell.y==int(perch.y)-1 and absf(cell.x+.5-perch.x)<=Hazard.Colony.half_width(settings.count):
			coordinates.text="Pippilettrici ×%d · Ali %d"%[settings.count,settings.wings]
			return
	if world.vents.has(cell):
		var data: Array=world.vents[cell]
		coordinates.text="%s · %.1f / %.1f / %.1f s"%([Hazard.Vent.SHAPES[data[1]]]+data.slice(2))
		return
	coordinates.text = "X %+d m  /  Y %+d m%s"%[cell.x,cell.y,"  ·  Protetta" if protected.has(cell) else ""]

func _paint(cell: Vector2i, first: bool, point := Vector2.INF, snap := false) -> void:
	if first:
		stroke_before = Design.build_patch(base,world)
	if tool in [SILK_EGG,NO_SILK_EGG]:
		if not first or world.planet!="Concordia":
			return
		if tool==NO_SILK_EGG:
			world.silk_eggs.erase(cell if world.silk_eggs.has(cell) else cell+Vector2i.DOWN)
		elif Design.Egg.valid(world,cell):
			world.silk_eggs[cell] = true
			status.text = "Bozzolo ancorato. Contiene 20 ragnetti bianchi."
		else:
			status.text = "Clicca appena sotto il soffitto, con due celle libere senza scale."
		_refresh()
		return
	if tool in [WEB,NO_WEB]:
		if not first or world.planet!="Concordia":
			return
		if tool==NO_WEB:
			for site: Vector2i in world.webs.keys():
				if world.webs[site].has_point(cell):
					world.webs.erase(site)
					status.text = "Tela rimossa."
					break
		elif Design.Trap.place(world,cell):
			status.text = "Tela ancorata."
		else:
			status.text = "Servono tre colonne libere di uguale altezza (2–5 celle), senza scale o altre tele."
		_refresh()
		return
	if tool in PLATE_TOOLS:
		if world.planet!="Vulcania":
			return
		var top := _plate_top(cell)
		if tool==ERASE_PLATE:
			if world.thermal_plates.erase(top):
				status.text = "Lastra rimossa. Il terreno è invariato."
		elif protected.has(top) or protected.has(top+Vector2i.UP) or not Design.plate_fits(world,top):
			status.text = "Scegli terra, roccia o lastrone con spazio libero sopra, senza scale o pericoli."
		else:
			world.thermal_plates[top] = 0 if tool==PLATE_A else 4
			status.text = "Lastra termica · trascina per estenderla o ripassa per cambiare fase."
		_refresh()
		_cursor(cell)
		return
	if tool in SAND_TOOLS:
		if not first or world.planet!="Duna":
			return
		if tool==EDIT_SAND:
			_select_sand(_sand_at(cell,point))
			status.text = "Modifica i valori nel pannello a sinistra." if canvas.sand_selected!=Canvas.NO_SELECTION else "Clicca sulla freccia o sul getto da modificare."
		elif tool==NO_SAND:
			status.text = "Fessura cancellata." if world.sand_jets.erase(cell) else "Clicca sulla freccia della fessura da cancellare."
		elif world.sand_jets.has(cell):
			status.text = "Qui c’è già una fessura. Usa Modifica per cambiarla."
			return
		elif not Design.Jet.new(cell,canvas.sand_preview).valid(world) or world.cells.has(cell):
			status.text = "Scegli una cella libera nel sottosuolo e mantieni il getto entro la mappa."
			return
		else:
			world.sand_jets[cell] = canvas.sand_preview
			status.text = "Fessura · %s · portata %d m · larghezza %d m"%[sand_direction.text,sand_reach.value,sand_width.value]
		_refresh()
		return
	if tool>=Fluids.ERASE:
		if first or tool not in [Fluids.FILL,Fluids.DRAIN]:
			_paint_liquid(cell)
		return
	if tool>=GEM or Map.STEEL_WIDTH.get(tool,1)>1:
		if first or tool in [GRASS,NO_GRASS]:
			_paint_cell(cell,point if point.is_finite() else Vector2(cell)+Vector2(.5,.5),snap)
		_refresh()
		return
	for dx in range(-brush_radius,brush_radius+1):
		for dy in range(-brush_radius,brush_radius+1):
			_paint_cell(cell+Vector2i(dx,dy))
	_refresh()

func _preview_liquid(cell:Vector2i) -> void:
	canvas.liquid_preview.clear()
	if not Design.within(world,cell):
		coordinates.text=""
		return
	var draining:=tool in [Fluids.DRAIN,Fluids.ERASE]
	canvas.preview_volume=1. if draining else liquid_volume
	canvas.preview_fill=tool==Fluids.FILL
	canvas.liquid_tint=Color("ffb489") if draining else Fluids.Catalog.TYPES[liquid_kind].color
	var label:="Vuoto"
	if world.liquid.water.has(cell):
		label="%s · %.0f%%"%[Fluids.Catalog.TYPES[world.liquid.kinds[cell]].label,world.liquid.water[cell]*100.]
	if tool in [Fluids.FILL,Fluids.DRAIN]:
		canvas.liquid_preview=Fluids.region(world,cell,protected,draining)
		label+=" · %d celle"%canvas.liquid_preview.size()
	elif not draining:
		for x in range(-brush_radius,brush_radius+1):
			for y in range(-brush_radius,brush_radius+1):
				var c:=cell+Vector2i(x,y)
				if Fluids.paintable(world,c,protected):
					canvas.liquid_preview.append(c)
	coordinates.text="X %d · Y %d · %s"%[cell.x,cell.y,label]
	canvas.queue_redraw()

func _paint_liquid(cell:Vector2i) -> void:
	if world.practice_world:
		return
	var targets:Array[Vector2i]=[]
	if tool in [Fluids.FILL,Fluids.DRAIN]:
		targets=Fluids.region(world,cell,protected,tool==Fluids.DRAIN)
	else:
		for x in range(-brush_radius,brush_radius+1):
			for y in range(-brush_radius,brush_radius+1):
				var c:=cell+Vector2i(x,y)
				if Fluids.paintable(world,c,protected):
					targets.append(c)
	if targets.is_empty():
		status.text="Clicca dentro una pozza." if tool==Fluids.DRAIN else "Scegli una cavità libera sotto la superficie."
		return
	var kind:=-1 if tool in [Fluids.ERASE,Fluids.DRAIN] else liquid_kind
	for c in targets:
		world.liquid.set_cell(c,kind,1. if tool==Fluids.FILL and c.y<cell.y else liquid_volume)
	status.text="Liquido rimosso." if kind<0 else Fluids.Catalog.TYPES[kind].label+" · Simula liquidi per vedere il flusso."
	_preview_liquid(cell)

func _simulate_liquids() -> void:
	if simulating or world.practice_world or world.liquid.water.is_empty():
		status.text="Aggiungi prima un liquido."
		return
	stroke_before=Design.build_patch(base,world)
	simulating=true
	canvas.liquid_preview.clear()
	var cover:=Control.new()
	root_ui.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stop:=_button("Ferma simulazione",func(): simulating=false)
	cover.add_child(stop)
	stop.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stop.offset_top=10
	stop.offset_bottom=48
	stop.grab_focus()
	world.liquid.start_flow()
	for i in 180:
		if not simulating or not world.liquid.active():
			break
		world.liquid.step(1./60.)
		if i%3==2:
			canvas.queue_redraw()
			await get_tree().process_frame
	simulating=false
	cover.queue_free()
	_finish_stroke()
	status.text="Flusso ancora attivo · Simula di nuovo per continuare." if world.liquid.active() else "Liquidi stabilizzati."
	_check_habitat()

func _check_habitat() -> void:
	if world.creature_positions.has("echofin") and not world.wet(world.creature_positions.echofin):
		status.text="Attenzione · Echofin è fuori dall’acqua."

func _refinishable(cell: Vector2i) -> bool:
	return world.planet=="Fulmen" and cell.y==-1 and base.cells.get(cell)==Map.LANDING_PAD

func _paint_cell(cell: Vector2i, point := Vector2.INF, snap := false) -> void:
	# Validate the full span before placing any terrain.
	var width: int = Map.STEEL_WIDTH.get(tool,1)
	var tiles: Array[Vector2i] = []
	for dx in width:
		_apply_brush(cell+Vector2i(dx,0),point,snap,tiles)
	if tiles.size()!=width:
		return
	for c in tiles:
		world.clear_steel(c)
		world.cells[c] = Map.LANDING_PAD if Map.STEEL_WIDTH.has(tool) else tool
		Wetland.prune(world,c)
		world.ladders.erase(c)
		_remove_gems(c)
		world.liquid.water.erase(c)
		world.liquid.kinds.erase(c)
	if Map.STEEL_WIDTH.has(tool):
		world.steel[cell] = tool
		status.text = "Acciaio · %d × 1 · Indistruttibile in gioco."%width

func _apply_brush(cell: Vector2i, point: Vector2, snap: bool, tiles: Array[Vector2i]) -> void:
	var steel := Map.STEEL_WIDTH.has(tool)
	if not Design.within(world,cell) or (protected.has(cell) and not (steel and _refinishable(cell))):
		if steel:
			status.text = "Il blocco supera la mappa o copre una cella protetta."
		return
	if (tool<=LADDER or ENCOUNTER_TOOLS.has(tool)) and world.thermal_plates.has(_plate_top(cell)):
		status.text = "Usa prima Togli lastra in Elementi ambientali."
		return
	if steel or (tool>0 and tool<LADDER):
		for nest: Vector2 in world.hazard_positions.get(Lapilli.NAME,[]):
			if Rect2(nest-Vector2(1.48,.55),Vector2(2.96,1.8)).intersects(Rect2(Vector2(cell),Vector2.ONE)):
				status.text = "Usa prima Togli pericolo sul nido dei Lapilli."
				return
	if steel and world.rung(cell):
		status.text = "Rimuovi prima la scala."
		return
	var center := Vector2(cell)+Vector2(.5,.5)
	if Hazard.Welder.covers(world,cell):
		if tool==NO_HAZARD:
			_erase_hazard(center,false)
		else:
			status.text="Rimuovi prima la rotaia del Saldatore Pazzo."
		return
	for perch: Vector2 in world.hazard_positions.get(Hazard.BAT,[]):
		if absf(center.x-perch.x)>Hazard.Colony.half_width(world.roost(perch).count):
			continue
		if center.y==perch.y-.5:
			if tool==NO_HAZARD:
				_erase_hazard(center,false)
			elif BAT_COUNTS.has(tool):
				_paint_colony(perch,true)
			else:
				status.text="Rimuovi prima la colonia di Pippilettrici."
			return
		if center.y==perch.y+.5 and not steel:
			status.text="Il soffitto sostiene la colonia di Pippilettrici."
			return
	var homes: Array=world.hazard_positions.get(Hazard.RUMBLE,[])
	if homes.has(center):
		if tool==NO_HAZARD:
			_erase_hazard(center,false)
		else:
			status.text="Rimuovi prima Rimbombo."
		return
	if tool==0 and homes.has(center+Vector2.DOWN):
		status.text="Questo blocco sostiene Rimbombo."
		return
	if (steel or tool in [Map.DIRT,Map.STONE,Map.COMPACT,Map.BRECCIA,Map.CORE,Map.ROOTS,Map.SPORES,Map.BLUE_CUBE,Map.GREEN,RUMBLE]) and (homes.has(center+Vector2.UP) or homes.has(center+Vector2.UP*2)):
		status.text="Lascia due celle libere sopra Rimbombo."
		return
	if tool in range(VENT,VENT+3):
		_place_vent(cell,point)
		return
	if world.vents.has(cell):
		if tool==NO_HAZARD:
			world.vents.erase(cell)
			status.text="Cirripede rimosso."
		else:
			status.text="Rimuovi prima il cirripede."
		return
	if tool==0:
		for n: Vector2i in Hazard.Vent.NORMALS:
			var data: Array=world.vents.get(cell+n,[])
			if not data.is_empty() and Hazard.Vent.NORMALS[data[0]]==n:
				status.text="Rimuovi prima il cirripede sulla roccia."
				return
	if tool==REMOVE_PACK:
		if world.sticker_packs.erase(cell):
			status.text = "Pacchetto rimosso."
		return
	if tool>REMOVE_PACK and tool<=REMOVE_PACK+4:
		if _fixed_object_at(cell) or not world.conceal(cell,"pack",tool-REMOVE_PACK):
			status.text = "Scegli una roccia scavabile senza vena o altri premi."
			return
		status.text = "Pacchetti nella mappa · %d   –   Figurine · %d"%[world.sticker_packs.size(),world.sticker_packs.values().reduce(func(a,b): return a+b,0)]
		return
	if world.hidden_kind(cell)!="":
		status.text = "Usa Togli pacchetto prima di modificare questa roccia."
		return
	var root := Wetland.root(cell,point)
	var ceiling := Vector2(cell)+Vector2(.5,0)
	if tool==NO_GRASS:
		if world.marsh_grass.erase(Wetland.nearest(world.marsh_grass,root)):
			status.text = "Pietrisco rimosso." if world.planet=="Vulcania" else "Erba rimossa."
		return
	if tool==GRASS:
		if not Wetland.supported(world,cell,Wetland.GRASS):
			status.text = "Traccia l’erba nella cella vuota sopra il pavimento."
			return
		world.marsh_grass[root] = true
		status.text = "Pietrisco in primo piano." if world.planet=="Vulcania" else "Erba in primo piano."
		return
	if tool==NO_DRIP:
		if world.wetland.get(ceiling)==Wetland.DRIP:
			world.wetland.erase(ceiling)
			status.text = "Gocce rimosse."
		return
	if tool==DRIP or (tool>=REEDS and tool<REEDS+Wetland.species(world).size()):
		var overhead := tool==DRIP
		var species: String = Wetland.DRIP if overhead else Wetland.species(world)[tool-REEDS]
		if (overhead and world.planet!="Duna") or not Wetland.supported(world,cell,species):
			status.text = "Serve un soffitto." if overhead else "Serve un pavimento sotto la cella libera."
			return
		var at := ceiling if overhead else root
		world.wetland[at] = species
		if not overhead and plant_size.value<100.:
			world.plant_scales[at] = plant_size.value*.01
		else:
			world.plant_scales.erase(at)
		status.text = species+" · posizionamento completato."
		return
	if tool==ERASE_CRYSTAL:
		if section==PLANTS_SECTION:
			var at := Wetland.nearest(world.wetland,root)
			if world.wetland.erase(at):
				world.plant_scales.erase(at)
				status.text = "Formazione rimossa." if world.planet=="Vulcania" else "Pianta rimossa."
			return
		if world.buds.erase(cell):
			status.text = "Bocciolo rimosso."
		elif world.crystals.erase(cell):
			status.text = "Cristallo rimosso."
		return
	if world.buds.has(cell) or (tool==0 and world.buds.has(cell+Vector2i.UP)):
		status.text = "Usa Togli flora per il bocciolo."
		return
	if tool in [BUD,LIANA]:
		for dx in range(-2,3):
			var other := cell+Vector2i(dx,0)
			if (abs(dx)<=1 and world.cells.has(other)) or world.buds.has(other) or world.hazard_positions.get(Hazard.LIANA,[]).has(Vector2(other)+Vector2(.5,1.)):
				status.text = "Il cespuglio richiede tre celle libere affiancate."
				return
	if tool==BUD:
		if world.planet!="Viridia" or not world.bud_visible(cell) or world.rung(cell) or world.crystals.has(cell):
			status.text = "Scegli una cella libera subito sotto il soffitto."
			return
		world.buds[cell] = true
		status.text = "Bocciolo pendulo · innocuo."
		return
	if world.crystals.has(cell) and tool!=CRYSTAL:
		status.text = "Usa Togli flora per il cristallo."
		return
	if tool==CRYSTAL:
		if world.cells.has(cell) or world.rung(cell) or world.wet(center) or _fixed_object_at(cell) or world.gadget_positions.find_key(center)!=null or not _nearest_gem(center,.7).is_empty():
			status.text = "Scegli una cella libera e asciutta."
			return
		for at: Vector2 in world.creature_positions.values():
			if Vector2i(at.floor())==cell:
				status.text = "Rimuovi prima la creatura."
				return
		world.crystals[cell] = Design.CRYSTAL
		status.text = "Cristallo timido sulla parete di fondo. Premi Prova per vedere la luce."
		return
	for species in world.creature_positions:
		if Vector2i(world.creature_positions[species].floor())==cell:
			if tool==NO_CREATURE:
				world.creature_positions.erase(species)
			else:
				status.text = "Rimuovi prima la creatura."
			return
	if tool==NO_CREATURE:
		return
	if not point.is_finite():
		point = center
	var existing_gadget = world.gadget_positions.find_key(center)
	if tool==NO_GADGET:
		if existing_gadget!=null:
			world.gadget_positions.erase(existing_gadget)
		return
	if existing_gadget!=null:
		status.text = "Rimuovi prima il gadget."
		return
	if tool==ELECTRIC_FUNGUS or ENCOUNTER_TOOLS.has(tool):
		_place_hazard(cell,point)
		return
	if tool>=GADGET_BASE:
		if world.practice_world or world.cells.has(cell) or _fixed_object_at(cell) or not _nearest_gem(center,.7).is_empty():
			status.text = "Scegli una cella libera."
			return
		if tool>=CREATURE_BASE:
			var species: String = Rush.NAMES.keys()[tool-CREATURE_BASE]
			if Map.NATIVE_PET.get(world.planet)!=species:
				return
			if world.wet(center)!=(species=="echofin"):
				status.text = "Echofin vive nell’acqua." if species=="echofin" else "Scegli una cella asciutta."
				return
			world.creature_positions[species] = center
			status.text = Rush.NAMES[species]+" in posizione."
			return
		var gadget: String = _gadgets()[tool-GADGET_BASE]
		world.gadget_positions[gadget] = center
		status.text = Rush.Belt.pickup_name(gadget)+" posizionato."
		return
	if tool==LADDER:
		if world.ladder_cell(cell):
			world.ladders[cell] = true
		return
	if tool==NO_LADDER:
		world.ladders.erase(cell)
		return
	if GEM_KINDS.has(tool):
		var at := Vector2(cell)+Vector2(.5,.5) if snap or snap_button.button_pressed or Input.is_key_pressed(KEY_SHIFT) else point
		_place_gem(point,GEM_KINDS[tool],at)
		return
	if tool==NO_GEM:
		_erase_gem(point)
		return
	if BLOB_KINDS.has(tool):
		_place_enemy(point,BLOB_KINDS[tool])
		return
	if tool==NO_ENEMY:
		if not world.practice_world:
			_erase_enemy(point)
		return
	if tool==FISSURE or tool==NO_FISSURE:
		if not world.practice_world:
			if tool==FISSURE:
				_place_fissure(cell,point)
			else:
				_erase_fissure(point)
		return
	if tool in [NO_HAZARD,NO_LAVA]:
		if not world.practice_world:
			_erase_hazard(point,tool==NO_LAVA)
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
	for anchor: Vector2 in world.hazard_positions.get(Hazard.LIANA,[]):
		var root_cell := Vector2i(anchor.floor())
		if (tool==0 and cell==root_cell) or (tool!=0 and cell in [root_cell+Vector2i.UP,root_cell+2*Vector2i.UP]):
			status.text = "Rimuovi prima la Liana affamata."
			return
	for family in Hazard.OCRA:
		for anchor: Vector2 in world.hazard_positions.get(family,[]):
			var base_cell := Vector2i(anchor.floor())
			if (cell==base_cell and tool!=0) or (cell==base_cell+Vector2i.UP and (tool==0 or (family==Hazard.SCORPION and tool!=Map.STONE))):
				status.text = "Usa Togli pericolo prima di modificare questa cella."
				return
	if tool==0:
		world.clear_steel(cell)
		world.cells.erase(cell)
		for neighbour in [cell+Vector2i.UP,cell+Vector2i.DOWN]:
			Wetland.prune(world,neighbour)
	else:
		# Do not bury fixed actors or unique pickups when drawing new rock.
		if not world.cells.has(cell) and _fixed_object_at(cell):
			status.text = "Oggetto fisso in questa cella."
			return
		tiles.append(cell)

func _place_vent(cell: Vector2i, point: Vector2) -> void:
	var center:=Vector2(cell)+Vector2(.5,.5)
	if world.planet!="Ferrum" or world.occupied(cell) or world.wet(center) or world.rung(cell) or _fixed_object_at(cell) or world.crystals.has(cell) or world.gadget_positions.values().has(center) or not _nearest_gem(center,.5).is_empty():
		status.text="Scegli una cella vuota adiacente alla roccia."
		return
	var face:=-1
	var nearest:=INF
	for i in 4:
		var n: Vector2i=Hazard.Vent.NORMALS[i]
		var distance:=point.distance_to(center-Vector2(n)*.5)
		if distance<nearest and world.cells.has(cell-n) and not world.hazard_positions.get(Hazard.RUMBLE,[]).has(center-Vector2(n)):
			nearest=distance
			face=i
	if face<0:
		status.text="Serve una parete adiacente."
		return
	world.vents[cell]=[face,tool-VENT,vent_times[0].value,vent_times[1].value,vent_times[2].value]
	status.text="Cirripede · getto %.1f s · pausa %.1f s · ritardo %.1f s"%world.vents[cell].slice(2)

func _hearing_changed(value: float) -> void:
	var at := canvas.worm_selected
	if tool!=WORM or not at.is_finite():
		return
	stroke_before = Design.build_patch(base,world)
	if value==Hazard.Worm.HEARING:
		world.worm_hearing.erase(at)
	else:
		world.worm_hearing[at] = int(value)
	_finish_stroke()

func _place_hazard(cell: Vector2i, point: Vector2) -> void:
	if world.practice_world:
		status.text = "I pericoli del tutorial di Cenere restano invariati."
		return
	if ENCOUNTER_TOOLS.has(tool) and not Design.native_allowed(world,ENCOUNTER_TOOLS[tool]):
		status.text="Pericolo non disponibile su questo pianeta."
		return
	if tool==RUMBLE:
		var center:=Vector2(cell)+Vector2(.5,.5)
		if not Design.rumble_site(world,cell):
			status.text="Rimbombo richiede un appoggio, due celle libere sopra e una roccia scavabile o uno spazio vuoto."
			return
		if _fixed_object_at(cell) or not _nearest_gem(center,.5).is_empty():
			status.text="Libera la cella prima di posare Rimbombo."
			return
		for positions in world.hazard_positions.values():
			for anchor:Vector2 in positions:
				if Vector2i(anchor.floor()) in [cell,cell+Vector2i.DOWN]:
					status.text="C’è già un pericolo in questo punto."
					return
		if not world.hazard_positions.has(Hazard.RUMBLE):
			world.hazard_positions[Hazard.RUMBLE]=[]
		world.hazard_positions[Hazard.RUMBLE].append(center)
		status.text="Rimbombo in posizione."
		return
	if ENCOUNTER_TOOLS.get(tool,"") in Hazard.OCRA:
		if not world.expedition_world:
			return
		if tool==SCORPION:
			if world.cells.get(cell)!=Map.STONE or world.cells.has(cell+Vector2i.DOWN):
				status.text = "Scegli un blocco di roccia dura con spazio libero sopra."
				return
			cell += Vector2i.DOWN
			point = Vector2(cell)+Vector2(.5,.5)
		for family in Hazard.OCRA:
			if world.hazard_positions.get(family,[]).has(Vector2(cell.x+.5,cell.y)):
				return
	if (tool!=WORM and world.solid(point)) or world.hazard_positions.get(Hazard.RUMBLE,[]).has(Vector2(cell)+Vector2(.5,-.5)):
		status.text = "Scegli uno spazio libero."
		return
	if tool==ELECTRIC_FUNGUS:
		if world.planet!=Fungi.HOME:
			status.text = "Funghi elettrici disponibili solo su " + Fungi.HOME
			return
		for p in world.electric_caps:
			if p.distance_to(point)<.65:
				return
		world.electric_caps.append(point)
		var field := Fungi.new(world.electric_caps)
		var last: int = world.electric_caps.size()-1
		var linked := field.preview_links(world).any(func(edge): return edge.x==last or edge.y==last)
		status.text = "Fungo elettrico posizionato." if linked else "Fungo isolato · aggiungi un altro entro 4,5 m, senza rocce in mezzo."
		return
	var kind: String = ENCOUNTER_TOOLS[tool]
	var at := point
	if kind==Lapilli.NAME:
		at = Vector2(cell)+Vector2(.5,.6)
		if not Lapilli.fits(world,at):
			status.text = "Servono 3 × 2 celle libere. Clicca al centro della fila inferiore."
			return
		for other: Vector2 in world.hazard_positions.get(kind,[]):
			if other.distance_to(at)<1.5:
				status.text = "Troppo vicino a un altro nido."
				return
	elif kind==Hazard.Jelly.NAME:
		at = Vector2(cell)+Vector2(.5,.5)
		if world.blocked(at,Hazard.Jelly.HALF):
			status.text = "Scegli una cella libera per Scaldino."
			return
	elif kind in [Hazard.Geode.NAME,Hazard.Bomber.NAME]:
		at = Vector2(cell.x+.5,cell.y)
		if not Hazard.Geode.fits(world,at):
			status.text = "Serve un pavimento con due celle libere sopra, senza scale."
			return
	elif kind==Hazard.Worm.NAME:
		var rock := cell if world.cells.has(cell) else cell+Vector2i.UP
		if not Hazard.Worm.can_burrow(world,rock):
			status.text = "Scegli una roccia scavabile o lo spazio appena sopra."
			return
		at = Vector2(rock)+Vector2(.5,1.)
		canvas.worm_selected = at
		if world.hazard_positions.get(kind,[]).has(at):
			hearing.set_value_no_signal(world.worm_hearing.get(at,Hazard.Worm.HEARING))
			status.text = "Verme selezionato · regola l’udito a sinistra."
			return
		if hearing.value!=Hazard.Worm.HEARING:
			world.worm_hearing[at] = int(hearing.value)
	elif kind==Hazard.Flea.NAME:
		at = Vector2(cell)+Vector2(.5,.5)
		world.flea_colors[at] = flea_color.selected
		if world.hazard_positions.get(kind,[]).has(at):
			status.text = "Macchie aggiornate."
			return
	elif kind==Hazard.Spore.NAME:
		at = Vector2(cell)+Vector2(.5,.5)
	elif kind==Hazard.BAT:
		_paint_colony(Vector2(cell.x+.5,cell.y+1.),false)
		return
	elif kind in Hazard.Welder.TYPES:
		at = Vector2(cell.x+.5,cell.y+1.)
		var errors := Design.rail_errors(world,at,protected)
		if not errors.is_empty():
			status.text = errors.values()[0]
			return
	elif kind==Hazard.MOTH:
		at = Hazard.Moth.perch(world,point)
		if not at.is_finite():
			status.text = "Serve un tronco libero nelle vicinanze."
			return
	elif kind==Hazard.LIANA:
		if world.planet!="Viridia" or not world.cells.has(cell+Vector2i.DOWN) or world.cells.has(cell+Vector2i.UP):
			status.text = "Scegli la prima cella sotto il soffitto con almeno due celle libere in verticale."
			return
		at = Vector2(cell.x+.5,cell.y+1.)
	elif kind==Hazard.LAVA:
		# Vents belong to the background. Snap to the ceiling when immediately above.
		if world.cells.has(cell+Vector2i(0,1)):
			at = Vector2(cell.x+.5,cell.y+1.)
		var mouth := at-Vector2(0,.01)
		if world.reach(mouth,Vector2.UP,mouth.y-world.BOTTOM)<.5:
			status.text = "Serve spazio sotto la fenditura della lava."
			return
	else:
		at = Vector2(cell.x+.5,cell.y)
		if not world.cells.has(cell+Vector2i(0,-1)):
			status.text = "Questo pericolo richiede un pavimento."
			return
	if kind in Hazard.Bloom.SIZES and not Hazard.Bloom.fits(world,at,Hazard.Bloom.SIZES[kind]):
		status.text = "Serve spazio libero per la corolla su un pavimento senza altri fiori."
		return
	for p: Vector2 in world.hazard_positions.get(kind,[]):
		if p.distance_to(at)<.65:
			return
	if not world.hazard_positions.has(kind):
		world.hazard_positions[kind] = []
	world.hazard_positions[kind].append(at)
	status.text = "Cascata di lava posizionata." if kind==Hazard.LAVA else "Pericolo posizionato."
	if kind==Lapilli.NAME:
		status.text = "Nido posizionato · 16 Lapilli e una Scheggia di madre terra."
	if kind==Hazard.SPIKE and not world.wet(at+Vector2(0,.1)):
		status.text = "Spuntone posizionato · si attiva solamente quando è sommerso."

func _paint_colony(at: Vector2, replacing: bool) -> void:
	var count: int = BAT_COUNTS[tool]
	if not Design.roost_site(world,at,count,replacing):
		status.text="Servono %d celle libere sotto l’acciaio. Clicca al centro della fila."%(2*Hazard.Colony.half_width(count)+1)
		return
	if not replacing:
		if not world.hazard_positions.has(Hazard.BAT):
			world.hazard_positions[Hazard.BAT] = []
		world.hazard_positions[Hazard.BAT].append(at)
	var wings := mini(int(bat_wings.value),Hazard.Colony.wing_limit(count))
	world.set_roost(at,count,wings)
	status.text="Colonia di %d Pippilettrici · Ali %d"%[count,wings]

func _erase_hazard(point: Vector2, lava_only: bool) -> void:
	var nearest := 1.
	var found_kind := ""
	var found := -1
	for i in range(0 if lava_only else world.electric_caps.size()):
		var distance := point.distance_to(world.electric_caps[i])
		if distance<nearest:
			nearest = distance
			found_kind = Visuals.ELECTRIC_FUNGUS
			found = i
	for kind in world.hazard_positions:
		if (kind==Hazard.LAVA)!=lava_only:
			continue
		var positions: Array = world.hazard_positions[kind]
		for i in positions.size():
			var p: Vector2 = positions[i]
			var distance := point.distance_to(p-Vector2(0,.5) if kind in [Hazard.LIANA,Hazard.Worm.NAME] else p)
			if kind in Hazard.Bloom.SIZES:
				distance = point.distance_to(Vector2(p.x,clampf(point.y,p.y,p.y+Hazard.Bloom.height(Hazard.Bloom.SIZES[kind])*.85)))
			if kind in Hazard.Welder.TYPES:
				distance = point.distance_to(Vector2(clampf(point.x,p.x-2.,p.x+2.),p.y-.5))
			if kind==Hazard.BAT:
				var half_width := Hazard.Colony.half_width(world.roost(p).count)
				var x := clampf(point.x,p.x-half_width,p.x+half_width)
				distance = point.distance_to(Vector2(x,p.y-.5))
			if kind==Hazard.LAVA:
				var mouth := p-Vector2(0,.01)
				var depth: float = .01+world.reach(mouth,Vector2.UP,mouth.y-world.BOTTOM)
				distance = minf(distance,point.distance_to(Geometry2D.get_closest_point_to_segment(point,p,p-Vector2(0,depth))))
			if distance<nearest:
				nearest = distance
				found_kind = kind
				found = i
	if found<0:
		return
	if found_kind==Visuals.ELECTRIC_FUNGUS:
		world.electric_caps.remove_at(found)
	else:
		if found_kind==Hazard.Flea.NAME:
			world.flea_colors.erase(world.hazard_positions[found_kind][found])
		if found_kind==Hazard.Worm.NAME:
			world.worm_hearing.erase(world.hazard_positions[found_kind][found])
		if found_kind==Hazard.BAT:
			world.roosts.erase(world.hazard_positions[found_kind][found])
		world.hazard_positions[found_kind].remove_at(found)
		if world.hazard_positions[found_kind].is_empty():
			world.hazard_positions.erase(found_kind)
	status.text = "Cascata di lava rimossa." if lava_only else "Pericolo rimosso."

func _fixed_object_at(c: Vector2i) -> bool:
	var tile := Rect2(Vector2(c),Vector2.ONE)
	var heart: Vector2 = world.site.heart
	if tile.intersects(Rect2(heart-Rush.HEART_HALF,Rush.HEART_HALF*2.)):
		return true
	for nest in world.site.nests:
		if Vector2i(nest.p.floor())==c or (nest.get("respawn",true) and Vector2i(nest.hole.floor())==c):
			return true
	for p: Vector2 in world.fissure_positions:
		if Vector2i(p.floor())==c:
			return true
	return false

func _place_gem(point: Vector2, kind: String, placement: Vector2) -> void:
	var existing := _nearest_gem(point,.3)
	if existing.is_empty() and not placement.is_equal_approx(point):
		existing = _nearest_gem(placement,.3)
	point = placement
	if not existing.is_empty():
		if existing.kind==kind:
			return
		point = existing.p
	if world.blocked(point,Rush.GEM_HALF):
		status.text = "Il diamante deve stare in uno spazio libero."
		return
	if existing.is_empty():
		for nest in world.site.nests:
			if Vector2i(nest.p.floor())==Vector2i(point.floor()):
				status.text = "Qui c'è già un Blob. Scegli un altro punto per il diamante."
				return
	if not existing.is_empty():
		_remove_gem(existing)
	if kind=="blue":
		world.site.diamonds.append(point)
	else:
		world.site.colored_diamonds.append({"p":point,"kind":kind})
	status.text = "Colore del diamante aggiornato." if not existing.is_empty() else "Diamante sciolto posizionato."

func _nearest_gem(point: Vector2, radius: float) -> Dictionary:
	var nearest := radius
	var found := {}
	for i in world.site.diamonds.size():
		var p: Vector2 = world.site.diamonds[i]
		var distance := point.distance_to(p)
		if distance<nearest:
			nearest = distance
			found = {"index":i,"p":p,"kind":"blue"}
	for i in world.site.colored_diamonds.size():
		var gem: Dictionary = world.site.colored_diamonds[i]
		var distance := point.distance_to(gem.p)
		if distance<nearest:
			nearest = distance
			found = {"index":i,"p":gem.p,"kind":gem.kind}
	return found

func _remove_gem(gem: Dictionary) -> void:
	if gem.kind=="blue":
		world.site.diamonds.remove_at(gem.index)
	else:
		world.site.colored_diamonds.remove_at(gem.index)

func _erase_gem(point: Vector2) -> void:
	var gem := _nearest_gem(point,.65)
	if not gem.is_empty():
		_remove_gem(gem)

func _place_enemy(point: Vector2, kind: String) -> void:
	if world.practice_world or not Blobs.HALF.has(kind):
		status.text = "Specie non presente su questo pianeta."
		return
	var cell := Vector2i(point.floor())
	var at := Vector2(cell)+Vector2(.5,.5)
	if world.cells.has(cell):
		status.text = "La cella contiene una roccia."
		return
	if kind!="violet" and world.wet(at):
		status.text = "Il Blob terrestre non può essere posizionato nell'acqua."
		return
	for p: Vector2 in world.site.diamonds:
		if Vector2i(p.floor())==cell:
			status.text = "Qui c'è già un diamante. Scegli un altro punto per il Blob."
			return
	for gem in world.site.colored_diamonds:
		if Vector2i(gem.p.floor())==cell:
			status.text = "Qui c'è già un diamante. Scegli un altro punto per il Blob."
			return
	for nest in world.site.nests:
		if Vector2i(nest.p.floor())==cell:
			status.text = "C'è già un nemico in questo punto."
			return
	if kind=="thief":
		for nest in world.site.nests:
			if nest.kind=="thief":
				nest.p = at
				nest.hole = at
				status.text = "Blob Ladro spostato. Un solo ladro per mappa."
				return
	world.site.nests.append({"kind":kind,"p":at,"hole":at,"respawn":false})
	status.text = "Blob posizionato al centro della cella."

func _erase_enemy(point: Vector2) -> void:
	var cell := Vector2i(point.floor())
	var found := -1
	for i in world.site.nests.size():
		var nest: Dictionary = world.site.nests[i]
		if Vector2i(nest.p.floor())==cell:
			found = i
			break
	if found>=0:
		var nest: Dictionary = world.site.nests[found]
		if nest.get("respawn",true):
			world.fissure_positions.append(nest.hole)
		world.site.nests.remove_at(found)

func _place_fissure(cell: Vector2i, point: Vector2) -> void:
	var at := point
	if world.cells.has(cell+Vector2i(0,-1)):
		at = Vector2(cell.x+.5,cell.y+.53)
	if world.blocked(at,Vector2(.44,.45)) or world.wet(at):
		status.text = "La fenditura richiede spazio libero e asciutto."
		return
	for p: Vector2 in world.fissure_positions:
		if p.distance_to(at)<.85:
			return
	for nest in world.site.nests:
		if nest.get("respawn",true) and nest.hole.distance_to(at)<.85:
			return
	world.fissure_positions.append(at)
	status.text = "Fenditura indipendente posizionata."

func _erase_fissure(point: Vector2) -> void:
	var nearest := 1.
	var found := -1
	var paired := false
	for i in world.fissure_positions.size():
		var distance: float = point.distance_to(world.fissure_positions[i])
		if distance<nearest:
			nearest = distance
			found = i
	for i in world.site.nests.size():
		var nest: Dictionary = world.site.nests[i]
		var distance: float = point.distance_to(nest.hole)
		if nest.get("respawn",true) and distance<nearest:
			nearest = distance
			found = i
			paired = true
	if found>=0:
		if paired:
			world.site.nests[found].respawn = false
		else:
			world.fissure_positions.remove_at(found)
		status.text = "Fenditura rimossa."

func _remove_gems(c: Vector2i) -> void:
	for i in range(world.site.diamonds.size()-1,-1,-1):
		if Vector2i(world.site.diamonds[i].floor())==c:
			world.site.diamonds.remove_at(i)
	for i in range(world.site.colored_diamonds.size()-1,-1,-1):
		if Vector2i(world.site.colored_diamonds[i].p.floor())==c:
			world.site.colored_diamonds.remove_at(i)

func _finish_stroke() -> void:
	for c: Vector2i in world.silk_eggs.keys():
		if not Design.Egg.valid(world,c):
			world.silk_eggs.erase(c)
	for site: Vector2i in world.webs.keys():
		if Design.Trap.fit(world,site)!=world.webs[site]:
			world.webs.erase(site)
	if not stroke_before.is_empty() and stroke_before!=Design.build_patch(base,world):
		if tool>=Fluids.ERASE:
			_check_habitat()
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
	if tool==EDIT_SAND:
		_select_sand(canvas.sand_selected)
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

func _refresh() -> void:
	if world==null:
		return
	_show_darkness()
	_show_weather()
	volume_row.visible=section==7 and not world.practice_world and tool not in PLATE_TOOLS
	if tool!=EDIT_SAND:
		canvas.sand_selected = Canvas.NO_SELECTION
	sand_label.visible = tool in SAND_TOOLS
	sand_label.text = "Fessura di sabbia"
	if canvas.sand_selected!=Canvas.NO_SELECTION:
		sand_label.text += " · %d, %d"%[canvas.sand_selected.x,canvas.sand_selected.y]
	sand_panel.visible = tool==SAND or canvas.sand_selected!=Canvas.NO_SELECTION
	canvas.sand_brush = tool==SAND
	canvas.sand_tools_active = tool in SAND_TOOLS
	canvas.sand_preview = _sand_settings()
	vent_panel.visible=tool in range(VENT,VENT+3)
	canvas.bat_count = BAT_COUNTS.get(tool,Hazard.Colony.COUNT)
	flea_color.visible = tool==FLEA
	hearing.visible = tool==WORM
	if tool!=WORM or not world.hazard_positions.get(Hazard.Worm.NAME,[]).has(canvas.worm_selected):
		canvas.worm_selected = Vector2.INF
	else:
		hearing.set_value_no_signal(world.worm_hearing.get(canvas.worm_selected,Hazard.Worm.HEARING))
	bat_wings.visible = BAT_COUNTS.has(tool)
	bat_wings.max_value = Hazard.Colony.wing_limit(canvas.bat_count)
	plant_size.visible = section==PLANTS_SECTION and tool!=ERASE_CRYSTAL
	canvas.flora_eraser = tool==NO_GRASS or (tool==ERASE_CRYSTAL and section==PLANTS_SECTION)
	canvas.grass_eraser = tool==NO_GRASS
	canvas.brush_icon = _tool_icon(tool) if tool>=LADDER else ""
	canvas.steel_brush = tool if Map.STEEL_WIDTH.has(tool) else 0
	var rail := canvas.brush_icon.trim_prefix("hazard:") in Hazard.Welder.TYPES
	radius_row.visible = section not in [PLANTS_SECTION,GRASS_SECTION] and tool!=WORM and tool not in SAND_TOOLS and tool not in PLATE_TOOLS and not rail and Map.STEEL_WIDTH.get(tool,1)==1
	if rail and canvas.hover.x!=-999:
		_cursor(canvas.hover)
	canvas.gem_brush = GEM_KINDS.has(tool)
	canvas.brush_radius = brush_radius if radius_row.visible and (tool<GEM or tool==Fluids.ERASE or tool>=Fluids.FIRST) else 0
	canvas.liquid_preview.clear()
	if section==7 and not world.practice_world:
		fill_button.text="Riempi cavità · "+Fluids.Catalog.TYPES[liquid_kind].label
		if tool>=Fluids.ERASE:
			_preview_liquid(canvas.hover)
	canvas.refresh_hazards()
	undo_button.disabled = undo_stack.is_empty()
	redo_button.disabled = redo_stack.is_empty()
	var patch := Design.build_patch(base,world)
	var changed: bool = patch!=saved
	var aligned: bool = patch==published
	save_button.text = "Salva •" if changed else "Salva"
	push_button.disabled = aligned
	alignment.text = "%s   ·   %s   ·   %s"%[Design.WORLDS[index],"● Allineata al gioco" if aligned else "● Diversa dalla mappa ufficiale", "Modifiche da salvare" if changed else "Bozza salvata" if not aligned else "Nessuna modifica in sospeso"]
	alignment.modulate = Color("8df0b8") if aligned and not changed else Color("ffc67a")
	var blue: int = world.site.diamonds.size()
	for material in world.cells.values():
		if material==Map.CYAN:
			blue += Map.Gems.TIERS.blue.pieces
	var goal := preload("res://arcade/ocra_tutorial.gd").BLUE_GOAL if world.practice_world else (Rush.Expedition.GOAL if world.expedition_world else 0)
	summary.text = "%s  ·  %d celle modificate  ·  %d diamanti blu potenziali  ·  %d scale  ·  %d nemici%s"%[Design.WORLDS[index],patch.terrain.size(),blue,world.ladders.size(),world.site.nests.size()+(1 if world.practice_world else 0),"  ⚠ Obiettivo: %d blu"%goal if goal>0 and blue<goal else ""]
	summary.modulate = Color("ffb682") if goal>0 and blue<goal else Color("8baabf")

func _save() -> void:
	var patch := Design.build_patch(base,world)
	var result := Design.save(base,patch,draft_directory)
	if result==OK:
		saved = patch
		status.text = "Bozza salvata sul computer."
	else:
		status.text = "Salvataggio non riuscito · "+error_string(result)
	_refresh()

func _push() -> void:
	var patch := Design.build_patch(base,world)
	var result := Design.save(base,patch,draft_directory)
	if result==OK:
		saved = patch
		result = Design.save(base,patch,published_directory)
	if result==OK:
		published = patch
		status.text = "Mappa pubblicata. Disponibile dalle prossime spedizioni."
	else:
		status.text = "Pubblicazione non riuscita · "+error_string(result)
	_refresh()

func _pull() -> void:
	published = _read_published()
	if Design.build_patch(base,world)==published and saved==published:
		status.text = "La mappa è già allineata al gioco."
		_refresh()
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Recupera mappa ufficiale"
	dialog.dialog_text = "Sostituire la bozza di %s con la mappa in gioco? Le modifiche non pubblicate andranno perse."%Design.WORLDS[index]
	dialog.get_ok_button().text = "Sostituisci bozza"
	root_ui.add_child(dialog)
	dialog.confirmed.connect(_apply_pull)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()

func _apply_pull() -> void:
	var patch := _read_published()
	var result := Design.save(base,patch,draft_directory)
	if result!=OK:
		status.text = "Recupero non riuscito · "+error_string(result)
		return
	published = patch
	saved = patch
	undo_stack.clear()
	redo_stack.clear()
	stroke_before = {}
	_restore(patch)
	status.text = "Bozza aggiornata alla mappa ufficiale."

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
	test_layer.add_child(return_button)
	return_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	return_button.offset_left = -192.
	return_button.offset_right = -18.
	return_button.offset_top = -96.
	return_button.offset_bottom = -58.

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

func _visual_library() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Grafica del gioco · catalogo condiviso"
	dialog.get_ok_button().text = "Chiudi"
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(740,480)
	dialog.add_child(content)
	var search := LineEdit.new()
	search.placeholder_text = "Cerca un modello o un'icona…"
	content.add_child(search)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var ids := Visuals.model_ids()+Visuals.item_ids()
	var cards: Array[Control] = []
	var search_terms: Array[String] = []
	for id in ids:
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(134,88)
		grid.add_child(card)
		cards.append(card)
		var icon := TextureRect.new()
		icon.texture = Visuals.texture(id)
		icon.custom_minimum_size = Vector2(72,59)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(icon)
		var label := Label.new()
		var title: String = id.replace("enemy:","Blob ").replace("hazard:","").replace("_"," ")
		label.text = Hazard.DISPLAY_NAMES.get(title,title)
		search_terms.append((label.text+" "+id.replace("_"," ")).to_lower())
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",12)
		card.add_child(label)
	search.text_changed.connect(func(value: String):
		for i in cards.size():
			cards[i].visible = value.is_empty() or search_terms[i].contains(value.to_lower())
	)
	root_ui.add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
func _back_to_launcher() -> void:
	if not launcher_requested.get_connections().is_empty():
		launcher_requested.emit()
		return
	var changed := Design.build_patch(base,world)
	var dirty: bool = changed!=saved
	for key in drafts:
		if key!=index:
			var draft: Dictionary = drafts[key].patch
			if draft!=drafts[key].saved:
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
	if simulating:
		if event is InputEventKey:
			if event.pressed and event.keycode==KEY_ESCAPE:
				simulating=false
			get_viewport().set_input_as_handled()
		return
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
