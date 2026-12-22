extends SceneTree

var failures := 0
var holder := Node.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func launch(game) -> void:
	game.set_process(false)
	game.advance_passage(game.LANDING_SECONDS)
	game.advance_passage(game.PASSAGE_SECONDS)
	game.pause_run(false)
	game.board()
	game.advance_passage(game.PASSAGE_SECONDS)
	game.select(game.Instruments.Lab.LAUNCH if game.hud.page=="lab" else 1)
	check(game.flight!=null,"Missing ascent")
	if game.flight:
		game._advance_flight(3.)

func travel(planet: String) -> void:
	var game = holder.get_child(0)
	var chart = game.hud.chart
	var target: int = chart.PLANETS.find(planet)
	check(chart.can_travel(target),"Destination unavailable: "+planet)
	chart.inspected = target
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = chart.go_rect().get_center()
	click.pressed = true
	game._input(click)
	check(game.arrival!=null,"Missing arrival: "+planet)
	if game.arrival:
		game.arrival.finish()
		await process_frame
		await process_frame
	check(holder.get_child(0)!=game,"Planet did not change: "+planet)

func run() -> void:
	root.add_child(holder)
	var game = load("res://arcade/ocra.tscn").instantiate()
	game.training_requested = true
	game.story_route = true
	game.map_preview = true
	holder.add_child(game)
	launch(game)
	check(game.hud.chart.travel_targets.is_empty(),"First tutorial can only preview orbit")
	game.restart("Ocra",true)
	check(holder.get_child(0)==game,"Cannot skip first tutorial")
	game.hud.tutorial.battery_charged = true
	game.restart("Ocra",true)
	var ocra = holder.get_child(0)
	launch(ocra)
	check(not ocra.s.expedition_returned and ocra.s.blue_available==0,"Ocra still incomplete")
	var original = ocra.s
	check(not ocra.hud.chart.can_travel(7),"Ferrum requires more range")
	for cycle in 2:
		var chart = ocra.hud.chart
		chart.level = 2
		check(chart.cost(chart.start)==0,"Local flight is free")
		ocra._arrive_from_chart(chart.start)
		ocra.arrival.finish()
		await process_frame
		await process_frame
		launch(ocra)
		check(chart.level==2 and ocra.s==original,"Local flight preserves battery and expedition")
	check(ocra.hud.chart.can_travel(1),"Viridia disponibile da Ocra")
	ocra.s.levels.cargo = 2
	ocra.s.levels.team = 3
	ocra.s.belt.discover("recall")
	ocra.s.belt.charges = 1
	await travel("Ferrum")
	var ferrum = holder.get_child(0)
	check(ferrum.s.belt.stock.recall==1 and ferrum.s.belt.charges==1,"Scorta tra pianeti")
	ferrum.s.belt.discover("lamp")
	check(ferrum.s.levels.team==3 and ferrum.s.levels.cargo==2,"Seconda bolla su Ferrum")
	ferrum.s.levels.cargo = 3
	launch(ferrum)
	await travel("Ocra")
	game = holder.get_child(0)
	check(game.s==original,"Ocra expedition lost")
	launch(game)
	await travel("Cenere")
	game = holder.get_child(0)
	check(game.hud.tutorial!=null and game.hud.tutorial.battery_charged,"Tutorial restarted")
	launch(game)
	check(game.hud.chart.completion.get("Cenere")==100,"Cenere progress lost")
	await travel("Ocra")
	check(holder.get_child(0).s==original,"Returning from Cenere reset Ocra")
	check(holder.get_child(0).s.belt.stock.lamp==1,"Scorta dopo Cenere")
	check(holder.get_child(0).s.levels.cargo==3,"Capacità conservata dopo Cenere")
	holder.queue_free()
	await create_timer(.3).timeout
	print("FREE DEPARTURE: %d failures"%failures)
	quit(int(failures>0))
