extends CanvasLayer

signal route_confirmed(planet: String)

const Cabin = preload("res://arcade/vista/cabin.gd")
const Chart = preload("res://arcade/story/departure_chart.gd")
const Text = preload("res://arcade/story/text.gd")
const SIZE := Vector2(1280,720)
const SETTLE := 6.4
const DURATION := 8.
const SUN := Vector3(.83,-.65,.25)

var clock := 0.
var showing_chart := false
var map_muted := false
var map_music := AudioStreamPlayer.new()
var editing := false
var previewing := false
var frame := SubViewportContainer.new()
var space := ShaderMaterial.new()
var pivot := Node3D.new()
var cabin := Cabin.new()
var plumes: Array[MeshInstance3D] = []
var map := Chart.new()
var orbit_action: Button
var action := Button.new()
var editor := HBoxContainer.new()
var timeline := HSlider.new()
var play := Button.new()

func _ready() -> void:
	layer = 50
	map_music.stream = preload("res://arcade/music/stellar_ambient.res")
	map_music.volume_db = -12.
	map_music.bus = &"Music"
	add_child(map_music)
	var sky := ColorRect.new()
	sky.size = SIZE
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.shader = preload("res://arcade/story/space.gdshader")
	space.set_shader_parameter("training_planet",true)
	space.set_shader_parameter("cue",-12.)
	space.set_shader_parameter("portal_cue",-12.)
	sky.material = space
	add_child(sky)
	_build_ship()
	_build_chart()
	_build_editor()
	seek(0.)

func _build_ship() -> void:
	frame.size = SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	cabin.lander.position = Vector3.DOWN*Cabin.HULL_CENTER
	plumes = Cabin.attach_plumes(cabin.lander)

func _build_chart() -> void:
	map.hide()
	add_child(map)
	map.chart.begin("Cenere")
	action.size = Vector2(270,36)
	action.add_theme_font_size_override("font_size",19)
	for style: String in ["normal","hover","pressed","disabled","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("263f64") if style=="normal" else Color("305177")
		if style=="focus":
			box.draw_center = false
			box.border_color = Color("73efe1")
			box.set_border_width_all(2)
		box.set_corner_radius_all(14)
		action.add_theme_stylebox_override(style,box)
	orbit_action = action.duplicate() as Button
	orbit_action.hide()
	orbit_action.pressed.connect(_route_action.bind(true))
	add_child(orbit_action)
	action.pressed.connect(_route_action)
	action.hide()
	add_child(action)

func _build_editor() -> void:
	editor.position = Vector2(270,665)
	editor.size = Vector2(730,38)
	editor.add_theme_constant_override("separation",14)
	editor.hide()
	add_child(editor)
	play.custom_minimum_size.x = 130
	play.focus_mode = Control.FOCUS_NONE
	play.pressed.connect(toggle_preview_playback)
	editor.add_child(play)
	timeline.max_value = DURATION
	timeline.step = .01
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.value_changed.connect(func(t: float):
		previewing = false
		seek(t))
	editor.add_child(timeline)
	_update_play()

func _process(dt: float) -> void:
	if showing_chart:
		map.queue_redraw()
	if not showing_chart and (not editing or previewing):
		seek(clock+dt)

func seek(t: float) -> void:
	clock = clampf(t,0.,DURATION)
	timeline.set_value_no_signal(clock)
	if clock>=DURATION:
		previewing = false
		show_chart()
		return
	_set_chart_visible(false)
	_update_play()
	var rise := smoothstep(0.,SETTLE,clock)
	var steer := smoothstep(0.,SETTLE-1.,clock)
	var distance := 1./lerpf(1./60.,1./10.4,rise)
	var start := Vector2(-.19,-.22)
	var bend := Vector2(-.06,-.045)
	var stop := Vector2(.42,.022)
	var position := start.lerp(bend,rise).lerp(bend.lerp(stop,rise),rise)
	pivot.position = Vector3(position.x*distance,position.y*distance,-distance)
	pivot.rotation = Vector3(lerpf(.18,-.07,steer),lerpf(-.72,.29,steer),lerpf(-.19,.02,steer))
	# Track Cenere along the same orbit as space.gdshader.
	var pitch := 0.
	var yaw := .98-clock*sqrt(398600./22000.)/22000.
	var sun := SUN.rotated(Vector3.UP,-.98).normalized()
	space.set_shader_parameter("seconds",clock)
	space.set_shader_parameter("ocra_range",lerpf(17900.,25600.,rise))
	space.set_shader_parameter("pitch",pitch)
	space.set_shader_parameter("yaw",yaw)
	space.set_shader_parameter("sun_direction",sun)
	var key := sun.rotated(Vector3.UP,yaw).rotated(Vector3.RIGHT,pitch)
	cabin.set_space_light(Vector3(key.x,-key.y,-key.z),0.,1.)
	cabin.animate(clock)
	var throttle := lerpf(1.,.26,smoothstep(3.2,SETTLE,clock))
	for plume in plumes:
		plume.scale.y = lerpf(.72,3.8,throttle)+.07*sin(clock*34.+plume.get_parent().position.x)
		plume.material_override.set_shader_parameter("throttle",throttle)

func show_chart() -> void:
	clock = DURATION
	timeline.set_value_no_signal(clock)
	_set_chart_visible(true)
	_update_play()

func _set_chart_visible(value: bool) -> void:
	if showing_chart==value:
		return
	showing_chart = value
	if value and not map_muted:
		map_music.play()
	else:
		map_music.stop()
	frame.visible = not value
	map.visible = value
	action.visible = value
	orbit_action.hide()
	if value:
		map.chart.begin("Cenere")
		map.chart.completion["Cenere"] = 100
		map.chart.local_action_enabled = true
		map.chart.travel_targets = ["Ocra"]
		map.route_selected = false
		_update_action()

func _update_action() -> void:
	action.visible = showing_chart and map.chart.inspected in [map.DESTINATION,map.chart.start] and map.route_selected
	var split := action.visible and not editing and map.chart.split_actions()
	orbit_action.visible = split
	if split:
		orbit_action.add_theme_font_size_override("font_size",14)
		orbit_action.text = Text.line("MAP_ORBIT")
		orbit_action.position = map.chart.orbit_rect().position
		orbit_action.size = map.chart.orbit_rect().size
	action.add_theme_font_size_override("font_size",14 if split else 19)
	if action.visible:
		action.position = map.chart.go_rect().position
		action.size = map.chart.go_rect().size
	action.text = Text.line("MAP_LAND" if split else "MAP_TRAVEL")
	action.disabled = editing and map.route_selected
	if action.disabled:
		action.text = Text.line("MAP_PREVIEW")
	elif action.visible:
		action.grab_focus()
	map.queue_redraw()

func _route_action(stay := false) -> void:
	if not showing_chart:
		return
	if not map.route_selected:
		map.route_selected = true
		_update_action()
	elif not editing:
		map.chart.orbit_only = stay
		route_confirmed.emit(map.chart.PLANETS[map.chart.inspected])

func _unhandled_input(event: InputEvent) -> void:
	if not showing_chart:
		return
	if map.chart.handle(event,true):
		map.chart.take_click()
		map.route_selected = map.chart.inspected in [map.DESTINATION,map.chart.start]
		_update_action()
		map.queue_redraw()
		get_viewport().set_input_as_handled()

func toggle_editor() -> void:
	editing = not editing
	previewing = false
	editor.visible = editing
	_update_action()

func set_editor_interface_visible(value: bool) -> void:
	editor.visible = editing and value

func toggle_preview_playback() -> void:
	if showing_chart:
		seek(0.)
	previewing = not previewing
	_update_play()

func _update_play() -> void:
	play.text = Text.line("DEPARTURE_PAUSE" if previewing else "DEPARTURE_PLAY")
