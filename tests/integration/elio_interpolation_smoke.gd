extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func run() -> void:
	var game = load("res://arcade/ocra.tscn").instantiate()
	game.destination = "Ocra"
	game.training_requested = true
	game.map_preview = true
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.advance_passage(2.)
	var s = game.s
	s.pos = Vector2(-6.5,s.HALF.y)
	for direction in [Vector2.RIGHT, Vector2.LEFT]:
		for i in 12:
			game.capture_pose()
			var start: Vector2 = s.pos
			s.tick(game.STEP,direction,direction,false,false,false,false,false)
			var end: Vector2 = s.pos
			var clock: float = s.time
			for alpha in [0.,.5,1.]:
				game.render_run(game.STEP*.5,alpha)
				var shown: Vector3 = game.hero.position
				check(Vector2(shown.x,shown.y).is_equal_approx(start.lerp(end,alpha)),"Interpolated position")
				check(s.pos==end and s.time==clock,"Rendering leaves simulation unchanged")
	game.capture_pose()
	s.time += game.STEP
	s.pos.x += 3.
	game.render_run(game.STEP,.5)
	check(is_equal_approx(game.hero.position.x,s.pos.x),"No sweep across a teleport")
	for player in game.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	await create_timer(.1).timeout
	game.queue_free()
	s = null
	await process_frame
	await process_frame
	print("ELIO INTERPOLATION: ",failures," failures")
	quit(int(failures>0))
