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
var editing := false
var previewing := false
var frame := SubViewportContainer.new()
var space := ShaderMaterial.new()
var pivot := Node3D.new()
var cabin := Cabin.new()
var plumes: Array[MeshInstance3D] = []
var map := Chart.new()
var action := Button.new()
var editor := HBoxContainer.new()
var timeline := HSlider.new()
var play := Button.new()

func _ready() -> void:
	layer = 50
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
	for side in [-1.,1.]:
		var nozzle := Node3D.new()
		nozzle.position = Vector3(side*.92,.28,0.)
		cabin.lander.add_child(nozzle)
		var material := ShaderMaterial.new()
		material.shader = preload("res://arcade/story/ascent_plume.gdshader")
		material.set_shader_parameter("phase",side*1.7)
		for angle in [0.,PI*.5]:
			var plume := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(.76,1.)
			quad.center_offset = Vector3.DOWN*.5
			plume.mesh = quad
			plume.rotation.y = angle
			plume.material_override = material
			nozzle.add_child(plume)
			plumes.append(plume)

func _build_chart() -> void:
	map.hide()
	add_child(map)
	map.chart.begin("Cenere")
	action.position = map.CONFIRM_RECT.position
	action.size = map.CONFIRM_RECT.size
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
	frame.visible = not value
	map.visible = value
	action.visible = value
	if value:
		map.chart.begin("Cenere")
		map.chart.completion["Cenere"] = 100
		map.route_selected = false
		_update_action()

func _update_action() -> void:
	action.text = Text.line("MAP_DEPART_OCRA" if map.route_selected else "MAP_SELECT_OCRA")
	action.disabled = editing and map.route_selected
	if action.disabled:
		action.text = Text.line("MAP_PREVIEW")
	elif showing_chart:
		action.grab_focus()
	map.queue_redraw()

func _route_action() -> void:
	if not showing_chart:
		return
	if not map.route_selected:
		map.route_selected = true
		_update_action()
	elif not editing:
		route_confirmed.emit(map.chart.PLANETS[map.DESTINATION])

func _unhandled_input(event: InputEvent) -> void:
	if not showing_chart:
		return
	if map.chart.handle(event,true):
		if map.chart.take_click()==map.DESTINATION:
			map.route_selected = true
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
