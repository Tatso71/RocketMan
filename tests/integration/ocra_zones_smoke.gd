extends SceneTree
## Exercise the same presentation scene used by F5. Only the starting
## positions of the individual checks are set directly.
const SCENE = preload("res://arcade/ocra.tscn")
const STEP := 1.0/60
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
		check(root.get_texture().get_image().save_png("res://reports/arcade-qa/"+label+".png")==OK,label)

func step(count: int, move := Vector2.ZERO, aim := Vector2.ZERO, fire := false) -> void:
	for i in count:
		game.s.tick(STEP,move,aim,false,false,fire,false,false)
		game.render_run(STEP)

func focus(p: Vector2) -> void:
	game.s.pos = p
	game.s.vel = Vector2.ZERO
	game.s.buddy = p+Vector2(-1.65,.46)
	game.center = p+Vector2(.65,1.10)
	game.hud.toast_time = 0

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game.input_disabled = false
	game._input(event)
	game.controls()
	game.input_disabled = true
	game.render_run(STEP)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/arcade-qa"))
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	game.advance_passage(game.PASSAGE_SECONDS)
	var s = game.s
	var grid = s.world
	var theme = game.audio.music.stream
	check(theme is AudioStreamWAV and theme.resource_path=="res://arcade/music/ferrum.wav" and theme.loop_mode==AudioStreamWAV.LOOP_FORWARD and absf(theme.get_length()-30.)<.001,"30 second Ferrum music loop")
	game.pause_run(true)
	check(game.audio.music.stream_paused,"pause holds the theme")
	game.toggle_audio()
	game.pause_run(false)
	check(game.audio.music.stream_paused,"resume respects mute")
	game.toggle_audio()
	check(not game.audio.music.stream_paused,"music resumes with sound")
	game.hud.started = true
	game.hud.hint_time = 12.
	var start_leg: Vector3 = game.hero.legs[0].global_position
	step(47)
	check(game.hero.scale.is_equal_approx(Vector3.ONE*.75),"hero is three quarters size")
	check(game.hero.legs[0].global_position.distance_to(start_leg)<.001,"boots stay planted")
	focus(grid.site.den+Vector2(-2.,s.HALF.y))
	step(2)
	var moss = game.pets[1]
	check(moss.visible,"Mossback appears inside the den")
	var bounds := AABB(moss.global_position,Vector3.ZERO)
	for piece in moss.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh is QuadMesh:
			bounds = bounds.merge(piece.global_transform*piece.get_aabb())
	check(bounds.size.x<1.08 and bounds.size.y<1. and absf(bounds.position.y-grid.site.den.y)<.06,"Mossback fits on a tile with its feet on the den floor")
	var side_x: int = floori(grid.SHAFT)+grid.PAD_BLOCKS_PER_SIDE+1
	s.shatter(Vector2(side_x+.5,-.5),.1)
	for y in range(-4,0):
		grid.ladders[Vector2i(side_x,y)] = true
	game.draw_ladders()
	focus(Vector2(side_x+.5,-4+s.HALF.y))
	step(31,Vector2(0,1))
	var boot: Vector3 = game.hero.boots[0].global_position
	var glove: Vector3 = game.hero.gloves[1].global_position
	step(24)
	check(boot.is_equal_approx(game.hero.boots[0].global_position) and glove.is_equal_approx(game.hero.gloves[1].global_position),"hands and feet stay planted on a stopped ladder")
	var missed := 0
	for tick in 46:
		step(1,Vector2(0,1))
		var planted := false
		for shoe in game.hero.boots:
			var y: float = shoe.global_position.y
			if absf(y-(floorf(y/grid.RUNG)+.5)*grid.RUNG)<.001:
				planted = true
		if not planted:
			missed += 1
	check(missed==0,"a boot is planted on each climbing frame")
	step(26,Vector2(0,1))
	check(s.climbing and absf(s.pos.y-s.HALF.y)<.001,"side ladder leads to the surface")
	check(game.vista.get_node("Single deck lander")!=null,"one cabin")
	step(19,Vector2.RIGHT)
	step(18)
	check(s.grounded and s.pos.y>.64 and s.pos.x>side_x+1,"walk sideways onto the surface")
	await snap("cabina")
	grid.ladders.clear()
	game.draw_ladders()
	# Remove roaming hazards to isolate contact with the environment.
	for node in game.enemies:
		node.hide()
	s.enemies.clear()
	for i in grid.falls.size():
		var spring = game.springs._zones[i].get_node_or_null("Spring")
		check(spring!=null and is_equal_approx(spring.global_position.y,grid.falls[i].end.y)
				and spring.global_position.z < -1.32,"wall opening behind waterfall %d"%i)
	var source = game.springs._zones[0].get_node_or_null("Spring")
	var origin: Vector3 = source.global_position if source else Vector3.ZERO
	focus(Vector2(7.7,-4+s.HALF.y))
	step(9)
	check(s.stain<.12 and game.hero._stain.w>.7 and game.hero._stain.y>game.hero._stain.x,"even light exposure colours the suit green")
	check(game.hud.advice.topic=="cloud","Robbie explains gas contact")
	await snap("primo-contatto")
	step(66)
	check(s.chemical==1 and s.stain>.8,"green gas reaches the suit")
	await snap("gas-verde")
	step(5,Vector2.ZERO,Vector2(0,-1),true)
	check(game.hero.arm.visible and game.hero.tip.global_position.z>game.hero.head.global_position.z,"arm is in front")
	await snap("raggio")
	step(34)
	check(s.washing and not s.swimming and s.stain>0,"fall rinses without swimming")
	check(game.hud.advice.topic!="cloud","Robbie stops as soon as the rinse begins")
	check(game.hud.specks.any(func(a): return a.has("rinse")),"washing sheds visible drops from the suit")
	await snap("lavaggio")
	for i in 45:
		if s.stain<=0:
			break
		step(1)
	check(s.chemical==0 and s.stain==0,"suit fully rinsed")
	check(game.hero._stain.w==0.,"suit recovers its normal colour")
	check(game.hud.flashes.any(func(a): return a.color==game.hud.MINT and a.u<.1),"a fresh flash marks full recovery")
	await snap("tuta-pulita")
	step(42)
	check(not game.hud.specks.any(func(a): return a.has("rinse")),"the rinse stops when the suit is clean")
	press(KEY_L)
	step(22,Vector2(0,1))
	check(s.climbing and game.hero.climbing and is_instance_valid(game.ladders),"L adds usable rungs")
	await snap("scala")
	press(KEY_L)
	step(20)
	await process_frame
	check(s.climbing and is_instance_valid(game.ladders) and grid.ladders.size()==2,"L extends the ladder while climbing")
	s.shatter(Vector2(7.5,-9.5),.55)
	step(1)
	var waterfall = game.springs._zones[0]
	check(waterfall.area.position.y==-10 and waterfall.area.end.y==-5,"waterfall extends to the new ledge from the same source")
	check(waterfall.motes.get_shader_parameter("span")==Vector2(1.4,5.),"spray and waterfall extend together")
	await snap("cascata-parziale")
	s.shatter(Vector2(8.5,-9.5),.55)
	step(1)
	await snap("cascata-scavata")
	s.shatter(Vector2(8.,-4.5),1.75)
	step(35)
	check(not grid.solid(Vector2(8.5,-4.5)) and source!=null and source.is_visible_in_tree()
			and source.global_position.is_equal_approx(origin),"spring stays on the back wall after digging above and below")
	check(not grid.shower(Vector2(8.,-4.9)) and grid.shower(Vector2(8.,-9.5)),"wash extends only downstream")
	await snap("sorgente-scoperta")
	focus(grid.gas_zones[1].get_center())
	step(75)
	check(s.chemical==2 and s.stain>.8,"pink gas reaches the suit")
	check(game.hero._stain.x>game.hero._stain.y and game.hero._stain.w>.9,"pink contamination recolours the suit")
	check(game.hud.advice.topic=="cloud","Robbie resumes an unfinished lesson on the next exposure")
	await snap("gas-fucsia")
	focus(grid.pools[0].get_center()+Vector2(-.8,0))
	step(15,Vector2.RIGHT,Vector2.RIGHT,true)
	check(s.swimming and game.hero.swimming and not game.hero.arm.visible and not game.arc_light.visible,"no beam while swimming")
	check(game.hero.fins[0].visible and game.hero.body.rotation.z<-.9 and absf(game.hero.head.global_basis.y.x)<.1,"flutter kick with a level helmet")
	for fin in game.hero.fins:
		check((-fin.basis.y).normalized().x > .85,"swim blade points past the toes")
	await snap("nuoto")
	press(KEY_B)
	check(s.mode==s.NORMAL and s.bombs==s.MAGAZINE,"B switches without firing")
	step(1,Vector2.ZERO,Vector2.RIGHT,true)
	step(32)
	check(s.placed.size()==1,"underwater placement")
	await snap("bomba-in-acqua")
	var before: int = s.dug
	var wet_point: Vector2 = grid.pools[0].get_center()
	var volume: float = grid.liquid.water.values().reduce(func(a,b): return a+b,0.)
	press(KEY_Q)
	check(s.placed.is_empty() and s.dug>before,"underwater excavation")
	s.mode = s.RAY
	step(13)
	await snap("deflusso")
	step(100)
	check(not grid.wet(wet_point) and grid.wet(wet_point-Vector2(0,2.4)),"breach lowers the level")
	var after: float = grid.liquid.water.values().reduce(func(a,b): return a+b,0.)
	check(absf(volume-after)<.00001,"liquid volume is conserved")
	await snap("livello")
	for i in [2,3]:
		focus(grid.pools[i].get_center())
		step(51)
		check(s.acid==grid.pool_kinds[i] and s.swimming and s.stain>0,"acid pool %d"%i)
		check(game.hud.advice.topic=="acid","Robbie explains acid exposure even after gas")
		check(not game.hud.specks.any(func(a): return a.has("smoke")),"no exhaust while swimming")
		await snap("acido-verde" if s.acid==1 else "acido-fucsia")
	var acid_pool: Rect2 = grid.pools[3]
	focus(Vector2(acid_pool.get_center().x,acid_pool.end.y-.08))
	s.fuel = 0.
	s.stain = 1.
	step(16)
	check(s.swimming and not s.submerged and s.fuel>0. and not s.thrust,"floating in acid refills an empty jetpack")
	check(game.hud.advice.topic=="refill","Robbie explains the restart at the waterline")
	await snap("jetpack-ricarica-acido")
	for i in 32:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,i==0,true,false,false,false)
		game.render_run(STEP)
	check(not s.swimming and s.thrust and s.stain==1.,"held jump starts thrust above acid with a fully clogged suit")
	s.fuel = 1.
	focus(Vector2(1.,s.HALF.y))
	step(1)
	for i in 26:
		s.tick(STEP,Vector2.ZERO,Vector2.ZERO,i==0,true,false,false,false)
		game.render_run(STEP)
	check(s.thrust and game.hud.specks.any(func(a): return a.has("smoke")),"dirty jet nozzles puff smoke during flight")
	await snap("jetpack-intasato")
	step(36)
	check(not game.hud.specks.any(func(a): return a.has("smoke")),"exhaust dissipates after thrust stops")
	focus(Vector2(2.40,-46+s.HALF.y))
	step(100)
	check(s.grounded and not grid.blocked(s.pos,s.HALF),"lower galleries reachable")
	check(not game.hero.fins[0].visible and game.hero.knees[0].rotation.z==0. and game.hero.elbows[1].rotation.z==0.,"land pose restored after swimming")
	await snap("profondita")
	game.queue_free()
	await process_frame
	# Allow the audio server to release the last mixing buffer before shutdown.
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("OCRA ZONES: %d failures"%failures)
	quit(1 if failures else 0)
