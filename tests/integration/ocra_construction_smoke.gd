extends SceneTree
## Real input handlers and terrain refresh, with a pre-dug gap near the ship.
const SCENE = preload("res://arcade/ocra.tscn")
var game
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func send(event: InputEvent) -> void:
	game.input_disabled = false
	game._input(event)
	game.input_disabled = true

func key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	send(event)

func step(count := 1) -> void:
	for i in count:
		game.controls()
		game.render_run(game.STEP)

func point(p: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = game.hud.screen(p)
	send(event)

func click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.hud.pointer
	event.pressed = true
	send(event)
	event.pressed = false
	send(event)

func snap(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var folder := "res://reports/arcade-qa/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		check(root.get_texture().get_image().save_png(folder+label+".png")==OK,label)

func run() -> void:
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	game.advance_passage(game.PASSAGE_SECONDS)
	var s = game.s
	s.pos = Vector2(-2.5,s.HALF.y)
	s.buddy = s.pos+Vector2(-1.65,.46)
	for x in range(-2,3):
		s.shatter(Vector2(x+.5,-.5),.6)
	game.render_run(game.STEP)
	var dug: int = s.dug
	key(KEY_SHIFT)
	point(Vector2(-1.5,-.5))
	step()
	check(game.hud.building and s.boost==0.,"Shift previews without dashing")
	click()
	step()
	check(s.dug==dug and not s.world.solid(Vector2(-1.5,-.5)),"no mining or placement without blue")
	for i in 8:
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"value":1})
	step()
	for x in range(-2,2):
		var p := Vector2(x+.5,-.5)
		point(p)
		check(game.hud.world_pointer().distance_to(p)<.001,"pointer follows moving camera")
		if x%2==0:
			click()
		else:
			key(KEY_F)
		step(10)
		check(s.world.solid(p),"walkway extends from the near edge")
	point(Vector2(2.5,-.5))
	step()
	await snap("cristalli-ponte")
	click()
	step()
	check(s.blue_available==3 and s.lumen==3 and s.gems==8,"one payment per cube")
	point(Vector2(2.5,-.5))
	click()
	step()
	check(s.blue_available==3 and s.dug==dug,"occupied cells cost nothing")
	point(Vector2(-.5,1.5))
	click()
	key(KEY_SHIFT,false)
	step()
	check(not game.hud.building and s.world.solid(Vector2(-.5,1.5)),"quick Shift click creates the intended above-ground cell")
	key(KEY_CTRL)
	step()
	check(s.boost>0.,"Ctrl dashes")
	game.queue_free()
	await process_frame
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("CONSTRUCTION: ",failures," failures")
	quit(1 if failures>0 else 0)
