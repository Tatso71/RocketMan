extends SceneTree

const SCENE = preload("res://arcade/ocra.tscn")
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
		var folder := "res://reports/arcade-qa/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		check(root.get_texture().get_image().save_png(folder+label+".png")==OK,label)

func step(count: int) -> void:
	for i in count:
		game.s.tick(1./60.,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
		game.render_run(1./60.)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game.input_disabled = false
	game._input(event)
	game.input_disabled = true

func passage(entering: bool) -> void:
	var clock: float = game.s.time
	var cargo: Dictionary = game.s.aboard.duplicate()
	if entering:
		press(KEY_E)
	elif game.s.squad.is_empty():
		press(KEY_ESCAPE)
	else:
		game.select(0)
	check(game.hud.page.is_empty() and not game.hud.paused,"no menu during passage")
	# Repeated commands must not skip the animation or cause another purchase.
	press(KEY_E)
	press(KEY_ESCAPE)
	press(KEY_B)
	game.select(1)
	check(game.queued.is_empty() and not game.hud.paused,"ignore input in the hatch")
	var cabin = game.vista.cabin
	var opened := false
	var bounced := false
	var crossed := false
	for i in 100:
		if not game.hud.in_transit:
			break
		if i==0:
			# Check the actual frame loop, then advance deterministically offscreen.
			game.input_disabled = false
			game._process(1./60.)
			game.input_disabled = true
			check(game.passage_time>0. and game.s.time==clock,"passage replaces simulation ticks")
		else:
			game.advance_passage(1./60.)
		opened = opened or cabin.hatch.position.y>1.75
		if not is_equal_approx(game.camera.size,12.6) or not game.hud.scale.is_equal_approx(Vector2.ONE):
			check(false,"boarding and exit keep the gameplay scale")
			break
		bounced = bounced or absf(cabin.lander.basis.y.x)>.01
		crossed = crossed or (game.hero.visible and game.hero.position.z<cabin.SHIP.z and cabin.hatch.position.y>1.6)
		if game.hud.in_transit and (game.s.aboard!=cargo or not game.hud.page.is_empty()):
			check(false,"boarding only completes after the hatch shuts")
			break
		if i==31 and game.s.diamond_balance==0:
			await snap("imbarco" if entering else "sbarco")
	check(not game.hud.in_transit and game.s.time==clock,"passage finishes with hazards frozen")
	check(opened and bounced and crossed,"astronaut crosses open hatch and ship bounces")
	check(cabin.hatch.position.y==0. and cabin.lander.basis.is_equal_approx(Basis.IDENTITY),"hatch and hull settle")
	check(game.hud.paused==entering and game.hud.page==("lab" if entering else ""),"correct menu after passage")
	check(game.hero.visible!=entering,"astronaut visible only outside")
	if not entering:
		check(game.s.at_ship() and game.s.grounded and not game.s.climbing,"step onto the landing")
		check(game.hero.scale.is_equal_approx(Vector3.ONE*game.s.HERO_SCALE) and is_equal_approx(game.camera.size,12.6),"normal scale restored")

func run() -> void:
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	press(KEY_E)
	check(game.hud.in_transit and not game.entering,"E cannot interrupt the opening exit")
	game.advance_passage(game.PASSAGE_SECONDS)
	game.pause_run(true)
	await snap("pausa-arcade")
	check(game.hud.labels().size()==4 and not game.hud.labels().has("Cambia pianeta"),"pause cannot change planets")
	for i in [1,2]:
		game.restart("Ferrum" if i==1 else "Nox")
		game = root.get_node("OcraArcade")
		game.input_disabled = true
		check(game.s.world.planet==("Ferrum" if i==1 else "Nox"),"travel to "+game.s.world.planet)
		check(game.hud.in_transit and not game.entering,"begin on board at the new site")
		game.advance_passage(game.PASSAGE_SECONDS)
		step(8)
		check(game.s.at_ship() and game.s.grounded,"stable landing on "+game.s.world.planet)
		await snap(game.s.world.planet)
		game.s.pos = Vector2(-4.75,game.s.HALF.y)
		press(KEY_E)
		check(not game.hud.in_transit and not game.hud.paused,"boarding requires the ship")
		game.center = Vector2(-4.,1.7)
		step(32)
		await snap(game.s.world.planet+"-superficie")
	var s = game.s
	s.friends[0].home = s.pos
	s.friends[0].p = s.pos
	step(38)
	check(s.transporting("luccivola") and s.ability("luccivola").is_empty(),"unknown ability in transport bubble")
	s.pos.x = s.Burrow.SHAFT
	step(16)
	check(s.transporting("luccivola"),"passing the door does not deposit the animal")
	await snap("trasporto")
	s.diamond_balance = 0
	await passage(true)
	check(game.hud.toast_time==0.,"boarding clears transport instructions")
	game.select(12)
	game.select(1)
	game.select(0)
	check(s.aboard.has("luccivola") and s.studied.is_empty(),"free deposit without free study")
	await passage(false)
	step(2)
	check(not game.pets[0].visible and s.squad.is_empty(),"deposited animal stays on board")
	# Collect all five colours through the same pickup path used in play.
	for kind in ["red","violet","green","red"]:
		var blob: Dictionary = s.enemies.filter(func(e): return e.kind==kind)[0]
		blob.gem = kind
		blob.p = s.pos
		s.destroy(blob)
	for i in 16:
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"gold" if i<4 else "blue"})
	step(80)
	var collected := {"blue":12,"gold":4,"red":2,"violet":1,"green":1}
	check(s.gem_counts==collected and s.gems==44,"20 diamonds by colour are worth 44 blue diamond equivalents")
	await snap("diamanti")
	await passage(true)
	game.select(3)
	await snap("valori-gemme")
	game.select(0)
	await snap("laboratorio")
	game.select(12)
	game.select(1)
	check(s.diamond_balance==44-s.STUDY_COST and s.squad.is_empty(),"study reveals skill without equipping")
	await snap("studio")
	game.select(1)
	check(s.squad.has("luccivola") and s.diamond_balance==44-s.STUDY_COST,"free squad choice")
	game.select(0)
	game.select(17)
	game.select(1)
	game.select(0)
	check(s.levels.robbie==2 and s.gems==44,"upgrade uses wallet only")
	check(s.gem_counts==collected,"lab spending preserves every colour count")
	await snap("squadra")
	s.belt.discover("jetpack")
	game.select(2)
	game.select(game.hud.belt_items().size()+game.hud.belt_items().find("jetpack")+1)
	game.select(1)
	game.select(0)
	game.select(6)
	game.select(1)
	game.select(0)
	check(s.belt.levels.jetpack==2 and s.levels.ray==2 and s.diamond_balance==24,"buy jetpack and ray upgrades")
	game.hud.selected = 10
	game.hud.queue_redraw()
	await snap("mobilita")
	await passage(false)
	step(40)
	check(game.pets[0].visible and not s.transporting("luccivola"),"equipped companion flies outside")
	await snap("missione")
	await passage(true)
	game.select(12)
	game.select(1)
	game.select(0)
	await passage(false)
	step(1)
	check(s.squad.is_empty() and not game.pets[0].visible,"companion stays behind on request")
	game.queue_free()
	await process_frame
	# Flush the final audio buffer even with a fixed simulation clock.
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("EXPEDITION: ",failures," failures")
	quit(1 if failures>0 else 0)
