extends SceneTree
const Director = preload("res://arcade/story/director.tscn")
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var d = Director.instantiate()
	root.add_child(d)
	check(d.track==d.Track.STORY and not d.game_root.get_child_count(),"Story starts before simulation")
	var f2 := InputEventKey.new()
	f2.keycode = KEY_F2
	f2.pressed = true
	d._input(f2)
	d.clip.scrub.value = 3.
	d.clip._process(.5)
	check(d.clip.editor.visible and d.clip.clock==3.,"F2 pauses and scrubs")
	d._input(f2)
	check(not d.clip.pivot.visible and d.clip.location.modulate.a==1.,"Caption before ship")
	d.clip.seek(d.clip.breakout+.5)
	check(d.clip.pivot.visible and d.clip.galaxy.modulate.a==0.,"Ship after caption")
	d.clip._process(d.clip.duration)
	var game = d.game_root.get_child(0)
	check(d.track==d.Track.GAME and game.destination=="Ocra","Opening hands off to Ocra")
	check(not d.request_story(&"prologue"),"The intro cannot interrupt the current run twice")
	# Replay the cue to exercise the same handoff used by a later chapter.
	d.completed.clear()
	d.request_story(&"prologue")
	d._process(0.)
	check(d.track==d.Track.GAME,"Wait for the hatch to close")
	game.advance_passage(game.LANDING_SECONDS)
	check(game.vista.cabin.gear.visible and game.vista.cabin.lander.position.y==0.,"Feet deployed at touchdown")
	game.advance_passage(game.PASSAGE_SECONDS)
	game.s.diamond_balance = 13
	var pos: Vector2 = game.s.pos
	var time: float = game.s.time
	d._process(0.)
	await process_frame
	await process_frame
	check(not game.can_process() and d.track==d.Track.STORY,"Simulation suspended")
	check(game.s.pos==pos and game.s.time==time,"No timer or position drift")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	d._input(escape)
	await process_frame
	check(game.can_process() and d.game_root.get_child(0)==game,"Skip resumes the same game")
	check(game.s.diamond_balance==13 and not game.hud.paused,"No reset or extra pause")
	game.pause_run(true)
	game.select(3)
	game.select(4)
	game.select(2)
	game.select(3)
	check(game.hud.page=="chart" and game.hud.chart.path==[0,1],"Planner blocks a four-day leg")
	game.select(0)
	check(game.hud.page=="planets" and game.s.diamond_balance==13,"Planner leaves trip intact")
	d.queue_free()
	# Allow the audio mixer to release the prologue and the level music.
	await create_timer(.2).timeout
	await process_frame
	print("STORY: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
