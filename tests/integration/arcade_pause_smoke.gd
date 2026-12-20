extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func press(game, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	game._input(event)

func run() -> void:
	for planet in ["Cenere","Ocra","Viridia"]:
		var game = load("res://arcade/ocra.tscn").instantiate()
		game.training_requested = planet=="Cenere"
		game.destination = "Ocra" if game.training_requested else planet
		game.expedition_requested = planet=="Ocra"
		root.add_child(game)
		game.set_process(false)
		game.advance_passage(2.)
		for ended in [false,true]:
			game.s.ended = ended
			game.pause_run(not ended)
			var hud = game.hud
			press(game,JOY_BUTTON_DPAD_UP)
			if hud.selected!=hud.labels().size()-1 or hud.labels()[hud.selected]!="Torna alla carta stellare" or hud.labels().has("Campagna classica"):
				push_error("Menu inatteso su "+planet)
				quit(1)
				return
			press(game,JOY_BUTTON_A)
			if hud.page!="chart" or not hud.chart.landed:
				push_error("Carta non raggiungibile da "+planet)
				quit(1)
				return
		game.queue_free()
		await process_frame
	await create_timer(.25).timeout
	print("Pausa e fine partita verificate con input del controller")
	quit(0)
