extends Node
## Living start screen. The same Sfera model continues through the launch cue.
const Text = preload("res://arcade/story/text.gd")
const Settings = preload("res://arcade/story/menu_settings.gd")
const Cabin = preload("res://arcade/vista/cabin.gd")
const Comms = preload("res://arcade/robbie_comms.gd")
const Score = preload("res://arcade/story/score.gd")
const Cut = preload("res://arcade/story/prologue_cut.gd")
const DEFAULT_CUT = preload("res://arcade/story/prologue_cut.tres")
const Drift = preload("res://arcade/story/drift.gd")
const DIRECTOR_PATH := "res://arcade/story/director.tscn"
const SIZE := Vector2(1280,720)
const ROTATION_PERIOD := 42.
const WORMHOLE_ROLL_AXIS := Vector3(.29,-.34,-.89)
const PILOT_INK := Color("ffe6bd")
const ACCENT := Color("79e9ef")
const INTERCHANGES := [
	[[0,&"MENU_IDLE_01"],[1,&"MENU_IDLE_02"],[0,&"MENU_IDLE_03"]],
	[[0,&"MENU_IDLE_04"],[1,&"MENU_IDLE_05"],[0,&"MENU_IDLE_06"],[1,&"MENU_IDLE_07"]],
	[[0,&"MENU_IDLE_08"],[1,&"MENU_IDLE_09"]],
	[[0,&"MENU_IDLE_10"],[1,&"MENU_IDLE_11"],[0,&"MENU_IDLE_12"],[1,&"MENU_IDLE_13"]],
]
const LAUNCH_LINES := [&"MENU_LAUNCH_01",&"MENU_LAUNCH_02",&"MENU_LAUNCH_03",&"MENU_LAUNCH_04",
	&"MENU_LAUNCH_05",&"MENU_LAUNCH_06",&"MENU_LAUNCH_07",&"MENU_LAUNCH_08",&"MENU_LAUNCH_09",
	&"MENU_LAUNCH_10",&"MENU_LAUNCH_11",&"MENU_LAUNCH_12"]

var settings := Settings.new()
var stage: CanvasLayer
var space := ShaderMaterial.new()
var camera: Camera3D
var pivot: Node3D
var cabin: Cabin
var drift: Drift
var main: Control
var configuration: Control
var credits: Control
var play_button: Button
var config_button: Button
var credits_button: Button
var mode_label: Label
var subtitle: Label
var fade: ColorRect
var loading_label: Label
var config_heading: Label
var mode_heading: Label
var mode_picker: OptionButton
var mode_description: Label
var music_heading: Label
var effects_heading: Label
var language_heading: Label
var language_picker: OptionButton
var config_back: Button
var credits_heading: Label
var credit_note: Label
var credit_source: Label
var credits_back: Button
var music: AudioStreamPlayer
var launch_cue: AudioStreamPlayer
var elapsed := 0.
var launch_time := -1.
var launch_line: StringName
var portal_settings_path := "user://prologue.cfg"
var portal := {}
var portal_start := 4.
var launch_duration: float:
	get: return portal_start+float(portal.get("length",2.))+.45
var portal_close_start: float:
	get: return portal_start+float(portal.get("length",2.))-float(portal.get("close",.25))
var pull_end: float:
	get: return portal_close_start-.05
var pull_start: float:
	get:
		var fully_open := portal_start+float(portal.get("rise",.5))
		var hold := maxf(0.,portal_close_start-fully_open)
		var span := pull_end-portal_start
		return minf(fully_open+minf(.30,hold*.35),pull_end-minf(.55,span*.65))
var loading := false
var entered := false
var idle_group := 0
var idle_order: Array[int] = [1,3,2]
var idle_line := 0
var idle_wait := .65
var debug_bypass := true
signal launched

func _ready() -> void:
	settings.load_preferences()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--lang="):
			Text.select(argument.trim_prefix("--lang="))
			settings.language = Text.language
	if debug_bypass and ("--stellar-map" in OS.get_cmdline_user_args() or "--edit-intro" in OS.get_cmdline_user_args()):
		set_process(false)
		_enter_director.call_deferred(load(DIRECTOR_PATH))
		return
	stage = CanvasLayer.new()
	add_child(stage)
	portal = Cut.portal_settings(DEFAULT_CUT.configuration(portal_settings_path))
	_build_orbit()
	_build_main()
	_build_configuration()
	_build_credits()
	_build_subtitles()
	_build_audio()
	_refresh_language()
	play_button.grab_focus()
	_seek_orbit()

func _build_orbit() -> void:
	camera = Camera3D.new()
	pivot = Node3D.new()
	cabin = Cabin.new()
	var sky := ColorRect.new()
	sky.size = SIZE
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.shader = preload("res://arcade/story/space.gdshader")
	space.set_shader_parameter("title_orbit",true)
	space.set_shader_parameter("earth_map",load("res://arcade/story/planets/earth.png"))
	sky.material = space
	stage.add_child(sky)
	var frame := SubViewportContainer.new()
	frame.size = SIZE
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(frame)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	frame.add_child(viewport)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 12.
	camera.size = 9.6
	viewport.add_child(camera)
	viewport.add_child(pivot)
	cabin.build(pivot,false)
	cabin.lander.position = Vector3.DOWN*Cabin.HULL_CENTER
	cabin.set_space_light(Vector3(.78,.45,.65).normalized(),0.,.2)
	drift = Drift.new()
	drift.density = 70
	drift.chip_count = 5
	drift.intensity = .65
	drift.drift_angle = -1.05
	stage.add_child(drift)

func _build_main() -> void:
	main = Control.new()
	main.size = SIZE
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(main)
	var scrim := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.26,.57,1.])
	gradient.colors = PackedColorArray([Color("030b19c8"),Color("030b198e"),Color("030b1900"),Color("030b1900")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 512
	texture.height = 4
	texture.fill_to = Vector2.RIGHT
	scrim.texture = texture
	scrim.size = SIZE
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(scrim)
	var title := _label("ROCKETMAN",68,Color("f6f7ed"),720,3)
	title.position = Vector2(65,91)
	title.add_theme_constant_override("outline_size",6)
	title.add_theme_color_override("font_outline_color",Color("071423b0"))
	main.add_child(title)
	var stack := VBoxContainer.new()
	stack.position = Vector2(70,240)
	stack.custom_minimum_size.x = 354
	stack.add_theme_constant_override("separation",10)
	main.add_child(stack)
	play_button = _button("",48,82,true)
	play_button.pressed.connect(_begin_launch)
	stack.add_child(play_button)
	mode_label = _label("",17,ACCENT,480)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(mode_label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 23
	stack.add_child(gap)
	config_button = _button("",24,53)
	config_button.pressed.connect(_open_configuration)
	stack.add_child(config_button)
	credits_button = _button("",24,53)
	credits_button.pressed.connect(_open_credits)
	stack.add_child(credits_button)

func _overlay_panel(parent: Control, height: float) -> VBoxContainer:
	parent.size = SIZE
	parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(parent)
	var panel := PanelContainer.new()
	panel.position = Vector2(58,72)
	panel.size = Vector2(550,height)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("07182aeb")
	box.border_color = Color("4d8695")
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 24
	box.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel",box)
	parent.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",12)
	panel.add_child(stack)
	return stack

func _build_configuration() -> void:
	configuration = Control.new()
	mode_picker = OptionButton.new()
	language_picker = OptionButton.new()
	var stack := _overlay_panel(configuration,550.)
	config_heading = _label("",34,Color.WHITE,640)
	stack.add_child(config_heading)
	mode_heading = _label("",19,ACCENT,500)
	stack.add_child(mode_heading)
	_style_option(mode_picker)
	for id in Settings.MODES.size():
		mode_picker.add_item("",id)
	mode_picker.select(settings.difficulty)
	mode_picker.item_selected.connect(_select_mode)
	stack.add_child(mode_picker)
	mode_description = _label("",17,Color("bed2e0"))
	mode_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_description.custom_minimum_size.y = 46
	stack.add_child(mode_description)
	music_heading = _label("",19,ACCENT,500)
	stack.add_child(music_heading)
	_slider(stack,settings.music,func(value):
		settings.music = value
		settings.apply())
	effects_heading = _label("",19,ACCENT,500)
	stack.add_child(effects_heading)
	_slider(stack,settings.effects,func(value):
		settings.effects = value
		settings.apply())
	language_heading = _label("",19,ACCENT,500)
	stack.add_child(language_heading)
	_style_option(language_picker)
	language_picker.add_item("Italiano")
	language_picker.add_item("English")
	language_picker.select(Settings.LANGUAGES.find(Text.language))
	language_picker.item_selected.connect(func(id):
		settings.language = Settings.LANGUAGES[id]
		settings.apply()
		_refresh_language())
	stack.add_child(language_picker)
	config_back = _button("",22,44)
	config_back.pressed.connect(_close_overlay)
	stack.add_child(config_back)
	configuration.hide()

func _build_credits() -> void:
	credits = Control.new()
	var stack := _overlay_panel(credits,270.)
	credits_heading = _label("",34,Color.WHITE,640)
	stack.add_child(credits_heading)
	credit_note = _label("",20,Color("bed2e0"))
	stack.add_child(credit_note)
	credit_source = _label("",17,Color("bed2e0"))
	credit_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit_source.custom_minimum_size.y = 55
	stack.add_child(credit_source)
	credits_back = _button("",22,44)
	credits_back.pressed.connect(_close_overlay)
	stack.add_child(credits_back)
	credits.hide()

func _slider(stack: VBoxContainer, value: float, changed: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	stack.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0.
	slider.max_value = 1.
	slider.step = .01
	slider.value = value
	slider.custom_minimum_size.y = 26
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var amount := _label("%d%%"%roundi(value*100.),18,Color.WHITE,500)
	amount.custom_minimum_size.x = 70
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(amount)
	slider.value_changed.connect(func(next):
		amount.text = "%d%%"%roundi(next*100.)
		changed.call(next))

func _label(words: String, px: int, ink: Color, weight := 400, tracking := 0) -> Label:
	var label := Label.new()
	label.text = words
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_override("font",Comms.typeface(weight,tracking))
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(words: String, px: int, height: float, primary := false) -> Button:
	var button := Button.new()
	button.text = words
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size.y = height
	button.add_theme_font_override("font",Comms.typeface(650 if primary else 500,1 if primary else 0))
	button.add_theme_font_size_override("font_size",px)
	button.add_theme_color_override("font_color",Color("f7f8f2"))
	_style_button(button,primary)
	return button

func _style_button(button: Button, primary := false) -> void:
	for state in [&"normal",&"hover",&"pressed",&"focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("163846bf") if primary else Color("081d2ca8")
		box.border_color = Color("4c949c") if primary else Color("5472839c")
		box.set_border_width_all(1)
		box.set_corner_radius_all(8)
		box.content_margin_left = 15.
		box.content_margin_right = 15.
		if state==&"hover":
			box.bg_color = Color("1f6472")
			box.border_color = ACCENT
		elif state==&"pressed":
			box.bg_color = Color("075866")
			box.border_color = Color.WHITE
		elif state==&"focus":
			box.draw_center = false
			box.border_color = ACCENT
			box.set_border_width_all(2)
		button.add_theme_stylebox_override(state,box)

func _style_option(option: OptionButton) -> void:
	option.custom_minimum_size.y = 44.
	option.add_theme_font_override("font",Comms.typeface(480))
	option.add_theme_font_size_override("font_size",20)
	_style_button(option)

func _build_subtitles() -> void:
	fade = ColorRect.new()
	subtitle = _label("",25,PILOT_INK)
	subtitle.position = Vector2(140,611)
	subtitle.size = Vector2(1000,90)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_constant_override("outline_size",6)
	subtitle.add_theme_color_override("font_outline_color",Color("02070bea"))
	stage.add_child(subtitle)
	fade.color = Color(0,0,0,0)
	fade.size = SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(fade)
	loading_label = _label("",20,Color("c3dbe4"),500)
	loading_label.position = Vector2(0,640)
	loading_label.size = Vector2(SIZE.x,45)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.hide()
	stage.add_child(loading_label)

func _build_audio() -> void:
	music = AudioStreamPlayer.new()
	launch_cue = AudioStreamPlayer.new()
	music.stream = preload("res://arcade/music/stellar_ambient.res")
	music.bus = &"Music"
	music.volume_db = -16.
	add_child(music)
	music.play()
	launch_cue.bus = &"Effects"
	launch_cue.volume_db = -7.
	add_child(launch_cue)

func _refresh_language() -> void:
	play_button.text = Text.line(&"MENU_PLAY")
	config_button.text = Text.line(&"MENU_CONFIG")
	credits_button.text = Text.line(&"MENU_CREDITS")
	config_heading.text = Text.line(&"MENU_CONFIG")
	mode_heading.text = Text.line(&"MENU_DIFFICULTY")
	for id in Settings.MODES.size():
		mode_picker.set_item_text(id,Text.line(Settings.MODES[id]))
	_update_mode()
	music_heading.text = Text.line(&"MENU_MUSIC")
	effects_heading.text = Text.line(&"MENU_EFFECTS")
	language_heading.text = Text.line(&"MENU_LANGUAGE")
	config_back.text = Text.line(&"MENU_BACK")
	credits_heading.text = Text.line(&"MENU_CREDITS")
	credit_note.text = Text.line(&"MENU_CREDITS_PENDING")
	credit_source.text = Text.line(&"MENU_NASA")
	credits_back.text = Text.line(&"MENU_BACK")
	loading_label.text = Text.line(&"MENU_LOADING")

func _select_mode(id: int) -> void:
	settings.difficulty = id
	_update_mode()

func _update_mode() -> void:
	mode_label.text = "(%s)"%Text.line(Settings.MODES[settings.difficulty])
	mode_description.text = Text.line(Settings.MODE_DESCRIPTIONS[settings.difficulty])

func _open_configuration() -> void:
	main.hide()
	configuration.show()
	_clear_dialogue()
	mode_picker.grab_focus()

func _open_credits() -> void:
	main.hide()
	credits.show()
	_clear_dialogue()
	credits_back.grab_focus()

func _close_overlay() -> void:
	configuration.hide()
	credits.hide()
	main.show()
	settings.save()
	idle_wait = .4
	play_button.grab_focus()

func _clear_dialogue() -> void:
	subtitle.text = ""

func _show_dialogue(speaker: int,key: StringName) -> void:
	subtitle.text = Text.line(key)
	subtitle.add_theme_color_override("font_color",PILOT_INK if speaker==0 else Comms.TEXT_COLOR)

func _process(dt: float) -> void:
	elapsed += dt
	if loading:
		_poll_loading()
		return
	if launch_time>=0.:
		launch_time += dt
		_seek_launch()
	else:
		if main.visible:
			_advance_dialogue(dt)
		_seek_orbit()

func _advance_dialogue(dt: float) -> void:
	idle_wait -= dt
	if idle_wait>0.:
		return
	var group: Array = INTERCHANGES[idle_group]
	if idle_line>=group.size():
		_clear_dialogue()
		if idle_order.is_empty():
			idle_order.assign(range(INTERCHANGES.size()))
			idle_order.shuffle()
			if idle_order.front()==idle_group:
				idle_order.push_back(idle_order.pop_front())
		idle_group = idle_order.pop_front()
		idle_line = 0
		idle_wait = 2.8
		return
	var entry: Array = group[idle_line]
	idle_line += 1
	_show_dialogue(entry[0],entry[1])
	idle_wait = clampf(1.7+subtitle.text.length()*.041,2.4,5.7)

func _seek_orbit() -> void:
	var pullback := smoothstep(.10,1.75,launch_time) if launch_time>=0. else 0.
	var suck := 0.
	var aperture := 0.
	var pull_motion := 0.
	var resisting := 0.
	if launch_time>=0.:
		var opening := Cut.portal_progress((launch_time-portal_start)/portal.rise,portal.rise_curve)
		var closing := Cut.portal_progress((launch_time-portal_close_start)/portal.close,portal.close_curve)
		aperture = opening*(1.-closing)
		resisting = smoothstep(portal_start+portal.rise*.20,pull_start,launch_time)*(1.-smoothstep(pull_start,pull_start+.14,launch_time))
		pull_motion = clampf((launch_time-pull_start)/(pull_end-pull_start),0.,1.)
		suck = pow(pull_motion,2.4)
	space.set_shader_parameter("seconds",elapsed)
	space.set_shader_parameter("title_pullback",pullback)
	space.set_shader_parameter("portal_power",aperture)
	space.set_shader_parameter("title_suction",aperture*lerpf(.45,1.,pull_motion))
	camera.size = lerpf(9.6,13.2,pullback)
	var orbit := Vector2(.735,.425)
	orbit += Vector2(-.024,.004*sin(elapsed*35.))*resisting
	var ship_position := orbit.lerp(Vector2(1.55/(16./9.),.43),suck)
	pivot.position = Vector3((ship_position.x-.5)*camera.size*16./9.,(.5-ship_position.y)*camera.size,0.)
	var spin := Basis(Vector3(.19,1.,.12).normalized(),TAU*elapsed/ROTATION_PERIOD)
	var roll := TAU*2.*pow(pull_motion,1.50)
	var resistance_tilt := Basis(Vector3.BACK,.065*sin(elapsed*44.)*resisting)
	var orientation := resistance_tilt*Basis(WORMHOLE_ROLL_AXIS.normalized(),roll)*spin*Basis.from_euler(Vector3(.10,-.38,-.10))
	var shrink := smoothstep(.17,1.,suck)
	pivot.basis = orientation.scaled(Vector3.ONE*lerpf(1.,.015,shrink))
	pivot.visible = pull_motion<1.
	cabin.set_space_light(Vector3(.78,.45,.65).normalized(),aperture*.9,.2)
	cabin.animate(elapsed)
	drift.seek(elapsed,-12.,0.)

func _begin_launch() -> void:
	if launch_time>=0. or loading:
		return
	launch_time = 0.
	var previous := settings.last_launch
	var next := randi_range(0,LAUNCH_LINES.size()-1)
	if next==previous:
		next = (next+randi_range(1,LAUNCH_LINES.size()-1))%LAUNCH_LINES.size()
	settings.last_launch = next
	launch_line = LAUNCH_LINES[next]
	# Leave a complete reading interval before the throat begins to open.
	var reading := clampf(1.05+Text.line(launch_line).length()*.042,3.,5.2)
	portal_start = .20+reading+.15
	settings.save()
	_clear_dialogue()
	for button in [play_button,config_button,credits_button]:
		button.disabled = true
	launch_cue.stream = Score.build(launch_duration,pull_end,pull_end-portal_start,portal_close_start,portal.close)
	launch_cue.play()

func _seek_launch() -> void:
	main.modulate.a = 1.-smoothstep(0.,.28,launch_time)
	if launch_time>.20 and launch_time<portal_start-.10:
		_show_dialogue(0,launch_line)
	else:
		_clear_dialogue()
	_seek_orbit()
	music.volume_db = lerpf(-16.,-50.,smoothstep(portal_start,portal_start+portal.length,launch_time))
	fade.color.a = smoothstep(portal_start+portal.length,launch_duration,launch_time)
	if launch_time>=launch_duration:
		main.hide()
		music.stop()
		fade.color.a = 1.
		loading_label.show()
		loading = true
		ResourceLoader.load_threaded_request(DIRECTOR_PATH)

func _poll_loading() -> void:
	var status := ResourceLoader.load_threaded_get_status(DIRECTOR_PATH)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var scene: PackedScene = ResourceLoader.load_threaded_get(DIRECTOR_PATH) if status==ResourceLoader.THREAD_LOAD_LOADED else load(DIRECTOR_PATH)
	if scene!=null:
		_enter_director(scene)

func _enter_director(scene: PackedScene) -> void:
	if entered:
		return
	entered = true
	set_process(false)
	if stage!=null:
		stage.hide()
	launched.emit()
	if get_tree().current_scene==self:
		get_tree().change_scene_to_packed(scene)
	else:
		get_parent().add_child(scene.instantiate())
		queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if configuration!=null and (configuration.visible or credits.visible):
		_close_overlay()
		get_viewport().set_input_as_handled()
