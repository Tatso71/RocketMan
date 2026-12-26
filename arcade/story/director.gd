extends Node
## One running expedition, interrupted only at safe story cues.
const Text = preload("res://arcade/story/text.gd")
const PLAY := preload("res://arcade/ocra.tscn")
const DEPARTURE := &"ocra_takeoff"
const OrbitalArrival = preload("res://arcade/story/orbital_arrival.gd")
var arrival: OrbitalArrival
# Ordered catalogue for story cues and the editor's scene picker.
var scenes := {
	&"prologue": {"title": &"CUTSCENE_PROLOGUE","script": preload("res://arcade/story/prologue.gd")},
	DEPARTURE: {"title": &"CUTSCENE_TAKEOFF","script": preload("res://arcade/story/departure.gd")}
}
enum Track { STORY, GAME }
var track := Track.GAME
var clip: CanvasLayer
var active_scene: StringName
var completed := {}
var pending: Array[StringName] = []
var game_root := Node.new()
var choosing_route := false
var editing := false
var editor_minimized := false
var editor_clips := {}
var editor_toolbar := CanvasLayer.new()
var scene_picker := MenuButton.new()
var editor_arrow := Button.new()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			Text.select(arg.trim_prefix("--lang="))
	add_child(game_root)
	_build_scene_picker()
	request_story(&"prologue")
	_process(0.)
	if OS.is_debug_build() and "--stellar-map" in OS.get_cmdline_user_args():
		_open_test_chart.call_deferred()
		return
	if "--edit-intro" in OS.get_cmdline_user_args():
		_open_editor()

# Developer entry point for testing the real departure and arrival UI.
func _open_test_chart() -> void:
	resume_game(true)
	var game = game_root.get_child(0)
	game.advance_passage(game.PASSAGE_SECONDS)
	game.s.blue_available = game.hud.Tutorial.BLUE_GOAL
	game.hud.tutorial.battery_charged = true
	game.s.pos = game.Rush.START
	game.pause_run(false)
	game.board()
	game.advance_passage(game.PASSAGE_SECONDS)
	_depart_ocra()
	if choosing_route:
		clip.show_chart()

func _build_scene_picker() -> void:
	editor_toolbar.layer = 51
	editor_toolbar.hide()
	add_child(editor_toolbar)
	scene_picker.position = Vector2(26.,18.)
	scene_picker.custom_minimum_size = Vector2(220.,31.)
	editor_toolbar.add_child(scene_picker)
	editor_toolbar.add_child(editor_arrow)
	editor_arrow.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	editor_arrow.offset_left = -62.
	editor_arrow.offset_right = -26.
	editor_arrow.offset_top = 18.
	editor_arrow.offset_bottom = 49.
	editor_arrow.focus_mode = Control.FOCUS_NONE
	editor_arrow.pressed.connect(func(): _set_editor_minimized(not editor_minimized))
	var list := scene_picker.get_popup()
	for id in scenes:
		list.add_radio_check_item(Text.line(scenes[id].title))
	var ids := scenes.keys()
	list.index_pressed.connect(func(index): _select_scene.call_deferred(ids[index]))

func _open_editor() -> void:
	editing = true
	editor_clips[active_scene] = clip
	if clip.has_method("toggle_editor"):
		clip.toggle_editor()
	_update_scene_picker()
	_set_editor_minimized(false)
	editor_toolbar.show()

func _set_editor_minimized(value: bool) -> void:
	editor_minimized = value
	scene_picker.visible = not value
	scene_picker.get_popup().hide()
	editor_arrow.text = "▾" if value else "▴"
	editor_arrow.tooltip_text = Text.line("EDITOR_RESTORE" if value else "EDITOR_MINIMIZE")
	if clip.has_method("set_editor_interface_visible"):
		clip.set_editor_interface_visible(not value)

func _is_editing_text() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return (focused is LineEdit and focused.is_editing()) or focused is TextEdit

func _update_scene_picker() -> void:
	scene_picker.text = "%s  ·  %s  ▾"%[Text.line("CUTSCENES_OPEN"),Text.line(scenes[active_scene].title)]
	scene_picker.tooltip_text = Text.line("CUTSCENE_EDITOR_SHORTCUT")
	var index := scenes.keys().find(active_scene)
	var list := scene_picker.get_popup()
	for i in list.item_count:
		list.set_item_checked(i,i==index)

func _select_scene(id: StringName) -> void:
	if not editing or not scenes.has(id):
		return
	if id==active_scene:
		return
	# Keep edits and playhead when switching between scenes in this editor session.
	if clip.has_method("toggle_editor"):
		clip.toggle_editor()
	clip.hide()
	clip.process_mode = PROCESS_MODE_DISABLED
	if editor_clips.has(id):
		active_scene = id
		clip = editor_clips[id]
		clip.process_mode = PROCESS_MODE_INHERIT
		clip.show()
	else:
		_open_scene(id)
	_open_editor()

func request_story(id: StringName) -> bool:
	if id==DEPARTURE or not scenes.has(id) or completed.has(id) or pending.has(id):
		return false
	pending.append(id)
	return true

func _process(_dt: float) -> void:
	if track==Track.STORY or pending.is_empty():
		return
	if game_root.get_child_count():
		var game = game_root.get_child(0)
		if game.input_disabled or game.hud.in_transit or game.hud.paused or game.s.ended:
			return
		_suspend_game(game)
	var id := pending.pop_front() as StringName
	completed[id] = true
	_open_scene(id)

func _open_editor_from_game() -> void:
	if track!=Track.GAME or not game_root.get_child_count():
		return
	var game = game_root.get_child(0)
	if game.input_disabled or not game.active or (game.hud.paused and not game.aboard):
		return
	_suspend_game(game)
	_open_scene(&"prologue")
	_open_editor()

func _suspend_game(game) -> void:
	game_root.process_mode = PROCESS_MODE_DISABLED
	game.input_disabled = true
	game.hide()
	game.hud.hide()
	game.audio.pause_music(true)
	game.audio.intake(false,0.)
	game.queued.clear()
	game.wait_fire_release = true

func _depart_ocra() -> void:
	if track!=Track.GAME or not game_root.get_child_count():
		return
	var game = game_root.get_child(0)
	if game.hud.page!="training_ship" or not game.hud.tutorial.battery_charged:
		return
	_suspend_game(game)
	choosing_route = true
	_open_scene(DEPARTURE)
	clip.route_confirmed.connect(_fly_to_destination,CONNECT_DEFERRED)

func _fly_to_destination(planet: String) -> void:
	if not choosing_route or not clip.showing_chart or arrival!=null:
		return
	var game = game_root.get_child(0)
	if planet!="Cenere" and not game.hud.tutorial.battery_charged:
		return
	arrival = OrbitalArrival.new()
	arrival.source = clip.map.chart
	arrival.destination = arrival.source.PLANETS.find(planet)
	arrival.story_map = true
	arrival.orbit_only = arrival.source.orbit_only
	arrival.finished.connect(_finish_arrival.bind(planet,arrival.orbit_only),CONNECT_DEFERRED)
	add_child(arrival)

func _finish_arrival(planet: String, orbit_only: bool) -> void:
	var route = clip.map.chart
	arrival = null
	choosing_route = false
	resume_game(true)
	var game = game_root.get_child(0)
	if orbit_only:
		game.hud.chart = route
		route.travel_targets = game.Design.PLAYABLE.duplicate()
		game.hud.orbital_origin = "training_ship"
		game.hud.page = "chart"
		game.hud.selected = route.start+1
		game.hud.queue_redraw()
	elif planet=="Cenere":
		game.landing_left = game.LANDING_SECONDS
		game._start_passage(false)
	else:
		game.restart(planet,true)

func _open_scene(id: StringName) -> void:
	track = Track.STORY
	active_scene = id
	var opened: CanvasLayer = scenes[id].script.new()
	clip = opened
	if id==DEPARTURE and game_root.get_child_count():
		opened.map.chart.battery = game_root.get_child(0).hud.chart.battery
		opened.map_muted = game_root.get_child(0).audio.muted
	if opened.has_signal("finished"):
		opened.finished.connect(func():
			if opened==clip and not editing:
				resume_game())
	if opened.has_signal("game_requested"):
		opened.game_requested.connect(func():
			if opened==clip:
				resume_game())
	add_child(opened)

func resume_game(skipped := false) -> void:
	if track!=Track.STORY:
		return
	track = Track.GAME
	editor_toolbar.hide()
	scene_picker.get_popup().hide()
	if not editor_clips.has(active_scene):
		clip.hide()
		clip.queue_free()
	for opened: CanvasLayer in editor_clips.values():
		opened.hide()
		opened.queue_free()
	editor_clips.clear()
	editing = false
	clip = null
	if not game_root.get_child_count():
		var first = PLAY.instantiate()
		first.training_requested = true
		first.story_route = true
		first.depart_ocra = _depart_ocra
		if not skipped:
			first.landing_left = first.LANDING_SECONDS
		game_root.add_child(first)
	else:
		var game = game_root.get_child(0)
		game.input_disabled = false
		game.show()
		game.hud.show()
		game.audio.pause_music(game.hud.paused or game.s.ended)
		game_root.process_mode = PROCESS_MODE_INHERIT

func _input(event: InputEvent) -> void:
	if arrival!=null:
		return
	if not event.is_pressed() or event.is_echo():
		return
	if choosing_route:
		if event is InputEventKey and event.keycode==KEY_ESCAPE:
			clip.show_chart()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode==KEY_K:
		if editing:
			if _is_editing_text():
				return
			_set_editor_minimized(not editor_minimized)
		elif track==Track.STORY:
			_open_editor()
		else:
			_open_editor_from_game.call_deferred()
		get_viewport().set_input_as_handled()
		return
	if track!=Track.STORY:
		return
	if event is InputEventKey and event.keycode==KEY_ESCAPE:
		if scene_picker.get_popup().visible:
			scene_picker.get_popup().hide()
		else:
			resume_game.call_deferred(true)
		get_viewport().set_input_as_handled()
		return
	if editing:
		if event is InputEventKey and event.keycode==KEY_SPACE and clip.has_method("toggle_preview_playback"):
			if not _is_editing_text():
				clip.toggle_preview_playback()
				get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey and event.keycode in [KEY_SPACE,KEY_ENTER]) \
			or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]):
		get_viewport().set_input_as_handled()
		resume_game.call_deferred(true)
