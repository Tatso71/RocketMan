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
		game.s.tick(STEP,Vector2.ZERO,Vector2.RIGHT,false,false,fire,false,false)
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
	s.lumen = 25
	s.pos = Vector2(4.5,-4.+s.HALF.y)
	s.shatter(Vector2(4.,-2.5),1.42)
	game.center = Vector2(5.,-2.3)
	press(KEY_B)
	check(s.mode==s.NORMAL and game.hero.launchers[0].visible,"B switches the tool and model")
	step(16,true)
	press(KEY_B)
	check(s.mode==s.SUCTION and s.flights.is_empty() and s.bombs==4,"cycle cancels charge without paying")
	step(15,true)
	check(s.winding>.25 and game.hero.launchers[1].visible,"green throw charge")
	await snap("lancio")
	step(1)
	check(s.bombs==3 and s.flights.size()==1,"release fires one capsule")
	var ghost: Dictionary = s.flights[0].duplicate()
	for i in 145:
		if s.Throw.step(s.world,ghost,STEP):
			break
	step(105)
	check(s.gas_drops.size()==1,"automatic suction on landing")
	if not s.gas_drops.is_empty():
		check(ghost.p.is_equal_approx(s.gas_drops[0].p),"predicted landing matches bubble")
		var first: int = s.gas_drops[0].amount
		var middle: Vector2 = s.world.gas_zones[0].get_center()
		check(first>0 and first<100 and s.world.cloud(middle)==1,"gas refills the center and leaves a partial vial")
		var zone = game.springs._zones[s.world.falls.size()]
		check(zone.gas_texture!=null and zone.gas_revision==s.world.pockets[0].revision
			and zone.medium.get_shader_parameter("density_mask")==zone.gas_texture
			and zone.motes.get_shader_parameter("density_mask")==zone.gas_texture,"vapour and motes track the reflow")
		await snap("bolla-verde")
		s.pos = ghost.p+Vector2(0,.41)
		step(22)
		check(s.cargo_used()==1 and s.gas_cargo[0].color==1 and s.gas_cargo[0].amount==first,"partial sample picked up")
		var before_count: int = s.risk_count()
		var before_value: int = s.risk_lumen()
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"value":2})
		step(4)
		check(s.risk_count()==before_count+1 and s.risk_lumen()==before_value+2,"gold is one crystal worth two Lumen")
		await snap("in-viaggio")
		s.pos = s.START
		game.board()
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.cargo_used()==0 and s.gas_bank[1]==first and s.risk_count()==0,"hatch secures a partial sample")
		var balance: int = s.lumen-2
		game.select(14)
		check(s.gas_ammo[1]==0 and s.gas_bank[1]==first and s.lumen==balance+2,"no charge for a short vial")
		await snap("gas-parziale")
		game.select(0)
		game.advance_passage(game.PASSAGE_SECONDS)
		s.pos = middle
		step(1,true)
		step(85)
		check(s.cargo_used()==1 and s.world.cloud(middle)==0,"second collector takes the rest")
		s.pos = s.START
		game.board()
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.gas_bank[1]==100,"two visits fill one sphere")
		game.select(14)
		check(s.gas_ammo[1]==1 and s.gas_bank[1]==0 and s.lumen==balance,"pay for gas through the lab")
		game.hud.selected = 14
		game.hud.queue_redraw()
		await snap("carico")
		game.select(16)
		press(KEY_RIGHT)
		check(s.order[0]==s.NORMAL and s.order[1]==s.RAY,"move ray to second slot")
		await snap("ordine")
		press(KEY_ESCAPE)
		press(KEY_ESCAPE)
		game.advance_passage(game.PASSAGE_SECONDS)
		press(KEY_B)
		check(s.mode==s.SUCTION+1,"order survives disembarkation")
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"value":1})
		s.gas_cargo.append({"color":2,"amount":65})
		s.hearts = 0
		step(1)
		check(s.ended and s.lost_bubbles==1 and s.lost_crystals==1,"lost trip")
		await snap("perdita")
		press(KEY_ENTER)
		check(game.hud.in_transit,"respawn through the hatch")
		game.advance_passage(game.PASSAGE_SECONDS)
		check(s.hearts==3 and s.at_ship() and s.lumen==balance and s.gas_ammo[1]==1,"secured stock survives")
	game.queue_free()
	await process_frame
	# Let the audio thread release the hatch and music playback after teardown.
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("CARGO: %d failures"%failures)
	quit(1 if failures else 0)
