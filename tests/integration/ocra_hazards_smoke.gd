extends SceneTree
## Exercise the three encounters in the playable scene. Keep normal terrain,
## water, equipment and controls. Start near each encounter to skip the trek.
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
		var folder := "res://reports/arcade-qa/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		check(root.get_texture().get_image().save_png(folder+label+".png")==OK,label)

func step(count: int) -> void:
	for i in count:
		game.s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
		game.render_run(STEP)

func run() -> void:
	for planet in ["Ocra","Viridia","Nox"]:
		game = SCENE.instantiate()
		game.input_disabled = true
		game.destination = planet
		game.audio.muted = true
		root.add_child(game)
		await process_frame
		game.advance_passage(game.PASSAGE_SECONDS)
		game.hud.started = true
		game.hud.hint_time = 12.
		var s = game.s
		var h = s.hazards[0]
		var model = game.encounters[0]
		s.pos = {"Ocra":Vector2(-13.4,-4.+s.HALF.y),"Viridia":Vector2(16.75,-15.+s.HALF.y),"Nox":Vector2(-13.3,-18.)}[planet]
		s.buddy = s.pos+Vector2(-1.65,.46)
		game.center = s.pos+Vector2(.65,1.10)
		check(not s.world.blocked(s.pos,s.HALF),planet+" accessible")
		# Start with the nearby dens on cooldown. Contact damage from the
		# local blob would mask the result of the sidestep check.
		for e in s.enemies.duplicate():
			if e.p.distance_to(s.pos)<4.:
				s.enemies.erase(e)
				game.enemies[e.index].hide()
				e.fissure.cooldown = s.Blobs.REST_SECONDS
		if planet=="Ocra":
			s.shatter(Vector2(-14.5,-1.5),.66)
		step(34)
		check(h.warning() and model.visible and model.signal_light.visible,planet+" visible warning")
		await snap("pericolo-"+planet)
		match planet:
			"Ocra":
				step(30)
				check(h.drop>0. and model.body.position.y<-.1,"slab falling")
				step(26)
				check(not model.visible and s.hearts==3.,"sidestep survives collapse")
			"Viridia":
				step(14)
				check(s.stain>0. and s.stain_source=="spores" and model.body.scale.y<.5 and s.hearts==3.,"spores dirty suit")
				check(game.hud.advice.topic=="spores","Robbie explains the puff")
			"Nox":
				step(43)
				check(s.swimming and model.body.scale.y>.9,"thorns extend under water")
				check(game.hud.advice.topic=="spikes","Robbie keeps the warning visible through the strike")
				await snap("pericolo-Nox-punte")
				step(40)
				check(model.body.scale.y<.3,"thorns retract")
		await snap("pericolo-"+planet+"-dopo")
		game.queue_free()
		await process_frame
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("ARCADE HAZARDS: %d failures"%failures)
	quit(1 if failures else 0)
