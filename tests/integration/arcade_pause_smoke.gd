extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func press(game, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	game._input(event)

func run() -> void:
	for planet in ["Cenere","Ocra","Nox"]:
		var game = load("res://arcade/ocra.tscn").instantiate()
		game.training_requested = planet=="Cenere"
		game.destination = "Ocra" if game.training_requested else planet
		game.expedition_requested = planet=="Ocra"
		root.add_child(game)
		game.set_process(false)
		game.advance_passage(2.)
		var hud = game.hud
		game.pause_run(true)
		var restart := InputEventKey.new()
		restart.keycode = KEY_R
		restart.pressed = true
		game._input(restart)
		var order = game.s.order.duplicate()
		game.reorder(1,1)
		if not game.active or not hud.paused or game.s.order!=order or hud.labels().size()!=4 or hud.labels()[0]!="Riprendi" or not hud.labels()[1].begins_with("Audio") or not hud.labels()[2].contains("Musica") or not hud.labels()[3].contains("Effetti"):
			push_error("La pausa esterna consente azioni sulla partita: "+planet)
			quit(1)
			return
		press(game,JOY_BUTTON_A)
		press(game,JOY_BUTTON_BACK)
		game.advance_passage(2.)
		if not game.aboard:
			push_error("Imbarco fallito")
			quit(1)
			return
		if planet=="Ocra":
			game.select(3)
			press(game,JOY_BUTTON_DPAD_RIGHT)
			if game.s.order==order:
				push_error("Ordine armi bloccato a bordo")
				quit(1)
				return
			press(game,JOY_BUTTON_START)
		hud.selected = hud.Lab.LAUNCH if hud.page=="lab" else 1
		press(game,JOY_BUTTON_A)
		if not game.flight or game.hud.page!="departure":
			push_error("Decollo mancante su "+planet)
			quit(1)
			return
		game._process(4.)
		for frame in 36:
			game._process(1./60.)
		if not game.flight or not game.flight.ship.visible or game.hud.page!="departure":
			push_error("Animazione saltata su "+planet)
			quit(1)
			return
		for frame in 150:
			game._process(1./60.)
		if game.flight or game.hud.page!="chart" or game.hud.chart.landed:
			push_error("Orbita mancante su "+planet)
			quit(1)
			return
		game.queue_free()
		await process_frame
	await create_timer(.25).timeout
	print("Pausa esterna e comandi di bordo verificati con input del controller")
	quit(0)
