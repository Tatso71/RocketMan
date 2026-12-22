extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func run() -> void:
	var game = preload("res://arcade/ocra.tscn").instantiate()
	game.expedition_requested = true
	game.destination = "Ocra"
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.advance_passage(2.)
	var s = game.s
	s.enemies.clear()
	s.loot.clear()
	var belt = s.belt
	belt.discover("recall")
	check(belt.count()==0 and belt.stock.recall==1,"Gadget in scorta")
	game.board()
	game.advance_passage(2.)
	s.diamond_balance = 15
	game.select(16)
	game.select(1)
	check(game.hud.page=="belt" and game.hud.belt_items()==["recall"],"Solo gadget recuperati")
	game.select(1)
	check(belt.slots[2]=="recall" and belt.charges==3,"Equipaggiato su C")
	game.select(0)
	game.advance_passage(2.)
	var slot := 2
	game._use_slot(slot)
	game.controls()
	check(belt.recall==0. and belt.charges==3,"Nessun consumo al portello")
	for remaining in [2,1,0]:
		s.pos = Vector2(6.5,s.HALF.y)
		s.vel = Vector2.ZERO
		s.grounded = true
		game._use_slot(slot)
		game.controls()
		check(belt.recall>0.,"Avvio del teletrasporto")
		s.tick(game.STEP,Vector2.RIGHT,Vector2.ZERO,false,false,false,false,false)
		check(belt.recall==0. and belt.charges==remaining+1,"Annullamento gratuito")
		s.vel = Vector2.ZERO
		game._use_slot(slot)
		for frame in 150:
			game.controls()
			if game.hud.in_transit:
				break
		check(game.hud.in_transit and belt.charges==remaining,"Una carica per rientro")
		game.advance_passage(2.)
		check(game.aboard and game.hud.page=="expedition_ship","Rientro in cabina")
		if remaining==2:
			game.select(16)
			game.select(1)
			check(belt.count()==0 and belt.stock.recall==1,"Riposto a bordo")
			game.select(15)
			game.select(1)
			game.select(1)
			slot = 1
			check(belt.slots[slot]=="recall" and belt.charges==2,"Spostamento da C a X senza ricarica")
		if remaining:
			game.select(0)
			game.advance_passage(2.)
	s.diamond_balance = 0
	game.select(15)
	game.select(game.hud.labels().find("Ricarica"))
	check(belt.charges==0 and s.diamond_balance==0,"Saldo insufficiente")
	game.select(0)
	game.select(0)
	game.advance_passage(2.)
	s.pos = Vector2(6.5,s.HALF.y)
	game._use_slot(slot)
	game.controls()
	check(belt.recall==0. and belt.charges==0,"Nessun uso a zero")
	s.pos = s.START
	s.diamond_balance = 14
	game.board()
	game.advance_passage(2.)
	game.select(15)
	game.select(game.hud.labels().find("Ricarica"))
	game.select(game.hud.labels().find("Ricarica"))
	check(belt.charges==3 and s.diamond_balance==7,"Ricarica singola a bordo")
	game.queue_free()
	await process_frame
	await create_timer(.3).timeout
	print("Teletrasporto nave · errori ",failures)
	quit(1 if failures else 0)
