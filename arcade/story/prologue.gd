extends CanvasLayer
## All animation is sampled from one clock, including the sky and ship.
const Cabin = preload("res://arcade/vista/cabin.gd")
const Text = preload("res://arcade/story/text.gd")
const CONFIG := "user://prologue.cfg"
const DEFAULT_CUT = preload("res://arcade/story/prologue_cut.tres")
var settings_path := CONFIG
var opening := 11.
var panorama := 17.
var hold := 3.
var title_start := 1.05
var title_length := 8.31
var portal_rise := 2.1
var portal_length := 4.2
var portal_hold: float:
	get: return maxf(0.,portal_length-portal_rise-portal_close)
var rise_curve := 3
var close_curve := 3
var portal_length_field: SpinBox
var close_field: SpinBox
var portal_close := 1.25
var rise_field: SpinBox
var launch_length := 2.2
var ship_turns := 2.
const SHIP_SETTLE_SECONDS := .46
const SHIP_DRIFT_RAMP := 4.
const SHIP_DRIFT_SPEED := 4.
const SHIP_ROLL_AXIS := Vector3(.29,-.34,-.89)
const CAPTION_TRACK := 3
const PAN_TRACK := 4
const DEPARTURE_TRACK := 5
const DEPARTURE_LEAD := 5.
# The sky shader uses right, down and forward for its world axes.
const OCRA_BEARING := -.98
const OCRA_SUN := Vector3(.83,-.65,.25)
var departure_delay := 0.
var departure_length := 5.2
var departure_pitch := 6.
var departure_ready: float:
	get: return maxf(maxf(pan_start+panorama+hold,opening+portal_length),ship_caption_start+ship_caption_length)
var departure_start: float:
	get: return departure_ready+departure_delay
var departure_motion_start: float:
	get: return pan_start+panorama+hold-DEPARTURE_LEAD
var departure_delay_field: SpinBox
var departure_length_field: SpinBox
var ship_caption := ""
var ship_caption_speaker := 1
const ROBBIE_TEXT_COLOR := Color("9eeeff")
const PILOT_TEXT_COLOR := Color("ffe6bd")
var ship_caption_length := 4.
var ship_caption_delay := 0.
var caption_delay_field: SpinBox
var caption_length_field: SpinBox
var ship_settled: float:
	get: return breakout+launch_length+SHIP_SETTLE_SECONDS
var ship_caption_start: float:
	get: return ship_settled+ship_caption_delay
var pan_angle := 48.13
var pan_delay := 0.
var pan_start: float:
	get: return breakout+launch_length+pan_delay
var drag_lane := -1
var drag_edge := 0
var drag_x := 0.
var drag_seconds := 0.
var drag_arrival := 0.
var drag_bounds := Vector2.ZERO
var dragged := false
var title_start_field: SpinBox
var title_length_field: SpinBox
var portal_start_field: SpinBox
var launch_length_field: SpinBox
var pan_delay_field: SpinBox
var pan_length_field: SpinBox
const HANDLE_PX := 7.
const TAKE_KEYS := ["TITLE_EVENT","PORTAL_EVENT","SHIP_EVENT","SHIP_CAPTION_EVENT","PANORAMA","DEPARTURE_EVENT"]
const MAX_DIALOGUE_START := 240.
var timeline_scroll := ScrollContainer.new()
var event_list := VBoxContainer.new()
var timeline_markers: Array[Button] = []
var next_line_id := 1
var selected_line: Dictionary = {}
var line_start_field: SpinBox
var line_length_field: SpinBox
var timeline := Control.new()
var arrival_field: SpinBox
var preview_start := 0.
var preview_loop := true
var preview_end := 0.
var breakout: float:
	get: return opening+portal_rise
var duration: float:
	get:
		var end := departure_start+departure_length
		for entry in captions:
			end = maxf(end,float(entry.start)+float(entry.length))
		return end
var editor := PanelContainer.new()
var editor_active := false
var controls := VBoxContainer.new()
var tabs := TabContainer.new()
var lines := VBoxContainer.new()
var dialogue: Label
var captions: Array[Dictionary] = []
var opening_view := Vector4(0.,-3.,42.,42.)
var previewing := false
var status := Label.new()
var timecode := Label.new()
var cfg := ConfigFile.new()
var scrub := HSlider.new()
const SIZE := Vector2(1280,720)
var drift := preload("res://arcade/story/drift.gd").new()
var space := ShaderMaterial.new()
var cabin := Cabin.new()
var pivot := Node3D.new()
var sound := AudioStreamPlayer.new()
var clock := 0.
var subtitles := Node2D.new()
var location: Label
var galaxy: Label
var fade := ColorRect.new()
signal finished
signal game_requested

func _ready() -> void:
	layer = 50
	var sky := ColorRect.new()
	sky.size = SIZE
	space.shader = preload("res://arcade/story/space.gdshader")
	sky.material = space
	add_child(sky)
	_build_ship()
	add_child(drift)
	add_child(subtitles)
	location = _caption(&"INTRO_LOCATION",23,3,548,Color("a7dee9"),500)
	galaxy = _caption(&"INTRO_GALAXY",37,4,589,Color("ffede0"),600)
	dialogue = _caption(&"",25,0,638,Color("d2f9ff"),400)
	dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_constant_override("shadow_outline_size",3)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color.BLACK
	fade.size = SIZE
	add_child(fade)
	add_child(sound)
	_controls()
	_replay()

func _caption(key: StringName, px: int, tracking: int, y: float, ink: Color, weight: int) -> Label:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Avenir Next","Century Gothic","DejaVu Sans"])
	face.font_weight = weight
	var spaced := FontVariation.new()
	spaced.base_font = face
	spaced.spacing_glyph = tracking
	spaced.variation_transform = Transform2D(Vector2(1.09,0),Vector2.DOWN,Vector2.ZERO)
	var label := Label.new()
	label.text = Text.line(key).to_upper()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_override("font",spaced)
	while px>14 and spaced.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>1080.:
		px -= 1
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_shadow_color",Color("020520"))
	label.add_theme_constant_override("shadow_outline_size",5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.position = Vector2(85,y)
	label.size = Vector2(1110,60)
	subtitles.add_child(label)
	return label

func _build_ship() -> void:
	var frame := SubViewportContainer.new()
	frame.size = SIZE
	add_child(frame)
	var stage := SubViewport.new()
	stage.size = Vector2i(SIZE)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 42.
	stage.add_child(camera)
	stage.add_child(pivot)
	cabin.build(pivot,false)
	cabin.lander.position = Vector3(0,-Cabin.HULL_CENTER,0)

func _load_cut() -> void:
	for section in ["shots","dialogue","ship_caption","dialogue_counter"]:
		var shipped: Dictionary = DEFAULT_CUT.get(section).duplicate(true)
		for key in shipped:
			cfg.set_value(section,key,shipped[key])
	if settings_path.is_empty():
		return
	var overrides := ConfigFile.new()
	if overrides.load(settings_path)!=OK:
		return
	for section in overrides.get_sections():
		for key in overrides.get_section_keys(section):
			cfg.set_value(section,key,overrides.get_value(section,key))

func _controls() -> void:
	_load_cut()
	var saved = cfg.get_value("shots","opening_view",opening_view)
	if saved is Vector4:
		opening_view = saved.clamp(Vector4(-8,-8,32,32),Vector4(4,4,44,44))
	var saved_lines = cfg.get_value("dialogue",Text.language,[])
	var counter = cfg.get_value("dialogue_counter",Text.language,1)
	if counter is int:
		next_line_id = maxi(1,counter)
	if saved_lines is Array:
		for entry in saved_lines:
			if entry is Dictionary and entry.get("text") is String:
				var id := int(_read_number(entry,"id",float(next_line_id),1.,999999.))
				next_line_id = maxi(next_line_id,id+1)
				captions.append({
					"id": id,
					"speaker": int(_read_number(entry,"speaker",0.,0.,1.)),
					"start": _read_number(entry,"start",2.,0.,MAX_DIALOGUE_START),
					"length": _read_number(entry,"length",3.,.5,60.),
					"text": entry.text.left(140)
				})
	editor.position = Vector2(26,61)
	editor.custom_minimum_size.x = 1228.
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("101a3280")
	panel.border_color = Color("5e86a8")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(14)
	panel.set_content_margin_all(15.)
	editor.add_theme_stylebox_override("panel",panel)
	add_child(editor)
	editor.add_child(controls)
	controls.add_theme_constant_override("separation",8)
	var tab_background := StyleBoxEmpty.new()
	tab_background.set_content_margin_all(6.)
	tabs.add_theme_stylebox_override("panel",tab_background)
	tabs.use_hidden_tabs_for_min_size = false
	var editor_theme := Theme.new()
	editor_theme.set_color("font_shadow_color","Label",Color("020615"))
	editor_theme.set_constant("shadow_outline_size","Label",4)
	editor.theme = editor_theme
	for setting in [
		["title_start",1.05,0.,60.],["title_length",8.31,1.,60.],
		["portal_rise",2.1,.5,20.],["portal_close",1.25,.25,20.],
		["rise_curve",3.,0.,3.],["close_curve",3.,0.,3.],
		["departure_delay",0.,0.,30.],["departure_length",5.2,1.5,20.],["departure_pitch",6.,0.,16.],
		["ship_caption_speaker",1.,0.,1.],["ship_caption_delay",0.,0.,30.],["ship_caption_length",4.,.5,20.],["launch_length",2.2,.5,15.],["ship_turns",2.,0.,3.],["pan_angle",48.13,38.,56.],["pan_delay",0.,0.,30.]
	]:
		var key: String = setting[0]
		set(key,_read_number({key:cfg.get_value("shots",key,setting[1])},
			key,setting[1],setting[2],setting[3]))
	ship_turns = roundf(ship_turns)
	var saved_caption = cfg.get_value("ship_caption",Text.language,"")
	if saved_caption is String:
		ship_caption = saved_caption.left(140)
	var previous_hold := _read_number(
		{"hold":cfg.get_value("shots","portal_hold",.85)},"hold",.85,0.,20.)
	portal_length = _read_number(
		{"length":cfg.get_value("shots","portal_length",portal_rise+previous_hold+portal_close)},
		"length",4.2,portal_rise+portal_close,60.)
	opening = _read_number({"opening":cfg.get_value("shots","opening",11.)},"opening",11.,5.,60.)
	var timeline_row := HBoxContainer.new()
	timeline_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	controls.add_child(timeline_scroll)
	timeline_scroll.add_child(timeline_row)
	event_list.add_theme_constant_override("separation",3)
	timeline_row.add_child(event_list)
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.draw.connect(_draw_timeline)
	timeline.gui_input.connect(_timeline_input)
	timeline_row.add_child(timeline)
	_rebuild_timeline()
	controls.add_child(tabs)
	var first := VBoxContainer.new()
	tabs.add_child(first)
	tabs.set_tab_title(0,_take_label(0))
	var title_row := HBoxContainer.new()
	first.add_child(title_row)
	title_start_field = _number(title_row,"LINE_START",title_start,0.,60.,.01,func(v): title_start = v; _refresh())
	title_length_field = _number(title_row,"SHOT_SECONDS",title_length,1.,60.,.01,func(v): title_length = v; _refresh())
	var camera_label := Label.new()
	camera_label.text = Text.line("OPENING_CAMERA")
	first.add_child(camera_label)
	for i in 2:
		var row := HBoxContainer.new()
		first.add_child(row)
		_number(row,"CAM_START" if i==0 else "CAM_END",opening_view[i],-8.,4.,.5,
			func(v): opening_view[i] = v; _refresh())
		_number(row,"CAM_FOV",opening_view[i+2],32.,44.,.5,
			func(v): opening_view[i+2] = v; _refresh())
	var portal := VBoxContainer.new()
	tabs.add_child(portal)
	tabs.set_tab_title(1,_take_label(1))
	var portal_row := HBoxContainer.new()
	portal.add_child(portal_row)
	portal_start_field = _number(portal_row,"LINE_START",opening,5.,60.,.1,func(v): opening = v; _refresh())
	portal_length_field = _number(portal_row,"SHOT_SECONDS",portal_length,portal_rise+portal_close,60.,.01,
		func(v): portal_length = v; _refresh())
	var opening_row := HBoxContainer.new()
	portal.add_child(opening_row)
	rise_field = _number(opening_row,"PORTAL_OPENING",portal_rise,.5,20.,.01,
		func(v): portal_rise = v; _refresh())
	_curve_options(opening_row,rise_curve,func(i): rise_curve = i; _refresh())
	var closing_row := HBoxContainer.new()
	portal.add_child(closing_row)
	close_field = _number(closing_row,"PORTAL_CLOSE",portal_close,.25,20.,.01,
		func(v): portal_close = v; _refresh())
	_curve_options(closing_row,close_curve,func(i): close_curve = i; _refresh())
	var ship_panel := VBoxContainer.new()
	tabs.add_child(ship_panel)
	var ship := HBoxContainer.new()
	ship_panel.add_child(ship)
	tabs.set_tab_title(2,_take_label(2))
	arrival_field = _number(ship,"LINE_START",breakout,opening+.5,opening+20.,.01,
		func(v): portal_rise = v-opening; _refresh())
	launch_length_field = _number(ship,"SHIP_EXIT_SECONDS",launch_length,.5,15.,.01,
		func(v): launch_length = v; _refresh())
	launch_length_field.tooltip_text = Text.line("SHIP_EXIT_HELP")
	_number(ship,"SHIP_TURNS",ship_turns,0.,3.,1.,func(v): ship_turns = v; _refresh())
	var caption_row := HBoxContainer.new()
	tabs.add_child(caption_row)
	tabs.set_tab_title(CAPTION_TRACK,_take_label(CAPTION_TRACK))
	_add_speaker_select(caption_row,ship_caption_speaker,func(i): ship_caption_speaker = i; _refresh())
	caption_delay_field = _number(caption_row,"CAPTION_DELAY",ship_caption_delay,0.,30.,.01,
		func(v): ship_caption_delay = v; _refresh())
	var caption_input := LineEdit.new()
	caption_input.placeholder_text = Text.line("SHIP_CAPTION")
	caption_input.max_length = 140
	caption_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption_input.text = ship_caption
	caption_input.text_changed.connect(func(value): ship_caption = value; _refresh())
	caption_row.add_child(caption_input)
	caption_length_field = _number(caption_row,"CAPTION_SECONDS",ship_caption_length,.5,20.,.1,
		func(v): ship_caption_length = v; _refresh())
	var pan := HBoxContainer.new()
	tabs.add_child(pan)
	tabs.set_tab_title(PAN_TRACK,_take_label(PAN_TRACK))
	pan_delay_field = _number(pan,"PAN_DELAY",pan_delay,0.,30.,.01,func(v): pan_delay = v; _refresh())
	for key in ["panorama","hold"]:
		var minimum := 5. if key=="panorama" else 0.
		var value = cfg.get_value("shots",key,get(key))
		if typeof(value) in [TYPE_FLOAT,TYPE_INT]:
			set(key,clampf(value,minimum,40.))
		var field := _number(pan,"PAN_SECONDS" if key=="panorama" else "HOLD",
			get(key),minimum,40.,.01,func(v): set(key,v); _refresh())
		if key=="panorama":
			pan_length_field = field
	_number(pan,"PAN_ANGLE",pan_angle,38.,56.,.01,func(v): pan_angle = v; _refresh())
	var departure := HBoxContainer.new()
	tabs.add_child(departure)
	tabs.set_tab_title(DEPARTURE_TRACK,_take_label(DEPARTURE_TRACK))
	departure_delay_field = _number(departure,"DEPARTURE_DELAY",departure_delay,0.,30.,.01,
		func(v): departure_delay = v; _refresh())
	departure_length_field = _number(departure,"SHOT_SECONDS",departure_length,1.5,20.,.01,
		func(v): departure_length = v; _refresh())
	_number(departure,"DEPARTURE_PITCH",departure_pitch,0.,16.,.1,func(v): departure_pitch = v; _refresh())
	tabs.tab_changed.connect(func(index):
		selected_line = {}
		_show_lines()
		var bounds := _event_times()[index]
		if clock<bounds.x or clock>=bounds.y:
			_jump_to(bounds.x)
		else:
			_stop_preview()
			_update_events(clock))
	var dialogue_row := HBoxContainer.new()
	controls.add_child(dialogue_row)
	_button(dialogue_row,"ADD_LINE",_add_dialogue)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_row.add_child(lines)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	controls.add_child(actions)
	_button(actions,"PREVIEW_SELECTED",func():
		var bounds := _event_times()[tabs.current_tab]
		if not selected_line.is_empty():
			bounds = Vector2(selected_line.start,float(selected_line.start)+float(selected_line.length))
		if bounds.y>bounds.x:
			var start := bounds.x
			var end := bounds.y
			if selected_line.is_empty():
				if tabs.current_tab==2:
					end = minf(duration,ship_settled+SHIP_DRIFT_RAMP)
				elif tabs.current_tab==DEPARTURE_TRACK:
					start = departure_motion_start
			_preview_range(start,end))
	_button(actions,"PREVIEW_ALL",func(): _preview_range(0.,duration))
	_button(actions,"STOP_PREVIEW",_stop_preview)
	_button(actions,"SAVE_PLAY",_save)
	_button(actions,"PLAY_GAME",func(): _stop_preview(); game_requested.emit())
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_color_override("font_color",Color("ffcc80"))
	actions.add_child(status)
	timecode.add_theme_color_override("font_color",Color("a7dee9"))
	actions.add_child(timecode)
	scrub.step = .01
	scrub.value_changed.connect(func(t):
		if previewing:
			_stop_preview()
		seek(t))
	controls.add_child(scrub)
	editor.hide()

func _take_label(index: int) -> String:
	return "%02d · %s"%[index+1,Text.line(TAKE_KEYS[index])]

func _dialogue_id(entry: Dictionary) -> String:
	return "B%02d"%int(entry.get("id",0))

func _speaker(entry: Dictionary) -> String:
	return "Robbie" if int(entry.speaker)==0 else Text.line("PILOT")

func _add_speaker_select(row: Container,selected: int,changed: Callable) -> void:
	var speaker := OptionButton.new()
	speaker.add_item("Robbie")
	speaker.add_item(Text.line("PILOT"))
	speaker.select(selected)
	speaker.item_selected.connect(changed)
	row.add_child(speaker)

func _subtitle_color(speaker: int) -> Color:
	return ROBBIE_TEXT_COLOR if speaker==0 else PILOT_TEXT_COLOR

func _rebuild_timeline() -> void:
	for child in event_list.get_children():
		event_list.remove_child(child)
		child.queue_free()
	timeline_markers.clear()
	for i in TAKE_KEYS.size()+captions.size():
		var marker := Button.new()
		marker.custom_minimum_size = Vector2(365.,25.)
		marker.alignment = HORIZONTAL_ALIGNMENT_LEFT
		marker.pressed.connect(func(): _select_lane(i,_lane_bounds(i).x))
		event_list.add_child(marker)
		timeline_markers.append(marker)
	timeline.custom_minimum_size.y = 28.*timeline_markers.size()
	timeline_scroll.custom_minimum_size.y = minf(timeline.custom_minimum_size.y,196.)

func _lane_bounds(index: int) -> Vector2:
	if index<TAKE_KEYS.size():
		return _event_times()[index]
	var entry := captions[index-TAKE_KEYS.size()]
	return Vector2(entry.start,float(entry.start)+float(entry.length))

func _select_lane(index: int,time: float) -> void:
	if index<TAKE_KEYS.size():
		selected_line = {}
		_show_lines()
		_select_event(index,time)
	else:
		selected_line = captions[index-TAKE_KEYS.size()]
		_show_lines()
		_jump_to(time)

func _timeline_seconds() -> float:
	return drag_seconds if drag_lane>=0 else duration

func _timeline_lane(at: Vector2) -> int:
	return clampi(floori(at.y/maxf(1.,timeline.size.y)*timeline_markers.size()),0,timeline_markers.size()-1)

func _timeline_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pixels_per_second := timeline.size.x/_timeline_seconds()
		if drag_lane>=0 and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			var movement: float = event.position.x-drag_x
			if dragged or absf(movement)>=4.:
				dragged = true
				var delta := snappedf(movement/maxf(1.,pixels_per_second),.01)
				if drag_lane<TAKE_KEYS.size():
					_edit_event(drag_lane,drag_edge,drag_bounds,delta,drag_arrival)
				else:
					_edit_dialogue(captions[drag_lane-TAKE_KEYS.size()],drag_edge,drag_bounds,delta)
				var bounds := _lane_bounds(drag_lane)
				clock = bounds.y if drag_edge==1 else bounds.x
				_refresh()
				timeline.accept_event()
			return
		var bounds := _lane_bounds(_timeline_lane(event.position))*pixels_per_second
		var hit := _timeline_hit(event.position.x,bounds)
		timeline.mouse_default_cursor_shape = Control.CURSOR_ARROW
		if hit==0:
			timeline.mouse_default_cursor_shape = Control.CURSOR_MOVE
		elif hit!=2:
			timeline.mouse_default_cursor_shape = Control.CURSOR_HSIZE
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		drag_lane = -1
		timeline.queue_redraw()
		return
	var lane := _timeline_lane(event.position)
	var seconds := duration
	var width := maxf(1.,timeline.size.x)
	var bounds := _lane_bounds(lane)
	var hit := _timeline_hit(event.position.x,bounds*width/seconds)
	_select_lane(lane,clampf(event.position.x/width,0.,1.)*seconds)
	if hit!=2:
		drag_lane = lane
		drag_edge = hit
		drag_x = event.position.x
		drag_seconds = seconds
		drag_arrival = breakout
		drag_bounds = bounds
		dragged = false
	timeline.accept_event()

func _timeline_hit(x: float,bounds: Vector2) -> int:
	var grip := minf(HANDLE_PX,(bounds.y-bounds.x)*.34)
	if x<bounds.x-grip or x>bounds.y+grip:
		return 2
	if absf(x-bounds.x)<=grip:
		return -1
	if absf(x-bounds.y)<=grip:
		return 1
	return 0

func _edit_event(lane: int,edge: int,bounds: Vector2,delta: float,original_arrival: float) -> void:
	var start := bounds.x
	var end := bounds.y
	var length := end-start
	match lane:
		0:
			if edge==0:
				title_start = clampf(start+delta,0.,minf(60.,maxf(0.,_timeline_seconds()-length)))
			elif edge<0:
				title_start = clampf(start+delta,maxf(0.,end-60.),minf(60.,end-1.))
				title_length = end-title_start
			else:
				title_length = clampf(length+delta,1.,minf(60.,maxf(1.,_timeline_seconds()-start)))
		1:
			if edge==0:
				opening = clampf(start+delta,5.,60.)
			elif edge<0:
				opening = clampf(start+delta,maxf(5.,maxf(end-60.,original_arrival-20.)),
					minf(60.,minf(original_arrival-.5,end-portal_close-.5)))
				portal_length = end-opening
				portal_rise = original_arrival-opening
			else:
				portal_length = clampf(length+delta,portal_rise+portal_close,60.)
		2:
			if edge==0:
				portal_rise = clampf(start+delta-opening,.5,minf(20.,portal_length-portal_close))
			elif edge<0:
				var arrival := clampf(start+delta,maxf(opening+.5,end-15.),
					minf(opening+20.,minf(opening+portal_length-portal_close,end-.5)))
				portal_rise = arrival-opening
				launch_length = end-arrival
			else:
				launch_length = clampf(length+delta,.5,15.)
		CAPTION_TRACK:
			if edge==0:
				ship_caption_delay = clampf(start+delta-ship_settled,0.,30.)
			elif edge<0:
				var begin := clampf(start+delta,maxf(ship_settled,end-20.),
					minf(ship_settled+30.,end-.5))
				ship_caption_delay = begin-ship_settled
				ship_caption_length = end-begin
			else:
				ship_caption_length = clampf(length+delta,.5,20.)
		PAN_TRACK:
			var earliest := breakout+launch_length
			if edge==0:
				pan_delay = clampf(start+delta-earliest,0.,30.)
			elif edge<0:
				var begin := clampf(start+delta,maxf(earliest,end-hold-40.),
					minf(earliest+30.,end-hold-5.))
				pan_delay = begin-earliest
				panorama = end-begin-hold
			else:
				panorama = clampf(length+delta-hold,5.,40.)
		DEPARTURE_TRACK:
			if edge==0:
				departure_delay = clampf(start+delta-departure_ready,0.,30.)
			elif edge<0:
				var begin := clampf(start+delta,maxf(departure_ready,end-20.),
					minf(departure_ready+30.,end-1.5))
				departure_delay = begin-departure_ready
				departure_length = end-begin
			else:
				departure_length = clampf(length+delta,1.5,20.)

func _select_event(index: int,time: float) -> void:
	tabs.set_block_signals(true)
	tabs.current_tab = index
	tabs.set_block_signals(false)
	_jump_to(time)

func _jump_to(time: float) -> void:
	_stop_preview()
	scrub.set_value_no_signal(time)
	seek(time)

func _event_times() -> Array[Vector2]:
	return [
		Vector2(title_start,minf(title_start+title_length,duration)),
		Vector2(opening,opening+portal_length),
		Vector2(breakout,breakout+launch_length),
		Vector2(ship_caption_start,ship_caption_start+ship_caption_length),
		Vector2(pan_start,pan_start+panorama+hold),
		Vector2(departure_start,departure_start+departure_length)
	]

func _update_events(t: float) -> void:
	if not editor.visible:
		return
	timeline.queue_redraw()
	for i in timeline_markers.size():
		var marker := timeline_markers[i]
		var bounds := _lane_bounds(i)
		var active := t>=bounds.x and t<bounds.y
		var label: String
		var selected: bool
		if i<TAKE_KEYS.size():
			label = _take_label(i)
			selected = i==tabs.current_tab and selected_line.is_empty()
		else:
			var entry := captions[i-TAKE_KEYS.size()]
			label = "%s · %s"%[_dialogue_id(entry),_speaker(entry)]
			selected = is_same(entry,selected_line)
		var text := "%s  %s  %.2f – %.2f s"%["●" if active else "○",label,bounds.x,bounds.y]
		if marker.text!=text:
			marker.text = text
		marker.modulate = Color("9bf3ff") if active or selected else Color.WHITE

func _draw_timeline() -> void:
	var width := timeline.size.x/_timeline_seconds()
	var colors := [Color("efc077"),Color("c097ff"),Color("62e5ff"),Color("a7dee9"),Color("9ee8ae"),Color("f2b08a")]
	for i in timeline_markers.size():
		var bounds := _lane_bounds(i)
		var lane_height := timeline.size.y/timeline_markers.size()
		var y := lane_height*i+5.
		timeline.draw_rect(Rect2(0.,y,timeline.size.x,lane_height-10.),Color("070e21a0"))
		if i==1:
			var start := opening
			var phases := [portal_rise,portal_hold,portal_close]
			var phase_colors := [Color("9d72d4"),Color("e2beff"),Color("7940b6")]
			for j in phases.size():
				var length: float = phases[j]
				timeline.draw_rect(Rect2(start*width,y,length*width,lane_height-10.),phase_colors[j])
				start += length
		elif bounds.y>bounds.x:
			timeline.draw_rect(Rect2(bounds.x*width,y,(bounds.y-bounds.x)*width,lane_height-10.),colors[i] if i<colors.size() else Color("f6cb9f"))
		var left := bounds.x*width
		var right := bounds.y*width
		if right-left>HANDLE_PX*2.:
			for grip in [left+3.,right-3.]:
				timeline.draw_line(Vector2(grip,y+3.),Vector2(grip,y+lane_height-13.),Color("101c408c"),2.)
	var x := clampf(clock,0.,_timeline_seconds())*width
	timeline.draw_line(Vector2(x,0.),Vector2(x,timeline.size.y),Color.WHITE,2.)

func _curve_options(row: HBoxContainer,selected: int,changed: Callable) -> void:
	var options := OptionButton.new()
	for key in ["LINEAR","EASE_IN","EASE_OUT","EASE_IN_OUT"]:
		options.add_item(Text.line(key))
	options.select(selected)
	options.item_selected.connect(changed)
	row.add_child(options)

func _portal_progress(t: float, curve: int) -> float:
	var progress := clampf(t,0.,1.)
	match curve:
		1: return progress*progress
		2: return 1.-(1.-progress)*(1.-progress)
		3: return smoothstep(0.,1.,progress)
		_: return progress

func _read_number(data: Dictionary,key: String,fallback: float,minimum: float,maximum: float) -> float:
	var value = data.get(key,fallback)
	if typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(value)):
		return clampf(float(value),minimum,maximum)
	return fallback

func _number(row: Control,key: String,value: float,minimum: float,maximum: float,step: float,changed: Callable) -> SpinBox:
	var label := Label.new()
	label.text = Text.line(key)
	row.add_child(label)
	var box := SpinBox.new()
	box.min_value = minimum
	box.max_value = maximum
	box.step = step
	box.value = value
	box.value_changed.connect(changed)
	row.add_child(box)
	return box

func _button(row: Control,key: String,action: Callable) -> void:
	var button := Button.new()
	button.text = Text.line(key)
	button.pressed.connect(action)
	row.add_child(button)

func _add_dialogue() -> void:
	var start := clampf(snappedf(clock,.01),0.,MAX_DIALOGUE_START)
	var entry := {"id":next_line_id,"speaker":0,"start":start,"length":3.,"text":""}
	next_line_id += 1
	captions.append(entry)
	selected_line = entry
	_rebuild_timeline()
	_show_lines(true)
	_refresh()
	_reveal_dialogue_marker.call_deferred(timeline_markers.back())

func _reveal_dialogue_marker(marker: Button) -> void:
	if is_instance_valid(marker) and timeline_scroll.is_ancestor_of(marker):
		timeline_scroll.ensure_control_visible(marker)

func _focus_dialogue_field(field: LineEdit) -> void:
	if is_instance_valid(field) and lines.is_ancestor_of(field):
		field.grab_focus()

func _edit_dialogue(entry: Dictionary,edge: int,bounds: Vector2,delta: float) -> void:
	if edge==0:
		entry.start = clampf(bounds.x+delta,0.,MAX_DIALOGUE_START)
	elif edge<0:
		var start := clampf(bounds.x+delta,maxf(0.,bounds.y-60.),minf(MAX_DIALOGUE_START,bounds.y-.5))
		entry.start = start
		entry.length = bounds.y-start
	else:
		entry.length = clampf(bounds.y-bounds.x+delta,.5,60.)

func _show_lines(focus_text := false) -> void:
	for child in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	line_start_field = null
	line_length_field = null
	if selected_line.is_empty():
		return
	var entry := selected_line
	var row := HBoxContainer.new()
	lines.add_child(row)
	var number := Label.new()
	number.text = _dialogue_id(entry)
	row.add_child(number)
	_add_speaker_select(row,int(entry.speaker),func(i): entry.speaker = i; _refresh())
	line_start_field = _number(row,"LINE_START",float(entry.start),0.,MAX_DIALOGUE_START,.01,
		func(v): entry.start = v; _refresh())
	line_length_field = _number(row,"SHOT_SECONDS",float(entry.length),.5,60.,.01,
		func(v): entry.length = v; _refresh())
	var field := LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.max_length = 140
	field.placeholder_text = Text.line("LINE_TEXT")
	field.text = entry.text
	field.text_changed.connect(func(v): entry.text = v; _refresh())
	row.add_child(field)
	if focus_text:
		_focus_dialogue_field.call_deferred(field)
	_button(row,"DELETE_LINE",func():
		captions.erase(entry)
		selected_line = {}
		_rebuild_timeline()
		_show_lines()
		_refresh())

func _refresh() -> void:
	if previewing:
		_stop_preview()
	if title_start_field:
		title_start_field.set_value_no_signal(title_start)
		title_length_field.set_value_no_signal(title_length)
		portal_start_field.set_value_no_signal(opening)
		launch_length_field.set_value_no_signal(launch_length)
		pan_delay_field.set_value_no_signal(pan_delay)
		pan_length_field.set_value_no_signal(panorama)
		departure_delay_field.set_value_no_signal(departure_delay)
		departure_length_field.set_value_no_signal(departure_length)
		caption_delay_field.set_value_no_signal(ship_caption_delay)
		caption_length_field.set_value_no_signal(ship_caption_length)
	if rise_field:
		_set_range(rise_field,.5,minf(20.,portal_length-portal_close),portal_rise)
	if close_field:
		_set_range(close_field,.25,minf(20.,portal_length-portal_rise),portal_close)
	if portal_length_field:
		_set_range(portal_length_field,portal_rise+portal_close,60.,portal_length)
	if arrival_field:
		_set_range(arrival_field,opening+.5,opening+minf(20.,portal_length-portal_close),breakout)
	if line_start_field:
		line_start_field.set_value_no_signal(float(selected_line.start))
		line_length_field.set_value_no_signal(float(selected_line.length))
	scrub.max_value = duration
	seek(minf(clock,duration))
	scrub.set_value_no_signal(clock)
	status.text = Text.line("TITLE_CUT") if title_start+title_length>duration else ""

func _set_range(field: SpinBox,minimum: float,maximum: float,value: float) -> void:
	field.set_block_signals(true)
	field.min_value = minimum
	field.max_value = maximum
	field.set_value_no_signal(value)
	field.set_block_signals(false)

func _save() -> void:
	for key in ["opening","panorama","hold","opening_view","title_start","title_length","portal_rise","portal_length","portal_close","rise_curve","close_curve","launch_length","ship_turns","pan_angle","pan_delay","departure_delay","departure_length","departure_pitch","ship_caption_length","ship_caption_delay","ship_caption_speaker"]:
		cfg.set_value("shots",key,get(key))
	cfg.set_value("dialogue",Text.language,captions)
	cfg.set_value("dialogue_counter",Text.language,next_line_id)
	cfg.set_value("ship_caption",Text.language,ship_caption)
	if cfg.save(settings_path)!=OK:
		status.text = Text.line("SAVE_ERROR")
		return
	_stop_preview()
	status.text = Text.line("SAVED")

func toggle_preview_playback() -> void:
	if previewing:
		_stop_preview()
	else:
		_preview_range(clock if clock<duration else 0.,duration,false)

func _preview_range(start: float,end: float,loop := true) -> void:
	preview_loop = loop
	preview_start = start
	preview_end = end
	previewing = true
	seek(start)
	_play_audio()

func _stop_preview() -> void:
	previewing = false
	sound.stop()

func set_editor_interface_visible(value: bool) -> void:
	editor.visible = value
	if value:
		_update_events(clock)

func toggle_editor() -> void:
	editor_active = true
	editor.show()
	_stop_preview()
	_refresh()

func _play_audio() -> void:
	sound.stream = preload("res://arcade/story/score.gd").build(
		duration,breakout,portal_rise,opening+portal_length-portal_close,portal_close)
	sound.play(clock)

func _replay() -> void:
	seek(0.)
	_play_audio()

func seek(t: float) -> void:
	clock = t
	timecode.text = "%.1f / %.1f s"%[minf(t,duration),duration]
	_update_events(t)
	var cue := t-breakout+7.
	var portal_age := t-breakout
	var portal_cue := 7.+portal_age*(2.1/portal_rise)
	if portal_age>=0.:
		if portal_age<portal_hold:
			portal_cue = lerpf(7.,7.85,portal_age/portal_hold)
		else:
			portal_cue = 7.85+1.25*(portal_age-portal_hold)/portal_close
	var turn := smoothstep(pan_start,pan_start+panorama,t)
	drift.seek(t,cue,turn)
	space.set_shader_parameter("cue",cue)
	space.set_shader_parameter("portal_cue",portal_cue)
	var opening_progress := _portal_progress((t-opening)/portal_rise,rise_curve)
	var closing_progress := _portal_progress((t-(opening+portal_length-portal_close))/portal_close,close_curve)
	var portal_power := opening_progress*(1.-closing_progress)
	space.set_shader_parameter("portal_power",portal_power)
	var progress := smoothstep(0.,opening,t)
	var settle := smoothstep(opening,opening+portal_rise,t)
	var yaw := deg_to_rad(lerpf(opening_view.x,opening_view.y,progress))
	var fov := lerpf(opening_view.z,opening_view.w,progress)
	var camera_yaw := deg_to_rad(pan_angle)*turn+lerpf(yaw,-.05,settle)
	var departure_end := departure_start+departure_length
	var departure_progress := _departure_progress(t,departure_end)
	var pitch := deg_to_rad(departure_pitch)*smoothstep(departure_start,departure_end,t)
	space.set_shader_parameter("yaw",camera_yaw)
	space.set_shader_parameter("pitch",pitch)
	var sky_sun := OCRA_SUN.rotated(Vector3.UP,OCRA_BEARING).normalized()
	space.set_shader_parameter("sun_direction",sky_sun)
	space.set_shader_parameter("focal",.5/tan(deg_to_rad(lerpf(fov,42.,settle)*.5)))
	dialogue.text = ""
	dialogue.modulate.a = 1.
	var last_start := -1.
	for entry in captions:
		var start := float(entry.start)
		var end := start+float(entry.length)
		if start>=last_start and t>=start and t<end and not entry.text.strip_edges().is_empty():
			last_start = start
			dialogue.text = entry.text
			dialogue.add_theme_color_override("font_color",_subtitle_color(int(entry.speaker)))
	var caption_age := t-ship_caption_start
	if dialogue.text.is_empty() and caption_age>=0. and caption_age<ship_caption_length and not ship_caption.strip_edges().is_empty():
		dialogue.text = ship_caption
		dialogue.add_theme_color_override("font_color",_subtitle_color(ship_caption_speaker))
		var text_fade := minf(.25,ship_caption_length*.25)
		dialogue.modulate.a = smoothstep(0.,text_fade,caption_age)*(1.-smoothstep(
			ship_caption_length-text_fade,ship_caption_length,caption_age))
	space.set_shader_parameter("seconds",t)
	fade.color.a = 1.-smoothstep(0.,1.05,t)+smoothstep(duration-.77,duration,t)
	var elapsed := t-title_start
	var fade_in := minf(.85,title_length*.25)
	var fade_out := minf(.75,title_length*.25)
	var title_tail := 1.-smoothstep(title_length-fade_out,title_length,elapsed)
	location.modulate.a = smoothstep(0.,fade_in,elapsed)*title_tail
	galaxy.modulate.a = smoothstep(fade_in*.65,fade_in*1.65,elapsed)*title_tail
	pivot.visible = t>=breakout
	if not pivot.visible:
		return
	var flight_time := t-breakout
	# Begin the flight during the panorama and keep sampling the same curve
	# through the start of the departure shot.
	var roll_progress := clampf(flight_time/launch_length,0.,1.)
	var approach := 1.-pow(1.-roll_progress,2.25)
	var z := 1./lerpf(1./27.,1./8.4,approach)
	# Emerge at the mouth of the wormhole and brake on the left side of the frame.
	var framing := Vector2(lerpf(.239,-.34,approach),lerpf(.06,.105,approach))
	var frustum := 2.*tan(deg_to_rad(21.))
	if departure_progress>0.:
		var orbit_angle := t*sqrt(398600./22000.)/22000.
		var ocra_bearing := OCRA_BEARING+orbit_angle+camera_yaw
		var goal := Vector2(tan(ocra_bearing),0.)/frustum
		var control := framing.lerp(goal,.48)+Vector2(0.,-.075)
		framing = framing.lerp(control,departure_progress).lerp(
			control.lerp(goal,departure_progress),departure_progress)
		z *= pow(13.,departure_progress)
	var planar := framing*(z*frustum)
	var camera_tilt := Basis(Vector3.RIGHT,pitch)
	pivot.position = camera_tilt*Vector3(planar.x,planar.y,-z)
	# The roll starts with angular velocity already present and brakes to a full turn.
	var spin := 0.
	if roll_progress<1.:
		spin = ship_turns*TAU*(1.-pow(1.-roll_progress,2.4))
	elif ship_turns>0.:
		var settle_progress := clampf((flight_time-launch_length)/SHIP_SETTLE_SECONDS,0.,1.)
		var envelope := (1.-settle_progress)*(1.-settle_progress)
		spin = deg_to_rad(5.)*sin(TAU*1.5*settle_progress)*envelope
	var exit_yaw := lerpf(-.26,.25,smoothstep(0.,1.,roll_progress))
	# After the ship has stopped, a slower drift builds from zero angular speed.
	spin += _ship_drift_angle(t-ship_settled)
	var trim := Basis.from_euler(Vector3(-.35*departure_progress,exit_yaw-.62*departure_progress,.20*departure_progress))
	pivot.basis = camera_tilt*Basis(SHIP_ROLL_AXIS.normalized(),spin)*trim
	var key := sky_sun.rotated(Vector3.UP,camera_yaw).rotated(Vector3.RIGHT,pitch)
	cabin.set_space_light(Vector3(key.x,-key.y,-key.z),portal_power,turn)
	cabin.animate(t)

func _departure_progress(t: float,end: float) -> float:
	var progress := clampf((t-departure_motion_start)/(end-departure_motion_start),0.,1.)
	# Start at zero speed and keep accelerating through the change of shot.
	return pow(progress,1.58)

func _ship_drift_angle(age: float) -> float:
	# Integral of smoothstep velocity, followed by steady rotation.
	var ramp := clampf(age/SHIP_DRIFT_RAMP,0.,1.)
	var angle_during_ramp := SHIP_DRIFT_RAMP*ramp*ramp*ramp*(1.-.5*ramp)
	return deg_to_rad(SHIP_DRIFT_SPEED)*(angle_during_ramp+maxf(0.,age-SHIP_DRIFT_RAMP))

func _process(dt: float) -> void:
	if editor_active:
		if previewing:
			if clock+dt>=preview_end:
				if preview_loop:
					seek(preview_start)
					sound.play(preview_start)
				else:
					seek(preview_end)
					_stop_preview()
			else:
				seek(clock+dt)
			scrub.set_value_no_signal(clock)
		return
	seek(clock+dt)
	if clock>=duration:
		set_process(false)
		finished.emit()

func _exit_tree() -> void:
	sound.stop()
