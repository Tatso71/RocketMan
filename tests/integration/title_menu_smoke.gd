extends SceneTree

const Settings = preload("res://arcade/story/menu_settings.gd")
const Earcons = preload("res://arcade/earcons.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var menu = load("res://arcade/story/title_menu.tscn").instantiate()
	var settings_path := OS.get_temp_dir().path_join("rocketman-title-test-%d.cfg"%Time.get_ticks_usec())
	menu.settings.path = settings_path
	menu.debug_bypass = false
	menu.portal_settings_path = ""
	root.add_child(menu)
	menu.set_process(false)
	check(menu.main.visible and menu.play_button.text=="GIOCA","Italian title screen is ready")
	check(menu.settings.difficulty==1 and menu.mode_picker.item_count==4,"Four game modes are available")
	check(is_equal_approx(menu.portal.rise,.5) and is_equal_approx(menu.portal.close,.25) and menu.portal.rise_curve==1 and menu.portal.close_curve==2,"Menu shares the shipped prologue timing and curves")
	var first_rotation: Quaternion = menu.pivot.basis.get_rotation_quaternion()
	menu.elapsed = 3.
	menu._seek_orbit()
	var second_rotation: Quaternion = menu.pivot.basis.get_rotation_quaternion()
	menu.elapsed = 6.
	menu._seek_orbit()
	var third_rotation: Quaternion = menu.pivot.basis.get_rotation_quaternion()
	check(is_equal_approx(first_rotation.angle_to(second_rotation),second_rotation.angle_to(third_rotation)),"The Sfera rotates at a constant angular speed")
	menu._advance_dialogue(1.)
	check(menu.subtitle.text.contains("Nina"),"The first dialogue introduces the daughter")
	menu.idle_group = 1
	menu.idle_line = 1
	menu.idle_wait = 0.
	menu._advance_dialogue(0.)
	check(menu.subtitle.text.contains("croccanti"),"Robbie hints at a new detail about Nina's tastes")
	for group in menu.INTERCHANGES:
		for entry in group:
			check(entry[0] in [0,1],"Only the pilot and Robbie speak in the title menu")
	menu._open_configuration()
	check(menu.configuration.visible and not menu.main.visible and menu.subtitle.text.is_empty(),"Settings suppress the waiting dialogue")
	menu._select_mode(3)
	check(menu.mode_label.text.contains("pazzo") and menu.mode_description.text.contains("storia"),"Mode selection updates its consequence")
	menu.language_picker.item_selected.emit(1)
	check(menu.play_button.text=="PLAY" and menu.config_heading.text=="Settings","Language updates the entire menu")
	menu.settings.music = .4
	menu.settings.effects = 0.
	menu.settings.apply()
	var music_bus := AudioServer.get_bus_index(&"Music")
	var effect_bus := AudioServer.get_bus_index(&"Effects")
	check(music_bus>=0 and effect_bus>=0,"Music and effects have separate buses")
	if music_bus>=0 and effect_bus>=0:
		check(is_equal_approx(AudioServer.get_bus_volume_db(music_bus),linear_to_db(.4)) and AudioServer.is_bus_mute(effect_bus),"Volume controls are applied independently")
	menu._close_overlay()
	var restored := Settings.new()
	restored.path = settings_path
	restored.load_preferences()
	check(restored.difficulty==3 and restored.language=="en" and is_equal_approx(restored.music,.4) and restored.effects==0.,"Menu preferences survive reopening")
	var fulmen: AudioStreamWAV = load(Earcons.PLANET_THEMES.Fulmen)
	check(fulmen.loop_mode==AudioStreamWAV.LOOP_FORWARD and absf(fulmen.get_length()-30.)<.01,"Fulmen has a dedicated looping track")
	menu._begin_launch()
	var chosen: int = menu.settings.last_launch
	check(chosen>=0 and chosen<menu.LAUNCH_LINES.size() and menu.play_button.disabled,"Play chooses a line and locks the controls")
	menu.launch_time = 1.2
	menu._seek_launch()
	check(menu.space.get_shader_parameter("portal_power")==0. and not menu.subtitle.text.is_empty(),"The pilot's whole line is shown before the wormhole opens")
	menu.launch_time = menu.portal_start+menu.portal.rise+.15
	menu._seek_launch()
	var steady_x: float = (.735-.5)*menu.camera.size*16./9.
	check(menu.main.modulate.a==0. and menu.space.get_shader_parameter("portal_power")>.9 and is_equal_approx(menu.pivot.scale.x,1.) and menu.pivot.position.x<steady_x,"The ship briefly resists the open wormhole")
	check(menu.space.get_shader_parameter("title_suction")>.2,"The surrounding stars begin to move into the wormhole")
	menu.launch_time = lerpf(menu.pull_start,menu.pull_end,.76)
	menu._seek_launch()
	check(menu.pivot.position.x>steady_x and menu.pivot.scale.x<1.,"The ship accelerates and shrinks as it is pulled into the throat")
	menu.launch_time = menu.pull_end
	menu._seek_launch()
	check(not menu.pivot.visible and menu.space.get_shader_parameter("portal_power")>.9,"The Sfera disappears before the wormhole closes")
	menu.launch_time = menu.launch_duration
	menu._seek_launch()
	var finish := Time.get_ticks_msec()+5000
	while is_instance_valid(menu) and Time.get_ticks_msec()<finish:
		menu._poll_loading()
		await process_frame
	var director: Node = root.get_node_or_null("RocketMan")
	check(director!=null,"Play reaches the real story director")
	if director!=null:
		check(director.active_scene==&"prologue","A new campaign begins with the prologue")
		director.queue_free()
	if is_instance_valid(menu):
		menu.queue_free()
	DirAccess.remove_absolute(settings_path)
	Settings.new().apply()
	await process_frame
	await create_timer(.2).timeout
	print("TITLE MENU: %d failures"%failures)
	quit(int(failures>0))
