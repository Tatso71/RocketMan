extends SceneTree

const SCENE = preload("res://arcade/ocra.tscn")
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
		var img := root.get_texture().get_image()
		if label == "arrivo":
			check(img.get_pixel(img.get_width()/2, img.get_height()/12).b > 0.4,"sky is visible behind the hero")
		check(img.save_png("res://reports/arcade-qa/"+label+".png")==OK,label)

func step(count: int, move := Vector2.ZERO, aim := Vector2.ZERO, fire := false, bomb := false, jet := false, pop := false) -> void:
	for i in count:
		game.s.tick(1.0/60,move,aim,jet and i==0,jet,fire,bomb and i==0,false,pop and i==0)
		game.render_run(1.0/60)

func disembark() -> void:
	check(game.hud.in_transit and not game.entering and game.hero.position.z<game.vista.cabin.SHIP.z,"start inside the lander")
	game.advance_passage(.49)
	check(game.vista.cabin.hatch.position.y>1.7 and game.hud.page.is_empty(),"hatch opens without a menu")
	await snap("partenza")
	game.advance_passage(game.PASSAGE_SECONDS)
	check(game.s.time==0. and game.s.at_ship() and game.s.grounded and game.hero.visible and not game.hud.paused,"step out safely onto the platform")
	check(not game.hud.started and game.hud.hint_time==0.,"tutorial waits for player input")

func descend() -> void:
	var s = game.s
	var side_x: int = floori(s.world.SHAFT)+s.world.PAD_BLOCKS_PER_SIDE+1
	step(35,Vector2.RIGHT)
	step(10)
	for i in 12:
		if not s.world.cells.has(Vector2i(side_x,-1)):
			break
		step(1,Vector2.ZERO,Vector2(0,-1),true)
	step(60)
	step(16,Vector2.RIGHT)
	step(10)
	check(game.s.grounded and game.s.pos.y < -3. and absf(game.s.pos.x+.65)<.13,"descend into the first gallery (%s)"%game.s.pos)

func check_fissure() -> void:
	var s = game.s
	var origin := Vector2(9.5,-1.65)
	var resident: Dictionary = s.enemies.filter(func(e): return e.home.is_equal_approx(origin)).front()
	var actor = game.enemies[resident.index]
	var count: int = game.get_child_count()
	s.pos = Vector2(5.5,-3.35)
	game.center = s.pos
	game.render_run(0.)
	check(actor.visible,"original resident is in the camera view")
	check(actor.jelly.get_shader_parameter("empty_core")==resident.gem.is_empty(),"resident swirl matches the contents")
	for e in s.enemies.duplicate():
		if e.home.distance_to(origin)<4.:
			s.destroy(e)
	game.render_run(0.)
	check(not actor.visible,"defeated resident leaves its crack empty")
	for i in 2:
		for frame in 734:
			s.tick(game.STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
		game.render_run(0.)
		check(actor.visible and actor.scale.x<.4,"a tiny blob fits through the mouth")
		step(16)
		check(actor.scale.x>1.,"the jelly expands beyond resting size")
		var peak: float = actor.position.y
		step(16)
		check(actor.position.y>peak+.05,"the newborn jumps while harmless")
		step(22)
		check(actor.visible and actor.position.z<-.1,"a new blob forms behind the action")
		check(s.enemies.any(func(e): return e.index==resident.index and e.has("birth")),"visible newborn is a real target during the bounce")
		if i==0:
			var target := Vector2(actor.position.x,actor.position.y)
			s.aim = s.pos.direction_to(target)
			s.lightning()
			game.render_run(0.)
			check(not actor.visible and s.endpoint.is_equal_approx(target),"a ray pops the bouncing body at its displayed position")
			continue
		step(25)
		check(actor.visible and is_zero_approx(actor.position.z),"blob emerges into the playable layer")
		check(game.get_child_count()==count,"the fissure reuses its actor")
		for e in s.enemies.duplicate():
			if e.index==resident.index:
				check(actor.jelly.get_shader_parameter("empty_core")==e.gem.is_empty(),"reused actor reflects the new core")
				s.destroy(e)
		game.render_run(0.)

func check_coral() -> void:
	var s = game.s
	var parent: Dictionary = s.enemies.filter(func(e): return e.kind=="coral" and e.home.x<0).front()
	s.pos = Vector2(-9.8,-3.35)
	game.center = parent.home
	game.render_run(0.)
	var original: float = game.enemies[parent.index].scale.x
	s.destroy(parent)
	game.render_run(0.)
	var twins = s.enemies.filter(func(e): return e.family==parent.family)
	check(twins.size()==2,"the two lobes separate into a pair")
	for e in twins:
		var child = game.enemies[e.index]
		check(child.visible and child.scale.x<original*.85,"both fragments have their own smaller mesh")
		check(child.jelly.get_shader_parameter("empty_core")==e.gem.is_empty(),"each fragment shows its own contents")
	step(26)
	for e in twins:
		s.destroy(e)
	game.render_run(0.)
	for e in twins:
		check(not game.enemies[e.index].visible,"no orphan mesh remains")

func check_electric() -> void:
	var s = game.s
	var e: Dictionary = s.enemies.filter(func(blob): return blob.kind=="electric" and blob.home.x<0).front()
	# A wandering violet blob can otherwise trigger contact immunity during the charge.
	for other in s.enemies:
		if other.index!=e.index:
			game.enemies[other.index].hide()
	s.enemies.clear()
	s.enemies.append(e)
	s.blobs.hazards.clear()
	s.pos = e.home+Vector2(-2.6,s.HALF.y-.53)
	s.vel = Vector2.ZERO
	s.buddy = s.pos+Vector2(-.76,1.12)
	s.invulnerable = 0.
	game.hud.started = true
	game.center = s.pos
	e.wait = 0.
	var before: float = s.hearts
	step(34)
	check(s.hearts==before and s.invulnerable==0.,"no damage before the beam fires")
	check(e.charge>.7 and game.enemies[e.index].visible,"electric charge in the western Ocra chamber")
	await snap("elettrico-mira")
	step(10)
	check(e.flash>0. and s.hearts==before-1,"electric discharge costs one heart")
	await snap("elettrico-scarica")

func capture_hearts() -> void:
	# Check the actual HUD pixels at the centre of each quarter, after the flash.
	var strip := Image.create_empty(4*142,48,false,Image.FORMAT_RGBA8)
	strip.fill(Color("102541"))
	game.s.time += .5
	for lost in 4:
		game.s.hearts = 3.-.25*lost
		game.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		for i in 4:
			var pixel := frame.get_pixel(201-12+i*8,41)
			check((pixel.r>pixel.b)==(i<4-lost),"heart fill %d/4, column %d"%[4-lost,i])
		strip.blit_rect(frame,Rect2i(96,26,126,36),Vector2i(8+142*lost,6))
	strip.resize(strip.get_width()*2,strip.get_height()*2,Image.INTERPOLATE_LANCZOS)
	check(strip.save_png("res://reports/arcade-qa/cuori.png")==OK,"heart HUD preview")

func check_bonus() -> void:
	var s = game.s
	s.enemies.clear()
	for actor in game.enemies:
		actor.hide()
	s.pos = s.heart_bonus.p+Vector2(-1.,.15)
	game.center = s.heart_bonus.p+Vector2(0,1.1)
	s.hearts = 1.75
	s.vel = Vector2.ZERO
	step(45)
	check(not s.heart_bonus.is_empty(),"heart ignores the magnet")
	await snap("cuore-bonus")
	s.pos.x += 1.
	step(1)
	check(s.hearts==2.75 and s.heart_bonus.is_empty(),"heart restores one and preserves quarters")

func check_acid_fade() -> void:
	var s = game.s
	var blobs = s.blobs
	var start := Vector2(0.5,3.5)
	var velocity := Vector2(5.6,0.)
	blobs.hazards.append({"kind":"green","p":start,"v":velocity,"life":.01})
	check(blobs.exposure(s.world,start,s.HALF,.01).is_empty(),"No hit when fade starts")
	var halfway := start+velocity*.11
	check(blobs.exposure(s.world,halfway,s.HALF,.1).is_empty(),"Harmless during flight")
	check(blobs.fading_beads.size()==1 and blobs.fading_beads[0].p.is_equal_approx(halfway),"Preserve velocity during fade")
	blobs.exposure(s.world,halfway,s.HALF,.11)
	blobs.hazards.append({"kind":"green","p":s.pos,"v":Vector2.ZERO,"life":1.})
	var hit: Dictionary = blobs.exposure(s.world,s.pos,s.HALF,.01)
	check(hit.get("kind")=="green" and blobs.hazards.is_empty(),"Green bead removed on contact")
	check(blobs.exposure(s.world,s.pos,s.HALF,.1).is_empty(),"Fading bead cannot hit again")
	check(blobs.fading_beads.size()==1 and is_equal_approx(blobs.fading_beads[0].remaining,.1),"Bead halfway through fade")
	blobs.exposure(s.world,s.pos,s.HALF,.11)
	check(blobs.fading_beads.is_empty(),"Bead disappears after fade")

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/arcade-qa"))
	game = SCENE.instantiate()
	game.input_disabled = true
	root.add_child(game)
	await process_frame
	await disembark()
	check_acid_fade()
	var patrol: Dictionary = game.s.enemies.filter(func(e): return e.p.distance_to(game.s.pos)<12.).front()
	var initial_wait: float = patrol.wait
	for i in 12:
		game.controls()
		game.render_run(game.STEP)
	check(patrol.wait==initial_wait and game.hud.hint_time==0.,"safe while reading the first prompt")
	await snap("arrivo")
	game.queued.jump = true
	game.controls()
	check(game.hud.started and game.s.vel.y>0. and patrol.wait<initial_wait,"first input starts play immediately")
	step(60)
	descend()
	step(3,Vector2.RIGHT,Vector2.RIGHT,true)
	await snap("scavo")
	check(game.s.dug>0 and not game.s.world.cells.has(Vector2i(3,-3)),"lightning opens the first wall")
	step(47,Vector2.RIGHT,Vector2.RIGHT,true)
	check(game.s.popped>0,"lightning pops a blob in the tunnel")
	check(game.s.pos.x>3.5,"walk through the freshly dug corridor")
	var before: int = game.s.dug
	step(1,Vector2.ZERO,Vector2(0,-1),false,true)
	step(1,Vector2.ZERO,Vector2(0,-1),true)
	step(22)
	var spot: Vector2 = game.s.placed[0]
	step(60,Vector2.LEFT)
	check(game.s.placed.size()==1 and game.s.placed[0]==spot and game.s.dug==before, "the star bomb stays where placed")
	await snap("bomba")
	step(6,Vector2.ZERO,Vector2.ZERO,false,false,false,true)
	await snap("onda")
	check(game.s.bombs==3 and game.s.dug>before+5,"one bomb excavates a wide area")
	check(game.s.world.cells.has(Vector2i(2,game.Map.BOTTOM)),"the core is still solid")
	step(90)
	check(game.s.gems>0,"running through the scattered diamonds collects them")
	step(140)
	check(game.s.bombs==4,"bombs replenish")
	for i in game.enemies.size():
		if not game.s.enemies.any(func(e): return e.index==i):
			check(not game.enemies[i].visible,"popped blob stays hidden")
	game.pause_run(true)
	await snap("pausa")
	check(game.hud.paused,"pause opens")
	game.restart()
	game = root.get_node("OcraArcade")
	game.input_disabled = true
	await disembark()
	check(game.s.bombs==4 and game.s.gems==0 and game.s.dug==0,"retry restores a fresh run")
	descend()
	step(28,Vector2.ZERO,Vector2(0,-1),true)
	step(15)
	check(game.s.pos.y < -4.5,"dig vertically and fall into a second gallery")
	check(game.s.joined.is_empty() and not game.pets[0].visible,"the landing shaft does not reveal the hidden roost")
	step(83,Vector2.ZERO,Vector2(0,1),true,false,true)
	check(game.s.pos.y > -3.2 and game.s.fuel<1.0,"jetpack climbs out through the hole with lightning enabled")
	await snap("risalita")
	if capture:
		game.restart()
		game = root.get_node("OcraArcade")
		game.input_disabled = true
		await disembark()
		descend()
		step(1,Vector2.ZERO,Vector2.LEFT,false,true)
		step(17,Vector2.RIGHT)
		step(6,Vector2.RIGHT,Vector2.RIGHT,true,false,true)
		await snap("tempesta")
	game.restart()
	game = root.get_node("OcraArcade")
	game.input_disabled = true
	game.advance_passage(game.PASSAGE_SECONDS)
	check_fissure()
	check_coral()
	await check_electric()
	await check_bonus()
	if capture:
		await capture_hearts()
	game.queue_free()
	await process_frame
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
	print("OCRA ARCADE: %d failures"%failures)
	quit(1 if failures else 0)
