extends SceneTree
## Exercise the launcher, gas renderer, lab, loss screen and return passage.
const SCENE = preload("res://arcade/ocra.tscn")
const STEP := 1./60.
var game
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func snap(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://reports/arcade-qa/"+label+".png")==OK,label)

func step(count: int, fire := false) -> void:
	for i in count:
		var aim: Vector2 = game.s.pos.direction_to(game.s.world.gas_zones[0].get_center())
		game.s.tick(STEP,Vector2.ZERO,aim,false,false,fire,false,false)
		game.render_run(STEP)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game.input_disabled = false
	game._input(event)
	if not game.hud.paused and not game.hud.in_transit and not game.s.ended:
		game.controls()
	game.input_disabled = true
	game.render_run(STEP)

func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	game.input_disabled = false
	game._input(event)
	if not game.hud.paused:
		game.controls()
	game.input_disabled = true
	game.render_run(STEP)

func check_belt() -> void:
	var s = game.s
	var h = game.hud
	game.board()
	game.advance_passage(game.PASSAGE_SECONDS)
	s.diamond_balance = 27
	for kind in ["cloak","recall","heal"]:
		s.belt.discover(kind)
	press(KEY_LEFT)
	press(KEY_UP)
	check(h.selected in h.board.SLOT_IDS,"belt accessible from lab with arrows")
	for i in 3:
		click(h.button(h.board.SLOT_IDS[i]).get_center())
		if i: click(h.button(1).get_center())
		check(h.page=="belt","open the belt bench")
		click(h.button(i+1).get_center())
	check(s.diamond_balance==12 and s.belt.count()==3,"find and attach all supplies")
	game.select(2)
	game.select(1)
	game.select(2)
	game.select(1)
	check(s.diamond_balance==12 and s.belt.slots[0]=="cloak","withdraw the stored copy at no charge")
	game.select(2)
	await snap("cintura-laboratorio")
	press(KEY_ESCAPE)
	await snap("cintura-nave")
	press(KEY_ESCAPE)
	game.advance_passage(game.PASSAGE_SECONDS)
	s.pos = Vector2(6.5,s.HALF.y)
	s.buddy = s.pos+Vector2(-1.65,.46)
	s.gas_cargo.append({"color":1,"amount":50,"p":s._bubble_target(0)})
	var bubble: Vector2 = s.thief.gas_position(s,0)
	s.buddy.x += .25
	s.update_friends(STEP)
	var shift: float = s.thief.gas_position(s,0).x-bubble.x
	check(shift>0. and shift<.05,"La bolla segue Robbie senza scattare")
	s.gas_cargo.clear()
	s.buddy.x -= .25
	s.hearts = .25
	s.invulnerable = 0.
	press(KEY_2)
	game.center = s.pos+Vector2(.65,1.10)
	press(KEY_2)
	check(game.hero.belt_lights.all(func(part): return part.visible),"three fitted modules on the suit")
	for slot in s.Belt.SIZE:
		var area: Rect2 = h.belt_rect(slot)
		check(Rect2(380,16,300,65).encloses(area) and not area.intersects(h.ladder_rect()) and h.belt_at(area.get_center())==slot,"Gadget nell’header")
	check(h.belt_at(Vector2(69,668))==-1,"Vecchia area libera")
	await snap("cintura")
	click(h.belt_rect(2).get_center())
	check(s.hearts==3. and s.winding==0. and s.belt.slots[2]=="","click heals without firing")
	press(KEY_Z)
	step(100)
	check(s.belt.cloak>0. and s.mode==s.NORMAL,"keyboard cloak leaves weapon selection intact")
	s.aim = Vector2.RIGHT
	game.render_run(STEP)
	await snap("cintura-mimetismo")
	s.gas_cargo.append({"color":2,"amount":75})
	var bank: int = s.gas_bank[2]
	press(KEY_X)
	step(70)
	s.aim = Vector2.RIGHT
	game.render_run(STEP)
	await snap("cintura-richiamo")
	for i in 79:
		game.controls()
	check(h.in_transit and s.cargo_used()==1 and s.belt.count()==1 and s.belt.charges==2,"recall starts normal boarding with cargo intact")
	game.advance_passage(game.PASSAGE_SECONDS)
	check(h.page=="lab" and s.gas_bank[2]==bank+75 and s.cargo_used()==0,"hatch banks recalled cargo once")
	# Remap the order by fitting different copies. RT chords must not fire,
	# build a ladder or cycle the selected tool, even if X stays held.
	s.diamond_balance = 24
	for id in [2,3,3,15,1,1,16,2,0]:
		game.select(id)
	game.advance_passage(game.PASSAGE_SECONDS)
	s.pos = Vector2(6.5,s.HALF.y)
	s.hearts = .5
	var trigger := InputEventJoypadMotion.new()
	trigger.device = 7
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.
	Input.parse_input_event(trigger.duplicate())
	Input.flush_buffered_events()
	var rungs: int = s.world.ladders.size()
	for button in [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B]:
		var event := InputEventJoypadButton.new()
		event.device = 7
		event.button_index = button
		game.input_disabled = false
		for held in [true,false]:
			event.pressed = held
			Input.parse_input_event(event.duplicate())
			Input.flush_buffered_events()
			game.controls()
			game.controls()
		game.input_disabled = true
	trigger.axis_value = 0.
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	check(s.hearts==3. and s.belt.cloak>0. and s.belt.recall>0.,"RT + X/Y/B follow slot order")
	check(s.winding==0. and s.flights.is_empty() and s.world.ladders.size()==rungs and s.mode==s.NORMAL,"belt chords do not activate other tools")

func run() -> void:
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	game.advance_passage(game.PASSAGE_SECONDS)
	var s = game.s
	for enemy in game.enemies:
		enemy.hide()
	s.enemies.clear()
	s.loot.clear()
	s.diamond_balance = 25
	s.pos = Vector2(4.5,-4.+s.HALF.y)
	s.shatter(Vector2(4.,-2.5),1.42)
	game.center = Vector2(5.,-2.3)
	press(KEY_B)
	check(s.mode==s.NORMAL and game.hero.launchers[0].visible,"B switches the tool and model")
	step(16,true)
	press(KEY_B)
	check(s.mode==s.SUCTION and s.flights.is_empty() and s.bombs==4,"cycle cancels charge without paying")
	step(45,true)
	check(s.winding==0. and game.hero.funnel.visible and game.hero.intake_open>.95,"funnel opens while the trigger is held")
	check(s.intake.collecting and s.gas_cargo.size()==1,"gas flows straight to a carried vial")
	check(game.hud.advice.topic=="cargo","Robbie explains the first partial vial")
	check(s.world.cloud(s.pos)==0 and s.stain==0.,"suction at a distance is safe")
	await snap("aspiratore")
	step(1)
	check(s.bombs==4 and s.flights.is_empty() and not s.intake.collecting,"release stops without throwing")
	if not s.gas_cargo.is_empty():
		var first: int = s.gas_cargo[0].amount
		step(105)
		var middle: Vector2 = s.world.gas_zones[0].get_center()
		check(first>0 and first<100 and s.world.cloud(middle)==1,"gas refills the center and leaves a partial vial")
		var zone = game.springs._zones[s.world.falls.size()]
		check(zone.gas_texture!=null and zone.gas_revision==s.world.pockets[0].revision
			and zone.medium.get_shader_parameter("density_mask")==zone.gas_texture
			and zone.motes.get_shader_parameter("density_mask")==zone.gas_texture,"vapour and motes track the reflow")
		await snap("aspiratore-pausa")
		check(s.cargo_used()==1 and s.gas_cargo[0].color==1 and s.gas_cargo[0].amount==first,"partial sample picked up")
		var before_count: int = s.risk_count()
		var before_value: int = s.risk_value()
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"green"})
		step(4)
		check(s.risk_count()==before_count+1 and s.risk_value()==before_value+2,"green is one crystal worth two blue diamond equivalents")
		await snap("in-viaggio")
		s._full_hint()
		game.render_run(STEP)
		check(game.hud.advice.topic=="full","Robbie explains that the vial blocks another pickup")
		await snap("robbie-bolle")
		s.pos = s.START
		game.board()
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.cargo_used()==0 and s.gas_bank[1]==first and s.risk_count()==0,"hatch secures a partial sample")
		check(game.hud.advice.topic.is_empty(),"no cargo warning after docking")
		var balance: int = s.diamond_balance-2
		game.select(14)
		game.select(1)
		check(s.gas_ammo[1]==0 and s.gas_bank[1]==first and s.diamond_balance==balance+2,"no charge for a short vial")
		await snap("gas-parziale")
		game.select(0)
		game.select(0)
		game.advance_passage(game.PASSAGE_SECONDS)
		s.pos = Vector2(s.world.gas_zones[0].position.x-.1,-4.+s.HALF.y)
		step(72,true)
		check(s.stain==0.,"holding the trigger close to the cloud stays safe outside it")
		await snap("aspiratore-bordo")
		step(90,true)
		# Follow the shrinking edge with a base-range intake.
		s.pos.x += .45
		check(s.world.cloud(s.pos)==0,"the cloud has receded past the new position")
		step(100,true)
		step(12)
		check(s.cargo_used()==1 and s.world.cloud(middle)==0,"closing the distance takes the rest")
		check(s.stain==0.,"a full vial does not stain the suit")
		s.pos = s.world.gas_zones[1].get_center()
		s.vel = Vector2.ZERO
		game.center = s.pos
		step(20)
		check(s.stain>0. and game.hud.advice.topic==("cloud_pink" if s.world.site.gas_kinds[1]==2 else "cloud"),"Robbie prioritizes direct gas contact")
		await snap("robbie-contatto")
		s.hearts = 1.25
		s.pos = s.START
		game.center = s.pos+Vector2(.65,1.1)
		game.board()
		for i in 33:
			game.advance_passage(game.PASSAGE_SECONDS/60.)
		check(s.stain>0.,"crossing the threshold has not yet banked the trip")
		check(not game.hud.specks.is_empty(),"the hatch sprays the stained suit")
		check(game.hud.heart_fill>0. and game.hud.heart_fill<1. and s.hearts==1.25,"partial heart animates before docking")
		await snap("lavaggio-portello")
		game.advance_passage(game.PASSAGE_SECONDS*.3)
		check(game.hud.heart_fill==1. and game.hud.in_transit,"heart fills before lab opens")
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.stain==0. and s.hearts==2. and game.hud.notice.contains("Tuta pulita"),"dock washes and completes only the partial heart")
		check(s.gas_bank[1]==100,"two visits fill one sphere")
		await snap("lavaggio-laboratorio")
		game.select(14)
		game.select(1)
		check(s.gas_ammo[1]==1 and s.gas_bank[1]==0 and s.diamond_balance==balance,"pay for gas through the lab")
		game.hud.selected = 1
		game.hud.queue_redraw()
		await snap("carico")
		game.select(0)
		game.select(3)
		press(KEY_RIGHT)
		check(s.order[0]==s.NORMAL and s.order[1]==s.RAY,"move ray to second slot")
		await snap("ordine")
		press(KEY_ESCAPE)
		press(KEY_ESCAPE)
		game.advance_passage(game.PASSAGE_SECONDS)
		press(KEY_B)
		check(s.mode==s.GAS,"order survives disembarkation")
		check(game.hud.advice.topic=="prepared" and game.hero.clog==0.,"Robbie explains the new gas bomb after the wash")
		check(game.hero.launchers[1].visible and not game.hero.launchers[0].visible,"green model selected")
		await snap("lanciatore-verde")
		press(KEY_5)
		check(game.hero.launchers[2].visible and not game.hero.launchers[1].visible,"fuchsia model selected")
		await snap("lanciatore-fucsia")
		press(KEY_2)
		await snap("lanciatore-normale")
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"blue"})
		s.gas_cargo.append({"color":2,"amount":65})
		s.hearts = .5
		s.stain = .8
		s.chemical = 2
		s.blobs.hazards.append({"kind":"green","p":s.pos,"v":Vector2.ZERO,"life":1.})
		step(1)
		check(s.death_cause=="Ti ha colpito lo sputo acido del Blob Verde" and s.last_hearts==.5,"fatal hit overrides suit stain")
		check(s.ended and s.lost_bubbles==1 and s.lost_crystals==1,"lost trip")
		await snap("perdita")
		press(KEY_ENTER)
		check(game.hud.in_transit,"respawn through the hatch")
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.hearts==3 and s.at_ship() and s.diamond_balance==balance and s.gas_ammo[1]==1,"secured stock survives")
		await check_belt()
	game.queue_free()
	await process_frame
	# Let the audio thread release the hatch and music playback after teardown.
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("CARGO: %d failures"%failures)
	quit(1 if failures else 0)
