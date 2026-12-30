extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for planet in preload("res://arcade/editor/map_design.gd").PLAYABLE:
		var game = load("res://arcade/ocra.tscn").instantiate()
		game.training_requested = planet=="Cenere"
		game.destination = "Ocra" if game.training_requested else planet
		game.expedition_requested = planet=="Ocra"
		root.add_child(game)
		game.set_process(false)
		var theme: AudioStream = game.audio.music.stream
		if planet=="Nox":
			check(theme==null and not game.audio.music.playing,"Nox waits for its own music")
		else:
			var extension := "ogg" if planet=="Ocra" else "wav"
			check(theme!=null and theme.resource_path=="res://arcade/music/%s.%s"%[planet.to_lower(),extension],"Planet has its own soundtrack: "+planet)
			var duration: float = {"Duna":60.,"Fulmen":75.5}.get(planet,30.)
			check(theme!=null and absf(theme.get_length()-duration)<.01,"Soundtrack duration: "+planet)
			if theme is AudioStreamWAV:
				check(theme.loop_mode==AudioStreamWAV.LOOP_FORWARD and theme.loop_begin==0 and theme.loop_end==roundi(theme.get_length()*theme.mix_rate)-1,"Full-length WAV loop: "+planet)
			elif theme is AudioStreamOggVorbis:
				check(theme.loop and theme.loop_offset==0. and theme.bpm==128 and theme.beat_count==64 and theme.bar_beats==4,"Original Ocra loop")
		game.advance_passage(2.)
		game.pause_run(false)
		game.board()
		game.advance_passage(2.)
		var h = game.hud
		var page: String = h.page
		var camera_pos: Vector3 = game.camera.position
		var start_time: float = game.s.time
		var launch: int = h.labels().find(h.chart.Text.line("ORBIT_TRIAL" if h.tutorial else "ORBIT_LAUNCH"))
		check(launch>=0 and h.button(launch).has_area(),"Missing launch button")
		game.select(launch)
		check(game.flight!=null and not game.flight.ship.visible,"Planet alone at the cut")
		var opening_radius: float = game.flight.radius
		game._advance_flight(1./60.)
		check(game.flight.radius<opening_radius,"Pull back from frame one")
		var last: float = game.flight.heading
		var start: Vector2 = game.flight._path(game.flight.LIFTOFF)
		var dip: Vector2 = game.flight._path(.32)
		check(start.x>.5 and start.y>.5 and dip.x<start.x and dip.y>start.y+.1,"Curve down from lower right")
		check(game.flight._path(.65).y<game.flight._path(.50).y,"Rise before left turn")
		var rotation_rate := 0.
		for frame in range(2,85):
			game._advance_flight(frame/60.)
			var turn := angle_difference(last,game.flight.heading)
			if frame>=10:
				check(absf(turn)<.13,"Limit turning speed on "+planet)
				check(absf(turn-rotation_rate)<.025,"Avoid abrupt steering on "+planet)
			rotation_rate = turn
			last = game.flight.heading
		game._advance_flight(.6)
		var early_radius: float = game.flight.radius
		var early: Vector2 = game.flight.ship.position
		game._advance_flight(1.1)
		check(game.flight.ship.visible and game.flight.ship.position.y<early.y,"Ship ascends")
		check(game.flight.ship.position.y>40.,"Keep ship in frame above planet")
		game._advance_flight(1.4)
		check(early_radius-game.flight.radius>opening_radius-early_radius,"Accelerate the pullback")
		var chart = h.chart
		var previous_heading: float = game.flight.heading
		var crossed := false
		for frame in range(85,169):
			game._advance_flight(frame/60.)
			var f = game.flight
			check(absf(angle_difference(previous_heading,f.heading))<.2,"Continuous heading")
			previous_heading = f.heading
			var heading: float = chart.orbit_rotation(f.angle)
			check(absf(angle_difference(f.heading,heading))<.0001,"Hull and icon aligned")
			check(f.ship.position.is_equal_approx(chart.orbit_point(f.planet_center,f.radius,f.angle)),"Joined orbit")
			if f.icon>0. and f.icon<1.:
				crossed = true
				check(f.ship.get_index()<f.world.get_index() and f.symbol.get_index()<f.world.get_index(),"Both ships behind planet")
				check(f.ship.position.distance_to(f.planet_center)+14.<f.radius,"Hidden crossfade")
				check(is_equal_approx(f.ship.modulate.a+f.symbol.modulate.a,1.),"Complementary opacity")
			if frame==147:
				check(f.neighbors.visible and f.neighbors.modulate.a>.9,"Routes visible during pullback")
				check(f.neighbors.get_index()<f.world.get_index(),"Map behind foreground planet")
			if f.clock>=f.REVEAL:
				check(f.neighbors.position.length()<.001 and f.neighbors.scale.is_equal_approx(Vector2.ONE),"Map aligned before controls")
				check(absf(angle_difference(f.angle,chart.orbit_angle()))<.0001,"Map phase matches during fade")
		check(crossed,"Missing crossfade")
		check(chart.PLANETS[chart.start]==planet,"Wrong departure planet")
		check(game.flight.planet_center.is_equal_approx(chart.project(chart.centres[chart.start])),"Map centre jump")
		check(is_equal_approx(game.flight.radius,chart.planet_radius(chart.start)),"Map radius jump")
		var phase: float = game.flight.angle
		game._advance_flight(3.007)
		check(absf(angle_difference(phase,chart.orbit_angle())-.207*chart.ORBIT_SPEED)<.0001,"Keep partial frame across handoff")
		for fps in [30.,60.,120.]:
			chart.flight_phase = TAU-.001
			var previous: float = chart.orbit_rotation(chart.orbit_angle())
			game._process(1./fps)
			var delta: float = angle_difference(previous,chart.orbit_rotation(chart.orbit_angle()))
			check(delta>0. and delta<.1,"Keep rotation through 360 degrees")
		check(game.flight==null and h.page=="chart" and h.self_modulate.a==1.,"Chart not ready")
		check(game.camera.position==camera_pos and game.s.time==start_time,"Surface changed")
		game.select(0)
		check(h.page==page and h.orbital_origin.is_empty(),"Return to ship")
		check(h.selected==launch,"Ready to replay")
		if h.tutorial:
			check(not h.tutorial.battery_charged,"Trial must not complete the tutorial")
		game.select(launch)
		var skip := InputEventKey.new()
		skip.pressed = true
		skip.keycode = KEY_ESCAPE
		game._input(skip)
		check(game.flight==null and h.page=="chart" and chart.path==[chart.start],"Skip selected a route")
		game._process(0.)
		check(game.audio.chart_music.playing and game.audio.chart_music.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Chart music loops")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = chart.project(chart.centres[chart.start])
		click.pressed = true
		game._input(click)
		click.pressed = false
		game._input(click)
		check(chart.inspected==chart.start,"Current planet can be selected in orbit")
		click.position = chart.go_rect().get_center()
		click.pressed = true
		var original = game.s
		game._input(click)
		check(game.arrival!=null and game.s==original,"VAI starts the return to the same expedition")
		if game.arrival:
			var a = game.arrival
			a.seek(a.lead+.7)
			var before_angle: float = a.flight.angle
			a.seek(a.lead+.8)
			check(angle_difference(before_angle,a.flight.angle)>0.,"Arrival preserves orbit direction")
			a.finish()
			await process_frame
			await process_frame
		check(h.in_transit and not game.entering and game.s==original,"VAI lands in the same expedition")
		game.advance_passage(game.LANDING_SECONDS)
		game.advance_passage(2.)
		game._process(0.)
		check(not game.audio.chart_music.playing,"Chart music stops on landing")
		check(not h.in_transit and game.vista.cabin.lander.visible,"Exit after preview")
		await process_frame
		await process_frame
		game.queue_free()
		await process_frame
	await process_frame
	# Allow the audio mixer to release the hatch and music streams.
	await create_timer(.25).timeout
	print("ORBITAL EXIT: %d failures"%failures)
	quit(int(failures>0))
