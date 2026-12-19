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
	var before: Vector3 = game.buddy.mouth.scale
	s.time += .21
	game.render_run(STEP)
	check(not game.buddy.mouth.scale.is_equal_approx(before),"The mouth changes shape while talking")
	game.hud.advice.reset_trip()
	s.stain = .8
	s.chemical = 2
	s.stain_source = "acid"
	s.invulnerable = 0.
	game.hud.specks.clear()
	for i in 180:
		s.time += STEP
		game.hud.update_frame(STEP,s.pos)
	var puffs: Array = game.hud.specks.filter(func(p): return p.has("suit_smoke"))
	check(not puffs.is_empty() and puffs.size()<=5,"Contaminated suit emits a small number of short-lived smoke puffs")
	for p in puffs:
		check(p.c==Rush.GAS_TINT[2] and p.v.y>0.,"Suit smoke carries the correct acid tint and rises")
	s.washing = true
	game.hud.update_frame(STEP,s.pos)
	check(not game.hud.specks.any(func(p): return p.has("suit_smoke")),"Washing removes suit smoke immediately")
	s.washing = false
	game.hud.advice._remaining["acid"] = 0.
	for i in 600:
		s.time += STEP
		game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic=="stain_quip","Robbie occasionally teases the player after prolonged contamination")
	game.hud.advice.bomb_hit()
	game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic=="bomb_hit","An urgent warning interrupts the optional joke")
	game.hud.advice.reset_trip()
	s.stain = 0.
	game.hud.advice.update(s,STEP)
	check(game.hud.advice.topic!="stain_quip","No stale contamination joke after cleaning")
	game.queue_free()
	await process_frame
	s = null
	await create_timer(.2).timeout
	print("ROBBIE SPEECH: %d failures"%failures)
	quit(int(failures>0))
