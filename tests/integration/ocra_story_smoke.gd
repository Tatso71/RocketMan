extends SceneTree
const Director = preload("res://arcade/story/director.tscn")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var shipped = preload("res://arcade/story/prologue.gd").new()
	shipped.settings_path = ""
	root.add_child(shipped)
	shipped.set_process(false)
	check(shipped.captions.size()==8 and not shipped.ship_caption.is_empty(),
		"A fresh installation loads the authored caption and all eight dialogue bars")
	check(shipped.TAKE_KEYS.size()==6 and shipped.ship_turns==2. and is_equal_approx(shipped.departure_length,3.98),
		"A fresh installation loads the six authored takes and the saved departure timing")
	shipped.seek(float(shipped.captions[0].start)+.1)
	check(shipped.dialogue.text==shipped.captions[0].text,"Authored dialogue plays during the default cut")
	for i in range(4,8):
		var cue = shipped.captions[i]
		shipped.seek(cue.start+.1)
		check(shipped.dialogue.text==cue.text and cue.speaker==i%2,"Dialogo su Cenere")
	shipped.queue_free()
	var d = Director.instantiate()
	root.add_child(d)
	check(d.track==d.Track.STORY and not d.game_root.get_child_count(),"Story starts before simulation")
	var editor_key := InputEventKey.new()
	editor_key.keycode = KEY_K
	editor_key.pressed = true
	d._input(editor_key)
	check(d.editor_toolbar.visible and d.scene_picker.text.begins_with("Cutscene ") and
		d.scene_picker.get_popup().item_count==2 and
		d.scene_picker.get_popup().get_item_text(0)=="Prologo" and
		d.scene_picker.get_popup().get_item_text(1)=="Decollo da Cenere",
		"The editor picker lists both story scenes")
	d._select_scene(&"ocra_takeoff")
	var preview = d.clip
	preview.seek(preview.DURATION)
	preview.action.pressed.emit()
	check(preview.showing_chart and preview.action.disabled and not d.game_root.get_child_count(),
		"The takeoff preview opens the chart without starting the expedition")
	d._select_scene(&"prologue")
	d.clip.scrub.value = 3.
	d.clip._process(.5)
	check(d.clip.editor.visible and d.clip.clock==3.,"K pauses and scrubs")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	d._input(space)
	d.clip._process(.5)
	check(d.clip.previewing and d.clip.clock==3.5,"Space plays from the selected frame")
	d.editor_arrow.pressed.emit()
	check(not d.scene_picker.visible and not d.clip.editor.visible and d.editor_arrow.visible,
		"The arrow hides the interface and remains available")
	d.clip._process(.5)
	check(d.clip.previewing and d.clip.clock==4.,"The preview continues with the editor minimized")
	d._input(editor_key)
	check(d.scene_picker.visible and d.clip.editor.visible and d.clip.previewing,
		"K restores the interface without stopping playback")
	d._input(space)
	d.clip._process(.5)
	check(not d.clip.previewing and d.clip.clock==4.,"Space pauses on the current frame")
	d.clip.seek(d.clip.duration-.05)
	d._input(space)
	d.clip._process(.1)
	check(d.clip.clock==d.clip.duration and not d.clip.previewing and d.clip.editor.visible,
		"Space preview ends at the last frame in the editor")
	d.clip.captions.assign([{"id":1,"speaker":0,"start":2.,"length":4.,"text":"Prova"}])
	d.clip.next_line_id = 2
	d.clip._rebuild_timeline()
	d.clip.opening_view = Vector4(2.,-4.,36.,42.)
	d.clip.seek(3.)
	check(d.clip.dialogue.text=="Prova","Dialogue appears at its shot-relative time")
	check(d.clip.space.get_shader_parameter("focal")>1.3,"Shot field of view applied")
	d.clip.seek(6.1)
	check(d.clip.dialogue.text.is_empty(),"Dialogue clears at its own end")
	d.clip._select_event(2,d.clip.breakout)
	check(d.clip.tabs.current_tab==2 and d.clip.clock==d.clip.breakout,
		"The Sfera event opens its tab at the arrival frame")
	d.clip._select_event(1,d.clip.opening)
	check(d.clip.tabs.current_tab==1 and d.clip.clock==d.clip.opening,
		"The wormhole event opens its tab at the opening frame")
	d.clip._preview_range(0.,d.clip.opening)
	d.clip._process(d.clip.opening+.1)
	check(d.clip.clock==0. and d.clip.editor.visible,"Opening loops without leaving the editor")
	d.clip._stop_preview()
	d.clip.seek(3.)
	check(not d.clip.pivot.visible and d.clip.location.modulate.a==1.,"Caption before ship")
	d.clip.portal_length = 6.
	d.clip.portal_rise = 2.
	d.clip.portal_close = 1.
	d.clip.rise_curve = 0
	d.clip.close_curve = 1
	d.clip.seek(d.clip.opening+1.)
	check(is_equal_approx(d.clip.space.get_shader_parameter("portal_power"),.5),"Linear opening at midpoint")
	d.clip.seek(d.clip.opening+4.)
	check(is_equal_approx(d.clip.space.get_shader_parameter("portal_power"),1.),"Unused time holds the portal open")
	d.clip.seek(d.clip.opening+5.5)
	check(is_equal_approx(d.clip.space.get_shader_parameter("portal_power"),.75),"Ease-in closing accelerates")
	d.clip.seek(d.clip.opening+6.)
	check(is_zero_approx(d.clip.space.get_shader_parameter("portal_power")),"Portal closes at the timeline end")
	var original_title: Vector2 = d.clip._event_times()[0]
	d.clip._edit_event(0,0,original_title,1.,d.clip.breakout)
	check(is_equal_approx(d.clip.title_start,original_title.x+1.),"Timeline body moves the title")
	var moved_title: Vector2 = d.clip._event_times()[0]
	d.clip._edit_event(0,1,moved_title,2.,d.clip.breakout)
	check(is_equal_approx(d.clip.title_length,moved_title.y-moved_title.x+2.),"Right grip lengthens the title")
	var original_portal: Vector2 = d.clip._event_times()[1]
	var original_ship: float = d.clip.breakout
	d.clip._edit_event(1,-1,original_portal,-.5,original_ship)
	check(is_equal_approx(d.clip.breakout,original_ship)
		and is_equal_approx(d.clip._event_times()[1].y,original_portal.y),
		"Left grip keeps the portal's end and ship arrival fixed")
	var pan: Vector2 = d.clip._event_times()[d.clip.PAN_TRACK]
	d.clip._edit_event(d.clip.PAN_TRACK,0,pan,2.,d.clip.breakout)
	check(is_equal_approx(d.clip.pan_start,pan.x+2.),"Panorama can move after the launch")
	d.clip._edit_event(d.clip.PAN_TRACK,0,pan,-10.,d.clip.breakout)
	check(is_equal_approx(d.clip.pan_start,d.clip.breakout+d.clip.launch_length),
		"Panorama cannot move before the launch ends")
	var old_rise: float = d.clip.portal_rise
	d.clip.portal_rise = old_rise+2.
	d.clip.title_start = 4.
	d.clip.title_length = 3.
	d.clip.seek(3.)
	check(d.clip.location.modulate.a==0.,"Moved title stays hidden until its cue")
	d.clip.seek(5.)
	check(d.clip.location.modulate.a>0.,"Moved title appears at its cue")
	d.clip.seek(7.)
	check(d.clip.location.modulate.a==0.,"Shortened title ends at its new cutoff")
	d.clip.seek(d.clip.breakout-.01)
	check(not d.clip.pivot.visible,"Ship waits for the extended wormhole opening")
	d.clip.seek(d.clip.breakout+.5)
	check(d.clip.pivot.visible and d.clip.galaxy.modulate.a==0.,"Ship after caption")
	d.clip.launch_length = .7
	var exit_end: float = d.clip.breakout+d.clip.launch_length
	d.clip.ship_turns = 1.
	d.clip.seek(d.clip.breakout)
	var emerged: Quaternion = d.clip.pivot.basis.get_rotation_quaternion()
	check(d.clip.pivot.position.x/absf(d.clip.pivot.position.z)>.15,
		"The Sfera emerges at the right-hand wormhole")
	d.clip.seek(exit_end)
	check(d.clip.pivot.position.x/absf(d.clip.pivot.position.z)<-.20,
		"The Sfera finishes its exit to the left of the wormhole")
	d.clip.seek(d.clip.breakout)
	d.clip.seek(d.clip.breakout+.04)
	var early_angle: float = emerged.angle_to(d.clip.pivot.basis.get_rotation_quaternion())
	d.clip.seek(exit_end-.08)
	var near_end: Quaternion = d.clip.pivot.basis.get_rotation_quaternion()
	d.clip.seek(exit_end-.04)
	var late_angle: float = near_end.angle_to(d.clip.pivot.basis.get_rotation_quaternion())
	check(early_angle>late_angle*3.,"Rotation is fastest at emergence and slows before the stop")
	var previous_z := -INF
	for i in range(11):
		d.clip.seek(d.clip.breakout+d.clip.launch_length*i/10.)
		var current_z: float = d.clip.pivot.position.z
		check(current_z>=previous_z,"Sfera approaches the fixed point without backing away")
		previous_z = current_z
	var held_position: Vector3 = d.clip.pivot.position
	d.clip.seek(d.clip.pan_start+d.clip.panorama*.5)
	check(d.clip.pivot.position.is_equal_approx(held_position),"Sfera stays at the arrival point during the panorama")
	d.clip.seek(d.clip.departure_motion_start)
	check(d.clip.pivot.position.is_equal_approx(held_position),"The lead-in starts without a position jump")
	d.clip.seek(d.clip.departure_motion_start+2.)
	var first_flight: Vector3 = d.clip.pivot.position
	var bearing: float = d.clip.OCRA_BEARING + d.clip.clock*sqrt(398600./22000.)/22000. \
		+ d.clip.space.get_shader_parameter("yaw")
	var target_x := tan(bearing)
	check(first_flight.z<held_position.z
		and absf(first_flight.x/absf(first_flight.z)-target_x)<absf(held_position.x/absf(held_position.z)-target_x)
		and is_zero_approx(d.clip.space.get_shader_parameter("pitch")),
		"The ship visibly advances toward Ocra and recedes during the lead-in")
	var motion_start: float = d.clip.departure_motion_start
	var motion_end: float = d.clip.departure_start+d.clip.departure_length
	var early_travel: float = d.clip._departure_progress(motion_start+.5,motion_end)
	var following_travel: float = d.clip._departure_progress(motion_start+1.,motion_end)-early_travel
	check(following_travel>early_travel,"The departure starts softly and accelerates")
	d.clip.seek(d.clip.departure_start-.01)
	var before_cut: Vector3 = d.clip.pivot.position
	d.clip.seek(d.clip.departure_start)
	var at_cut: Vector3 = d.clip.pivot.position
	d.clip.seek(d.clip.departure_start+.01)
	var after_cut: Vector3 = d.clip.pivot.position
	check((after_cut-2.*at_cut+before_cut).length()<.02,
		"The ship's motion continues through the cut without a velocity jump")
	var departure: Vector2 = d.clip._event_times()[d.clip.DEPARTURE_TRACK]
	check(is_equal_approx(departure.y-departure.x,d.clip.departure_length),
		"The departure has its own track and duration")
	d.clip.seek(departure.x+(departure.y-departure.x)*.5)
	var mid_departure: Vector3 = d.clip.pivot.position
	d.clip.seek(departure.y-.1)
	check(d.clip.pivot.position.z<mid_departure.z and mid_departure.z<held_position.z,
		"The ship recedes throughout the departure")
	check(d.clip.space.get_shader_parameter("pitch")>0.,"The camera tilts down on departure")
	var first_drift: float = d.clip._ship_drift_angle(.1)
	var next_drift: float = d.clip._ship_drift_angle(.2)-first_drift
	check(next_drift>first_drift,"Slow rotation starts from rest and accelerates")
	d.clip.ship_caption = "Didascalia di prova"
	d.clip.seek(d.clip.ship_caption_start-.01)
	check(d.clip.dialogue.text.is_empty(),"Ship caption waits for the settling motion to finish")
	d.clip.seek(d.clip.ship_caption_start+.3)
	check(d.clip.dialogue.text=="Didascalia di prova","Caption starts with the slow drift")
	d.clip.ship_caption_speaker = 0
	d.clip.seek(d.clip.ship_caption_start+.3)
	check(d.clip.dialogue.get_theme_color("font_color")==d.clip.ROBBIE_TEXT_COLOR,
		"The caption can use Robbie's voice color")
	d.clip._add_dialogue()
	var line: Dictionary = d.clip.selected_line
	line.text = "Siamo ancora interi?"
	var lane: int = d.clip.timeline_markers.size()-1
	var line_bounds: Vector2 = d.clip._lane_bounds(lane)
	check(d.clip._dialogue_id(line)=="B02" and line_bounds.x>=d.clip.ship_settled,
		"Add dialogue creates an independent numbered timeline lane at the cursor")
	d.clip._edit_dialogue(line,0,line_bounds,1.)
	line_bounds = d.clip._lane_bounds(lane)
	d.clip._edit_dialogue(line,1,line_bounds,2.)
	check(is_equal_approx(float(line.length),5.),"Dialogue right grip changes the duration")
	d.clip.seek(float(line.start)+.2)
	check(d.clip.dialogue.text=="Siamo ancora interi?","Timed dialogue plays after the launch")
	d.clip.seek(float(line.start)+float(line.length)+.01)
	check(d.clip.dialogue.text!="Siamo ancora interi?","Dialogue clears after its resized duration")
	d.clip._add_dialogue()
	var reply: Dictionary = d.clip.selected_line
	reply.speaker = 1
	reply.text = "Per un pelo."
	d.clip.seek(float(reply.start)+.2)
	check(d.clip.dialogue.text=="Per un pelo.","A second speaker can answer on the next bar")
	check(d.clip.dialogue.get_theme_color("font_color")==d.clip.PILOT_TEXT_COLOR,
		"The pilot's subtitle uses a distinct color")
	check(d.clip.dialogue.get_theme_font("font").base_font.font_weight==400,"Dialogue uses regular font weight")
	var caption_bounds: Vector2 = d.clip._event_times()[d.clip.CAPTION_TRACK]
	var old_caption_length: float = d.clip.ship_caption_length
	d.clip._edit_event(d.clip.CAPTION_TRACK,1,caption_bounds,2.,d.clip.breakout)
	check(is_equal_approx(d.clip.ship_caption_length,old_caption_length+2.),"Caption timeline grip sets duration")
	caption_bounds = d.clip._event_times()[d.clip.CAPTION_TRACK]
	d.clip._edit_event(d.clip.CAPTION_TRACK,0,caption_bounds,-3.,d.clip.breakout)
	check(is_equal_approx(d.clip.ship_caption_start,d.clip.ship_settled),"Caption cannot start before settling")
	check(d.clip._ship_drift_angle(4.)>d.clip._ship_drift_angle(3.),
		"The slow inertial turn keeps rotating")
	check(d.clip._ship_drift_angle(.5)<deg_to_rad(.05),"The first half-second of the slow turn is subtle")
	d.clip.seek(d.clip.ship_settled)
	var drift_origin: Basis = d.clip.pivot.basis
	d.clip.seek(d.clip.ship_settled+2.)
	var expected := Basis(d.clip.SHIP_ROLL_AXIS.normalized(),d.clip._ship_drift_angle(2.))*drift_origin
	check(d.clip.pivot.basis.is_equal_approx(expected),"The slow turn uses the exit roll axis and direction")
	d.clip.ship_turns = 0.
	d.clip.seek(exit_end)
	var unrolled: Basis = d.clip.pivot.basis
	var exit_position: Vector3 = d.clip.pivot.position
	d.clip.seek(exit_end+.46)
	var settled: Basis = d.clip.pivot.basis
	for turns in [1.,2.,3.]:
		d.clip.ship_turns = turns
		d.clip.seek(exit_end)
		check(d.clip.pivot.basis.is_equal_approx(unrolled) and d.clip.pivot.position.is_equal_approx(exit_position),
			"Every whole turn count reaches the same exit pose")
		d.clip.seek(exit_end+.10)
		var rocking: Basis = d.clip.pivot.basis
		d.clip.ship_turns = 0.
		d.clip.seek(exit_end+.10)
		check(not rocking.is_equal_approx(d.clip.pivot.basis),"The ship rocks gently after rolling")
		d.clip.ship_turns = turns
		d.clip.seek(exit_end+.46)
		check(d.clip.pivot.basis.is_equal_approx(settled),"Rocking ends on the common orientation")
	d.clip._process(d.clip.duration)
	check(d.track==d.Track.STORY and d.clip.editor.visible,"The editor keeps control past the end")
	d.clip.game_requested.emit()
	var game = d.game_root.get_child(0)
	check(d.track==d.Track.GAME and game.destination=="Ocra","Opening hands off to Ocra")
	check(not d.request_story(&"prologue"),"The intro cannot interrupt the current run twice")
	# Replay the cue to exercise the same handoff used by a later chapter.
	d.completed.clear()
	d.request_story(&"prologue")
	d._process(0.)
	check(d.track==d.Track.GAME,"Wait for the hatch to close")
	game.advance_passage(game.LANDING_SECONDS)
	check(game.vista.cabin.gear.visible and game.vista.cabin.lander.position.y==0.,"Feet deployed at touchdown")
	game.advance_passage(game.PASSAGE_SECONDS)
	game.s.diamond_balance = 13
	var pos: Vector2 = game.s.pos
	var time: float = game.s.time
	d._process(0.)
	await process_frame
	await process_frame
	check(not game.can_process() and d.track==d.Track.STORY,"Simulation suspended")
	check(game.s.pos==pos and game.s.time==time,"No timer or position drift")
	d._input(editor_key)
	check(d.editing and d.editor_toolbar.visible,"The catalogue can open on a later scene")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	d._input(escape)
	await process_frame
	check(game.can_process() and d.game_root.get_child(0)==game and not d.editor_toolbar.visible,
		"Esc from the editor returns directly to the same game")
	check(game.s.diamond_balance==13 and not game.hud.paused,"No reset or extra pause")
	var position_on_planet: Vector2 = game.s.pos
	var time_on_planet: float = game.s.time
	d._input(editor_key)
	await process_frame
	await process_frame
	check(d.editing and d.track==d.Track.STORY and not game.can_process()
		and game.s.pos==position_on_planet and is_equal_approx(game.s.time,time_on_planet),
		"K opens the editor from the planet and suspends the expedition")
	d._input(escape)
	await process_frame
	check(d.track==d.Track.GAME and d.game_root.get_child(0)==game and game.s.diamond_balance==13,
		"Esc returns to the same expedition after opening the editor from the planet")
	check(game.hud.tutorial!=null and game.s.world.practice_world,"The story lands on the compact tutorial map")
	var previous_task: Array = game.hud.task_message.duplicate()
	game.hud.tutorial.descended = true
	game.hud.update_task_feedback(0.)
	check(game.hud.showing_task_completion() and game.hud.robbie_message()==previous_task,
		"The completed task remains visible with Robbie's celebration before the next instruction")
	game.hud.update_task_feedback(game.hud.CELEBRATION_SECONDS)
	check(not game.hud.showing_task_completion() and game.hud.robbie_message()!=previous_task,
		"The next task appears when the celebration ends")
	game.hud.tutorial.dug = true
	game.hud.tutorial.built_ladder = true
	game.hud.tutorial.ladder_ready = true
	game.hud.tutorial.climbed_ladder = true
	game.hud.tutorial.met_blob = true
	game.hud.tutorial.hit_blob = true
	game.hud.tutorial.threw_bomb = true
	game.hud.tutorial.detonated = true
	game.s.blue_available = 8
	game.s.pos = game.Rush.START
	game.board()
	game.advance_passage(game.PASSAGE_SECONDS)
	check(game.hud.page=="training_ship" and game.hud.tutorial.battery_charged,
		"Docking with eight actual blues opens the departure menu")
	game.select(1)
	await process_frame
	await process_frame
	check(d.active_scene==&"ocra_takeoff" and not game.can_process(),
		"Leaving Ocra suspends the tutorial and starts the ascent")
	var takeoff = d.clip
	takeoff.seek(takeoff.SETTLE)
	var parked: Vector3 = takeoff.pivot.position
	takeoff.seek(takeoff.DURATION-.1)
	check(takeoff.pivot.position.is_equal_approx(parked) and not takeoff.showing_chart and
		takeoff.plumes[0].scale.y>0.,
		"The ship stops before opening the chart and its engines remain lit")
	takeoff.seek(takeoff.DURATION)
	check(takeoff.showing_chart and not takeoff.map.route_selected and d.game_root.get_child(0)==game,
		"The cutscene opens the chart and waits for a route")
	takeoff.seek(2.)
	d._input(escape)
	check(takeoff.showing_chart and d.game_root.get_child(0)==game,
		"Skipping the ascent opens the chart without starting a flight")
	var target: int = takeoff.map.DESTINATION
	check(takeoff.map.chart.PLANETS[target]=="Ocra",
		"The first route reaches Ocra")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = takeoff.map.chart.project(takeoff.map.chart.centres[0])
	takeoff._unhandled_input(click)
	click.pressed = false
	takeoff._unhandled_input(click)
	check(takeoff.map.route_selected and d.game_root.get_child(0)==game,
		"Clicking Ocra selects the route while waiting for confirmation")
	takeoff.action.pressed.emit()
	await process_frame
	await process_frame
	check(d.arrival!=null and d.game_root.get_child(0)==game,"The map starts an arrival instead of loading immediately")
	if d.arrival:
		d.arrival.seek(d.arrival.lead+1.4)
		check(d.arrival.flight.arriving and d.arrival.flight.chart.PLANETS[d.arrival.flight.chart.start]=="Ocra","Arrival shows the destination planet")
		d.arrival.finish()
		await process_frame
		await process_frame
	var next = d.game_root.get_child(0)
	check(next!=game and next.destination=="Ocra" and next.ocra_departed,
		"The departure loads Ocra and closes the tutorial")
	next.advance_passage(next.LANDING_SECONDS)
	next.advance_passage(next.PASSAGE_SECONDS)
	next.pause_run(true)
	check(next.s.expedition_enabled and not next.s.jetpack_available,
		"Ocra loads the large expedition without a jetpack")
	check(next.hud.destinations()==["Ocra"],"Only Ocra is available at this stage of the story")
	next.restart("Nox")
	check(d.game_root.get_child(0)==next,"Story progression refuses other destinations")
	next.audio.stop_all()
	await create_timer(.35).timeout
	d.queue_free()
	# Allow the audio mixer to release the prologue and the level music.
	await create_timer(.2).timeout
	await process_frame
	print("STORY: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
