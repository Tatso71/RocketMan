extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",label)

func run() -> void:
	for planet in ["Cenere","Ocra","Nox"]:
		var game = load("res://arcade/ocra.tscn").instantiate()
		game.map_preview = true
		game.destination = "Ocra" if planet=="Cenere" else planet
		game.training_requested = planet=="Cenere"
		game.expedition_requested = planet=="Ocra"
		root.add_child(game)
		game.set_process(false)
		game.advance_passage(2.)
		game.pause_run(false)
		var h = game.hud
		var s = game.s
		var mask = game.camera.cull_mask
		s.hearts = 1.5
		s.diamond_balance = 25
		game.board()
		game.advance_passage(2.)
		check(h.page in h.board.HOME and game.camera.cull_mask==0 and s.hearts==2.,planet+" rientro")
		game._process(0.)
		var ambient = game.audio.chart_music
		check(ambient.playing and ambient.volume_db==-16. and ambient.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,planet+" ambient a bordo")
		var playback = ambient.get_stream_playback()
		game.audio.muted = true
		check(ambient.stream_paused,"silenzia musica di bordo")
		game.audio.muted = false
		var reachable := [0]
		for index in reachable:
			h.selected = index
			for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var target = h.board.navigate(h,dir)
				if target not in reachable: reachable.append(target)
		for index in h.labels().size():
			check(index in reachable,planet+" navigazione "+str(index))
			check(Rect2(0,0,1280,720).encloses(h.button(index)),planet+" area")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(232,499)*h.board.SCALE
		game._input(click)
		check(h.board.modal=="team" and s.levels.team==1,"Conferma prima dello sblocco")
		if planet=="Cenere":
			check(h.labels().size()==1,"Posti bloccati nel tutorial")
		else:
			s.diamond_balance = 4
			game.select(1)
			check(s.levels.team==1 and s.diamond_balance==4,"Saldo insufficiente")
			s.diamond_balance = 45
			game.select(1)
			check(s.levels.team==2 and s.diamond_balance==40,"Secondo posto")
			game.select(0)
			check(h.board.hit(12,click.position,s.levels.team),"Secondo posto aperto")
			click.position = Vector2(102,499)*h.board.SCALE
			game._input(click)
			check(h.board.modal=="team","Terzo posto bloccato")
			game.select(1)
			check(s.levels.team==3 and s.diamond_balance==30 and h.labels().size()==1,"Terzo posto")
			check(s.levels.cargo==1,"Squadra indipendente dal carico")
		game.select(0)
		for index in [6,7,8]:
			click.position = h.button(index).get_center()
			game._input(click)
			check(h.board.modal==h.board.ACTIONS[index],"Selezione arma "+str(index))
			game.select(0)
		click.position = h.button(h.board.BUBBLES).get_center()
		game._input(click)
		check(h.board.modal=="cargo","Trasporto sopra il pilota")
		if planet!="Cenere":
			game.select(1)
			check(s.levels.cargo==2 and s.levels.team==3,"Acquisto separato della bolla")
		game.select(0)
		game.select(4)
		check(h.page=="chart" and h.chart.landed,planet+" carta")
		game._process(.5)
		check(ambient.get_stream_playback()==playback and ambient.volume_db==-12.,planet+" continuità sulla carta")
		game.select(h.chart.BACK)
		game._process(.5)
		check(ambient.get_stream_playback()==playback and ambient.volume_db==-16.,planet+" continuità al ritorno")
		check(h.page in h.board.HOME and not h.board.inspecting,planet+" ritorno")
		for index in [9,10,11,12,13,14,17,6]:
			game.select(index)
			check(not h.board.modal.is_empty(),planet+" finestra")
			game.select(0)
		check(s.diamond_balance==25 and s.levels.ray==1,"annulla senza addebiti")
		game.select(6)
		game.select(1)
		game.select(0)
		if planet=="Nox":
			check(s.levels.ray==2 and s.diamond_balance==20,"potenziamento confermato")
			s.gas_bank[1] = 100
			game.select(14)
			game.select(1)
			check(s.gas_bank[1]==0 and s.gas_ammo[1]==1 and s.diamond_balance==18,"bomba verde")
			game.select(0)
		else:
			check(s.levels.ray==1 and s.diamond_balance==25,"blocco iniziale")
		if planet!="Cenere":
			s.diamond_balance = 40
			game.select(2)
			check(h.belt_items().is_empty() and h.labels()==["Indietro"],"catalogo vuoto")
			for kind in s.Belt.RECIPES:
				check(not s.belt.equip(s,kind,0) and not s.belt.upgrade(s,kind) and not s.belt.replenish(s,kind),"blocco "+kind)
			check(s.belt.found.is_empty() and s.belt.count()==0 and s.diamond_balance==40 and not h.upgrade_kind,"nessun acquisto prima della scoperta")
			for kind in s.Belt.RECIPES:
				s.belt.discover(kind)
			game.select(h.belt_items().find("recall")+1)
			check(s.belt.slots[0]=="recall","montaggio gratuito")
			s.belt.charges = 1
			game.select(15)
			game.select(0)
			check(not s.belt.unlocked[1] and s.diamond_balance==40,"annulla sblocco")
			game.select(15)
			game.select(1)
			var recall: int = h.belt_items().find("recall")+1
			game.select(recall+h.belt_items().size())
			game.select(1)
			game.select(recall)
			check(s.belt.slots==["","recall",""] and s.belt.levels.recall==2 and s.belt.charges==1 and s.diamond_balance==30,"spostamento conserva cariche e livello")
			game.select(2)
			var magnet: int = h.belt_items().find("magnet")+1
			game.select(magnet)
			check(s.belt.slots[0]=="magnet" and s.diamond_balance==30,"magnete montato gratis")
			game.select(15)
			game.select(magnet)
			check(s.belt.slots==["","magnet",""] and s.belt.stock.recall==1 and s.belt.charges==1,"sostituzione senza perdita")
			game.select(17)
			game.select(1)
			game.select(0)
			check(s.levels.robbie==2 and s.diamond_balance==25,"potenziamento Robbie")
			game.select(2)
			var pan := InputEventPanGesture.new()
			pan.delta = Vector2(0,5)
			game._input(pan)
			check(h.belt_top==2 and not h.button(1).has_area() and h.button(6).has_area(),"trackpad")
			var wheel := InputEventMouseButton.new()
			wheel.pressed = true
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP
			game._input(wheel)
			check(h.belt_top==1,"rotella")
			h.selected = 5
			h.selected = h.Lab.navigate(h,0,1)
			check(h.belt_top==2 and h.selected==6,"controller")
			if planet=="Ocra":
				game.select(6)
				check(s.diamond_balance==25 and h.page=="belt","blocco gadget")
			for kind in ["lamp","sonar"]:
				var index: int = h.belt_items().find(kind)+1
				game.select(index)
				check(s.belt.slots[0]==kind,"montaggio "+kind)
				if kind=="lamp":
					game.render_run(0.)
					check(game.lamp.omni_range>5.2,"estensione luce")
					game.select(h.board.LAMP)
					check(h.page=="belt" and h.belt_slot==0 and h.selected==index and h.button(index).has_area(),"torcia selezionata e visibile dalla plancia")
					check(s.belt.slots[0]=="lamp","apertura senza smontare la torcia")
				else:
					check(s.sonar_level()==2 and s.belt.stock.lamp==1,"biosonar attivo")
		game.select(0)
		game.advance_passage(2.)
		game._process(0.)
		check(not ambient.playing,planet+" fine musica di bordo")
		check(game.camera.cull_mask==mask and not game.aboard,planet+" superficie")
		game.queue_free()
		await process_frame
	await create_timer(.4).timeout
	print("Plancia · errori ",failures)
	quit(int(failures>0))
