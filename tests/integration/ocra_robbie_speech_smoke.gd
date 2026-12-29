extends SceneTree

const Game = preload("res://arcade/ocra.tscn")
const Rush = preload("res://arcade/rush.gd")
const Speech = preload("res://arcade/robbie_speech.gd")
const STEP := 1./60.
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = Game.instantiate()
	game.expedition_requested = true
	game.map_preview = true
	game.map_patch = {}
	game.input_disabled = true
	root.add_child(game)
	for i in 240:
		if not game.hud.in_transit:
			break
		game.advance_passage(.06)
	var s: Rush = game.s
	s.pos = Vector2(-14.5,-4.+Rush.HALF.y)
	s.buddy = s.pos+Vector2(-1.7,.64)
	s.grounded = true
	s.time = 1.
	game.render_run(STEP)
	check(game.buddy.projecting and not game.buddy.speaking and not game.buddy.mouth.visible,"Mission tasks still use Robbie's holographic projection")
	s.time = 6.1
	game.render_run(STEP)
	check(not game.hud.planet_tasks.expanded("battery",s.time),"The planet task collapses after five seconds")
	game.hud.toggle_task("battery")
	check(game.hud.planet_tasks.expanded("battery",s.time),"Clicking the tab reopens it")
	game.hud.toggle_task("battery")
	check(not game.hud.planet_tasks.expanded("battery",s.time),"Clicking again collapses it manually")
	var stack := preload("res://arcade/planet_tasks.gd").new()
	var tasks := [{"id":"a","phase":0},{"id":"b","phase":0}]
	stack.update(tasks,0.)
	stack.toggle("a",1.)
	check(not stack.expanded("a",1.) and stack.expanded("b",1.),"Multiple tasks collapse independently")
	stack.update(tasks,6.)
	stack.toggle("b",6.)
	check(not stack.expanded("a",6.) and stack.expanded("b",6.),"A reopened task does not reopen the other tasks")
	check(not stack.expanded("b",11.1),"Reopening lasts five seconds")
	check(game.hud.speech.style==Speech.Style.ROUNDED,"The squared comic balloon is the default")
	s.time = 20.
	game.hud.advice.bomb_hit()
	game.render_run(STEP)
	check(game.hud.robbie_speaking() and game.buddy.speaking and not game.buddy.projecting and game.buddy.mouth.visible,"Advice uses the white comic balloon and an animated mouth")
	var balloon = game.hud.speech
	var size: Vector2 = balloon._size(["Hey!","Robbie","Elio"])
	check(size.is_equal_approx(Vector2(156,99)*.6) and Speech.TEXT_SIZE==12,"The frame, padding, leading and text use 60% scale")
	var hero := Vector2(640,380)
	balloon.follow("running",Vector2(490,350),STEP)
	var first: Rect2 = balloon._bounds(hero,size,[])
	balloon.follow("running",Vector2(498,350),STEP)
	var moving: Rect2 = balloon._bounds(hero,size,[])
	check(moving.position.x>first.position.x and moving.position.x<first.position.x+8,"The balloon follows the speaker smoothly")
	for i in 25:
		balloon.follow("running",Vector2(765,331),STEP)
	var running: Rect2 = balloon._bounds(hero,size,[])
	check(absf(running.get_center().x-765.)<1. and running.end.y<331. and running.position.round()==running.position,"Same line moves to Robbie's new side on whole pixels")
	var task := Rect2(18,136,264,83)
	balloon.follow("edge",Vector2(25,240),STEP)
	var edge: Rect2 = balloon._bounds(hero,size,[task])
	check(Speech.SAFE.encloses(edge) and not edge.intersects(task),"Speech stays inside the HUD and clear of open tasks")
	balloon.style = Speech.Style.CLASSIC
	check(balloon._size(["Hey!"]).is_equal_approx(Vector2(156,66)*.6),"Classic balloon also uses 60% scale")
	balloon.style = Speech.Style.ROUNDED
	balloon = null
	var before: Vector3 = game.buddy.mouth.scale
	s.time += .21
	game.render_run(STEP)
	check(not game.buddy.mouth.scale.is_equal_approx(before),"The mouth changes shape while talking")
	game.hud.advice.update(s,3.1)
	game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic!="bomb_hit","Bomb line expires after three seconds")
	game.hud.advice.reset_trip()
	s.stain = .8
	s.chemical = 2
	s.stain_source = "acid"
	s.invulnerable = 0.
	game.hud.specks.clear()
	for i in 180:
		s.time += STEP
		game.hud.update_frame(STEP,s.pos)
	var smoke = game.hud.suit_smoke
	check(smoke.active and smoke.PUFFS.size()==9,"Mantle uses at most nine cached sprites")
	check(smoke.tint==Rush.GAS_TINT[2],"Violet gas produces fuchsia vapour")
	var dense: float = smoke.strength
	s.stain = .16
	s.chemical = 1
	game.hud.update_frame(STEP,s.pos)
	check(smoke.active and smoke.tint==Rush.GAS_TINT[1] and smoke.strength<dense,"Green acid tint and density follow the contamination")
	s.stain = .8
	s.vel.x = 5.
	for i in 30:
		game.hud.update_frame(STEP,s.pos)
	check(smoke.drift<0.,"Vapour trails behind a running astronaut")
	check(smoke.space.size.x>0. and smoke.space.size.y>0.,"Vapour has a bounded free-space envelope")
	var terrain := s.world.cells.duplicate()
	var cell := Vector2i(s.pos.floor())
	s.world.cells.erase(cell)
	s.world.cells.erase(cell+Vector2i.DOWN)
	for side in [-1,1]:
		s.world.cells[cell+Vector2i(side,0)] = Rush.Burrow.CORE
		s.world.cells[cell+Vector2i(side,1)] = Rush.Burrow.CORE
	s.world.cells[cell+Vector2i(0,2)] = Rush.Burrow.CORE
	game.hud.update_frame(STEP,s.pos)
	check(smoke.space.size.x<=game.hud.SCALE+.01 and smoke.space.position.y<0.,"Smoke contracts inside a one-metre shaft")
	s.world.cells = terrain
	s.vel.x = 0.
	s.chemical = 2
	s.washing = true
	game.hud.update_frame(STEP,s.pos)
	check(not smoke.active,"Washing stops the smoke immediately")
	s.washing = false
	game.hud.advice._remaining["acid"] = 0.
	for i in 600:
		s.time += STEP
		game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic=="stain_quip","Robbie occasionally teases the player after prolonged contamination")
	check(game.hud.advice.lines(s,false).back().contains("Nave"),"The joke directs the explorer to the nearest cleaning source on Ocra")
	game.hud.advice.bomb_hit()
	game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic=="bomb_hit","An urgent warning interrupts the optional joke")
	game.hud.advice.reset_trip()
	s.stain = 0.
	game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic!="stain_quip","No stale contamination joke after cleaning")
	# Flush the first frame's playback commands before releasing the players.
	await process_frame
	game.audio.stop_all()
	await process_frame
	game.queue_free()
	await process_frame
	s = null
	# The headless mixer releases the last speech and music streams asynchronously.
	await create_timer(.8,true,false,true).timeout
	print("ROBBIE SPEECH: %d failures"%failures)
	quit(int(failures>0))
