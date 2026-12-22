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
	if code == KEY_SHIFT:
		game.input_disabled = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		game.input_disabled = true
		return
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
	check(not s.builder_available,"Costruzione assente senza gadget")
	s.world.gadget_positions.builder = s.pos
	s.tick(game.STEP,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(s.carrying_gadget("builder") and not s.builder_available,"Crea blocchi in bolla")
	check(s.dock() and not s.builder_available,"Il deposito non monta il gadget")
	check(s.belt.equip(s,"builder",0) and s.builder_available,"Crea blocchi equipaggiato")
	check(s.belt.store(s,0) and not s.builder_available,"Crea blocchi smontato")
	check(s.belt.equip(s,"builder",0),"Rimonta il gadget")
	var diamond := Vector2(-2.5,.28)
	s.loot.append({"p":diamond,"v":Vector2.ZERO,"age":0.,"kind":"blue"})
	game.render_run(game.STEP)
	point(diamond)
	click()
	step()
	check(s.charge>0. and s.endpoint.x>diamond.x and s.loot.any(func(g): return g.p.is_equal_approx(diamond)),"click a low diamond and fire past it")
	s.loot.pop_back()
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
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":0.,"kind":"blue"})
	step()
	for x in range(-2,2):
		var p := Vector2(x+.5,-.5)
		point(p)
		check(game.hud.world_pointer().distance_to(p)<.001,"pointer follows moving camera")
		click()
		step(10)
		check(s.world.solid(p),"walkway extends from the near edge")
	point(Vector2(2.5,-.5))
	step()
	await snap("cristalli-ponte")
	click()
	step()
	check(s.blue_available==3 and s.diamond_balance==3 and s.gems==8,"one payment per cube")
	point(Vector2(2.5,-.5))
	click()
	step()
	check(s.blue_available==3 and s.dug==dug,"occupied cells cost nothing")
	point(Vector2(-.5,1.5))
	click()
	key(KEY_SHIFT,false)
	step()
	check(not game.hud.building and s.world.solid(Vector2(-.5,1.5)),"quick Shift click creates the intended above-ground cell")
	key(KEY_SHIFT)
	step()
	check(game.hud.building,"can build again")
	# Release while another view consumes input, as when returning from another window.
	var release := InputEventKey.new()
	release.keycode = KEY_SHIFT
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	step()
	check(not game.hud.building,"no stale construction preview after a missed Shift release")
	key(KEY_SHIFT)
	key(KEY_ESCAPE)
	key(KEY_SHIFT,false)
	key(KEY_ESCAPE)
	step()
	check(not game.hud.building,"release during pause returns to normal")
	s.charge = 0.
	key(KEY_F)
	step()
	check(s.charge==0. and s.winding==0.,"F is unbound")
	s.gas_ammo[2] = 1
	s.move_mode(4,-1)
	key(KEY_2)
	step()
	check(s.mode==s.NORMAL,"2 selects normal bombs")
	key(KEY_6)
	step()
	check(s.mode==s.OVERLOAD and s.winding==0. and s.bombs==4,"6 selects overload without spending")
	key(KEY_5)
	step()
	check(s.mode==s.GAS+1 and s.winding==0.,"5 selects purple regardless of cycle order")
	game.hud.pointer = game.hud.tool_rect(s.NORMAL).get_center()
	click()
	step()
	check(s.mode==s.NORMAL and s.winding==0.,"click selects normal without throwing")
	game.hud.pointer = game.hud.tool_rect(s.GAS+1).get_center()
	click()
	step()
	check(s.mode==s.GAS+1 and s.winding==0. and s.gas_ammo[2]==1,"click selects purple without spending")
	await snap("selezione-viola")
	point(s.pos+Vector2.RIGHT)
	click()
	step(35)
	check(s.bombs==4 and s.gas_ammo[2]==0 and s.gas_bursts.size()==1,"purple cloud uses its own ammo")
	await snap("nube-viola")
	step(240)
	check(s.gas_bursts.is_empty() and game.springs._bursts.is_empty(),"temporary vapour clears")
	key(KEY_1)
	step()
	check(s.mode==s.RAY and s.charge==0.,"1 selects without firing")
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
