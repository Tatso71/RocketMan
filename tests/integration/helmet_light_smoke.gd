extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true

func run() -> void:
	var game = preload("res://arcade/ombra_trial.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.advance_passage(2.)
	game.pause_run(false)
	var s = game.s
	var light = game.hud.torch
	check(game.map_preview and s.world.rung(Vector2i(-2,-1)), "Ingresso della prova")
	var mouse := InputEventMouseMotion.new()
	mouse.position = game.hud.screen(s.pos+Vector2(-3,1))
	game._input(mouse)
	game.controls()
	check(s.aim.x<0 and not s.charge,"Mira senza sparare")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F
	game._input(key)
	check(not light.lit, "Interruttore F")
	light.command(KEY_V,0.)
	light.command(KEY_V,1.)
	check(light.last_flash==0., "Ricarica flash")
	light.command(KEY_V,4.)
	check(light.last_flash==4., "Nuovo flash")
	s.time = 5.
	s.pos = Vector2(.5,-4.35)
	s.facing = 1.
	s.aim = Vector2.RIGHT
	game.hud.pad = true
	game.render_run(.1)
	var point := Vector2(3.35,-3.93)
	check(not light.illuminated(s,point), "Torcia spenta")
	light.command(KEY_F,s.time)
	light.command(KEY_U,s.time)
	check(not light.illuminated(s,point) and light.depths.get_pixel(0,0).r<1.4,"Parete opaca")
	for i in 5:
		s.pulse_wait = 0.
		s.lightning()
	game.render_run(.1)
	check(light.illuminated(s,point) and light.depths.get_pixel(0,0).r>3., "Breccia illuminata")
	check(light.eye.x>s.pos.x+.5,"Torcia sul fucile a destra")
	s.aim = Vector2.LEFT
	s.facing = -1.
	game.render_run(.1)
	check(light.eye.x<s.pos.x-.5,"La torcia segue il fucile a sinistra")
	var side: Vector2 = light.eye+Vector2(-.65,.72)
	check(not light.illuminated(s,side),"Cono base")
	light.command(KEY_G,s.time)
	game.render_run(.1)
	check(light.illuminated(s,side) and not light.illuminated(s,side,true),"Solo periferia")
	var far: Vector2 = light.eye+Vector2.LEFT*7.
	check(not light.illuminated(s,far),"Distanza base")
	light.command(KEY_H,s.time)
	game.render_run(.1)
	check(light.illuminated(s,far),"Lente di profondità")
	s.aim = Vector2.RIGHT
	s.facing = 1.
	game.render_run(.5)
	check(light.clusters[2].power==1.,"Il Cristallo timido resta acceso sotto la torcia")
	check(s.build_cube(Vector2i(2,-4)),"Ricostruzione muro")
	game.render_run(2.)
	check(not light.illuminated(s,point) and light.depths.get_pixel(0,0).r<1.4 and light.clusters[2].power==1., "Luce bloccata dal cubo")
	light.lit = false
	s.pos = light.sources[1]+Vector2(2.,.32)
	var cluster = light.clusters[1]
	light.sync(s,s.pos,.07)
	check(cluster.heights.y>39.,"Balzo iniziale")
	s.pos.x += .55
	light.sync(s,s.pos,.15)
	check(cluster.power==0. and light.clusters[0].power==1.,"Solo il cristallo vicino resta ritratto")
	s.pos.x += .5
	light.sync(s,s.pos,.48)
	check(is_equal_approx(cluster.power,1./3.),"Prima punta")
	light.sync(s,s.pos,.50)
	check(is_equal_approx(cluster.power,2./3.),"Seconda punta")
	s.pos.x -= 1.
	light.sync(s,s.pos,.07)
	check(cluster.heights.y==0.,"La punta ancora nascosta non deve saltare")
	light.sync(s,s.pos,.9)
	check(cluster.heights==Vector3.ZERO and cluster.power==0.,"Riemersione interrotta")
	s.pos.x += 1.
	light.sync(s,s.pos,1.9)
	check(cluster.power==1. and cluster.heights==cluster.HEIGHTS,"Tre punte riemerse")
	game.queue_free()
	await create_timer(.2).timeout
	print("Prova torcia ", "FALLITA" if failed else "OK")
	quit(int(failed))
