extends SceneTree
## Exercise the four encounters in the playable scene. Keep normal terrain,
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
	for planet in ["Ocra","Nox","Abisso"]:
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
		s.pos = {"Ocra":Vector2(15.5,-4.+s.HALF.y),"Nox":Vector2(16.75,-15.+s.HALF.y),"Abisso":Vector2(-13.3,-18.)}[planet]
		s.buddy = s.pos+Vector2(-1.65,.46)
		game.center = s.pos+Vector2(.65,1.10)
		check(not s.world.blocked(s.pos,s.HALF),planet+" accessible")
		# Start with the nearby dens on cooldown. Contact damage from the
		# local blob would mask the result of the sidestep check.
		for e in s.enemies.duplicate():
			if e.p.distance_to(s.pos)<4.:
				s.enemies.erase(e)
				game.enemies[e.index].hide()
				s.blobs.rest(e.fissure,s.world)
		step(34)
		check(h.warning() and model.visible and model.signal_light.visible,planet+" visible warning")
		await snap("pericolo-"+planet)
		match planet:
			"Ocra":
				step(30)
				check(model.body.scale.y>.9 and game.encounters[2].body.scale.y<.3,"quartz rises in sequence")
				check(game.hud.advice.topic=="quartz","Robbie warns about quartz")
				await snap("pericolo-Ocra-punte")
				step(75)
				for i in 80:
					s.tick(STEP,Vector2.RIGHT,Vector2.ZERO,false,false,false,false,false)
					game.render_run(STEP)
				check(s.pos.x>20. and s.hearts==3.,"walk across during the pause")
				var lava = s.hazards.back()
				var vent = game.encounters.back()
				for e in s.enemies.duplicate():
					if e.p.distance_to(lava.origin)<6.:
						s.enemies.erase(e)
						game.enemies[e.index].hide()
				s.pos = lava.origin+Vector2(-2.2,-3.+s.HALF.y)
				s.vel = Vector2.ZERO
				game.center = s.pos+Vector2(.65,1.10)
				step(50)
				check(lava.warning() and vent.signal_light.visible and not vent.flow.visible,"lava warning")
				step(52)
				check(vent.flow.visible and vent.drops.visible and not vent.splash.visible,"drops lead the descending lava")
				await snap("pericolo-lava-inizio")
				step(33)
				check(vent.flow.visible and vent.splash.visible and game.hud.advice.topic=="lava","lava reaches floor")
				await snap("pericolo-lava")
				step(124)
				check(lava.phase==s.Hazard.Phase.REST and vent.drops.visible and not vent.flow.visible,"last droplets fade during the safe pause")
				await snap("pericolo-lava-fine")
				step(16)
				check(not vent.flow.visible and not vent.splash.visible and not vent.drops.visible,"lava drains")
				for i in 45:
					s.tick(STEP,Vector2.RIGHT,Vector2.ZERO,false,false,false,false,false)
				check(s.pos.x>lava.origin.x+1. and s.hearts==3.,"walk across after the lava drains")
			"Nox":
				step(14)
				check(s.stain>0. and s.stain_source=="spores" and model.body.scale.y<.5 and s.hearts==3.,"spores dirty suit")
				check(game.hud.advice.topic=="spores","Robbie explains the puff")
			"Abisso":
				step(43)
				check(s.swimming and model.body.scale.y>.9,"thorns extend under water")
				check(game.hud.advice.topic=="spikes","Robbie keeps the warning visible through the strike")
				await snap("pericolo-Abisso-punte")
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
