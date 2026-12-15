extends SceneTree

const SCENE = preload("res://arcade/ocra.tscn")
var game
var failures := 0
var capture := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func snap(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if label == "arrivo":
			check(img.get_pixel(img.get_width()/2, img.get_height()/12).b > 0.4,"sky is visible behind the hero")
		check(img.save_png("res://reports/arcade-qa/"+label+".png")==OK,label)

func step(count: int, move := Vector2.ZERO, aim := Vector2.ZERO, fire := false, bomb := false, jet := false, pop := false) -> void:
	for i in count:
		game.s.tick(1.0/60,move,aim,jet and i==0,jet,fire,bomb and i==0,false,pop and i==0)
		game.render_run(1.0/60)

func disembark() -> void:
	check(game.hud.in_transit and not game.entering and game.hero.position.z<game.vista.cabin.SHIP.z,"start inside the lander")
	game.advance_passage(.49)
	check(game.vista.cabin.hatch.position.y>1.7 and game.hud.page.is_empty(),"hatch opens without a menu")
	await snap("partenza")
	game.advance_passage(game.PASSAGE_SECONDS)
	check(game.s.time==0. and game.s.at_ladder_top() and game.hero.visible and not game.hud.paused,"step out safely at the ladder")
	check(not game.hud.started and game.hud.hint_time==0.,"tutorial waits for player input")

func descend() -> void:
	step(96,Vector2(0,-1))
	step(52,Vector2.RIGHT)
	step(10)
	check(game.s.grounded and game.s.pos.y < -3. and absf(game.s.pos.x+.65)<.13,"descend into the first gallery")

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/arcade-qa"))
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	await disembark()
	var patrol: Dictionary = game.s.enemies.filter(func(e): return e.p.distance_to(game.s.pos)<12.).front()
	var initial_wait: float = patrol.wait
	for i in 12:
		game.controls()
		game.render_run(game.STEP)
	check(patrol.wait==initial_wait and game.hud.hint_time==0.,"safe while reading the first prompt")
	await snap("arrivo")
	game.queued.jump = true
	game.controls()
	check(game.hud.started and game.s.vel.y>0. and patrol.wait<initial_wait,"first input starts play immediately")
	step(60)
	descend()
	step(3,Vector2.RIGHT,Vector2.RIGHT,true)
	await snap("scavo")
	check(game.s.dug>0 and not game.s.world.cells.has(Vector2i(3,-3)),"lightning opens the first wall")
	step(47,Vector2.RIGHT,Vector2.RIGHT,true)
	check(game.s.popped>0,"lightning pops a blob in the tunnel")
	check(game.s.pos.x>3.5,"walk through the freshly dug corridor")
	var before: int = game.s.dug
	step(1,Vector2.ZERO,Vector2(0,-1),false,true)
	step(1,Vector2.ZERO,Vector2(0,-1),true)
	step(22)
	var spot: Vector2 = game.s.placed[0]
	step(60,Vector2.LEFT)
	check(game.s.placed.size()==1 and game.s.placed[0]==spot and game.s.dug==before, "the star bomb stays where placed")
	await snap("bomba")
	step(6,Vector2.ZERO,Vector2.ZERO,false,false,false,true)
	await snap("onda")
	check(game.s.bombs==3 and game.s.dug>before+5,"one bomb excavates a wide area")
	check(game.s.world.cells.has(Vector2i(2,game.Map.BOTTOM)),"the core is still solid")
	step(90)
	check(game.s.gems>0,"running through the scattered diamonds collects them")
	step(140)
	check(game.s.bombs==4,"bombs replenish")
	for i in game.enemies.size():
		if not game.s.enemies.any(func(e): return e.index==i):
			check(not game.enemies[i].visible,"popped blob stays hidden")
	game.pause_run(true)
	await snap("pausa")
	check(game.hud.paused,"pause opens")
	game.restart()
	game = root.get_node("OcraArcade")
	game.input_disabled = true
	await disembark()
	check(game.s.bombs==4 and game.s.gems==0 and game.s.dug==0,"retry restores a fresh run")
	descend()
	step(28,Vector2.ZERO,Vector2(0,-1),true)
	step(15)
	check(game.s.pos.y < -4.5,"dig vertically and fall into a second gallery")
	check(game.s.joined.is_empty() and not game.pets[0].visible,"the landing shaft does not reveal the hidden roost")
	step(83,Vector2.ZERO,Vector2(0,1),true,false,true)
	check(game.s.pos.y > -3.2 and game.s.fuel<1.0,"jetpack climbs out through the hole with lightning enabled")
	await snap("risalita")
	if capture:
		game.restart()
		game = root.get_node("OcraArcade")
		game.input_disabled = true
		await disembark()
		descend()
		step(1,Vector2.ZERO,Vector2.LEFT,false,true)
		step(17,Vector2.RIGHT)
		step(6,Vector2.RIGHT,Vector2.RIGHT,true,false,true)
		await snap("tempesta")
	game.queue_free()
	await process_frame
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("OCRA ARCADE: %d failures"%failures)
	quit(1 if failures else 0)
